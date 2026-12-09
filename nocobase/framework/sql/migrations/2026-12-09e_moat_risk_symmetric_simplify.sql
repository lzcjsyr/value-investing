-- 精简并对称统一 vi_moat_base 与 vi_risk_base：两张表收敛到同一套抽象骨架
--   company_id / business_id / code / title / category / trend / analysis / counter / monitoring
--   ＋ qual_basis / quant_basis / metrics 三张多对多。
-- 先运行 nocobase/backup.sh。单事务、幂等、可重复执行。
-- moat：moat_type→category，verdict 收敛为 4 档（强壁垒/窄壁垒/待验证/伪壁垒），删除 strength；
--       mechanism+evidence+replication→analysis，counter+threats→counter，review_conditions→monitoring；
--       删除年度自动检查 4 列，新建 vi_lnk_moat_metrics 接入 vi_metric 跟踪体系。
-- risk：新增可空 business_id（空＝集团级），mitigants→counter；
--       mechanism+impact_estimate→analysis，early_warning+response→monitoring；删除 horizon。
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;

SELECT EXISTS (
  SELECT 1 FROM pg_attribute
  WHERE attrelid = 'vi_moat_base'::regclass AND attname = 'moat_type' AND NOT attisdropped
) AS moat_risk_simplify_pending \gset

\if :moat_risk_simplify_pending

LOCK TABLE vi_moat_base, vi_risk_base IN ACCESS EXCLUSIVE MODE;

-- ---------------------------------------------------------------- Step 1.1 归档
-- 迁移前的完整记录，零数据丢失、随时可回溯。
INSERT INTO vi_analysis_legacy_archive (collection, record_id, snapshot)
SELECT 'vi_moat_before_20261209e', b.id, to_jsonb(b) FROM vi_moat_base b
ON CONFLICT (collection, record_id) DO NOTHING;

INSERT INTO vi_analysis_legacy_archive (collection, record_id, snapshot)
SELECT 'vi_risk_before_20261209e', b.id, to_jsonb(b) FROM vi_risk_base b
ON CONFLICT (collection, record_id) DO NOTHING;

-- ---------------------------------------------------------------- Step 1.2 前置校验
DO $$
BEGIN
  IF (SELECT count(*) FROM vi_moat_base) <> 41 THEN
    RAISE EXCEPTION 'vi_moat_base 行数不是预期的 41 条，迁移中止';
  END IF;
  IF (SELECT count(*) FROM vi_risk_base) <> 26 THEN
    RAISE EXCEPTION 'vi_risk_base 行数不是预期的 26 条，迁移中止';
  END IF;
  IF EXISTS (SELECT 1 FROM vi_moat_base WHERE verdict IS NOT NULL
             AND verdict NOT IN ('真实壁垒', '局部优势', '伪壁垒', '待验证')) THEN
    RAISE EXCEPTION 'vi_moat_base.verdict 存在未知取值，迁移中止';
  END IF;
  IF EXISTS (SELECT 1 FROM vi_risk_base WHERE horizon IS NOT NULL
             AND horizon NOT IN ('1 年内', '1—3 年', '3 年以上', '3—10 年')) THEN
    RAISE EXCEPTION 'vi_risk_base.horizon 存在未知取值，迁移中止';
  END IF;
  -- 合并后的三列在每条记录上都必须有落点，避免静默丢内容。
  IF EXISTS (SELECT 1 FROM vi_moat_base
             WHERE btrim(coalesce(mechanism, ''), E' \t\r\n　') = ''
                OR btrim(coalesce(evidence, ''), E' \t\r\n　') = '') THEN
    RAISE EXCEPTION 'vi_moat_base 存在空的机制或证据，合并会丢内容，迁移中止';
  END IF;
  IF EXISTS (SELECT 1 FROM vi_risk_base
             WHERE btrim(coalesce(mechanism, ''), E' \t\r\n　') = ''
                OR btrim(coalesce(impact_estimate, ''), E' \t\r\n　') = ''
                OR btrim(coalesce(mitigants, ''), E' \t\r\n　') = '') THEN
    RAISE EXCEPTION 'vi_risk_base 存在空的传导路径、影响测算或缓冲因素，迁移中止';
  END IF;
END $$;

