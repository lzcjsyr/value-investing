-- 把指标性质与主口径合并为展示口径。逐期数据的 basis 字段继续记录实际统计口径。
BEGIN;
SELECT format('SET LOCAL ROLE %I', pg_get_userbyid(relowner)) FROM pg_class WHERE oid = 'vi_metric_base'::regclass \gexec
CREATE TEMP TABLE saved_display_basis_check ON COMMIT DROP AS
SELECT pg_get_viewdef('vi_check'::regclass) AS definition;

DROP VIEW vi_check;
DROP VIEW vi_observation;
DROP VIEW vi_observation_calc;
DROP VIEW vi_metric;
DROP TRIGGER vi_observation_measure_guard ON vi_observation_base;
DROP TRIGGER vi_metric_measure_guard ON vi_metric_base;
DROP FUNCTION vi_measure_basis_guard();

ALTER TABLE vi_metric_base RENAME COLUMN basis TO display_basis;
ALTER TABLE vi_metric_base DROP COLUMN measure;
ALTER TABLE vi_metric_base ALTER COLUMN display_basis SET NOT NULL;
ALTER TABLE vi_metric_base ADD CONSTRAINT vi_metric_display_basis_check
  CHECK (display_basis IN ('时点', '单季', '半年累计', '前三季度累计', '全年', '年初至今累计', '滚动四季度'));
COMMENT ON COLUMN vi_metric_base.display_basis IS '展示口径：优先用于指标最新值与趋势。逐期记录另有统计口径，其时点或时期类型须与展示口径一致。';

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM vi_observation_base o JOIN vi_metric_base m ON m.id = o.metric_id
    WHERE (o.basis IS NOT DISTINCT FROM '时点') <> (m.display_basis = '时点')
  ) THEN
    RAISE EXCEPTION '有指标的逐期口径与展示口径类型不符，请先核对数据';
  END IF;
END $$;

CREATE VIEW vi_observation_calc AS
SELECT o.id, m.unit, m.source_kind,
       row_number() OVER (PARTITION BY o.metric_id, o.basis, o.obs_date ORDER BY o.collected_at DESC NULLS LAST, o.id DESC) = 1 AS is_current,
       (o.value IS NOT NULL
        AND o.value >= coalesce(m.valid_min, '-infinity'::float8)
        AND o.value <= coalesce(m.valid_max, 'infinity'::float8)) AS is_valid
FROM vi_observation_base o LEFT JOIN vi_metric_base m ON m.id = o.metric_id;

CREATE OR REPLACE FUNCTION vi_display_basis_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE preferred text; actual text; metric_name text;
BEGIN
  IF TG_TABLE_NAME = 'vi_observation_base' THEN
    SELECT m.display_basis, o.basis, m.name INTO preferred, actual, metric_name
    FROM vi_observation_base o JOIN vi_metric_base m ON m.id = o.metric_id
    WHERE o.id = NEW.id FOR SHARE OF m;
    IF FOUND AND ((actual IS NOT DISTINCT FROM '时点') <> (preferred = '时点')) THEN
      RAISE EXCEPTION '指标“%”的展示口径为“%”，逐期口径“%”的时点或时期类型与之不符', metric_name, preferred, actual;
    END IF;
  ELSE
    SELECT m.display_basis, o.basis, m.name INTO preferred, actual, metric_name
    FROM vi_metric_base m JOIN vi_observation_base o ON o.metric_id = m.id
    WHERE m.id = NEW.id AND ((o.basis IS NOT DISTINCT FROM '时点') <> (m.display_basis = '时点'))
    LIMIT 1;
    IF FOUND THEN
      RAISE EXCEPTION '指标“%”已有口径为“%”的数据，与展示口径“%”的时点或时期类型不符', metric_name, actual, preferred;
    END IF;
  END IF;
  RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS vi_observation_display_basis_guard ON vi_observation_base;
CREATE CONSTRAINT TRIGGER vi_observation_display_basis_guard
  AFTER INSERT OR UPDATE OF metric_id, basis ON vi_observation_base DEFERRABLE INITIALLY DEFERRED
  FOR EACH ROW EXECUTE FUNCTION vi_display_basis_guard();
DROP TRIGGER IF EXISTS vi_metric_display_basis_guard ON vi_metric_base;
CREATE CONSTRAINT TRIGGER vi_metric_display_basis_guard
  AFTER UPDATE OF display_basis ON vi_metric_base DEFERRABLE INITIALLY DEFERRED
  FOR EACH ROW WHEN ((OLD.display_basis = '时点') <> (NEW.display_basis = '时点'))
  EXECUTE FUNCTION vi_display_basis_guard();

CREATE OR REPLACE FUNCTION vi_put_disclosed(p_company bigint, p_item text, p_basis text, p_unit text, p_period text, p_end date,
                                            p_value double precision, p_yoy double precision, p_summary text, p_doc bigint) RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE mid bigint; kind text; ccode text; n int; oid bigint;
