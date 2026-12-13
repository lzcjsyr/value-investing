-- C12「无效高频数据」只统计自动采集的高频观察（指标 source_kind = 自动采集）。
-- 报表计算等口径的有意留空占位（value 为空、带说明）不再计为无效数据；采集源入库的超范围值仍会被拦下。
-- 幂等、事务包裹：可重复执行。执行前先在 nocobase/ 运行 ./backup.sh。
-- 与 framework/sql/02_calc.sql 的 vi_check 定义一致。
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;

CREATE OR REPLACE VIEW vi_check AS
WITH m AS (
  SELECT co.id AS company_id, co.name AS company_name, vi_hurdle() AS h, co.as_of, co.value_layer, cc.latest_price_date
  FROM vi_company_base co LEFT JOIN vi_company_calc cc ON cc.id = co.id
), c AS (
  SELECT m.*,
    (SELECT count(*) FROM vi_collector_base k JOIN vi_collector_calc kc USING (id) WHERE kc.needs_alert) AS n_alert,
    -- C12 只统计自动采集的高频观察；报表计算等口径的有意留空占位（value 为空）不算无效数据。
    (SELECT count(*) FROM vi_observation_base o JOIN vi_observation_calc oc USING (id)
       JOIN vi_metric_base mt ON mt.id = o.metric_id WHERE NOT oc.is_valid AND mt.source_kind = '自动采集'
       AND (mt.company_id = m.company_id OR mt.company_id IS NULL)) AS n_invalid,
    (SELECT count(*) FROM vi_moat_base mo WHERE mo.company_id = m.company_id) AS n_moat,
    (SELECT format('强壁垒 %s、窄壁垒 %s、伪壁垒 %s、待验证 %s',
                   count(*) FILTER (WHERE mo.verdict = '强壁垒'), count(*) FILTER (WHERE mo.verdict = '窄壁垒'),
                   count(*) FILTER (WHERE mo.verdict = '伪壁垒'), count(*) FILTER (WHERE mo.verdict IS NULL OR mo.verdict = '待验证'))
       FROM vi_moat_base mo WHERE mo.company_id = m.company_id) AS moat_mix,
    (SELECT count(*) FROM vi_moat_base mo WHERE mo.company_id = m.company_id AND mo.verdict IS DISTINCT FROM '伪壁垒'
       AND NOT EXISTS (SELECT 1 FROM vi_lnk_moat_qual_basis l WHERE l.moat_id = mo.id)
       AND NOT EXISTS (SELECT 1 FROM vi_lnk_moat_quant_basis l WHERE l.moat_id = mo.id)) AS n_moat_without_evidence,
    (SELECT count(*) FROM vi_governance_base g WHERE g.company_id = m.company_id) AS n_gov,
    (SELECT count(*) FROM vi_governance_base g WHERE g.company_id = m.company_id
       AND NOT EXISTS (SELECT 1 FROM vi_lnk_governance_qual_basis l WHERE l.governance_id = g.id)
       AND NOT EXISTS (SELECT 1 FROM vi_lnk_governance_quant_basis l WHERE l.governance_id = g.id)) AS n_gov_without_evidence,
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
      format('%s 条自动采集观察超出指标合理范围（已排除在计算之外，原值保留）', n_invalid)),
  (14, 'C14', '竞争壁垒检验',
      CASE WHEN n_moat = 0 OR n_moat_without_evidence > 0 THEN '提示' ELSE '通过' END,
      CASE WHEN n_moat = 0 THEN '还没有识别竞争壁垒（商业模式 / 竞争壁垒）'
           ELSE format('%s 项候选壁垒（%s）；伪壁垒以外还有 %s 项缺少依据',
                       n_moat, moat_mix, n_moat_without_evidence) END),
  (15, 'C15', '治理与回报',
      CASE WHEN n_gov < 4 OR n_gov_without_evidence > 0 THEN '提示' ELSE '通过' END,
      CASE WHEN n_gov = 0 THEN '还没有建档治理与回报（基本面分析 / 治理与回报）'
           ELSE format('已维护 %s / 4 项（缺少 %s 项依据）', n_gov, n_gov_without_evidence)
                || CASE WHEN n_gov < 4 THEN '；四项要素还没写齐' ELSE '' END END),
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

COMMIT;