-- ---------------------------------------------------------------- Step 1.3 拆除旧视图依赖
-- vi_check 读 mo.evidence / r.early_warning / vi_moat_calc；vi_moat 读 vi_moat_calc。
DROP VIEW IF EXISTS vi_check;
DROP VIEW IF EXISTS vi_moat;
DROP VIEW IF EXISTS vi_risk;
DROP VIEW IF EXISTS vi_moat_calc;
DROP FUNCTION IF EXISTS vi_check_eval(bigint, text, text, double precision, integer);

-- ---------------------------------------------------------------- Step 1.4 vi_moat_base 结构改造
ALTER TABLE vi_moat_base RENAME COLUMN moat_type TO category;
ALTER TABLE vi_moat_base ADD COLUMN analysis text;
ALTER TABLE vi_moat_base ADD COLUMN monitoring text;

-- 判定收敛为晨星风格 4 档：真实壁垒→强壁垒，局部优势→窄壁垒。
UPDATE vi_moat_base SET verdict = '强壁垒' WHERE verdict = '真实壁垒';
UPDATE vi_moat_base SET verdict = '窄壁垒' WHERE verdict = '局部优势';

-- 壁垒分析＝机制＋证据＋复制难度：纯占位段（—、空白）丢弃，其余按原顺序分段合并。
UPDATE vi_moat_base b
SET analysis = (
  SELECT string_agg(part, E'\n\n' ORDER BY ord)
  FROM (VALUES (1, b.mechanism), (2, b.evidence), (3, b.replication)) AS p(ord, part)
  WHERE part IS NOT NULL AND btrim(part, E' \t\r\n　') NOT IN ('', '—', '-')
);

-- 反证与削弱＝反证＋削弱因素。
UPDATE vi_moat_base b
SET counter = (
  SELECT string_agg(part, E'\n\n' ORDER BY ord)
  FROM (VALUES (1, b.counter), (2, b.threats)) AS p(ord, part)
  WHERE part IS NOT NULL AND btrim(part, E' \t\r\n　') NOT IN ('', '—', '-')
);

-- 检验与跟踪＝原检验条件；原配了年度自动检查的 12 条，在末尾补记阈值参考防丢信息。
UPDATE vi_moat_base b
SET monitoring = concat_ws(E'\n',
  nullif(btrim(b.review_conditions, E' \t\r\n　'), ''),
  CASE WHEN b.check_metric IS NOT NULL THEN
    format('原年度警戒线：%s %s %s（连续 %s 年）', b.check_metric, b.check_op,
           btrim(b.check_threshold::text), coalesce(b.check_years, 1)::text)
  END
);

ALTER TABLE vi_moat_base
  DROP COLUMN strength,
  DROP COLUMN mechanism,
  DROP COLUMN evidence,
  DROP COLUMN replication,
  DROP COLUMN threats,
  DROP COLUMN review_conditions,
  DROP COLUMN check_metric,
  DROP COLUMN check_op,
  DROP COLUMN check_threshold,
  DROP COLUMN check_years;

-- 判定取值约束：4 档枚举，与 spec.py 保持一致。
ALTER TABLE vi_moat_base DROP CONSTRAINT IF EXISTS vi_moat_verdict_check;
ALTER TABLE vi_moat_base ADD CONSTRAINT vi_moat_verdict_check
  CHECK (verdict IS NULL OR verdict IN ('强壁垒', '窄壁垒', '待验证', '伪壁垒'));

-- ---------------------------------------------------------------- Step 1.5 vi_lnk_moat_metrics
-- 与 vi_lnk_risk_metrics / vi_lnk_judgment_metrics 完全同构；壁垒跟踪指标统一接入 vi_metric 体系。
CREATE TABLE IF NOT EXISTS vi_lnk_moat_metrics (
  moat_id bigint NOT NULL REFERENCES vi_moat_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (moat_id, metric_id)
);
COMMENT ON TABLE vi_lnk_moat_metrics IS '竞争壁垒 ↔ 跟踪指标（多对多）';
CREATE INDEX IF NOT EXISTS vi_lnk_moat_metrics_metric_id ON vi_lnk_moat_metrics (metric_id);
CREATE INDEX IF NOT EXISTS vi_lnk_moat_metrics_moat_id ON vi_lnk_moat_metrics (moat_id);
ALTER TABLE vi_lnk_moat_metrics OWNER TO vi_workbench;

