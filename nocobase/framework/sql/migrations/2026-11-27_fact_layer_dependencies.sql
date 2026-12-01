-- Fact-layer metric values and scope depend on data and explicit company configuration.
-- Analysis links and all base records remain in place.
BEGIN;

DO $migration$
DECLARE view_owner text;
BEGIN
  SELECT pg_get_userbyid(relowner) INTO STRICT view_owner
  FROM pg_class WHERE oid = 'vi_metric'::regclass;
  EXECUTE format('SET LOCAL ROLE %I', view_owner);
END
$migration$;

CREATE OR REPLACE VIEW vi_company_metric AS
SELECT company_id, metric_id, string_agg(DISTINCT usage, '、' ORDER BY usage) AS usages
FROM (
  SELECT company_id, id AS metric_id, '自有' AS usage FROM vi_metric_base WHERE company_id IS NOT NULL
  UNION ALL SELECT id, price_metric_id, '股价' FROM vi_company_base WHERE price_metric_id IS NOT NULL
  UNION ALL SELECT id, price_fx_metric_id, '汇率折算' FROM vi_company_base WHERE price_fx_metric_id IS NOT NULL
  UNION ALL SELECT company_id, metric_id, '订阅' FROM vi_lnk_company_macro_metrics
) u
GROUP BY company_id, metric_id;

DROP VIEW vi_metric;
DROP VIEW vi_metric_calc;

CREATE VIEW vi_metric_calc AS
SELECT m.id,
       (SELECT count(*) FROM vi_series x WHERE x.metric_id = m.id)::int AS obs_count,
       l.value AS latest_value, l.period AS latest_period, l.obs_date AS latest_date,
       CASE WHEN m.company_id IS NULL THEN '宏观' ELSE '公司' END AS scope,
       u.used_by, u.used_by_codes,
       CASE WHEN l.obs_date IS NULL THEN '未记录' WHEN d.due < vi_today() THEN '待更新' ELSE '已更新' END AS state,
       d.due AS next_due, tr.trend,
       array_position(ARRAY['volume', 'revenue', 'cost_of_sales', 'pretax_profit', 'income_tax', 'np_parent', 'minority_profit', 'da', 'finance_cost', 'invest_income', 'equity_income', 'cfo', 'capex', 'investee_cash_div', 'net_borrowing', 'interest_debt', 'cash', 'equity_parent', 'dividend_total', 'dps'], m.model_field) AS model_order
FROM vi_metric_base m
LEFT JOIN LATERAL (SELECT value, period, obs_date FROM vi_series x WHERE x.metric_id = m.id
                   ORDER BY (x.basis IS NOT DISTINCT FROM m.basis) DESC, obs_date DESC LIMIT 1) l ON true
-- 趋势（表格里的小折线）：主口径最近 12 期，日度数据取最近 60 个交易日；按时间先后，[[统计时间, 数值], …]
-- 主口径不足两期时改用数据最多的口径（如累计口径只有今年一期、全年数有多年），折线下方的起止统计时间能看出口径
LEFT JOIN LATERAL (
  SELECT x.basis AS basis FROM vi_series x WHERE x.metric_id = m.id AND x.value IS NOT NULL GROUP BY x.basis
  ORDER BY (x.basis IS NOT DISTINCT FROM m.basis AND count(*) >= 2) DESC, count(*) DESC, max(x.obs_date) DESC LIMIT 1
) tb ON true
LEFT JOIN LATERAL (
  SELECT json_agg(json_build_array(coalesce(z.period, z.obs_date::text), round(z.value::numeric, 4)) ORDER BY z.obs_date)::text AS trend
  FROM (SELECT x.period, x.obs_date, x.value FROM vi_series x
        WHERE x.metric_id = m.id AND x.basis IS NOT DISTINCT FROM tb.basis AND x.value IS NOT NULL
        ORDER BY x.obs_date DESC
        LIMIT CASE WHEN m.frequency IN ('交易日', '工作日', '日') THEN 60 ELSE 12 END) z
) tr ON true
CROSS JOIN LATERAL (
  SELECT (l.obs_date + CASE WHEN m.frequency IN ('交易日', '工作日', '日') THEN interval '5 days' WHEN m.frequency = '周' THEN interval '12 days'
          WHEN m.frequency IN ('月', '月度') THEN interval '55 days' WHEN m.frequency IN ('季', '季度') THEN interval '4 months'
          WHEN m.frequency = '半年' THEN interval '10 months' WHEN m.frequency = '年' THEN interval '16 months' END)::date AS due
) d
LEFT JOIN LATERAL (SELECT string_agg(c.name || '（' || cm.usages || '）', '；' ORDER BY c.id) AS used_by,
                          ',' || string_agg(c.code, ',' ORDER BY c.id) || ',' AS used_by_codes
                   FROM vi_company_metric cm JOIN vi_company_base c ON c.id = cm.company_id
                   WHERE cm.metric_id = m.id) u ON true;

CREATE VIEW vi_metric AS
SELECT b.id,
       b.code,
       b.name,
       b.unit,
       b.category,
       b.measure,
       b.source_kind,
       b.basis,
       b.model_field,
       b.formula,
       b.source_name,
       b.frequency,
       b.valid_min,
       b.valid_max,
       b.notes,
       b.company_id,
       c.obs_count,
       c.latest_value,
       c.latest_period,
       c.latest_date,
       c.trend,
       c.state,
       c.next_due,
       c.model_order,
       c.scope,
       c.used_by,
       c.used_by_codes,
       b.updated_at
FROM vi_metric_base b LEFT JOIN vi_metric_calc c ON c.id = b.id;

COMMENT ON VIEW vi_metric IS '指标（界面视图：输入列＋自动计算列）';

CREATE TRIGGER vi_metric_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_metric FOR EACH ROW EXECUTE FUNCTION vi_metric_dml();

COMMIT;
