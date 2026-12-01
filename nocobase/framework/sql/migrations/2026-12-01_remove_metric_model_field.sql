BEGIN;
SELECT format('SET LOCAL ROLE %I', pg_get_userbyid(relowner)) FROM pg_class WHERE oid = 'vi_metric_base'::regclass \gexec
LOCK TABLE vi_metric_base IN SHARE ROW EXCLUSIVE MODE;
DROP VIEW vi_metric;
DROP VIEW vi_metric_calc;
DROP VIEW vi_fin_metric;
DROP VIEW vi_fin_history;
DROP MATERIALIZED VIEW vi_fin_history_cache;
DROP TRIGGER vi_metric_hist ON vi_metric_base;
DROP TRIGGER vi_metric_hist_del ON vi_metric_base;
ALTER TABLE vi_metric_base DROP COLUMN model_field;

CREATE VIEW vi_metric_calc AS
SELECT m.id,
       (SELECT count(*) FROM vi_series x WHERE x.metric_id = m.id)::int AS obs_count,
       l.value AS latest_value, l.period AS latest_period, l.obs_date AS latest_date,
       CASE WHEN m.company_id IS NULL THEN '宏观' ELSE '公司' END AS scope,
       u.used_by, u.used_by_codes,
       CASE WHEN l.obs_date IS NULL THEN '未记录' WHEN d.due < vi_today() THEN '待更新' ELSE '已更新' END AS state,
       d.due AS next_due, tr.trend
FROM vi_metric_base m
LEFT JOIN LATERAL (SELECT value, period, obs_date FROM vi_series x WHERE x.metric_id = m.id
                   ORDER BY (x.basis IS NOT DISTINCT FROM m.display_basis) DESC, obs_date DESC LIMIT 1) l ON true
