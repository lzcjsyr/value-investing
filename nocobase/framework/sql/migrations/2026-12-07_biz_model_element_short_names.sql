-- 2026-12-07 商业模式要素统一为 4 字标准名称（单一真相源 spec.CANVAS）
BEGIN;
ALTER TABLE vi_biz_model_base DROP CONSTRAINT IF EXISTS vi_biz_model_element_check;

UPDATE vi_biz_model_base
SET element = CASE element
  WHEN '客户与产品价值' THEN '产品价值'
  WHEN '获客、交付与留存' THEN '获客交付'
  WHEN '收入与盈利公式' THEN '盈利公式'
  WHEN '成本结构与单位经济学' THEN '成本结构'
  WHEN '资本投入与现金循环' THEN '资本循环'
  ELSE element
END;

ALTER TABLE vi_biz_model_base ADD CONSTRAINT vi_biz_model_element_check
  CHECK (element IS NOT NULL AND element IN ('产品价值','获客交付','盈利公式','成本结构','资本循环'));
COMMIT;
