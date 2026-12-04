-- 2026-12-03d: 将 vi_source_base.limitations 重命名为 notes（备注）

BEGIN;

DROP VIEW IF EXISTS vi_source;

ALTER TABLE vi_source_base
  RENAME COLUMN limitations TO notes;

COMMENT ON COLUMN vi_source_base.notes IS '备注：可记录口径说明、数据局限、采集渠道或其他补充备注';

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
  notes,
  company_id,
  updated_at
FROM vi_source_base;

COMMENT ON VIEW vi_source IS '信息来源（界面视图）';

CREATE OR REPLACE FUNCTION vi_source_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_source_base (
      title, classification, publisher, publish_date, url,
      verify_status, summary, notes, company_id
    )
    VALUES (
      NEW.title, NEW.classification, NEW.publisher, NEW.publish_date, NEW.url,
      NEW.verify_status, NEW.summary, NEW.notes, NEW.company_id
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
      notes = NEW.notes,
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
