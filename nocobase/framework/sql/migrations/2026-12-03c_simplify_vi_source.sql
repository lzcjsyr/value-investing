-- 2026-12-03c: 精简 vi_source_base（方案 A：对齐腾讯音乐「信息来源」口径）
-- 删除 6 个冗余/旧字段：source_type, reliability, source_category, material_type, reliability_grade, retrieved_on
-- 保留 13 个字段：id, code, company_id, classification, publisher, title, publish_date, url, verify_status, summary, limitations, created_at, updated_at

BEGIN;

DROP VIEW IF EXISTS vi_source;

ALTER TABLE vi_source_base
  DROP COLUMN IF EXISTS source_type,
  DROP COLUMN IF EXISTS reliability,
  DROP COLUMN IF EXISTS source_category,
  DROP COLUMN IF EXISTS material_type,
  DROP COLUMN IF EXISTS reliability_grade,
  DROP COLUMN IF EXISTS retrieved_on;

CREATE VIEW vi_source AS
SELECT
  id,
  code,
  classification,
  publisher,
  title,
  publish_date,
  url,
  verify_status,
  summary,
  limitations,
  company_id,
  updated_at
FROM vi_source_base;

COMMENT ON VIEW vi_source IS '信息来源（界面视图）';

CREATE OR REPLACE FUNCTION vi_source_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_source_base (
      title, classification, publisher, publish_date, url,
      verify_status, summary, limitations, company_id
    )
    VALUES (
      NEW.title, NEW.classification, NEW.publisher, NEW.publish_date, NEW.url,
      NEW.verify_status, NEW.summary, NEW.limitations, NEW.company_id
    )
    RETURNING id, code INTO NEW.id, NEW.code;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_source_base
    SET
      title = NEW.title,
      classification = NEW.classification,
      publisher = NEW.publisher,
      publish_date = NEW.publish_date,
      url = NEW.url,
      verify_status = NEW.verify_status,
      summary = NEW.summary,
      limitations = NEW.limitations,
      company_id = NEW.company_id
    WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_source_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_source_dml
INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_source
FOR EACH ROW EXECUTE FUNCTION vi_source_dml();

ALTER VIEW vi_source OWNER TO vi_workbench;
ALTER FUNCTION vi_source_dml() OWNER TO vi_workbench;

COMMIT;
