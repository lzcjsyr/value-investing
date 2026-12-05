BEGIN;
SELECT format('SET LOCAL ROLE %I', pg_get_userbyid(relowner)) FROM pg_class WHERE oid = 'vi_fact_base'::regclass \gexec

-- 定性事实永久编号（全公司通用）：<公司代码>-F001（无所属公司时 GLOBAL-F001）。
-- 首次编号后不可修改；删除记录时不复用空号。
LOCK TABLE vi_fact_base IN SHARE ROW EXCLUSIVE MODE;
-- 编号列在新库结构中名为 code（2026-12-03 统一编号列名后沿用），唯一约束沿用原名。
ALTER TABLE vi_fact_base ADD COLUMN IF NOT EXISTS code text;
ALTER TABLE vi_fact_base DROP CONSTRAINT IF EXISTS vi_fact_base_fact_number_key;
ALTER TABLE vi_fact_base ADD CONSTRAINT vi_fact_base_fact_number_key UNIQUE (code);

CREATE TABLE IF NOT EXISTS vi_fact_number_counter (
  prefix text PRIMARY KEY,
  last_value bigint NOT NULL DEFAULT 0
);

WITH existing_max AS (
  SELECT split_part(code, '-F', 1) AS prefix,
         max(split_part(code, '-F', 2)::bigint) AS max_ordinal
  FROM vi_fact_base
  WHERE code ~ '^.+-F[0-9]+$'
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
  WHERE f.code IS NULL
)
UPDATE vi_fact_base f
SET code = n.prefix || '-F' || lpad(n.ordinal::text, greatest(3, length(n.ordinal::text)), '0')
FROM numbered n
WHERE n.id = f.id AND f.code IS NULL;

INSERT INTO vi_fact_number_counter (prefix, last_value)
SELECT split_part(code, '-F', 1) AS prefix,
       max(split_part(code, '-F', 2)::bigint) AS last_value
FROM vi_fact_base
WHERE code ~ '^.+-F[0-9]+$'
GROUP BY 1
ON CONFLICT (prefix) DO UPDATE
SET last_value = greatest(vi_fact_number_counter.last_value, EXCLUDED.last_value);

CREATE OR REPLACE FUNCTION vi_assign_fact_number() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  v_prefix text;
  v_ordinal bigint;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.code IS NOT NULL THEN
    NEW.code := OLD.code;
    RETURN NEW;
  END IF;

  IF NEW.code IS NULL THEN
    SELECT coalesce(c.code, 'GLOBAL') INTO v_prefix
    FROM (SELECT NEW.company_id AS cid) x
    LEFT JOIN vi_company_base c ON c.id = x.cid;

    INSERT INTO vi_fact_number_counter (prefix, last_value)
    VALUES (v_prefix, 1)
    ON CONFLICT (prefix) DO UPDATE
    SET last_value = vi_fact_number_counter.last_value + 1
    RETURNING last_value INTO v_ordinal;

    NEW.code := v_prefix || '-F' || lpad(v_ordinal::text, greatest(3, length(v_ordinal::text)), '0');
  END IF;

  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS vi_fact_number_assign ON vi_fact_base;
CREATE TRIGGER vi_fact_number_assign
  BEFORE INSERT OR UPDATE OF company_id, code ON vi_fact_base
  FOR EACH ROW EXECUTE FUNCTION vi_assign_fact_number();

-- vi_fact 视图与 vi_fact_dml 触发器已由 03_ui.sql / 02_calc.sql 按 spec.py 生成，无需重建。

COMMIT;