-- 标杆回填：腾讯音乐原设年度自动检查的 M1/M3/M5，关联库中已存在的同公司指标，不编造新指标。
-- M1 毛利率 < 0.4 → 毛利率；M3 业务量同比 < 0 → 在线音乐付费用户；M5 营业收入同比 < 0 → 营业收入。
INSERT INTO vi_lnk_moat_metrics (moat_id, metric_id)
SELECT mo.id, mt.id
FROM vi_moat_base mo
JOIN vi_company_base co ON co.id = mo.company_id AND co.code = '01698.HK'
JOIN vi_metric_base mt ON mt.company_id = co.id
WHERE (mo.code = 'M1' AND mt.code = '01698.HK-D006')   -- 毛利率
   OR (mo.code = 'M3' AND mt.code = '01698.HK-D009')   -- 在线音乐付费用户
   OR (mo.code = 'M5' AND mt.code = '01698.HK-D001')   -- 营业收入
ON CONFLICT (moat_id, metric_id) DO NOTHING;

-- ---------------------------------------------------------------- Step 1.6 vi_risk_base 结构改造
ALTER TABLE vi_risk_base ADD COLUMN business_id bigint;
ALTER TABLE vi_risk_base ADD COLUMN analysis text;
ALTER TABLE vi_risk_base ADD COLUMN monitoring text;

-- 所属业务：与第一层其他分析表归属粒度对齐，空＝集团级。
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'vi_risk_business_company_fk') THEN
    ALTER TABLE vi_risk_base ADD CONSTRAINT vi_risk_business_company_fk
      FOREIGN KEY (company_id, business_id) REFERENCES vi_business_base (company_id, id);
    ALTER TABLE vi_risk_base ADD CONSTRAINT vi_risk_business_requires_company
      CHECK (business_id IS NULL OR company_id IS NOT NULL);
  END IF;
END $$;
CREATE INDEX IF NOT EXISTS vi_risk_business_idx ON vi_risk_base (company_id, business_id);

ALTER TABLE vi_risk_base RENAME COLUMN mitigants TO counter;

-- 传导与影响＝传导路径＋影响测算；非默认时间窗口在末尾加注防丢信息。
UPDATE vi_risk_base r
SET analysis = concat_ws(E'\n\n',
  (
    SELECT string_agg(part, E'\n\n' ORDER BY ord)
    FROM (VALUES (1, r.mechanism), (2, r.impact_estimate)) AS p(ord, part)
    WHERE part IS NOT NULL AND btrim(part, E' \t\r\n　') NOT IN ('', '—', '-')
  ),
  CASE WHEN r.horizon IS NOT NULL AND r.horizon <> '1—3 年'
       THEN format('[时间窗口：%s]', r.horizon) END
);

-- 预警与应对＝预警信号＋触发后应对，分节标注。
UPDATE vi_risk_base r
SET monitoring = concat_ws(E'\n\n',
  CASE WHEN r.early_warning IS NOT NULL AND btrim(r.early_warning, E' \t\r\n　') NOT IN ('', '—', '-')
       THEN '【预警信号】' || btrim(r.early_warning, E' \t\r\n　') END,
  CASE WHEN r.response IS NOT NULL AND btrim(r.response, E' \t\r\n　') NOT IN ('', '—', '-')
       THEN '【触发后应对】' || btrim(r.response, E' \t\r\n　') END
);

ALTER TABLE vi_risk_base
  DROP COLUMN mechanism,
  DROP COLUMN impact_estimate,
  DROP COLUMN horizon,
  DROP COLUMN early_warning,
  DROP COLUMN response;

-- ---------------------------------------------------------------- Step 1.7 重建 pass-through 视图
-- 列序与 gen_sql.py 完全一致：business_id 保持在末尾。
CREATE VIEW vi_moat AS
SELECT b.id,
       b.code,
       b.title,
       b.category,
       b.verdict,
       b.trend,
       b.analysis,
       b.financial_link,
       b.counter,
       b.monitoring,
       b.company_id,
       b.updated_at,
       b.business_id