-- 趋势（表格里的小折线）：展示口径最近 12 期，日度数据取最近 60 个交易日；按时间先后，[[统计时间, 数值], …]
-- 展示口径不足两期时改用数据最多的口径（如累计口径只有今年一期、全年数有多年），折线下方的起止统计时间能看出口径
LEFT JOIN LATERAL (
  SELECT x.basis AS basis FROM vi_series x WHERE x.metric_id = m.id AND x.value IS NOT NULL GROUP BY x.basis
  ORDER BY (x.basis IS NOT DISTINCT FROM m.display_basis AND count(*) >= 2) DESC, count(*) DESC, max(x.obs_date) DESC LIMIT 1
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

-- 历史财务计算的输入，由公司、指标名称及单位定位。
CREATE OR REPLACE VIEW vi_fin_history_inputs AS
SELECT c.id AS company_id, x.history_column, m.id AS metric_id, m.unit, c.volume_unit
FROM (VALUES
    ('002078.SZ', 'capex', '资本开支', '亿元'),
    ('002078.SZ', 'cash', '货币资金', '亿元'),
    ('002078.SZ', 'cfo', '经营活动现金流量净额', '亿元'),
    ('002078.SZ', 'cost_of_sales', '营业成本', '亿元'),
    ('002078.SZ', 'da', '折旧摊销', '亿元'),
    ('002078.SZ', 'dividend_total', '现金分红总额', '亿元'),
    ('002078.SZ', 'dps', '每股股息', '元'),
    ('002078.SZ', 'equity_income', '权益法投资收益', '亿元'),
    ('002078.SZ', 'equity_parent', '归母净资产', '亿元'),
    ('002078.SZ', 'finance_cost', '财务费用', '亿元'),
    ('002078.SZ', 'income_tax', '所得税', '亿元'),
    ('002078.SZ', 'interest_debt', '带息负债', '亿元'),
    ('002078.SZ', 'invest_income', '投资收益', '亿元'),
    ('002078.SZ', 'investee_cash_div', '收到投资分红', '亿元'),
    ('002078.SZ', 'minority_profit', '少数股东损益', '亿元'),
    ('002078.SZ', 'net_borrowing', '净借款', '亿元'),
    ('002078.SZ', 'np_parent', '归母净利润', '亿元'),
    ('002078.SZ', 'pretax_profit', '利润总额', '亿元'),
    ('002078.SZ', 'revenue', '营业收入', '亿元'),
    ('002078.SZ', 'volume', '浆纸销量（纸＋外销浆）', '万吨'),
    ('01698.HK', 'capex', '资本开支', '亿元'),
    ('01698.HK', 'cash', '货币资金', '亿元'),
    ('01698.HK', 'cfo', '经营活动现金流量净额', '亿元'),
    ('01698.HK', 'cost_of_sales', '营业成本', '亿元'),
    ('01698.HK', 'da', '折旧摊销', '亿元'),
    ('01698.HK', 'dividend_total', '股东现金回报总额（实付股息＋回购）', '亿元'),
    ('01698.HK', 'dps', '每股股息', '元'),
    ('01698.HK', 'equity_income', '权益法投资收益', '亿元'),
    ('01698.HK', 'equity_parent', '归母净资产', '亿元'),
    ('01698.HK', 'finance_cost', '财务费用', '亿元'),
    ('01698.HK', 'income_tax', '所得税', '亿元'),
    ('01698.HK', 'interest_debt', '带息负债（借款＋票据＋租赁）', '亿元'),
    ('01698.HK', 'invest_income', '投资收益', '亿元'),
    ('01698.HK', 'investee_cash_div', '收到投资分红', '亿元'),
    ('01698.HK', 'minority_profit', '少数股东损益', '亿元'),
    ('01698.HK', 'net_borrowing', '净借款', '亿元'),
    ('01698.HK', 'np_parent', '归母净利润', '亿元'),
    ('01698.HK', 'pretax_profit', '利润总额', '亿元'),
    ('01698.HK', 'revenue', '营业收入', '亿元'),
    ('01698.HK', 'volume', '在线音乐付费用户', '百万人'),
    ('01810.HK', 'capex', '资本开支', '亿元'),
    ('01810.HK', 'cash', '货币资金', '亿元'),
    ('01810.HK', 'cfo', '经营活动现金流量净额', '亿元'),
    ('01810.HK', 'cost_of_sales', '营业成本', '亿元'),
    ('01810.HK', 'da', '折旧摊销', '亿元'),
    ('01810.HK', 'dividend_total', '现金分红总额', '亿元'),
    ('01810.HK', 'dps', '每股股息', '元'),
    ('01810.HK', 'equity_income', '权益法投资收益', '亿元'),
    ('01810.HK', 'equity_parent', '归母净资产', '亿元'),
    ('01810.HK', 'finance_cost', '财务费用', '亿元'),
    ('01810.HK', 'income_tax', '所得税', '亿元'),
    ('01810.HK', 'interest_debt', '借款', '亿元'),
    ('01810.HK', 'invest_income', '投资收益', '亿元'),
    ('01810.HK', 'investee_cash_div', '收到投资分红', '亿元'),
    ('01810.HK', 'minority_profit', '少数股东损益', '亿元'),
    ('01810.HK', 'net_borrowing', '净借款', '亿元'),
    ('01810.HK', 'np_parent', '归母净利润', '亿元'),
    ('01810.HK', 'pretax_profit', '利润总额', '亿元'),
    ('01810.HK', 'revenue', '营业收入', '亿元'),
    ('01810.HK', 'volume', '全球月活跃用户', '百万人'),
    ('600900.SH', 'capex', '资本开支', '亿元'),
    ('600900.SH', 'cash', '货币资金', '亿元'),
    ('600900.SH', 'cfo', '经营活动现金流量净额', '亿元'),
    ('600900.SH', 'cost_of_sales', '营业成本', '亿元'),
    ('600900.SH', 'da', '折旧摊销', '亿元'),
    ('600900.SH', 'dividend_total', '现金分红总额', '亿元'),
    ('600900.SH', 'dps', '每股股息', '元'),
    ('600900.SH', 'equity_income', '权益法投资收益', '亿元'),
    ('600900.SH', 'equity_parent', '归母净资产', '亿元'),
    ('600900.SH', 'finance_cost', '财务费用', '亿元'),
    ('600900.SH', 'income_tax', '所得税', '亿元'),
    ('600900.SH', 'interest_debt', '带息负债', '亿元'),
    ('600900.SH', 'invest_income', '投资收益', '亿元'),
    ('600900.SH', 'investee_cash_div', '收到投资分红', '亿元'),
    ('600900.SH', 'minority_profit', '少数股东损益', '亿元'),
    ('600900.SH', 'net_borrowing', '净借款', '亿元'),
    ('600900.SH', 'np_parent', '归母净利润', '亿元'),
    ('600900.SH', 'pretax_profit', '利润总额', '亿元'),
    ('600900.SH', 'revenue', '营业收入', '亿元'),
    ('600900.SH', 'volume', '发电量', '亿千瓦时'),
    ('601668.SH', 'capex', '资本开支', '亿元'),
    ('601668.SH', 'cash', '货币资金', '亿元'),
    ('601668.SH', 'cfo', '经营活动现金流量净额', '亿元'),
    ('601668.SH', 'cost_of_sales', '营业成本', '亿元'),
    ('601668.SH', 'da', '折旧摊销', '亿元'),
    ('601668.SH', 'dividend_total', '现金分红总额', '亿元'),
    ('601668.SH', 'dps', '每股现金分红', '元'),
    ('601668.SH', 'equity_income', '权益法投资收益', '亿元'),
    ('601668.SH', 'equity_parent', '归母净资产', '亿元'),
    ('601668.SH', 'finance_cost', '财务费用', '亿元'),
    ('601668.SH', 'income_tax', '所得税', '亿元'),
    ('601668.SH', 'interest_debt', '带息负债', '亿元'),
    ('601668.SH', 'invest_income', '投资收益', '亿元'),
    ('601668.SH', 'investee_cash_div', '收到投资分红', '亿元'),
    ('601668.SH', 'minority_profit', '少数股东损益', '亿元'),
    ('601668.SH', 'net_borrowing', '净借款', '亿元'),
    ('601668.SH', 'np_parent', '归母净利润', '亿元'),
    ('601668.SH', 'pretax_profit', '利润总额', '亿元'),
    ('601668.SH', 'revenue', '营业收入', '亿元'),
    ('601668.SH', 'volume', '新签合同总额', '亿元')
) x(company_code, history_column, metric_name, unit)
JOIN vi_company_base c ON c.code = x.company_code
JOIN LATERAL (
  SELECT id, unit FROM vi_metric_base
  WHERE company_id = c.id AND name = x.metric_name AND unit IS NOT DISTINCT FROM x.unit
  ORDER BY id LIMIT 1
) m ON true;

CREATE MATERIALIZED VIEW vi_fin_history_cache AS
WITH a AS (
  SELECT m.company_id, m.history_column,
         x.value * vi_unit_factor(m.unit, CASE WHEN m.history_column = 'volume' THEN m.volume_unit ELSE m.unit END) AS value,
         CASE WHEN x.basis = '全年' AND x.period ~ '^\d{4}$' THEN x.period::int
              WHEN x.basis = '时点' AND x.period ~ '^\d{4}Q4$' THEN left(x.period, 4)::int END AS year
  FROM vi_fin_history_inputs m JOIN vi_series x ON x.metric_id = m.metric_id
), p AS (
  SELECT a.company_id, a.year,
         max(a.value) FILTER (WHERE a.history_column = 'volume') AS volume,
         max(a.value) FILTER (WHERE a.history_column = 'revenue') AS revenue,
         max(a.value) FILTER (WHERE a.history_column = 'cost_of_sales') AS cost_of_sales,
         max(a.value) FILTER (WHERE a.history_column = 'pretax_profit') AS pretax_profit,
         max(a.value) FILTER (WHERE a.history_column = 'income_tax') AS income_tax,
         max(a.value) FILTER (WHERE a.history_column = 'np_parent') AS np_parent,
         max(a.value) FILTER (WHERE a.history_column = 'minority_profit') AS minority_profit,
         max(a.value) FILTER (WHERE a.history_column = 'da') AS da,
         max(a.value) FILTER (WHERE a.history_column = 'finance_cost') AS finance_cost,
         max(a.value) FILTER (WHERE a.history_column = 'invest_income') AS invest_income,
         max(a.value) FILTER (WHERE a.history_column = 'equity_income') AS equity_income,
         max(a.value) FILTER (WHERE a.history_column = 'cfo') AS cfo,
         max(a.value) FILTER (WHERE a.history_column = 'capex') AS capex,
         max(a.value) FILTER (WHERE a.history_column = 'investee_cash_div') AS investee_cash_div,
         max(a.value) FILTER (WHERE a.history_column = 'net_borrowing') AS net_borrowing,
         max(a.value) FILTER (WHERE a.history_column = 'interest_debt') AS interest_debt,
         max(a.value) FILTER (WHERE a.history_column = 'cash') AS cash,
         max(a.value) FILTER (WHERE a.history_column = 'equity_parent') AS equity_parent,
         max(a.value) FILTER (WHERE a.history_column = 'dividend_total') AS dividend_total,
         max(a.value) FILTER (WHERE a.history_column = 'dps') AS dps
  FROM a WHERE a.year IS NOT NULL
  GROUP BY a.company_id, a.year
), k AS (
  SELECT p.*, max(year) FILTER (WHERE revenue IS NOT NULL) OVER (PARTITION BY company_id) AS last_year FROM p
)
SELECT company_id * 10000 + year AS id, company_id, year, volume, revenue, cost_of_sales, pretax_profit, income_tax, np_parent, minority_profit, da, finance_cost, invest_income, equity_income, cfo, capex, investee_cash_div, net_borrowing, interest_debt, cash, equity_parent, dividend_total, dps
FROM k WHERE year BETWEEN last_year - 11 AND last_year;
CREATE UNIQUE INDEX ON vi_fin_history_cache (id);
CREATE INDEX ON vi_fin_history_cache (company_id, year);

-- 历史财务输入或其逐期值变化时刷新缓存。
CREATE OR REPLACE FUNCTION vi_refresh_fin_history() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_TABLE_NAME = 'vi_observation_base' THEN       -- 每种操作只引用它自己有的转换表（INSERT 只有 nt，DELETE 只有 ot）
    IF TG_OP = 'INSERT' THEN
      IF NOT EXISTS (SELECT 1 FROM nt JOIN vi_fin_history_inputs m USING (metric_id)) THEN RETURN NULL; END IF;
    ELSIF TG_OP = 'DELETE' THEN
      IF NOT EXISTS (SELECT 1 FROM ot JOIN vi_fin_history_inputs m USING (metric_id)) THEN RETURN NULL; END IF;
    ELSE
      IF NOT EXISTS (SELECT 1 FROM nt JOIN vi_fin_history_inputs m USING (metric_id))
         AND NOT EXISTS (SELECT 1 FROM ot JOIN vi_fin_history_inputs m USING (metric_id)) THEN RETURN NULL; END IF;
    END IF;
  END IF;
  REFRESH MATERIALIZED VIEW vi_fin_history_cache;
  RETURN NULL;
END $$;
DROP TRIGGER IF EXISTS vi_obs_hist_ins ON vi_observation_base;
CREATE TRIGGER vi_obs_hist_ins AFTER INSERT ON vi_observation_base REFERENCING NEW TABLE AS nt FOR EACH STATEMENT EXECUTE FUNCTION vi_refresh_fin_history();
DROP TRIGGER IF EXISTS vi_obs_hist_upd ON vi_observation_base;
CREATE TRIGGER vi_obs_hist_upd AFTER UPDATE ON vi_observation_base REFERENCING NEW TABLE AS nt OLD TABLE AS ot FOR EACH STATEMENT EXECUTE FUNCTION vi_refresh_fin_history();
DROP TRIGGER IF EXISTS vi_obs_hist_del ON vi_observation_base;
CREATE TRIGGER vi_obs_hist_del AFTER DELETE ON vi_observation_base REFERENCING OLD TABLE AS ot FOR EACH STATEMENT EXECUTE FUNCTION vi_refresh_fin_history();
DROP TRIGGER IF EXISTS vi_metric_hist ON vi_metric_base;
CREATE TRIGGER vi_metric_hist AFTER UPDATE OF name, unit, company_id ON vi_metric_base FOR EACH ROW
WHEN ((OLD.name, OLD.unit, OLD.company_id) IS DISTINCT FROM (NEW.name, NEW.unit, NEW.company_id))
  EXECUTE FUNCTION vi_refresh_fin_history();
DROP TRIGGER IF EXISTS vi_metric_hist_del ON vi_metric_base;
CREATE TRIGGER vi_metric_hist_del AFTER DELETE ON vi_metric_base FOR EACH ROW
  EXECUTE FUNCTION vi_refresh_fin_history();

CREATE VIEW vi_fin_history AS
WITH v AS (
  SELECT h.*, h.year = ANY (coalesce(array_remove(regexp_split_to_array(c.scope_breaks, '[^0-9]+'), '')::int[], '{}')) AS scope_break
  FROM vi_fin_history_cache h JOIN vi_company_base c ON c.id = h.company_id
), b AS (
  SELECT v.*,
         revenue / NULLIF(volume, 0) AS price_,
         lag(year) OVER w AS py, lag(volume) OVER w AS p_volume, lag(revenue) OVER w AS p_revenue,
         lag(revenue / NULLIF(volume, 0)) OVER w AS p_price, lag(np_parent) OVER w AS p_np,
         lag(finance_cost) OVER w AS p_fc, lag(equity_parent) OVER w AS p_equity
  FROM v
  WINDOW w AS (PARTITION BY company_id ORDER BY year)
)
SELECT id, company_id, year, volume, revenue, cost_of_sales, pretax_profit, income_tax, np_parent, minority_profit, da, finance_cost, invest_income, equity_income, cfo, capex, investee_cash_div, net_borrowing, interest_debt, cash, equity_parent, dividend_total, dps,
       price_ AS price,
       dividend_total / NULLIF(np_parent, 0) AS payout,
       income_tax / NULLIF(pretax_profit, 0) AS tax_rate,
       minority_profit / NULLIF(pretax_profit - income_tax, 0) AS minority_share,
       1 - np_parent / NULLIF(pretax_profit, 0) AS burden,
       cfo - capex AS fcf,
       CASE WHEN py = year - 1 AND NOT scope_break THEN volume / NULLIF(p_volume, 0) - 1 END AS volume_yoy,
       CASE WHEN py = year - 1 AND NOT scope_break THEN price_ / NULLIF(p_price, 0) - 1 END AS price_yoy,
       CASE WHEN py = year - 1 AND NOT scope_break THEN revenue / NULLIF(p_revenue, 0) - 1 END AS revenue_yoy,
       CASE WHEN py = year - 1 AND NOT scope_break THEN np_parent / NULLIF(p_np, 0) - 1 END AS np_yoy,
       CASE WHEN py = year - 1 AND NOT scope_break THEN finance_cost / NULLIF(p_fc, 0) - 1 END AS finance_cost_yoy,
       1 - cost_of_sales / NULLIF(revenue, 0) AS gross_margin,
       CASE WHEN py = year - 1 THEN np_parent / NULLIF((equity_parent + p_equity) / 2, 0) END AS roe,
       cfo / NULLIF(np_parent, 0) AS cfo_to_np,
       capex / NULLIF(cfo, 0) AS capex_to_cfo,
       interest_debt - cash AS net_debt,
       (interest_debt - cash) / NULLIF(pretax_profit + finance_cost + da, 0) AS net_debt_to_ebitda
FROM b;

-- 长表：公司×年度×指标名（论点检查按中文指标名取值）
CREATE VIEW vi_fin_metric AS
SELECT c.company_id, c.year, x.metric, x.value
FROM vi_fin_history c
CROSS JOIN LATERAL (VALUES
  ('业务量', c.volume), ('单价', c.price), ('营业收入', c.revenue), ('归母净利润', c.np_parent),
  ('派息率', c.payout), ('财务费用', c.finance_cost), ('业务量同比', c.volume_yoy),
  ('单价同比', c.price_yoy), ('营业收入同比', c.revenue_yoy), ('财务费用同比', c.finance_cost_yoy),
  ('毛利率', c.gross_margin), ('ROE', c.roe), ('经营现金流÷归母净利润', c.cfo_to_np),
  ('资本开支÷经营现金流', c.capex_to_cfo), ('净负债', c.net_debt), ('净负债÷EBITDA', c.net_debt_to_ebitda)
) AS x(metric, value)
WHERE x.value IS NOT NULL;

CREATE VIEW vi_metric AS
SELECT b.id,
       b.code,
       b.name,
       b.unit,
       b.category,
       b.source_kind,
       b.display_basis,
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
       c.scope,
       c.used_by,
       c.used_by_codes,
       b.updated_at
FROM vi_metric_base b LEFT JOIN vi_metric_calc c ON c.id = b.id;

COMMENT ON VIEW vi_metric IS '指标（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_metric_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, formula, source_name, frequency, valid_min, valid_max, notes, company_id) VALUES (NEW.code, NEW.name, NEW.unit, NEW.category, COALESCE(NEW.source_kind, '自动采集'), COALESCE(NEW.display_basis, '时点'), NEW.formula, NEW.source_name, NEW.frequency, NEW.valid_min, NEW.valid_max, NEW.notes, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_metric_base SET code = NEW.code, name = NEW.name, unit = NEW.unit, category = NEW.category, source_kind = COALESCE(NEW.source_kind, '自动采集'), display_basis = COALESCE(NEW.display_basis, '时点'), formula = NEW.formula, source_name = NEW.source_name, frequency = NEW.frequency, valid_min = NEW.valid_min, valid_max = NEW.valid_max, notes = NEW.notes, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_metric_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_metric_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_metric FOR EACH ROW EXECUTE FUNCTION vi_metric_dml();


COMMIT;
