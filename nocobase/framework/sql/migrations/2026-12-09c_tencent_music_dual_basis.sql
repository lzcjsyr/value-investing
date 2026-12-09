-- 腾讯音乐（01698.HK，business_id = 34）第一层双轨证据示范梳理。
-- 先运行 2026-12-09b_unified_qual_quant_basis.sql 与 nocobase/backup.sh。
-- 全部按库内实际 id 关联，ON CONFLICT DO NOTHING 保证幂等；不引入库外数字。
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;

DO $tme$
DECLARE
  company bigint;
BEGIN
  SELECT id INTO STRICT company FROM vi_company_base WHERE code = '01698.HK';

  -- ---------------------------------------------------------------- 4.1 产业链节点消歧命名
  -- 两条「流量与发现渠道」按参与方拆开，避免同名环节在页面上无法区分。
  UPDATE vi_value_chain_base SET name = '短视频发现渠道'
  WHERE id = 577 AND company_id = company AND participant LIKE '抖音%';
  UPDATE vi_value_chain_base SET name = '腾讯生态与预装渠道'
  WHERE id = 578 AND company_id = company AND participant LIKE '腾讯生态%';

  -- ---------------------------------------------------------------- 4.1 节点补挂定性依据
  INSERT INTO vi_lnk_value_chain_qual_basis (value_chain_id, fact_id)
  SELECT n.id, f.id
  FROM (VALUES
    (574, '01698.HK-F004'), (574, '01698.HK-F023'),
    (577, '01698.HK-F011'),
    (748, '01698.HK-F020'), (748, '01698.HK-F034'),
    (575, '01698.HK-F002'), (575, '01698.HK-F027'), (575, '01698.HK-F034'),
    (576, '01698.HK-F034')
  ) AS v(node_id, fact_code)
  JOIN vi_value_chain_base n ON n.id = v.node_id AND n.company_id = company
  JOIN vi_fact_base f ON f.company_id = company AND f.code = v.fact_code
  ON CONFLICT DO NOTHING;

  -- ---------------------------------------------------------------- 4.1 节点挂载定量依据
  INSERT INTO vi_lnk_value_chain_quant_basis (value_chain_id, metric_id)
  SELECT n.id, m.id
  FROM (VALUES
    -- 574 版权授权：版权分成与自制音乐占比直接落入营业成本与毛利率
    (574, '01698.HK-D006'), (574, '01698.HK-D020'),
    -- 577 短视频发现渠道：抖音热歌冷启动与「抖汽互通」导流的直接定量结果
    (577, '01698.HK-D016'),
    -- 578 腾讯生态与预装渠道：生态引流压低销售费用率并托底月活
    (578, '01698.HK-D041'), (578, '01698.HK-D011'),
    -- 748 本环节：格局、竞争烈度与盈利水平的中外同业对照
    (748, '01698.HK-D001'), (748, '01698.HK-D006'), (748, '01698.HK-D038'),
    (748, '01698.HK-D011'), (748, '01698.HK-D016'),
    (748, '01698.HK-T001'), (748, '01698.HK-T003'),
    -- 575 付费会员：会员收入＝付费用户 × ARPPU，叠加喜马拉雅并表口径
    (575, '01698.HK-D003'), (575, '01698.HK-D009'), (575, '01698.HK-D010'),
    -- 576 广告投放：广告收入归入非订阅音乐（营销及消费服务）口径
    (576, '01698.HK-D004'),
    -- 582 演出与票务：演出、周边为非订阅音乐高增速核心驱动
    (582, '01698.HK-D004'),
    -- 583 版权与合规：直播与社交娱乐合规整改对该收入板块的定量冲击
    (583, '01698.HK-D005')
  ) AS v(node_id, metric_code)
  JOIN vi_value_chain_base n ON n.id = v.node_id AND n.company_id = company
  JOIN vi_metric_base m ON m.code = v.metric_code
  ON CONFLICT DO NOTHING;

  -- ---------------------------------------------------------------- 4.2 关键企业挂载定量依据
  INSERT INTO vi_lnk_entity_quant_basis (entity_id, metric_id)
  SELECT e.id, m.id
  FROM (VALUES
    (402, '01698.HK-T001'), (402, '01698.HK-T002'),   -- 网易云音乐
    (403, '01698.HK-D016'),                           -- 汽水音乐
    (405, '01698.HK-D016'),                           -- 抖音
    (406, '01698.HK-T003'), (406, '01698.HK-T004')    -- Spotify
    -- 404 番茄音乐、407 AI 音乐生成平台无对应定量指标，纯走定性依据。
  ) AS v(entity_id, metric_code)
  JOIN vi_entity_base e ON e.id = v.entity_id AND e.company_id = company
  JOIN vi_metric_base m ON m.code = v.metric_code
  ON CONFLICT DO NOTHING;

  -- ---------------------------------------------------------------- 4.3 风险分析补齐定量依据
  INSERT INTO vi_lnk_risk_quant_basis (risk_id, metric_id)
  SELECT r.id, m.id
  FROM (VALUES
    -- R1 免费音乐分流
    (23, '01698.HK-D016'), (23, '01698.HK-D010'), (23, '01698.HK-D011'),
    -- R2 曲库与上游议价优势收窄
    (24, '01698.HK-D006'), (24, '01698.HK-T001'), (24, '01698.HK-T003'),
    -- R3 利润和超额现金未按预期回到股东
    (25, '01698.HK-D034'), (25, '01698.HK-D013'), (25, '01698.HK-D014'),
    -- R4 喜马拉雅及多元变现整合回报不足
    (26, '01698.HK-D004'), (26, '01698.HK-D003'),
    -- R5 外部持股与汇率导致港股估值波动
    (27, '01698.HK-D017'), (27, 'HKDCNY')
  ) AS v(risk_id, metric_code)
  JOIN vi_risk_base r ON r.id = v.risk_id AND r.company_id = company
  JOIN vi_metric_base m ON m.code = v.metric_code
  ON CONFLICT DO NOTHING;
END
$tme$;

-- ---------------------------------------------------------------- 4.2 关键企业行内期次补全
-- 迁移已按原 as_of 补过年份；此处把混期卡片细化到腾讯音乐的实际披露期次。
UPDATE vi_entity_base SET key_metrics =
  '月活（2026Q2）：2.21 亿人' || E'\n' ||
  '付费率（2026Q2）：31.2%' || E'\n' ||
  '价格（2026Q2）：黑胶 VIP 约 18 元/月；学生会员、88VIP 更低' || E'\n' ||
  '毛利率（2026H1）：37.2%' || E'\n' ||
  '增速（2026H1）：3.4%'
WHERE id = 402 AND company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');

UPDATE vi_entity_base SET key_metrics =
  '月活（2026Q2）：7.77 亿人' || E'\n' ||
  '付费率（2026Q2）：38.6%' || E'\n' ||
  '价格（2026Q2）：美国约 11.99 美元/月'
WHERE id = 406 AND company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');

COMMIT;
