-- 将仍有用途的检验和证据移到壁垒、风险或假设依据，再删除独立论点模型。
BEGIN;

DO $migration$
DECLARE
  view_name text;
  target record;
  assignments text;
  matching text;
BEGIN
  IF to_regclass('public.vi_thesis_base') IS NULL THEN
    RETURN;
  END IF;

  ALTER TABLE vi_moat_base ADD COLUMN review_conditions text;
  COMMENT ON COLUMN vi_moat_base.review_conditions IS '检验条件：下一步要核对的证据及改变壁垒判定的条件';

  CREATE TABLE vi_lnk_judgment_moats (
    judgment_id bigint NOT NULL REFERENCES vi_judgment_base(id) ON DELETE CASCADE,
    moat_id bigint NOT NULL REFERENCES vi_moat_base(id) ON DELETE CASCADE,
    "createdAt" timestamptz NOT NULL DEFAULT now(),
    "updatedAt" timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (judgment_id, moat_id)
  );
  COMMENT ON TABLE vi_lnk_judgment_moats IS '假设依据 ↔ 依据壁垒（多对多）';

  -- 每项检验选择一个主要承接记录，避免重复维护。与估值有关的壁垒另以关系字段引用。
  CREATE TEMP TABLE research_review_destinations ON COMMIT DROP AS
  SELECT t.*, v.kind, m.id AS moat_id, r.id AS risk_id, j.id AS judgment_id
  FROM (VALUES
    ('002078.SZ','T1','moat','M1'), ('002078.SZ','T2','moat','M4'),
    ('002078.SZ','T3','judgment','J-CAPEX'), ('002078.SZ','T4','judgment','J-PAYOUT'),
    ('002078.SZ','T5','judgment','J-REL'), ('002078.SZ','T6','judgment','J-DEBT'),
    ('002078.SZ','T7','judgment','J-CB2026'),
    ('01698.HK','T1','moat','M1'), ('01698.HK','T2','moat','M4'),
    ('01698.HK','T3','moat','M3'), ('01698.HK','T4','moat','M5'),
    ('01698.HK','T5','risk','R3'), ('01698.HK','T6','judgment','J-OPCASH'),
    ('01698.HK','T7','judgment','J-CASH'),
    ('01810.HK','T1','moat','M1'), ('01810.HK','T2','moat','M2'),
    ('01810.HK','T3','moat','M4'), ('01810.HK','T4','moat','M8'),
    ('01810.HK','T5','judgment','J-CASH'), ('01810.HK','T6','judgment','J-CASH'),
    ('01810.HK','T7','judgment','J-OPEX'), ('01810.HK','T8','judgment','J-PAYOUT'),
    ('01810.HK','T9','judgment','J-METHOD'),
    ('600900.SH','T1','moat','M1'), ('600900.SH','T2','risk','R1'),
    ('600900.SH','T3','risk','R2'), ('600900.SH','T4','moat','M2'),
    ('600900.SH','T5','judgment','J-CASH'), ('600900.SH','T6','judgment','J-CAPEX'),
    ('601668.SH','T1','moat','M1'), ('601668.SH','T2','judgment','J-P'),
    ('601668.SH','T3','moat','M2'), ('601668.SH','T4','judgment','J-WC'),
    ('601668.SH','T5','judgment','J-DEBT'), ('601668.SH','T6','judgment','J-PAYOUT'),
    ('601668.SH','T7','judgment','J-REL'), ('601668.SH','T8','judgment','J-IMP'),
    ('601668.SH','T9','moat','M2')
  ) v(company_code, old_code, kind, destination)
  JOIN vi_company_base c ON c.code = v.company_code
  JOIN vi_thesis_base t ON t.company_id = c.id AND t.code = v.old_code
  LEFT JOIN vi_moat_base m ON v.kind = 'moat' AND m.company_id = c.id AND m.code = v.destination
  LEFT JOIN vi_risk_base r ON v.kind = 'risk' AND r.company_id = c.id AND r.code = v.destination
  LEFT JOIN vi_judgment_base j ON v.kind = 'judgment' AND j.company_id = c.id AND j.code = v.destination
  WHERE coalesce(m.id, r.id, j.id) IS NOT NULL;

  -- V2 快照可能包含额外记录。若已有壁垒、依据或风险链接，使用首个合适的现存归属。
  INSERT INTO research_review_destinations
  SELECT t.*, CASE WHEN m.id IS NOT NULL THEN 'moat' WHEN j.id IS NOT NULL THEN 'judgment' ELSE 'risk' END,
         m.id, CASE WHEN m.id IS NULL AND j.id IS NULL THEN r.id END,
         CASE WHEN m.id IS NULL THEN j.id END
  FROM vi_thesis_base t
  LEFT JOIN LATERAL (
    SELECT b.id FROM vi_lnk_moat_theses l JOIN vi_moat_base b ON b.id = l.moat_id
    WHERE l.thesis_id = t.id AND b.company_id = t.company_id AND b.verdict IS DISTINCT FROM '伪壁垒'
    ORDER BY CASE b.verdict WHEN '真实壁垒' THEN 0 ELSE 1 END, b.code, b.id LIMIT 1
  ) m ON true
  LEFT JOIN LATERAL (
    SELECT b.id FROM vi_lnk_judgment_theses l JOIN vi_judgment_base b ON b.id = l.judgment_id
    WHERE l.thesis_id = t.id AND b.company_id = t.company_id ORDER BY b.code, b.id LIMIT 1
  ) j ON true
  LEFT JOIN LATERAL (
    SELECT b.id FROM vi_lnk_risk_theses l JOIN vi_risk_base b ON b.id = l.risk_id
    WHERE l.thesis_id = t.id AND b.company_id = t.company_id ORDER BY b.code, b.id LIMIT 1
  ) r ON true
  WHERE NOT EXISTS (SELECT 1 FROM research_review_destinations d WHERE d.id = t.id)
    AND coalesce(m.id, j.id, r.id) IS NOT NULL;

  IF EXISTS (SELECT 1 FROM vi_thesis_base t WHERE NOT EXISTS (SELECT 1 FROM research_review_destinations d WHERE d.id = t.id)) THEN
    RAISE EXCEPTION '仍有检验内容待归属，未删除旧表';
  END IF;

  WITH review AS (
    SELECT moat_id,
      string_agg(NULLIF(concat_ws(E'\n', nullif(btrim(decisive_evidence), ''),
          nullif(btrim(regexp_replace(coalesce(mind_changer,''), '自动检查[：:].*$', '')), '')), ''), E'\n\n' ORDER BY code) conditions,
      string_agg(NULLIF(btrim(verdict), ''), E'\n\n' ORDER BY code) evidence,
      string_agg(NULLIF(btrim(bear_case), ''), E'\n\n' ORDER BY code) counter
    FROM research_review_destinations WHERE moat_id IS NOT NULL GROUP BY moat_id
  )
  UPDATE vi_moat_base m
  SET review_conditions = NULLIF(concat_ws(E'\n\n', NULLIF(m.review_conditions,''), r.conditions), ''),
      evidence = NULLIF(concat_ws(E'\n\n', NULLIF(m.evidence,''), CASE WHEN strpos(coalesce(m.evidence,''),r.evidence)=0 THEN r.evidence END), ''),
      counter = NULLIF(concat_ws(E'\n\n', NULLIF(m.counter,''), CASE WHEN strpos(coalesce(m.counter,''),r.counter)=0 THEN r.counter END), '')
  FROM review r WHERE r.moat_id = m.id;

  -- 已配置的壁垒检查保留原口径，空缺时再接入相应年度条件。
  WITH rule AS (
    SELECT DISTINCT ON (moat_id) moat_id, check_metric, check_op, check_threshold, check_years
    FROM research_review_destinations
    WHERE moat_id IS NOT NULL AND check_metric IS NOT NULL AND check_op IS NOT NULL AND check_threshold IS NOT NULL
    ORDER BY moat_id, code
  )
  UPDATE vi_moat_base m SET check_metric = r.check_metric, check_op = r.check_op,
      check_threshold = r.check_threshold, check_years = r.check_years
  FROM rule r WHERE m.id = r.moat_id AND m.check_metric IS NULL;

  WITH review AS (
    SELECT judgment_id, string_agg(NULLIF(btrim(mind_changer),''), E'\n\n' ORDER BY code) AS conditions,
           string_agg(NULLIF(btrim(decisive_evidence),''), E'\n\n' ORDER BY code) AS evidence,
           string_agg(NULLIF(btrim(bear_case),''), E'\n\n' ORDER BY code) AS counter
    FROM research_review_destinations WHERE judgment_id IS NOT NULL GROUP BY judgment_id
  )
  UPDATE vi_judgment_base j
  SET change_threshold = NULLIF(concat_ws(E'\n\n', NULLIF(j.change_threshold,''),
        CASE WHEN strpos(coalesce(j.change_threshold,''),r.conditions)=0 THEN r.conditions END), ''),
      fact_layer = NULLIF(concat_ws(E'\n\n', NULLIF(j.fact_layer,''),
        CASE WHEN strpos(coalesce(j.fact_layer,''),r.evidence)=0 THEN r.evidence END), ''),
      counter_evidence = NULLIF(concat_ws(E'\n\n', NULLIF(j.counter_evidence,''),
        CASE WHEN strpos(coalesce(j.counter_evidence,''),r.counter)=0 THEN r.counter END), '')
  FROM review r WHERE j.id = r.judgment_id;

  WITH review AS (
    SELECT risk_id, string_agg(NULLIF(btrim(decisive_evidence),''), E'\n\n' ORDER BY code) AS evidence,
           string_agg(NULLIF(btrim(mind_changer),''), E'\n\n' ORDER BY code) AS conditions
    FROM research_review_destinations WHERE risk_id IS NOT NULL GROUP BY risk_id
  )
  UPDATE vi_risk_base r
  SET early_warning = NULLIF(concat_ws(E'\n\n', NULLIF(r.early_warning,''),
        CASE WHEN strpos(coalesce(r.early_warning,''),v.evidence)=0 THEN v.evidence END), ''),
      response = NULLIF(concat_ws(E'\n\n', NULLIF(r.response,''),
        CASE WHEN strpos(coalesce(r.response,''),v.conditions)=0 THEN v.conditions END), '')
  FROM review v WHERE r.id = v.risk_id;

  INSERT INTO vi_lnk_moat_facts (moat_id, fact_id, "createdAt", "updatedAt")
    SELECT d.moat_id, l.fact_id, now(), now() FROM research_review_destinations d JOIN vi_lnk_thesis_facts l ON l.thesis_id=d.id
    WHERE d.moat_id IS NOT NULL ON CONFLICT DO NOTHING;
  INSERT INTO vi_lnk_moat_basis_metrics (moat_id, metric_id, "createdAt", "updatedAt")
    SELECT d.moat_id, l.metric_id, now(), now() FROM research_review_destinations d JOIN vi_lnk_thesis_basis_metrics l ON l.thesis_id=d.id
    WHERE d.moat_id IS NOT NULL ON CONFLICT DO NOTHING;
  INSERT INTO vi_lnk_judgment_facts (judgment_id, fact_id, "createdAt", "updatedAt")
    SELECT d.judgment_id, l.fact_id, now(), now() FROM research_review_destinations d JOIN vi_lnk_thesis_facts l ON l.thesis_id=d.id
    WHERE d.judgment_id IS NOT NULL ON CONFLICT DO NOTHING;
  INSERT INTO vi_lnk_judgment_basis_metrics (judgment_id, metric_id, "createdAt", "updatedAt")
    SELECT d.judgment_id, l.metric_id, now(), now() FROM research_review_destinations d JOIN vi_lnk_thesis_basis_metrics l ON l.thesis_id=d.id
    WHERE d.judgment_id IS NOT NULL ON CONFLICT DO NOTHING;
  INSERT INTO vi_lnk_risk_facts (risk_id, fact_id, "createdAt", "updatedAt")
    SELECT d.risk_id, l.fact_id, now(), now() FROM research_review_destinations d JOIN vi_lnk_thesis_facts l ON l.thesis_id=d.id
    WHERE d.risk_id IS NOT NULL ON CONFLICT DO NOTHING;
  INSERT INTO vi_lnk_risk_metrics (risk_id, metric_id, "createdAt", "updatedAt")
    SELECT d.risk_id, l.metric_id, now(), now() FROM research_review_destinations d JOIN vi_lnk_thesis_basis_metrics l ON l.thesis_id=d.id
    WHERE d.risk_id IS NOT NULL ON CONFLICT DO NOTHING;

  INSERT INTO vi_lnk_judgment_moats (judgment_id, moat_id, "createdAt", "updatedAt")
    SELECT j.id, m.id, now(), now() FROM vi_lnk_judgment_theses jt JOIN vi_thesis_base t ON t.id = jt.thesis_id
    JOIN vi_lnk_moat_theses mt ON mt.thesis_id = t.id
    JOIN vi_moat_base m ON m.id = mt.moat_id AND m.company_id = t.company_id AND m.verdict IS DISTINCT FROM '伪壁垒'
    JOIN vi_judgment_base j ON j.id = jt.judgment_id AND j.company_id = t.company_id
    WHERE t.category = '经营' OR (t.status = '成立' AND m.verdict = '真实壁垒')
    ON CONFLICT DO NOTHING;

  -- 腾讯音乐原来在应对说明中手抄这几项条件。风险保留预警，参数复核走对应依据。
  UPDATE vi_risk_base r
  SET response = CASE r.code
      WHEN 'R1' THEN '复核付费用户与可比会员收入，并检查会员收入基线。'
      WHEN 'R2' THEN '复核规模采购议价权、头部曲库与内容成本，必要时检查正常化利润率和竞争优势期。'
      WHEN 'R3' THEN '复核分红、回购与新增资本开支，检查可分配现金和净债务。'
      WHEN 'R4' THEN '复核长音频并表收入、整合费用及商誉减值，检查会员和营销及消费服务假设。'
      WHEN 'R5' THEN '按最新汇率和可核验的持股价值复核独立资产估值。'
    END
  FROM vi_company_base c
  WHERE c.id = r.company_id AND c.code = '01698.HK' AND r.code IN ('R1','R2','R3','R4','R5')
    AND r.response LIKE '%原论点改判条件%';

  INSERT INTO vi_lnk_risk_judgments (risk_id, judgment_id, "createdAt", "updatedAt")
    SELECT r.id,j.id, now(), now() FROM (VALUES ('R1','J-EPV-MEMBER'), ('R2','J-EPV-COST'), ('R2','J-GROW-N'),
      ('R3','J-CASH'), ('R4','J-EPV-MEMBER'), ('R4','J-EPV-IP'), ('R5','J-INV')) v(risk_code,judgment_code)
    JOIN vi_company_base c ON c.code = '01698.HK'
    JOIN vi_risk_base r ON r.company_id = c.id AND r.code = v.risk_code
    JOIN vi_judgment_base j ON j.company_id = c.id AND j.code = v.judgment_code
    ON CONFLICT DO NOTHING;

  -- 旧编号在研究正文中只是提示，按已选归属改接；原始材料及历史日志保留原文。
  CREATE FUNCTION pg_temp.research_review_text(value text, keys jsonb) RETURNS text
  LANGUAGE plpgsql AS $text$
  DECLARE item record;
  BEGIN
    IF value IS NULL THEN RETURN NULL; END IF;
    FOR item IN SELECT key, jsonb_each_text.value AS destination FROM jsonb_each_text(keys) LOOP
      value := regexp_replace(value,
        '(?<![A-Za-z0-9_.-])' || item.key || '(?![A-Za-z0-9_.-])', item.destination, 'g');
    END LOOP;
    RETURN replace(replace(replace(replace(value,
      '原论点改判条件：', '复核条件：'), '核心论点', '竞争壁垒'),
      '复核相关论点和假设依据', '复核风险与相关假设依据'), '验证论点：', '对应检验：');
  END;
  $text$;

  FOR target IN SELECT * FROM (VALUES
    ('vi_biz_model_base', ARRAY['content','trend']),
    ('vi_value_chain_base', ARRAY['analysis','counter']),
    ('vi_competitor_base', ARRAY['strategy','vs_us']),
    ('vi_moat_base', ARRAY['mechanism','financial_link','evidence','counter','replication','threats','review_conditions']),
    ('vi_risk_base', ARRAY['mechanism','impact_estimate','mitigants','early_warning','response']),
    ('vi_fit_score_base', ARRAY['rationale','counter']),
    ('vi_judgment_base', ARRAY['fact_layer','judgment','transmission','change_threshold','no_change_condition','counter_evidence']),
    ('vi_metric_base', ARRAY['notes']),
    ('vi_issue_base', ARRAY['impact','done_condition','progress'])
  ) t(table_name, fields) LOOP
    SELECT string_agg(format('%1$I = pg_temp.research_review_text(row.%1$I, keys.mapping)', field), ', '),
           string_agg(format('row.%I ~ %L', field,
             '核心论点|原论点改判条件|复核相关论点和假设依据|验证论点|(?<![A-Za-z0-9_.-])T[0-9]+(?![A-Za-z0-9_.-])'), ' OR ')
    INTO assignments, matching FROM unnest(target.fields) field;
    EXECUTE format(
      'WITH keys AS (
         SELECT d.company_id, jsonb_object_agg(d.code, coalesce(m.code,r.code,j.code)) AS mapping
         FROM research_review_destinations d
         LEFT JOIN vi_moat_base m ON m.id = d.moat_id
         LEFT JOIN vi_risk_base r ON r.id = d.risk_id
         LEFT JOIN vi_judgment_base j ON j.id = d.judgment_id
         WHERE d.code IS NOT NULL GROUP BY d.company_id
       )
       UPDATE %I row SET %s FROM keys WHERE row.company_id = keys.company_id AND (%s)',
       target.table_name, assignments, matching);
  END LOOP;
  DROP FUNCTION pg_temp.research_review_text(text, jsonb);

  DROP VIEW vi_check, vi_moat, vi_risk, vi_thesis;
  DROP VIEW vi_moat_calc, vi_risk_calc, vi_thesis_calc;
  DROP FUNCTION vi_thesis_dml();
  DROP TABLE vi_lnk_moat_theses, vi_lnk_risk_theses, vi_lnk_fit_score_theses,
             vi_lnk_judgment_theses, vi_lnk_thesis_facts, vi_lnk_thesis_basis_metrics;
  DROP TABLE vi_thesis_base;

  CREATE VIEW vi_moat_calc AS
  SELECT m.id, x.latest_year AS check_latest_year, x.latest_value AS check_latest_value, x.result AS check_result
  FROM vi_moat_base m
  CROSS JOIN LATERAL vi_check_eval(m.company_id, m.check_metric, m.check_op, m.check_threshold, m.check_years) x;

  -- 风险分析：可能性×冲击定级（高 3、中 2、低 1；乘积 6—9 重大、3—4 重要、1—2 一般）
  CREATE VIEW vi_risk_calc AS
  SELECT r.id,
         CASE WHEN s.score IS NULL THEN NULL WHEN s.score >= 6 THEN '重大' WHEN s.score >= 3 THEN '重要' ELSE '一般' END AS level
  FROM vi_risk_base r
  CROSS JOIN LATERAL (SELECT (CASE r.probability WHEN '高' THEN 3 WHEN '中' THEN 2 WHEN '低' THEN 1 END)
                           * (CASE r.impact WHEN '高' THEN 3 WHEN '中' THEN 2 WHEN '低' THEN 1 END) AS score) s;

  CREATE VIEW vi_moat AS
  SELECT b.id,
         b.code,
         b.title,
         b.moat_type,
         b.verdict,
         b.strength,
         b.trend,
         b.mechanism,
         b.financial_link,
         b.evidence,
         b.counter,
         b.replication,
         b.threats,
         b.review_conditions,
         b.check_metric,
         b.check_op,
         b.check_threshold,
         b.check_years,
         b.company_id,
         c.check_latest_year,
         c.check_latest_value,
         c.check_result,
         b.updated_at
  FROM vi_moat_base b LEFT JOIN vi_moat_calc c ON c.id = b.id;

  COMMENT ON VIEW vi_moat IS '竞争壁垒（界面视图：输入列＋自动计算列）';

  CREATE OR REPLACE FUNCTION vi_moat_dml() RETURNS trigger LANGUAGE plpgsql AS $$
  BEGIN
    IF TG_OP = 'INSERT' THEN
      INSERT INTO vi_moat_base (code, title, moat_type, verdict, strength, trend, mechanism, financial_link, evidence, counter, replication, threats, review_conditions, check_metric, check_op, check_threshold, check_years, company_id) VALUES (NEW.code, NEW.title, NEW.moat_type, NEW.verdict, NEW.strength, NEW.trend, NEW.mechanism, NEW.financial_link, NEW.evidence, NEW.counter, NEW.replication, NEW.threats, NEW.review_conditions, NEW.check_metric, NEW.check_op, NEW.check_threshold, NEW.check_years, NEW.company_id) RETURNING id INTO NEW.id;
      RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
      UPDATE vi_moat_base SET code = NEW.code, title = NEW.title, moat_type = NEW.moat_type, verdict = NEW.verdict, strength = NEW.strength, trend = NEW.trend, mechanism = NEW.mechanism, financial_link = NEW.financial_link, evidence = NEW.evidence, counter = NEW.counter, replication = NEW.replication, threats = NEW.threats, review_conditions = NEW.review_conditions, check_metric = NEW.check_metric, check_op = NEW.check_op, check_threshold = NEW.check_threshold, check_years = NEW.check_years, company_id = NEW.company_id WHERE id = OLD.id;
      RETURN NEW;
    ELSE
      DELETE FROM vi_moat_base WHERE id = OLD.id;
      RETURN OLD;
    END IF;
  END $$;

  CREATE TRIGGER vi_moat_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_moat FOR EACH ROW EXECUTE FUNCTION vi_moat_dml();

  CREATE VIEW vi_risk AS
  SELECT b.id,
         b.code,
         b.title,
         b.category,
         b.mechanism,
         b.probability,
         b.impact,
         b.horizon,
         b.trend,
         b.impact_estimate,
         b.mitigants,
         b.treatment,
         b.early_warning,
         b.response,
         b.status,
         b.company_id,
         c.level,
         b.updated_at
  FROM vi_risk_base b LEFT JOIN vi_risk_calc c ON c.id = b.id;

  COMMENT ON VIEW vi_risk IS '风险分析（界面视图：输入列＋自动计算列）';

  CREATE OR REPLACE FUNCTION vi_risk_dml() RETURNS trigger LANGUAGE plpgsql AS $$
  BEGIN
    IF TG_OP = 'INSERT' THEN
      INSERT INTO vi_risk_base (code, title, category, mechanism, probability, impact, horizon, trend, impact_estimate, mitigants, treatment, early_warning, response, status, company_id) VALUES (NEW.code, NEW.title, NEW.category, NEW.mechanism, NEW.probability, NEW.impact, NEW.horizon, NEW.trend, NEW.impact_estimate, NEW.mitigants, NEW.treatment, NEW.early_warning, NEW.response, NEW.status, NEW.company_id) RETURNING id INTO NEW.id;
      RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
      UPDATE vi_risk_base SET code = NEW.code, title = NEW.title, category = NEW.category, mechanism = NEW.mechanism, probability = NEW.probability, impact = NEW.impact, horizon = NEW.horizon, trend = NEW.trend, impact_estimate = NEW.impact_estimate, mitigants = NEW.mitigants, treatment = NEW.treatment, early_warning = NEW.early_warning, response = NEW.response, status = NEW.status, company_id = NEW.company_id WHERE id = OLD.id;
      RETURN NEW;
    ELSE
      DELETE FROM vi_risk_base WHERE id = OLD.id;
      RETURN OLD;
    END IF;
  END $$;

  CREATE TRIGGER vi_risk_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_risk FOR EACH ROW EXECUTE FUNCTION vi_risk_dml();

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
      (SELECT format('真实壁垒 %s、局部优势 %s、伪壁垒 %s、待验证 %s',
                     count(*) FILTER (WHERE mo.verdict = '真实壁垒'), count(*) FILTER (WHERE mo.verdict = '局部优势'),
                     count(*) FILTER (WHERE mo.verdict = '伪壁垒'), count(*) FILTER (WHERE mo.verdict IS NULL OR mo.verdict = '待验证'))
         FROM vi_moat_base mo WHERE mo.company_id = m.company_id) AS moat_mix,
      (SELECT count(*) FROM vi_moat_base mo WHERE mo.company_id = m.company_id AND mo.verdict IS DISTINCT FROM '伪壁垒'
         AND nullif(btrim(mo.evidence), '') IS NULL
         AND NOT EXISTS (SELECT 1 FROM vi_lnk_moat_facts l WHERE l.moat_id = mo.id)
         AND NOT EXISTS (SELECT 1 FROM vi_lnk_moat_basis_metrics l WHERE l.moat_id = mo.id)) AS n_moat_without_evidence,
      (SELECT count(*) FROM vi_moat_base mo JOIN vi_moat_calc mc USING (id) WHERE mo.company_id = m.company_id
         AND mc.check_result LIKE '已触发%') AS n_moat_broken,
      (SELECT count(*) FROM vi_fit_score_base fs WHERE fs.company_id = m.company_id AND fs.score IS NOT NULL) AS n_fit,
      (SELECT sum(fs.score) FROM vi_fit_score_base fs WHERE fs.company_id = m.company_id) AS fit_total,
      (SELECT count(*) FROM vi_risk_base r WHERE r.company_id = m.company_id) AS n_risk,
      (SELECT format('重大 %s、重要 %s、一般 %s', count(*) FILTER (WHERE rc.level = '重大'), count(*) FILTER (WHERE rc.level = '重要'),
                     count(*) FILTER (WHERE rc.level = '一般'))
         FROM vi_risk_base r JOIN vi_risk_calc rc USING (id) WHERE r.company_id = m.company_id) AS risk_mix,
      (SELECT string_agg(r.code, '、' ORDER BY r.code) FROM vi_risk_base r JOIN vi_risk_calc rc USING (id)
        WHERE r.company_id = m.company_id AND rc.level = '重大' AND coalesce(r.treatment, '未计入估值') = '未计入估值') AS risk_unpriced,
      (SELECT string_agg(r.code, '、' ORDER BY r.code) FROM vi_risk_base r JOIN vi_risk_calc rc USING (id)
        WHERE r.company_id = m.company_id AND rc.level IN ('重大', '重要') AND nullif(trim(r.early_warning), '') IS NULL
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
                            JOIN vi_moat_base mo ON mo.id = jm.moat_id AND mo.company_id = g.company_id AND mo.verdict = '真实壁垒'
                            JOIN vi_moat_calc mc ON mc.id = mo.id
                           WHERE gj.growth_id = g.id AND mc.check_result NOT LIKE '已触发%')) AS ronic_unbacked,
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
      (SELECT string_agg(DISTINCT u.business_name, '、') FROM vi_gw_unit u WHERE u.company_id = m.company_id AND u.capital_basis = '股权'
          AND EXISTS (SELECT 1 FROM vi_bs_item_base b WHERE b.company_id = m.company_id AND b.category = '有息负债')) AS debt_in_enterprise,
      NULL::text AS equity_no_debt,
      (SELECT string_agg(u.business_name, '、') FROM vi_gw_unit u WHERE u.company_id = m.company_id AND u.n_post = 0) AS no_maint,
      (SELECT CASE WHEN co.av_basis = '不适用' THEN co.name END FROM vi_company_base co WHERE co.id = m.company_id) AS av_na
    FROM m
  ), g AS (
    SELECT c.*, judg_open IS NULL AS judg_ok, cardinality(string_to_array(judg_open, '、')) AS n_judg_open FROM c
  )
  SELECT company_id * 100 + k AS id, company_id, company_name, code, name,
         CASE WHEN code LIKE 'G%' AND n_epv = 0 THEN '不适用' ELSE result END AS result,
         CASE WHEN code LIKE 'G%' AND n_epv = 0 THEN '还没有三层估值输入' ELSE detail END AS detail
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
        CASE WHEN n_moat = 0 OR n_moat_without_evidence > 0 OR n_moat_broken > 0 THEN '提示' ELSE '通过' END,
        CASE WHEN n_moat = 0 THEN '还没有识别竞争壁垒（商业模式 / 竞争壁垒）'
             ELSE format('%s 项候选壁垒（%s）；伪壁垒以外还有 %s 项缺少依据；壁垒自动检查已触发 %s 项',
                         n_moat, moat_mix, n_moat_without_evidence, n_moat_broken) END),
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
                  || coalesce('；重大风险未计入估值：' || risk_unpriced || '（在悲观情景或参数里体现，或在影响测算里说明为什么不计）', '')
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
        CASE WHEN n_ronic_high = 0 THEN '没有高于门槛的新增投资回报：增长不创造价值（保守默认）'
             ELSE coalesce('新增投资回报率高于门槛，但依据未关联通过当前证据复核的真实壁垒：' || ronic_unbacked,
                           n_ronic_high || ' 块业务的新增投资回报高于门槛，依据已关联当前判定为真实且未触发检查的壁垒') END),
    (25, 'G05', '每个数都有依据', CASE WHEN n_input_nojudg = 0 AND bs_nojudg IS NULL THEN '通过' ELSE '阻断' END,
        concat_ws('；', CASE WHEN n_input_nojudg > 0 THEN n_input_nojudg || ' 行调整后利润表或增长没有关联假设依据' END,
                  '有折价或调整额但没有关联假设依据：' || bs_nojudg)
        || CASE WHEN n_input_nojudg = 0 AND bs_nojudg IS NULL THEN '调整后利润表、增长与资产负债调整都关联了假设依据' ELSE '' END),
    (26, 'G06', '依据已采纳', CASE WHEN judg_ok THEN '通过' ELSE '提示' END,
        CASE WHEN judg_ok THEN '用到的假设依据都已采纳'
             ELSE format('%s 条用到的假设依据还不是“已采纳”（%s）：数字可用，但还没最终确认', n_judg_open, judg_open) END),
    (27, 'G07', '口径开关一致', CASE WHEN debt_in_enterprise IS NOT NULL THEN '阻断' WHEN equity_no_debt IS NOT NULL THEN '提示' ELSE '通过' END,
        coalesce('股权口径（利润已扣利息）的业务，但资产负债重估里还有“有息负债”进资产负债桥，债务会扣两次：' || debt_in_enterprise
                 || '。股权口径的公司把有息负债归为经营负债', '企业口径：有息负债在资产负债桥里扣；股权口径：有息负债归为经营负债')),
    (28, 'G08', '维持性投入已估', CASE WHEN no_maint IS NULL THEN '通过' ELSE '提示' END,
        coalesce('调整后利润表没有税后调整（折旧摊销、维持性资本开支），按两者相等处理：' || no_maint, '每块业务都估了折旧摊销与维持性资本开支')),
    (29, 'G09', '主估值层', CASE WHEN value_layer IS NULL THEN '提示' WHEN value_layer = '资产价值' AND av_na IS NOT NULL THEN '阻断' ELSE '通过' END,
        CASE WHEN value_layer IS NULL THEN '没选主估值层：只展示三层，不给结论'
             WHEN value_layer = '资产价值' AND av_na IS NOT NULL THEN '主估值层是资产价值，但公司的资产价值口径是“不适用”'
             ELSE '主估值层：' || value_layer END)
  ) AS x(k, code, name, result, detail);

  COMMENT ON TABLE vi_fact_base IS '定性事实：数字以外、会改变判断的事实：制度监管、合作授权、并购与资本运作、人事、诉讼、管理层表态、竞争对手动作，以及外部观点与估值参照；引用【数据来源】【事项】；被【商业模式拆解】【产业链与五力】【竞争对手】【竞争壁垒】【风险分析】【假设依据】引用。一条可核验的定性事实，通常是某个事项的一个侧面。按期重复的数字不放这里：它们在「指标／数据」里，上层判断用“依据指标”引用；一次性的数字（并购对价、回购额度）可以写进事实。';
  COMMENT ON TABLE vi_biz_model_base IS '商业模式拆解：用商业模式画布 9 项讲清公司怎么赚钱；引用【定性事实】【业务分部】【指标】。商业模式画布 9 项，每块业务一项一行（B1—B9 按画布顺序）；所属业务留空表示集团整体或共性，不表示自动继承。投资者关心的内容放进画布：盈利公式的收入一侧、收入结构、单价、增长与周期写在“收入来源”；盈利公式的成本一侧、成本构成、单位利润、资本需求与现金循环写在“成本结构”。只写事实与机制；';
  COMMENT ON TABLE vi_moat_base IS '竞争壁垒：公司有哪些护城河，各靠什么机制成立；引用【定性事实】【指标】【历史年度】；被【假设依据】【质量自检】引用。每一项候选壁垒：机制、财务体现、证据、反证、复制难度；看起来像壁垒其实不是的（伪壁垒）也要列出。在本表判断壁垒能否持续，记录检验条件；能量化时可设年度自动检查。';
  COMMENT ON TABLE vi_risk_base IS '风险分析：可能让这笔投资亏钱的事件；引用【定性事实】【假设依据】【指标】；被【质量自检】引用。会让这笔投资亏钱的不利事件：传导路径、可能性×冲击（自动定级）、量化影响、缓冲因素、在估值里怎么处理、预警信号与触发后应对。落到参数的关联假设依据，盯哪些数关联预警指标。';
  COMMENT ON TABLE vi_fit_score_base IS '价投适配度：按八个维度打分，看公司适不适合价值投资；被【质量自检】引用。长坡、厚雪、慢变、护城河、再投资、财务质量、治理配置、可估值性，各 0—5 分。总分 32—40 适合复利框架，22—31 合适，21 以下通常不符合价值投资标准。';
  COMMENT ON TABLE vi_judgment_base IS '假设依据：每个估值参数为什么这样设；引用【定性事实】【竞争壁垒】【指标】；被【风险分析】【资产负债重估】【调整后利润表】【增长】引用。事实 → 判断 → 参数：解释证据如何影响估值参数、何时调整，以及什么情况下维持原假设。';
  COMMENT ON TABLE vi_metric_base IS '指标：一家公司要看的每一个数（经营、财务、行情与环境），一个指标一行：从哪来、最新值、是否到期；被【公司】【商业模式拆解】【产业链与五力】【竞争壁垒】【风险分析】【假设依据】【数据】【采集配置】【历史年度】【指标数值】【质量自检】引用。每期的数在「数据」里，口径记在每期数据上。来源方式：自动采集、公司披露／年报／手工整理（在「数据」里录）、报表计算（按报表公式从三大报表实时算，不另存）。所属公司为空的是宏观数据。';

  -- 由管理员执行时，新对象沿用业务库表的所有者。
  EXECUTE format('ALTER TABLE vi_lnk_judgment_moats OWNER TO %I', pg_get_userbyid(
    (SELECT relowner FROM pg_class WHERE oid = 'vi_moat_base'::regclass)));
  FOR view_name IN SELECT unnest(ARRAY['vi_moat','vi_moat_calc','vi_risk','vi_risk_calc','vi_check']) LOOP
    EXECUTE format('ALTER VIEW %I OWNER TO %I', view_name, pg_get_userbyid(
      (SELECT relowner FROM pg_class WHERE oid = 'vi_moat_base'::regclass)));
  END LOOP;
