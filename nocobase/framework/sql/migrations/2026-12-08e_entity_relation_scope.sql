-- Run with psql after nocobase/backup.sh.
-- 横向对象必须填关系：CHECK 遇到 NULL 结果会放行，因此显式要求 relation IS NOT NULL。
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;

DO $$
BEGIN
  IF to_regclass('public.vi_entity_base') IS NULL THEN
    RAISE EXCEPTION 'vi_entity_base 不存在，请先执行 2026-12-08d_entity_and_chain_link.sql';
  END IF;
  ALTER TABLE vi_entity_base DROP CONSTRAINT IF EXISTS vi_entity_relation_scope_check;
  ALTER TABLE vi_entity_base ADD CONSTRAINT vi_entity_relation_scope_check CHECK (
    (value_chain_id IS NULL AND relation IS NOT NULL
      AND relation IN ('直接竞争','替代品','潜在进入者','标杆对标'))
    OR
    (value_chain_id IS NOT NULL AND relation IS NULL)
  );
END $$;

COMMIT;
