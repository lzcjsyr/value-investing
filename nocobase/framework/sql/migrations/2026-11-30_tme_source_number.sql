BEGIN;
SELECT format('SET LOCAL ROLE %I', pg_get_userbyid(relowner)) FROM pg_class WHERE oid = 'vi_source_base'::regclass \gexec
-- 腾讯音乐来源编号：记录首次编号后固定；序列允许跳号，删除或撤销时不复用编号。
LOCK TABLE vi_source_base IN SHARE ROW EXCLUSIVE MODE;
ALTER TABLE vi_source_base ADD COLUMN IF NOT EXISTS source_number text UNIQUE;
CREATE SEQUENCE IF NOT EXISTS vi_tme_source_number_seq;
WITH numbered AS (
  SELECT s.id, row_number() OVER (ORDER BY s.id) AS ordinal
  FROM vi_source_base s JOIN vi_company_base c ON c.id = s.company_id
  WHERE c.code = '01698.HK'
)
UPDATE vi_source_base s SET source_number = '01698.HK-' || lpad(n.ordinal::text, greatest(3, length(n.ordinal::text)), '0')
FROM numbered n WHERE n.id = s.id AND s.source_number IS NULL;

SELECT setval('vi_tme_source_number_seq', greatest(
  (SELECT coalesce(max(split_part(source_number, '-', 2)::bigint), 0) FROM vi_source_base WHERE source_number LIKE '01698.HK-%'),
  (SELECT CASE WHEN is_called THEN last_value ELSE 0 END FROM vi_tme_source_number_seq),
  1
), EXISTS (SELECT 1 FROM vi_source_base WHERE source_number LIKE '01698.HK-%')
   OR (SELECT is_called FROM vi_tme_source_number_seq));

CREATE OR REPLACE FUNCTION vi_assign_tme_source_number() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE ordinal text;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.source_number IS NOT NULL THEN
    NEW.source_number := OLD.source_number;
  ELSIF NEW.source_number IS NULL AND EXISTS (
    SELECT 1 FROM vi_company_base WHERE id = NEW.company_id AND code = '01698.HK'
  ) THEN
    ordinal := nextval('vi_tme_source_number_seq')::text;
    NEW.source_number := '01698.HK-' || lpad(ordinal, greatest(3, length(ordinal)), '0');
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS vi_source_number_assign ON vi_source_base;
CREATE TRIGGER vi_source_number_assign BEFORE INSERT OR UPDATE OF company_id, source_number ON vi_source_base
  FOR EACH ROW EXECUTE FUNCTION vi_assign_tme_source_number();

CREATE OR REPLACE VIEW vi_source AS
SELECT id, title, source_type, publisher, publish_date, url, reliability, verify_status,
       retrieved_on, summary, limitations, company_id, updated_at, source_category,
       reliability_grade, material_type, classification, source_number
FROM vi_source_base
WHERE source_type IS DISTINCT FROM '研究推导';

CREATE OR REPLACE VIEW vi_metric_value AS
SELECT CASE WHEN x.observation_id IS NOT NULL THEN x.observation_id
            ELSE -(x.metric_id * 1000000 + abs(hashtext(x.basis || '|' || x.period)) % 1000000) END AS id,
       x.metric_id, m.company_id, x.period, x.basis, x.obs_date, x.value, x.yoy, m.unit,
       CASE WHEN x.observation_id IS NULL THEN '报表计算' ELSE '录入' END AS origin,
       o.summary, o.doc_id, d.title AS doc_title, d.source_number, d.url AS source_url, d.publisher AS source_publisher
FROM vi_series x JOIN vi_metric_base m ON m.id = x.metric_id
LEFT JOIN vi_observation_base o ON o.id = x.observation_id
LEFT JOIN vi_source_base d ON d.id = o.doc_id;

COMMIT;
