BEGIN;

DROP VIEW IF EXISTS vi_event;
ALTER TABLE vi_event_base DROP COLUMN IF EXISTS category;

CREATE VIEW vi_event AS
SELECT b.id,
       b.name,
       b.status,
       b.period,
       b.summary,
       b.company_id,
       c.fact_count,
       c.latest_as_of,
       b.updated_at
FROM vi_event_base b LEFT JOIN vi_event_calc c ON c.id = b.id;

COMMENT ON VIEW vi_event IS '事项（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_event_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_event_base (name, status, period, summary, company_id) VALUES (NEW.name, NEW.status, NEW.period, NEW.summary, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_event_base SET name = NEW.name, status = NEW.status, period = NEW.period, summary = NEW.summary, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_event_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_event_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_event FOR EACH ROW EXECUTE FUNCTION vi_event_dml();

DO $$
DECLARE view_owner name;
BEGIN
  SELECT pg_get_userbyid(relowner) INTO view_owner FROM pg_class WHERE oid = 'vi_event_base'::regclass;
  EXECUTE format('ALTER VIEW vi_event OWNER TO %I', view_owner);
  IF to_regclass('public.fields') IS NOT NULL THEN
    DELETE FROM public.fields WHERE "collectionName" = 'vi_event' AND name = 'category';
  END IF;
END;
$$;

COMMIT;