END;
$migration$;

-- 清理研究正文中引用旧裁决的说明，历史记录保留原文。
UPDATE vi_risk_base
SET impact_estimate = replace(replace(replace(impact_estimate,
  '整理自已有论点 ', '判断依据 '), '整理自论点 ', '判断依据 '),
  '（原论点标为“存疑”，与辩论裁决不一致，合并后按辩论结论记为“观察”。）', '')
WHERE impact_estimate ~ '整理自(已有)?论点|原论点标为';

UPDATE vi_moat_base
SET evidence = replace(evidence, '（原论点标为“存疑”，与辩论裁决不一致，合并后按辩论结论记为“观察”。）', '')
WHERE evidence LIKE '%原论点标为“存疑”%';

UPDATE vi_judgment_base
SET counter_evidence = replace(counter_evidence, '论点 M8 的裁决是“存疑”', 'M8 的判定为“待验证”')
WHERE counter_evidence LIKE '%论点 M8 的裁决是“存疑”%';

UPDATE vi_risk_base
SET response = replace(response, '与论点 J-WC、J-IMP', '与营运资本和减值假设')
WHERE response LIKE '%与论点 J-WC、J-IMP%';

UPDATE vi_issue_base
SET impact = replace(impact, '论点 M3', '竞争壁垒 M3')
WHERE impact LIKE '%论点 M3%';

COMMIT;
