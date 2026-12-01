-- 可单独应用，也作为公司 seed.sql 的一部分执行。
INSERT INTO vi_metric_base
  (code, name, unit, category, source_kind, display_basis, source_name, frequency, formula, notes, company_id)
SELECT d.code, d.name, d.unit, '财务', d.source_kind, d.display_basis,
       d.source_name, d.frequency, d.formula, d.notes, c.id
FROM vi_company_base c
CROSS JOIN (VALUES
  ('01698.HK.CORE_OPERATING_MARGIN', '核心经营利润率', '%', '报表计算', '单季',
   '合并利润表', '季', '（毛利 + 销售及营销费用 + 一般及行政费用）÷ 营业收入',
   '费用科目在本公司报表以负数列示。保留股权激励和收购摊销；利息、投资损益和估值中的摊销加回均不计入。'),
  ('01698.HK.OPERATING_FLOAT', '经营浮存金', '亿元', '手工整理', '时点',
   '合并资产负债表及附注', '半年', NULL,
   '应付账款、流动及非流动递延收入、其他应付款项及其他负债和应交所得税，减去应收账款、流动预付款及其他资产和存货。采用报表组合科目估算；已单列的股息应付、借款、票据和租赁负债不纳入。其他应付含未单列的项目时需按附注复核。逐期说明列示过去12个月收入占比，附注明细不足时留空。')
) d(code, name, unit, source_kind, display_basis, source_name, frequency, formula, notes)
WHERE c.code = '01698.HK'
ON CONFLICT (code) DO NOTHING;

-- 仅回填已纳入口径复核的期末。2024年末合并表未单列非流动其他应付。
WITH periods(period, source_title, fallback_title, has_noncurrent_other_payables) AS (
  VALUES ('2021Q4', '财务报表数据来源', '腾讯音乐 2022 年 20-F（股东现金回报）', true),
         ('2022Q4', '财务报表数据来源', '腾讯音乐 2022 年 20-F（股东现金回报）', true),
         ('2023Q4', '财务报表数据来源', '腾讯音乐 2024 年 20-F（股东现金回报）', true),
         ('2024Q4', '财务报表数据来源', '腾讯音乐 2024 年 20-F（股东现金回报）', false),
         ('2025Q4', '财务报表数据来源', '腾讯音乐 2025 年 20-F（股东现金回报）', true),
         ('2026Q2', '2026 年中期报告', '2026 年第二季度未经审计财务业绩公告', true)
), components(item, sign) AS (
  VALUES ('应付账款', 1), ('递延收入（流动）', 1), ('递延收入（非流动）', 1),
         ('其他应付款项及其他负债（流动）', 1), ('其他应付款项及其他负债（非流动）', 1),
         ('应交所得税', 1), ('应收账款', -1), ('预付款、按金及其他资产（流动）', -1), ('存货', -1)
), balances AS (
  SELECT m.id AS metric_id, m.company_id, p.period, p.source_title, p.fallback_title,
         max(f.period_end) AS obs_date, sum(f.amount * k.sign) AS amount
  FROM vi_metric_base m
  JOIN vi_fin_stmt_base f ON f.company_id = m.company_id AND f.stmt = '资产负债表'
  JOIN periods p ON p.period = f.period
  JOIN components k ON k.item = f.item
  WHERE m.code = '01698.HK.OPERATING_FLOAT' AND f.currency = 'CNY' AND f.unit = '亿元' AND f.amount IS NOT NULL
  GROUP BY m.id, m.company_id, p.period, p.source_title, p.fallback_title, p.has_noncurrent_other_payables
  HAVING count(DISTINCT f.item) FILTER (WHERE f.item <> '其他应付款项及其他负债（非流动）') = 8
     AND (NOT p.has_noncurrent_other_payables OR bool_or(f.item = '其他应付款项及其他负债（非流动）'))
)
INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary, collected_at, doc_id)
SELECT b.metric_id, b.obs_date, b.period, '时点', round(b.amount::numeric, 2),
       CASE WHEN r.value > 0 THEN '占过去12个月收入 ' || round((b.amount / r.value * 100)::numeric, 1) || '%。' END,
       now(), (SELECT s.id FROM vi_source_base s WHERE s.company_id = b.company_id AND s.title IN (b.source_title, b.fallback_title)
               ORDER BY (s.title = b.source_title) DESC, s.id LIMIT 1)
FROM balances b
LEFT JOIN LATERAL vi_stmt_series(b.company_id, '利润表：营业收入') r
  ON r.period = b.period AND r.basis = '滚动四季度'
WHERE NOT EXISTS (
  SELECT 1 FROM vi_observation_base o WHERE o.metric_id = b.metric_id AND o.period = b.period AND o.basis = '时点'
);

-- 生产库已有该公告。全新建库时同时登记原始出处。
INSERT INTO vi_source_base
  (company_id, title, source_type, publisher, publish_date, url, reliability, verify_status, summary)
SELECT c.id, '2026 年第三季度未经审计财务业绩公告', '定期报告', '腾讯音乐', DATE '2026-11-17',
       'https://www.sec.gov/Archives/edgar/data/1744676/000095010326017589/dp256931_ex9901.htm',
       '一级·法定披露', '数值已核对', '含第三季度非 IFRS 净利润调节表及调整后归母净利润。'
FROM vi_company_base c
WHERE c.code = '01698.HK' AND NOT EXISTS (
  SELECT 1 FROM vi_source_base s WHERE s.company_id = c.id AND s.title = '2026 年第三季度未经审计财务业绩公告'
);

-- 2026Q3 公司披露的归母调整后净利；调节表的调整项是集团税后利润桥的输入。
INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, yoy, summary, collected_at, doc_id)
SELECT m.id, DATE '2026-09-30', '2026Q3', '单季', 24.50, 2450.0 / 2405 - 1,
       '公司净利润调节表（合并口径）：加回收购摊销2.25亿元、股权激励2.13亿元，扣除投资收益0.61亿元和相关所得税影响0.68亿元；调整后归母净利润24.50亿元。',
       now(), (SELECT s.id FROM vi_source_base s WHERE s.company_id = m.company_id
               AND s.title = '2026 年第三季度未经审计财务业绩公告' ORDER BY s.id LIMIT 1)
FROM vi_metric_base m
WHERE m.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
  AND m.name = '非国际财务报告准则归母净利润' AND m.unit = '亿元'
  AND NOT EXISTS (SELECT 1 FROM vi_observation_base o WHERE o.metric_id = m.id AND o.period = '2026Q3' AND o.basis = '单季');
