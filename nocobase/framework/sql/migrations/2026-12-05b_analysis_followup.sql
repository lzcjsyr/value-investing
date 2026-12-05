-- Follow 2026-12-05_analysis_boundaries.sql for upgraded research databases.
\set ON_ERROR_STOP on
BEGIN;

DO $$
DECLARE
  definition text := pg_get_viewdef('vi_check'::regclass);
  return_test constant text := '[(](g(?:_[0-9]+)?)[.]ronic > m[.]h[)]';
  guarded_test constant text :=
    '[(][(]g(?:_[0-9]+)?[.]revenue_plan IS NOT NULL[)] OR [(]COALESCE[(]g(?:_[0-9]+)?[.]growth, [(]0[)]::double precision[)] > [(]0[)]::double precision[)][)] AND ' || return_test;
  guard_count integer := regexp_count(definition, guarded_test);
BEGIN
  -- Restrict the change to the two G04 predicates and keep other deployed checks intact.
  IF strpos(definition, 'mo.business_id') = 0 OR regexp_count(definition, return_test) <> 2
      OR guard_count NOT IN (0, 2) THEN
    RAISE EXCEPTION 'Unexpected G04 definition; check the analysis boundaries migration';
  END IF;

  IF guard_count = 0 THEN
    definition := regexp_replace(definition, return_test,
      '((\1.revenue_plan IS NOT NULL OR coalesce(\1.growth, 0) > 0) AND \1.ronic > m.h)', 'g');
  END IF;
  definition := replace(definition, '没有高于门槛的新增投资回报：增长不创造价值（保守默认）',
    '暂无采用高于门槛 RONIC 的增长假设');
  EXECUTE 'CREATE OR REPLACE VIEW vi_check AS ' || definition;
END $$;

UPDATE vi_moat_base m
SET business_id = research.id
FROM vi_company_base c
JOIN vi_business_base research ON research.company_id = c.id AND research.code = 'E1'
JOIN vi_business_base segment ON segment.company_id = c.id AND segment.code = 'S1'
WHERE c.code = '01810.HK' AND m.company_id = c.id AND m.code = 'M7'
  AND m.business_id = segment.id;

COMMENT ON COLUMN vi_business_base.research_market IS '竞争市场：填写后可在商业模式和产业与竞争按该业务查看';

COMMIT;
