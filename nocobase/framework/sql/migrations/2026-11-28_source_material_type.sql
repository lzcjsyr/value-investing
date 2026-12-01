BEGIN;
ALTER TABLE vi_source_base ADD COLUMN IF NOT EXISTS material_type text
  CHECK (material_type IN ('财报', '公告', '电话会回放', '会议纪要', '研究报告', '统计数据', '行情数据', '方法文献', '其他资料'));
COMMENT ON COLUMN vi_source_base.material_type IS '资料类型：按材料本身归类';
CREATE OR REPLACE VIEW vi_source AS
SELECT b.id, b.title, b.source_type, b.publisher, b.publish_date, b.url,
       b.reliability, b.verify_status, b.retrieved_on, b.summary, b.limitations,
       b.company_id, b.updated_at, b.source_category, b.reliability_grade, b.material_type
FROM vi_source_base b
WHERE b.source_type IS DISTINCT FROM '研究推导';

UPDATE vi_source_base s
SET material_type = CASE
  WHEN s.source_type = '官方业绩交流' THEN '电话会回放'
  WHEN s.source_type = '第三方纪要' OR s.title LIKE '券商组织的行业专家与业内交流纪要%' THEN '会议纪要'
  WHEN s.source_type = '临时公告' OR s.title LIKE '%业绩公告%' THEN '公告'
  WHEN s.source_type = '定期报告' OR s.title LIKE '%三大报表%' THEN '财报'
  WHEN s.title LIKE '%K 线%' THEN '行情数据'
  WHEN s.title LIKE '%历史年度数据口径%' THEN '方法文献'
  WHEN s.title LIKE '行业竞争资料%' THEN '统计数据'
  ELSE '研究报告'
END
FROM vi_company_base c
WHERE s.company_id = c.id AND c.code = '01698.HK'
  AND s.source_type IS DISTINCT FROM '研究推导' AND s.material_type IS NULL;
COMMIT;
