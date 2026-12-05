BEGIN;
SELECT format('SET LOCAL ROLE %I', pg_get_userbyid(relowner)) FROM pg_class WHERE oid = 'vi_source_base'::regclass \gexec

-- 统一底层基础表与视图的主编号物理列名为 code，中文注释统一为「编号」。
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'vi_source_base' AND column_name = 'source_number'
  ) THEN
    ALTER TABLE vi_source_base RENAME COLUMN source_number TO code;
  END IF;

  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'vi_fact_base' AND column_name = 'fact_number'
  ) THEN
    ALTER TABLE vi_fact_base RENAME COLUMN fact_number TO code;
  END IF;
END $$;

-- 更新来源编号自动分配触发器
CREATE OR REPLACE FUNCTION vi_assign_tme_source_number() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE ordinal text;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.code IS NOT NULL THEN
    NEW.code := OLD.code;
  ELSIF NEW.code IS NULL AND EXISTS (
    SELECT 1 FROM vi_company_base WHERE id = NEW.company_id AND code = '01698.HK'
  ) THEN
    ordinal := nextval('vi_tme_source_number_seq')::text;
    NEW.code := '01698.HK-' || lpad(ordinal, greatest(3, length(ordinal)), '0');
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS vi_source_number_assign ON vi_source_base;
CREATE TRIGGER vi_source_number_assign
  BEFORE INSERT OR UPDATE OF company_id, code ON vi_source_base
  FOR EACH ROW EXECUTE FUNCTION vi_assign_tme_source_number();

-- 更新定性事实编号自动分配触发器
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

-- vi_source、vi_fact 视图及其 INSTEAD OF 触发器、vi_tme_stmt_source_refs 与 vi_metric_value
-- 均已由 03_ui.sql / 02_calc.sql 按 spec.py 生成（来源与事实的编号列都是 code），无需重建。

-- 统一数据库列注释
COMMENT ON COLUMN vi_source_base.code IS '编号：信息来源永久编号（如 01698.HK-001）';
COMMENT ON COLUMN vi_fact_base.code IS '编号：定性事实永久编号（如 01698.HK-F001）';
COMMENT ON COLUMN vi_metric_base.code IS '编号：定量指标唯一编号（如 01698.HK.D001）';
COMMENT ON COLUMN vi_business_base.code IS '编号：业务范围唯一编号（如 B1、E1、S4）';

COMMIT;
