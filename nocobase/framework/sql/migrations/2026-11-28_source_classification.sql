-- 2026-12-03c/d 已把来源精简为 classification + notes：source_category、reliability_grade、
-- source_type、limitations 均不在新库结构中，原来的分级回填与视图重建不再需要。
-- 本迁移只保留仍需要的数据补录：腾讯音乐 2026 年第二季度业绩电话会官方回放入口。
BEGIN;
LOCK TABLE vi_source_base IN SHARE ROW EXCLUSIVE MODE;

INSERT INTO vi_source_base
  (company_id, title, publisher, publish_date, url, classification, verify_status, summary, notes)
SELECT c.id, '2026 年第二季度业绩电话会（官方回放）', '腾讯音乐娱乐集团',
       DATE '2026-08-11', 'https://ir.tencentmusic.com/Events?item=45', '业绩交流', '仅定位入口',
       '公司投资者关系网站提供业绩电话会回放入口，可据此核对管理层原话。',
       '管理层展望属于当时的预期。业绩数字以正式披露为准。'
FROM vi_company_base c
WHERE c.code = '01698.HK'
  AND NOT EXISTS (
    SELECT 1 FROM vi_source_base s WHERE s.company_id = c.id
      AND s.title = '2026 年第二季度业绩电话会（官方回放）'
  );

COMMIT;