FROM vi_moat_base b;
COMMENT ON VIEW vi_moat IS '竞争壁垒（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_moat_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_moat_base (code, title, category, verdict, trend, analysis, financial_link, counter, monitoring, company_id, business_id)
    VALUES (NEW.code, NEW.title, NEW.category, NEW.verdict, NEW.trend, NEW.analysis, NEW.financial_link, NEW.counter, NEW.monitoring, NEW.company_id, NEW.business_id)
    RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_moat_base
    SET code = NEW.code, title = NEW.title, category = NEW.category, verdict = NEW.verdict, trend = NEW.trend,
        analysis = NEW.analysis, financial_link = NEW.financial_link, counter = NEW.counter,
        monitoring = NEW.monitoring, company_id = NEW.company_id, business_id = NEW.business_id
    WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_moat_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;
CREATE TRIGGER vi_moat_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_moat
  FOR EACH ROW EXECUTE FUNCTION vi_moat_dml();

CREATE VIEW vi_risk AS
SELECT b.id,
       b.code,
       b.title,
       b.category,
       b.probability,
       b.impact,
       b.trend,
       b.treatment,
       b.status,
       b.analysis,
       b.counter,
       b.monitoring,
       b.company_id,
       c.level,
       b.updated_at,
       b.business_id
FROM vi_risk_base b
  LEFT JOIN vi_risk_calc c ON c.id = b.id;
COMMENT ON VIEW vi_risk IS '风险分析（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_risk_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_risk_base (code, title, category, probability, impact, trend, treatment, status, analysis, counter, monitoring, company_id, business_id)
    VALUES (NEW.code, NEW.title, NEW.category, NEW.probability, NEW.impact, NEW.trend, NEW.treatment, NEW.status, NEW.analysis, NEW.counter, NEW.monitoring, NEW.company_id, NEW.business_id)
    RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_risk_base
    SET code = NEW.code, title = NEW.title, category = NEW.category, probability = NEW.probability,
        impact = NEW.impact, trend = NEW.trend, treatment = NEW.treatment, status = NEW.status,
        analysis = NEW.analysis, counter = NEW.counter, monitoring = NEW.monitoring,
        company_id = NEW.company_id, business_id = NEW.business_id
    WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_risk_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;
CREATE TRIGGER vi_risk_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_risk
  FOR EACH ROW EXECUTE FUNCTION vi_risk_dml();

\else

-- 已迁移过：只保证视图与触发器存在（重复执行时幂等）。
\echo 'vi_moat_base / vi_risk_base 已完成精简，跳过结构改造'

\endif