BEGIN
  -- 一个指标一行：按 公司×名称×单位 找（口径记在每期数据上）
  SELECT id, source_kind INTO mid, kind FROM vi_metric_base
   WHERE company_id = p_company AND source_kind <> '自动采集' AND name = p_item AND unit IS NOT DISTINCT FROM p_unit
   ORDER BY id LIMIT 1;
  IF kind = '报表计算' THEN
    RETURN NULL;                         -- 派生值不手填：这个数由三大报表算出
  END IF;
  IF mid IS NULL THEN
    SELECT code INTO ccode FROM vi_company_base WHERE id = p_company;
    SELECT coalesce(max(substring(code FROM '\.D(\d+)$')::int), 0) + 1 INTO n FROM vi_metric_base WHERE code LIKE ccode || '.D%';
    INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency)
    VALUES (ccode || '.D' || lpad(n::text, 3, '0'), p_item, p_unit, vi_disclosed_category(p_item), '公司披露', p_basis, p_company, '公司披露',
            CASE p_basis WHEN '单季' THEN '季' WHEN '时点' THEN '季' WHEN '半年累计' THEN '半年' WHEN '前三季度累计' THEN '年' WHEN '全年' THEN '年' END)
    RETURNING id INTO mid;
  END IF;
  DELETE FROM vi_observation_base WHERE metric_id = mid AND period IS NOT DISTINCT FROM p_period AND basis IS NOT DISTINCT FROM p_basis;
  INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, yoy, summary, doc_id, collected_at)
  VALUES (mid, p_end, p_period, p_basis, p_value, p_yoy, p_summary, p_doc, now())
  RETURNING id INTO oid;
  RETURN oid;
END $$;

-- 把一家公司“与三大报表重复”的指标改成报表计算：写上公式，删掉另存的数（迁移和种子共用）
CREATE OR REPLACE FUNCTION vi_metric_to_stmt(p_company bigint, p_name text, p_unit text, p_formula text, p_basis text) RETURNS bigint
LANGUAGE plpgsql AS $$
DECLARE mid bigint;
BEGIN
  SELECT id INTO mid FROM vi_metric_base WHERE company_id = p_company AND name = p_name AND unit IS NOT DISTINCT FROM p_unit ORDER BY id LIMIT 1;
  IF mid IS NULL THEN RETURN NULL; END IF;
  UPDATE vi_metric_base SET source_kind = '报表计算', formula = p_formula, display_basis = p_basis, source_name = '财务数据（三大报表）：' || p_formula
   WHERE id = mid;
  DELETE FROM vi_observation_base WHERE metric_id = mid;
  RETURN mid;
END $$;

CREATE VIEW vi_metric AS
SELECT b.id,
       b.code,
       b.name,
       b.unit,
       b.category,
       b.source_kind,
       b.display_basis,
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

CREATE OR REPLACE FUNCTION vi_metric_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, model_field, formula, source_name, frequency, valid_min, valid_max, notes, company_id) VALUES (NEW.code, NEW.name, NEW.unit, NEW.category, COALESCE(NEW.source_kind, '自动采集'), COALESCE(NEW.display_basis, '时点'), NEW.model_field, NEW.formula, NEW.source_name, NEW.frequency, NEW.valid_min, NEW.valid_max, NEW.notes, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_metric_base SET code = NEW.code, name = NEW.name, unit = NEW.unit, category = NEW.category, source_kind = COALESCE(NEW.source_kind, '自动采集'), display_basis = COALESCE(NEW.display_basis, '时点'), model_field = NEW.model_field, formula = NEW.formula, source_name = NEW.source_name, frequency = NEW.frequency, valid_min = NEW.valid_min, valid_max = NEW.valid_max, notes = NEW.notes, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_metric_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_metric_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_metric FOR EACH ROW EXECUTE FUNCTION vi_metric_dml();

DROP VIEW IF EXISTS vi_observation CASCADE;

CREATE VIEW vi_observation AS
SELECT b.id,
       b.obs_date,
       b.period,
       b.basis,
       b.value,
       b.yoy,
       b.summary,
       b.collected_at,
       b.metric_id,
       b.doc_id,
       b.raw_capture_id,
       c.unit,
       c.source_kind,
       c.is_current,
       c.is_valid,
       b.updated_at
FROM vi_observation_base b LEFT JOIN vi_observation_calc c ON c.id = b.id;

COMMENT ON VIEW vi_observation IS '数据（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_observation_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_observation_base (obs_date, period, basis, value, yoy, summary, collected_at, metric_id, doc_id, raw_capture_id) VALUES (NEW.obs_date, NEW.period, COALESCE(NEW.basis, '时点'), NEW.value, NEW.yoy, NEW.summary, NEW.collected_at, NEW.metric_id, NEW.doc_id, NEW.raw_capture_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_observation_base SET obs_date = NEW.obs_date, period = NEW.period, basis = COALESCE(NEW.basis, '时点'), value = NEW.value, yoy = NEW.yoy, summary = NEW.summary, collected_at = NEW.collected_at, metric_id = NEW.metric_id, doc_id = NEW.doc_id, raw_capture_id = NEW.raw_capture_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_observation_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_observation_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_observation FOR EACH ROW EXECUTE FUNCTION vi_observation_dml();

SELECT 'CREATE VIEW vi_check AS ' || definition FROM saved_display_basis_check \gexec

COMMIT;
