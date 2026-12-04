-- 2026-12-03e: 统一 vi_fact_base 与 vi_event_base 的时间字段为 occurred_at，移除 vi_fact_base.as_of

BEGIN;

-- 1. 保留已有精确日期：若 period 仅为 4 位年份，而 as_of 是同一年内非年末日期，则合并回 period
UPDATE vi_fact_base
SET period = to_char(as_of, 'YYYY-MM-DD')
WHERE period ~ '^\d{4}$'
  AND as_of IS NOT NULL
  AND extract(year FROM as_of)::int = period::int
  AND to_char(as_of, 'MM-DD') <> '12-31';

-- 2. 删除依赖视图
DROP VIEW IF EXISTS vi_event;
DROP VIEW IF EXISTS vi_event_calc;
DROP VIEW IF EXISTS vi_fact;

-- 3. 调整基础表列
ALTER TABLE vi_fact_base RENAME COLUMN period TO occurred_at;
ALTER TABLE vi_fact_base DROP COLUMN IF EXISTS as_of;
COMMENT ON COLUMN vi_fact_base.occurred_at IS '发生时间：支持精确日期（2026-05-18）、季度/半年/年（2026Q3、2025H1、2025）或跨年区间（2018—2025）';

ALTER TABLE vi_event_base RENAME COLUMN period TO occurred_at;
COMMENT ON COLUMN vi_event_base.occurred_at IS '发生时间：发生或持续的时间，如 2026、2018—2025';

-- 4. 解析 occurred_at 文本为可排序的 date（供事项 latest_as_of 聚合）
CREATE OR REPLACE FUNCTION vi_parse_occurred_date(txt text) RETURNS date
LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE
  s text := btrim(coalesce(txt, ''));
  m text[];
  y int;
  q int;
  h int;
BEGIN
  IF s = '' THEN
    RETURN NULL;
  END IF;
  -- YYYY-MM-DD
  IF s ~ '^\d{4}-\d{2}-\d{2}$' THEN
    RETURN s::date;
  END IF;
  -- YYYY-MM
  IF s ~ '^\d{4}-\d{2}$' THEN
    RETURN (date_trunc('month', (s || '-01')::date) + interval '1 month - 1 day')::date;
  END IF;
  -- YYYYQn
  m := regexp_match(s, '^(\d{4})[Qq]([1-4])$');
  IF m IS NOT NULL THEN
    y := m[1]::int; q := m[2]::int;
    RETURN (make_date(y, q * 3, 1) + interval '1 month - 1 day')::date;
  END IF;
  -- YYYYHn
  m := regexp_match(s, '^(\d{4})[Hh]([12])$');
  IF m IS NOT NULL THEN
    y := m[1]::int; h := m[2]::int;
    RETURN make_date(y, CASE WHEN h = 1 THEN 6 ELSE 12 END, CASE WHEN h = 1 THEN 30 ELSE 31 END);
  END IF;
  -- 取字符串中最后出现的 4 位年份（兼容 YYYY、YYYY—YYYY、2026E 等）
  m := regexp_match(s, '.*(\d{4})');
  IF m IS NOT NULL THEN
    y := m[1]::int;
    IF y BETWEEN 1900 AND 2100 THEN
      RETURN make_date(y, 12, 31);
    END IF;
  END IF;
  RETURN NULL;
EXCEPTION WHEN OTHERS THEN
  RETURN NULL;
END $$;

-- 5. 重建视图与写入触发器
CREATE VIEW vi_event_calc AS
SELECT
  e.id,
  count(f.id)::integer AS fact_count,
  max(vi_parse_occurred_date(f.occurred_at)) AS latest_as_of
FROM vi_event_base e
LEFT JOIN vi_fact_base f ON f.event_id = e.id
GROUP BY e.id;

CREATE VIEW vi_event AS
SELECT
  b.id,
  b.name,
  b.status,
  b.occurred_at,
  b.summary,
  b.company_id,
  c.fact_count,
  c.latest_as_of,
  b.updated_at
FROM vi_event_base b
LEFT JOIN vi_event_calc c ON c.id = b.id;

COMMENT ON VIEW vi_event IS '事项（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_event_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_event_base (name, status, occurred_at, summary, company_id)
    VALUES (NEW.name, COALESCE(NEW.status, '跟踪中'), NEW.occurred_at, NEW.summary, NEW.company_id)
    RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_event_base
    SET
      name = NEW.name,
      status = NEW.status,
      occurred_at = NEW.occurred_at,
      summary = NEW.summary,
      company_id = NEW.company_id
    WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_event_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_event_dml
INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_event
FOR EACH ROW EXECUTE FUNCTION vi_event_dml();

CREATE VIEW vi_fact AS
SELECT
  id,
  title,
  category,
  statement,
  occurred_at,
  verify_status,
  notes,
  company_id,
  event_id,
  source_id,
  updated_at,
  code
FROM vi_fact_base;

COMMENT ON VIEW vi_fact IS '定性事实（界面视图）';

CREATE OR REPLACE FUNCTION vi_fact_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_fact_base (
      title, category, statement, occurred_at, verify_status, notes,
      company_id, event_id, source_id
    )
    VALUES (
      NEW.title, NEW.category, NEW.statement, NEW.occurred_at, NEW.verify_status, NEW.notes,
      NEW.company_id, NEW.event_id, NEW.source_id
    )
    RETURNING id, code INTO NEW.id, NEW.code;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_fact_base
    SET
      title = NEW.title,
      category = NEW.category,
      statement = NEW.statement,
      occurred_at = NEW.occurred_at,
      verify_status = NEW.verify_status,
      notes = NEW.notes,
      company_id = NEW.company_id,
      event_id = NEW.event_id,
      source_id = NEW.source_id
    WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_fact_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_fact_dml
INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_fact
FOR EACH ROW EXECUTE FUNCTION vi_fact_dml();

-- 6. 保持所有对象归属 vi_workbench
ALTER FUNCTION vi_parse_occurred_date(text) OWNER TO vi_workbench;
ALTER VIEW vi_event_calc OWNER TO vi_workbench;
ALTER VIEW vi_event OWNER TO vi_workbench;
ALTER FUNCTION vi_event_dml() OWNER TO vi_workbench;
ALTER VIEW vi_fact OWNER TO vi_workbench;
ALTER FUNCTION vi_fact_dml() OWNER TO vi_workbench;

COMMIT;