-- ---------------------------------------------------------------- Step 1.8 重建 vi_check
-- C14 读新 verdict 4 档与双依据；C19 读 monitoring；G04 只看强壁垒，不再 JOIN vi_moat_calc。
DROP VIEW IF EXISTS vi_check;
CREATE VIEW vi_check AS
WITH m AS (
  SELECT co.id AS company_id, co.name AS company_name, vi_hurdle() AS h, co.as_of, co.value_layer, cc.latest_price_date
  FROM vi_company_base co LEFT JOIN vi_company_calc cc ON cc.id = co.id
), c AS (
  SELECT m.*,
    (SELECT count(*) FROM vi_collector_base k JOIN vi_collector_calc kc USING (id) WHERE kc.needs_alert) AS n_alert,
    (SELECT count(*) FROM vi_observation_base o JOIN vi_observation_calc oc USING (id)
       JOIN vi_metric_base mt ON mt.id = o.metric_id WHERE NOT oc.is_valid AND (mt.company_id = m.company_id OR mt.company_id IS NULL)) AS n_invalid,
    (SELECT count(*) FROM vi_moat_base mo WHERE mo.company_id = m.company_id) AS n_moat,
    (SELECT format('强壁垒 %s、窄壁垒 %s、伪壁垒 %s、待验证 %s',
                   count(*) FILTER (WHERE mo.verdict = '强壁垒'), count(*) FILTER (WHERE mo.verdict = '窄壁垒'),
                   count(*) FILTER (WHERE mo.verdict = '伪壁垒'), count(*) FILTER (WHERE mo.verdict IS NULL OR mo.verdict = '待验证'))
       FROM vi_moat_base mo WHERE mo.company_id = m.company_id) AS moat_mix,
    (SELECT count(*) FROM vi_moat_base mo WHERE mo.company_id = m.company_id AND mo.verdict IS DISTINCT FROM '伪壁垒'
       AND NOT EXISTS (SELECT 1 FROM vi_lnk_moat_qual_basis l WHERE l.moat_id = mo.id)
       AND NOT EXISTS (SELECT 1 FROM vi_lnk_moat_quant_basis l WHERE l.moat_id = mo.id)) AS n_moat_without_evidence,
    (SELECT count(*) FROM vi_fit_score_base fs WHERE fs.company_id = m.company_id AND fs.score IS NOT NULL) AS n_fit,
    (SELECT sum(fs.score) FROM vi_fit_score_base fs WHERE fs.company_id = m.company_id) AS fit_total,
    (SELECT count(*) FROM vi_risk_base r WHERE r.company_id = m.company_id) AS n_risk,
    (SELECT format('重大 %s、重要 %s、一般 %s', count(*) FILTER (WHERE rc.level = '重大'), count(*) FILTER (WHERE rc.level = '重要'),
                   count(*) FILTER (WHERE rc.level = '一般'))
       FROM vi_risk_base r JOIN vi_risk_calc rc USING (id) WHERE r.company_id = m.company_id) AS risk_mix,
    (SELECT string_agg(r.code, '、' ORDER BY r.code) FROM vi_risk_base r JOIN vi_risk_calc rc USING (id)
      WHERE r.company_id = m.company_id AND rc.level = '重大' AND coalesce(r.treatment, '未计入估值') = '未计入估值') AS risk_unpriced,
    (SELECT string_agg(r.code, '、' ORDER BY r.code) FROM vi_risk_base r JOIN vi_risk_calc rc USING (id)
      WHERE r.company_id = m.company_id AND rc.level IN ('重大', '重要') AND nullif(trim(r.monitoring), '') IS NULL
        AND NOT EXISTS (SELECT 1 FROM vi_lnk_risk_metrics l WHERE l.risk_id = r.id)) AS risk_no_signal,
    (SELECT string_agg(r.code, '、' ORDER BY r.code) FROM vi_risk_base r
      WHERE r.company_id = m.company_id AND (r.probability IS NULL OR r.impact IS NULL OR r.treatment IS NULL)) AS risk_incomplete,
    -- 三层估值
    (SELECT count(*) FROM vi_epv_base e WHERE e.company_id = m.company_id) AS n_epv,
    (SELECT count(*) FROM vi_bs_item_base b WHERE b.company_id = m.company_id AND nullif(btrim(b.line_item), '') IS NOT NULL) AS n_stmt_rows,
    (SELECT sum(c.book_signed) FROM vi_bs_item_base b JOIN vi_bs_item_calc c ON c.id = b.id WHERE b.company_id = m.company_id) AS book_sum,
    (SELECT string_agg(b.line_item, '、') FROM vi_bs_item_base b JOIN vi_bs_item_calc c ON c.id = b.id
      WHERE b.company_id = m.company_id AND c.book IS NULL) AS items_missing,
    (SELECT string_agg(f.line_item || '（' || f.n || ' 行）', '、') FROM (SELECT b.line_item, count(*) AS n FROM vi_bs_item_base b
      WHERE b.company_id = m.company_id AND nullif(btrim(b.line_item), '') IS NOT NULL GROUP BY b.line_item HAVING count(*) > 1) f) AS items_dup,
    (SELECT max(f.amount) FROM vi_fin_stmt_base f WHERE f.company_id = m.company_id AND f.stmt = '资产负债表' AND f.period_end = m.as_of
        AND f.item IN ('归属于母公司股东权益合计', '股东权益')) AS equity_parent,
    (SELECT string_agg(u.business_name || '（' || u.note || '）', '；') FROM vi_gw_unit u
      WHERE u.company_id = m.company_id AND NOT u.complete) AS incomplete,
    (SELECT string_agg(DISTINCT bz.name, '、') FROM vi_growth_base g JOIN vi_business_base bz ON bz.id = g.business_id
      WHERE g.company_id = m.company_id AND NOT EXISTS (SELECT 1 FROM vi_epv_base e WHERE e.business_id = g.business_id)) AS rows_missing,
    (SELECT string_agg(DISTINCT u.business_name || ' ' || vi_pct(u.g, 1), '、') FROM vi_gw_unit u
      WHERE u.company_id = m.company_id AND u.adv_years IS NULL AND u.g >= u.h) AS bad_g,
    (SELECT count(*) FROM vi_growth_base g WHERE g.company_id = m.company_id AND (g.revenue_plan IS NOT NULL OR coalesce(g.growth, 0) > 0) AND g.ronic > m.h) AS n_ronic_high,
    (SELECT string_agg(DISTINCT bz.name || ' ' || vi_pct(g.ronic, 0), '、')
       FROM vi_growth_base g JOIN vi_business_base bz ON bz.id = g.business_id
      WHERE g.company_id = m.company_id AND (g.revenue_plan IS NOT NULL OR coalesce(g.growth, 0) > 0) AND g.ronic > m.h
        AND NOT EXISTS (SELECT 1 FROM vi_lnk_growth_judgments gj
                          JOIN vi_lnk_judgment_moats jm ON jm.judgment_id = gj.judgment_id
                          JOIN vi_moat_base mo ON mo.id = jm.moat_id AND mo.company_id = g.company_id
                            AND (mo.business_id IS NULL OR mo.business_id = g.business_id) AND mo.verdict = '强壁垒'
                         WHERE gj.growth_id = g.id)) AS ronic_unbacked,
    (SELECT count(*) FROM vi_epv_base e WHERE e.company_id = m.company_id AND e.section <> '不计入'
        AND NOT EXISTS (SELECT 1 FROM vi_lnk_epv_judgments x WHERE x.epv_id = e.id))
     + (SELECT count(*) FROM vi_growth_base g WHERE g.company_id = m.company_id
        AND NOT EXISTS (SELECT 1 FROM vi_lnk_growth_judgments x WHERE x.growth_id = g.id)) AS n_input_nojudg,
    (SELECT string_agg(coalesce(nullif(b.name, ''), b.line_item), '、') FROM vi_bs_item_base b
      WHERE b.company_id = m.company_id AND (coalesce(b.haircut, 0) <> 0 OR coalesce(b.adjustment, 0) <> 0)
        AND NOT EXISTS (SELECT 1 FROM vi_lnk_bs_item_judgments bj WHERE bj.bs_item_id = b.id)) AS bs_nojudg,
    (SELECT string_agg(DISTINCT j.code, '、') FROM vi_judgment_base j WHERE coalesce(j.status, '') <> '已采纳' AND j.id IN (
        SELECT x.judgment_id FROM vi_lnk_epv_judgments x JOIN vi_epv_base e ON e.id = x.epv_id WHERE e.company_id = m.company_id
        UNION SELECT x.judgment_id FROM vi_lnk_growth_judgments x JOIN vi_growth_base g ON g.id = x.growth_id WHERE g.company_id = m.company_id
        UNION SELECT x.judgment_id FROM vi_lnk_bs_item_judgments x JOIN vi_bs_item_base b ON b.id = x.bs_item_id WHERE b.company_id = m.company_id)) AS judg_open,
    (SELECT coalesce(co.name, co.code, co.id::text) FROM vi_company_base co WHERE co.id = m.company_id AND co.capital_basis = '股权'
        AND EXISTS (SELECT 1 FROM vi_bs_item_base b WHERE b.company_id = co.id AND b.category = '有息负债')) AS debt_in_equity,
    (SELECT string_agg(u.business_name, '、') FROM vi_gw_unit u WHERE u.company_id = m.company_id AND u.n_post = 0) AS no_maint,
    (SELECT CASE WHEN co.av_basis = '不适用' THEN co.name END FROM vi_company_base co WHERE co.id = m.company_id) AS av_na
  FROM m
), g AS (
  SELECT c.*, judg_open IS NULL AS judg_ok, cardinality(string_to_array(judg_open, '、')) AS n_judg_open FROM c
)
SELECT company_id * 100 + k AS id, company_id, company_name, code, name,
       CASE WHEN code LIKE 'G%' AND n_epv = 0 AND (code <> 'G07' OR debt_in_equity IS NULL) THEN '不适用' ELSE result END AS result,
       CASE WHEN code LIKE 'G%' AND n_epv = 0 AND (code <> 'G07' OR debt_in_equity IS NULL) THEN '还没有三层估值输入' ELSE detail END AS detail
