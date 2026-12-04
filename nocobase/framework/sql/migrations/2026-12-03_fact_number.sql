BEGIN;
SELECT format('SET LOCAL ROLE %I', pg_get_userbyid(relowner)) FROM pg_class WHERE oid = 'vi_fact_base'::regclass \gexec

-- 定性事实永久编号（全公司通用）：<公司代码>-F001（无所属公司时 GLOBAL-F001）。
-- 首次编号后不可修改；删除记录时不复用空号。
LOCK TABLE vi_fact_base IN SHARE ROW EXCLUSIVE MODE;
ALTER TABLE vi_fact_base ADD COLUMN IF NOT EXISTS fact_number text UNIQUE;

CREATE TABLE IF NOT EXISTS vi_fact_number_counter (
  prefix text PRIMARY KEY,
  last_value bigint NOT NULL DEFAULT 0
);

WITH existing_max AS (
  SELECT split_part(fact_number, '-F', 1) AS prefix,
         max(split_part(fact_number, '-F', 2)::bigint) AS max_ordinal
  FROM vi_fact_base
  WHERE fact_number ~ '^.+-F[0-9]+$'
  GROUP BY 1
),
numbered AS (
  SELECT f.id,
         coalesce(c.code, 'GLOBAL') AS prefix,
         coalesce(em.max_ordinal, 0) + row_number() OVER (
           PARTITION BY coalesce(c.code, 'GLOBAL')
           ORDER BY f.id
         ) AS ordinal
  FROM vi_fact_base f
  LEFT JOIN vi_company_base c ON c.id = f.company_id
  LEFT JOIN existing_max em ON em.prefix = coalesce(c.code, 'GLOBAL')
  WHERE f.fact_number IS NULL
)
UPDATE vi_fact_base f
SET fact_number = n.prefix || '-F' || lpad(n.ordinal::text, greatest(3, length(n.ordinal::text)), '0')
FROM numbered n
WHERE n.id = f.id AND f.fact_number IS NULL;

INSERT INTO vi_fact_number_counter (prefix, last_value)
SELECT split_part(fact_number, '-F', 1) AS prefix,
       max(split_part(fact_number, '-F', 2)::bigint) AS last_value
FROM vi_fact_base
WHERE fact_number ~ '^.+-F[0-9]+$'
GROUP BY 1
ON CONFLICT (prefix) DO UPDATE
SET last_value = greatest(vi_fact_number_counter.last_value, EXCLUDED.last_value);

CREATE OR REPLACE FUNCTION vi_assign_fact_number() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  v_prefix text;
  v_ordinal bigint;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.fact_number IS NOT NULL THEN
    NEW.fact_number := OLD.fact_number;
    RETURN NEW;
  END IF;

  IF NEW.fact_number IS NULL THEN
    SELECT coalesce(c.code, 'GLOBAL') INTO v_prefix
    FROM (SELECT NEW.company_id AS cid) x
    LEFT JOIN vi_company_base c ON c.id = x.cid;

    INSERT INTO vi_fact_number_counter (prefix, last_value)
    VALUES (v_prefix, 1)
    ON CONFLICT (prefix) DO UPDATE
    SET last_value = vi_fact_number_counter.last_value + 1
    RETURNING last_value INTO v_ordinal;

    NEW.fact_number := v_prefix || '-F' || lpad(v_ordinal::text, greatest(3, length(v_ordinal::text)), '0');
  END IF;

  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS vi_fact_number_assign ON vi_fact_base;
CREATE TRIGGER vi_fact_number_assign
  BEFORE INSERT OR UPDATE OF company_id, fact_number ON vi_fact_base
  FOR EACH ROW EXECUTE FUNCTION vi_assign_fact_number();

CREATE OR REPLACE VIEW vi_fact AS
SELECT id, title, category, statement, period, as_of, verify_status, notes,
       company_id, event_id, source_id, updated_at, fact_number
FROM vi_fact_base b;

CREATE OR REPLACE FUNCTION vi_fact_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_fact_base (title, category, statement, period, as_of, verify_status, notes, company_id, event_id, source_id)
    VALUES (NEW.title, NEW.category, NEW.statement, NEW.period, NEW.as_of, NEW.verify_status, NEW.notes, NEW.company_id, NEW.event_id, NEW.source_id)
    RETURNING id, fact_number INTO NEW.id, NEW.fact_number;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_fact_base
    SET title = NEW.title, category = NEW.category, statement = NEW.statement, period = NEW.period,
        as_of = NEW.as_of, verify_status = NEW.verify_status, notes = NEW.notes,
        company_id = NEW.company_id, event_id = NEW.event_id, source_id = NEW.source_id
    WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_fact_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

COMMIT;
