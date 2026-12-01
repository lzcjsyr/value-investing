BEGIN;

ALTER TABLE vi_source_base
  ADD COLUMN IF NOT EXISTS source_category text
    CHECK (source_category IN ('公司发布', '公共机构发布', '第三方发布')),
  ADD COLUMN IF NOT EXISTS reliability_grade text
    CHECK (reliability_grade IN ('一级·高可信', '二级·有条件采信', '三级·参考线索'));

COMMENT ON COLUMN vi_source_base.source_category IS '来源类别：按对材料负责的发布方归类';
COMMENT ON COLUMN vi_source_base.reliability_grade IS '可靠性：按发布责任、采集方法、口径及其对所引事实的支撑分级';
COMMENT ON COLUMN vi_source_base.reliability IS '旧版来源分级，仅供历史记录回查';

CREATE OR REPLACE VIEW vi_source AS
SELECT b.id, b.title, b.source_type, b.publisher, b.publish_date, b.url,
       b.reliability, b.verify_status, b.retrieved_on, b.summary, b.limitations,
       b.company_id, b.updated_at, b.source_category, b.reliability_grade
FROM vi_source_base b
WHERE b.source_type IS DISTINCT FROM '研究推导';

WITH classified AS (
  SELECT s.id,
    CASE WHEN s.reliability = '一级·法定披露' THEN '公司发布'
         WHEN s.reliability = '二级·官方统计' THEN '公共机构发布'
         ELSE '第三方发布' END AS category,
    CASE WHEN s.reliability IN ('一级·法定披露', '二级·官方统计') THEN '一级·高可信'
         WHEN s.publisher IN ('东方财富', '腾讯财经', '东方财富（akshare）、20-F')
           OR s.title LIKE '腾讯音乐港股收盘价：腾讯 K 线%'
           OR s.title = '2026 年第二季度业绩电话会纪要（2026-08-11）'
           THEN '二级·有条件采信'
         ELSE '三级·参考线索' END AS grade
  FROM vi_source_base s
  JOIN vi_company_base c ON c.id = s.company_id AND c.code = '01698.HK'
  WHERE s.source_type IS DISTINCT FROM '研究推导'
)
UPDATE vi_source_base s
SET source_category = coalesce(s.source_category, x.category),
    reliability_grade = coalesce(s.reliability_grade, x.grade)
FROM classified x
WHERE s.id = x.id AND (s.source_category IS NULL OR s.reliability_grade IS NULL);

UPDATE vi_source_base s
SET source_type = '第三方纪要'
FROM vi_company_base c
WHERE s.company_id = c.id AND c.code = '01698.HK'
  AND s.title = '2026 年第二季度业绩电话会纪要（2026-08-11）'
  AND s.source_type = '数据库取数';

INSERT INTO vi_source_base
  (company_id, title, source_type, publisher, publish_date, url, verify_status,
   summary, limitations, source_category, reliability_grade)
SELECT c.id, '2026 年第二季度业绩电话会（官方回放）', '官方业绩交流', '腾讯音乐娱乐集团',
       DATE '2026-08-11', 'https://ir.tencentmusic.com/Events?item=45', '仅定位入口',
       '公司投资者关系网站提供业绩电话会回放入口，可据此核对管理层原话。',
       '管理层展望属于当时的预期。业绩数字以正式披露为准。',
       '公司发布', '二级·有条件采信'
FROM vi_company_base c
WHERE c.code = '01698.HK'
  AND NOT EXISTS (
    SELECT 1 FROM vi_source_base s WHERE s.company_id = c.id
      AND s.title = '2026 年第二季度业绩电话会（官方回放）'
  );

COMMIT;