FROM g CROSS JOIN LATERAL (VALUES
  (6, 'C06', '股价数据新鲜',
      CASE WHEN latest_price_date IS NULL THEN '阻断' WHEN vi_today() - latest_price_date > 7 THEN '提示' ELSE '通过' END,
      format('最新股价日期 %s', coalesce(latest_price_date::text, '无'))),
  (11, 'C11', '自动采集健康',
      CASE WHEN n_alert > 0 THEN '提示' ELSE '通过' END,
      format('%s 个启用的采集源需要处理', n_alert)),
  (12, 'C12', '无效高频数据',
      CASE WHEN n_invalid > 0 THEN '提示' ELSE '通过' END,
      format('%s 条观察超出指标合理范围（已排除在计算之外，原值保留）', n_invalid)),
  (14, 'C14', '竞争壁垒检验',
      CASE WHEN n_moat = 0 OR n_moat_without_evidence > 0 THEN '提示' ELSE '通过' END,
      CASE WHEN n_moat = 0 THEN '还没有识别竞争壁垒（商业模式 / 竞争壁垒）'
           ELSE format('%s 项候选壁垒（%s）；伪壁垒以外还有 %s 项缺少依据',
                       n_moat, moat_mix, n_moat_without_evidence) END),
  (15, 'C15', '价值投资适配度',
      CASE WHEN n_fit < 8 OR fit_total < 22 THEN '提示' ELSE '通过' END,
      format('已评 %s / 8 个维度，总分 %s / 40：%s', n_fit, coalesce(fit_total, 0),
             CASE WHEN n_fit < 8 THEN '评分未完成'
                  WHEN fit_total >= 32 THEN '适合价值投资复利框架（仍需价格安全边际）'
                  WHEN fit_total >= 22 THEN '合适，需说明更偏复利、现金流价值还是资产价值'
                  ELSE '通常不符合价值投资标准' END)),
  (19, 'C19', '风险分析',
      CASE WHEN n_risk = 0 OR risk_unpriced IS NOT NULL OR risk_no_signal IS NOT NULL OR risk_incomplete IS NOT NULL THEN '提示' ELSE '通过' END,
      CASE WHEN n_risk = 0 THEN '还没有做风险分析（商业模式 / 风险分析）'
           ELSE format('%s 条风险（%s）', n_risk, risk_mix)
                || coalesce('；重大风险未计入估值：' || risk_unpriced || '（在悲观情景或参数里体现，或在传导与影响里说明为什么不计）', '')
                || coalesce('；重大、重要风险缺预警信号：' || risk_no_signal, '')
                || coalesce('；可能性、冲击或估值处理没填：' || risk_incomplete, '')
                || CASE WHEN risk_unpriced IS NULL AND risk_no_signal IS NULL AND risk_incomplete IS NULL
                        THEN '；重大风险都已计入估值，重大、重要风险都有预警信号' ELSE '' END END),
  (21, 'G01', '资产负债表对账',
      CASE WHEN items_missing IS NOT NULL OR items_dup IS NOT NULL THEN '阻断'
           WHEN n_stmt_rows = 0 THEN '提示'
           WHEN equity_parent IS NULL THEN '提示'
           WHEN abs(book_sum - equity_parent) <= 0.5 THEN '通过' ELSE '阻断' END,
      CASE WHEN items_missing IS NOT NULL THEN '这些报表科目在截至日 ' || coalesce(as_of::text, '（未填）') || ' 的资产负债表里找不到：' || items_missing
           WHEN items_dup IS NOT NULL THEN '同一报表科目写了多行：' || items_dup
           WHEN n_stmt_rows = 0 THEN '还没有按资产负债表逐项归类'
           WHEN equity_parent IS NULL THEN '截至日 ' || coalesce(as_of::text, '（未填）') || ' 没有资产负债表，无法对账'
           ELSE format('报表科目的账面计入值合计 %s 亿元，报表归母股东权益 %s 亿元，相差 %s 亿元%s', vi_fmt(book_sum, 2), vi_fmt(equity_parent, 2),
                       vi_fmt(book_sum - equity_parent, 2),
                       CASE WHEN abs(book_sum - equity_parent) <= 0.5 THEN '：每个科目只计一次，不漏不重' ELSE '：有科目漏了或重复了' END) END),
  (22, 'G02', '输入完整',
      CASE WHEN incomplete IS NULL AND rows_missing IS NULL THEN '通过' ELSE '阻断' END,
      concat_ws('；', '算不出价值：' || incomplete, '有增长、没有调整后利润表：' || rows_missing)
      || CASE WHEN incomplete IS NULL AND rows_missing IS NULL THEN '每块业务的调整后利润表都算得出' ELSE '' END),
  (23, 'G03', '永续增长低于门槛', CASE WHEN bad_g IS NULL THEN '通过' ELSE '阻断' END,
      coalesce('优势年限留空（永续增长）但增长率不低于门槛 ' || vi_pct(h, 1) || '：' || bad_g, '永续增长的业务，增长率都低于门槛 ' || vi_pct(h, 1))),
  (24, 'G04', '超额回报有壁垒支撑', CASE WHEN ronic_unbacked IS NULL THEN '通过' ELSE '提示' END,
      CASE WHEN n_ronic_high = 0 THEN '暂无采用高于门槛 RONIC 的增长假设'
           ELSE coalesce('新增投资回报率高于门槛，但依据未关联合格的同业务或集团级强壁垒：' || ronic_unbacked,
                         n_ronic_high || ' 块业务的新增投资回报高于门槛，依据已关联同业务或集团级强壁垒') END),
  (25, 'G05', '每个数都有依据', CASE WHEN n_input_nojudg = 0 AND bs_nojudg IS NULL THEN '通过' ELSE '阻断' END,
      concat_ws('；', CASE WHEN n_input_nojudg > 0 THEN n_input_nojudg || ' 行调整后利润表或增长没有关联假设依据' END,
                '有折价或调整额但没有关联假设依据：' || bs_nojudg)
      || CASE WHEN n_input_nojudg = 0 AND bs_nojudg IS NULL THEN '调整后利润表、增长与资产负债调整都关联了假设依据' ELSE '' END),
  (26, 'G06', '依据已采纳', CASE WHEN judg_ok THEN '通过' ELSE '提示' END,
      CASE WHEN judg_ok THEN '用到的假设依据都已采纳'
           ELSE format('%s 条用到的假设依据还不是“已采纳”（%s）：数字可用，但还没最终确认', n_judg_open, judg_open) END),
  (27, 'G07', '口径开关一致', CASE WHEN debt_in_equity IS NOT NULL THEN '阻断' ELSE '通过' END,
      coalesce('公司采用股权口径（利润已扣利息），但资产负债桥仍有“有息负债”，债务会扣两次：' || debt_in_equity
               || '。股权口径的公司把有息负债归为经营负债', '企业口径：有息负债在资产负债桥里扣；股权口径：有息负债归为经营负债')),
  (28, 'G08', '维持性投入已估', CASE WHEN no_maint IS NULL THEN '通过' ELSE '提示' END,
      coalesce('调整后利润表没有税后调整（折旧摊销、维持性资本开支），按两者相等处理：' || no_maint, '每块业务都估了折旧摊销与维持性资本开支')),
  (29, 'G09', '主估值层', CASE WHEN value_layer IS NULL THEN '提示' WHEN value_layer = '资产价值' AND av_na IS NOT NULL THEN '阻断' ELSE '通过' END,
      CASE WHEN value_layer IS NULL THEN '没选主估值层：只展示三层，不给结论'
           WHEN value_layer = '资产价值' AND av_na IS NOT NULL THEN '主估值层是资产价值，但公司的资产价值口径是“不适用”'
           ELSE '主估值层：' || value_layer END)
) AS x(k, code, name, result, detail);

-- ---------------------------------------------------------------- Step 1.9 归属人
ALTER VIEW vi_moat OWNER TO vi_workbench;
ALTER VIEW vi_risk OWNER TO vi_workbench;
ALTER VIEW vi_check OWNER TO vi_workbench;
ALTER FUNCTION vi_moat_dml() OWNER TO vi_workbench;
ALTER FUNCTION vi_risk_dml() OWNER TO vi_workbench;

COMMIT;
