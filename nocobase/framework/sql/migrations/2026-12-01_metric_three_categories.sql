-- 定量指标类别收敛为三类：宏观、经营、财务（2026-12-01）
-- 归并规则与原页面映射一致：行情/利率/汇率/商品→宏观；水文/其他→经营；财务不变。
-- 同步：vi_disclosed_category() 只输出三类；category 加 CHECK；注释更新。
-- 两个库都要执行：nocobase（研究主库）、vi_workbench（工作台库）。
-- 幂等：可重复执行。

BEGIN;

UPDATE vi_metric_base SET category = CASE category
  WHEN '行情' THEN '宏观'
  WHEN '利率' THEN '宏观'
  WHEN '汇率' THEN '宏观'
  WHEN '商品' THEN '宏观'
  WHEN '水文' THEN '经营'
  WHEN '其他' THEN '经营'
  ELSE category END
WHERE category IN ('行情', '利率', '汇率', '商品', '水文', '其他');

-- 与原函数唯一差别：ELSE 分支由 '其他' 改为 '经营'（其余分支不动）
CREATE OR REPLACE FUNCTION vi_disclosed_category(p_item text) RETURNS text LANGUAGE sql IMMUTABLE AS $$
SELECT CASE WHEN p_item = ANY(ARRAY['AIoT平台连接设备数（不含手机和平板）', '全球月活跃用户', '全球月活跃用户（12 月）', '单个付费用户月均收入（ARPPU）', '发电量', '在线音乐付费用户', '在线音乐月活跃用户', '地产合约销售额', '建筑业务新签合同额', '建筑新签占全国比重', '房屋建筑新开工面积', '清收政府逾期债权', '实现售电价', '拥有五件及以上AIoT设备的用户数', '新签合同总额', '智能手机ASP', '智能手机出货量', '汽车ASP', '汽车交付量', '浆纸销量（管理层口径）', '竞品月活：汽水音乐']) THEN '经营'
            WHEN p_item ~ '收入|利润|毛利|费用|开支|损益|现金|负债|借款|应收|应付|减值|回购|股息|收益' THEN '财务'
            ELSE '经营' END
$$;

ALTER TABLE vi_metric_base DROP CONSTRAINT IF EXISTS vi_metric_base_category_check;
ALTER TABLE vi_metric_base
  ADD CONSTRAINT vi_metric_base_category_check CHECK (category IN ('宏观', '经营', '财务'));

COMMENT ON COLUMN vi_metric_base.category IS '类别：业务驱动选经营，收入/利润/现金及分部财务选财务；合同额、合约销售额仍是业务。宏观包括行情、汇率和利率等。（仅三类：宏观、经营、财务）';

COMMIT;
