BEGIN;
SELECT format('SET LOCAL ROLE %I', pg_get_userbyid(relowner)) FROM pg_class WHERE oid = 'vi_source_base'::regclass \gexec
-- 腾讯音乐来源编号：记录首次编号后固定；序列允许跳号，删除或撤销时不复用编号。
LOCK TABLE vi_source_base IN SHARE ROW EXCLUSIVE MODE;
-- 编号列在新库结构中名为 code（2026-12-03 统一编号列名后沿用），唯一约束沿用原名。
ALTER TABLE vi_source_base ADD COLUMN IF NOT EXISTS code text;
ALTER TABLE vi_source_base DROP CONSTRAINT IF EXISTS vi_source_base_source_number_key;
ALTER TABLE vi_source_base ADD CONSTRAINT vi_source_base_source_number_key UNIQUE (code);
CREATE SEQUENCE IF NOT EXISTS vi_tme_source_number_seq;
WITH numbered AS (
  SELECT s.id, row_number() OVER (ORDER BY s.id) AS ordinal
  FROM vi_source_base s JOIN vi_company_base c ON c.id = s.company_id
  WHERE c.code = '01698.HK'
)
UPDATE vi_source_base s SET code = '01698.HK-' || lpad(n.ordinal::text, greatest(3, length(n.ordinal::text)), '0')
FROM numbered n WHERE n.id = s.id AND s.code IS NULL;

SELECT setval('vi_tme_source_number_seq', greatest(
  (SELECT coalesce(max(split_part(code, '-', 2)::bigint), 0) FROM vi_source_base WHERE code LIKE '01698.HK-%'),
  (SELECT CASE WHEN is_called THEN last_value ELSE 0 END FROM vi_tme_source_number_seq),
  1
), EXISTS (SELECT 1 FROM vi_source_base WHERE code LIKE '01698.HK-%')
   OR (SELECT is_called FROM vi_tme_source_number_seq));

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
CREATE TRIGGER vi_source_number_assign BEFORE INSERT OR UPDATE OF company_id, code ON vi_source_base
  FOR EACH ROW EXECUTE FUNCTION vi_assign_tme_source_number();

-- vi_source 与 vi_metric_value 已由 03_ui.sql / 02_calc.sql 按 spec.py 生成，无需重建。

COMMIT;
