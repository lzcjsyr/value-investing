-- Phase 4.2（B）产业链节点挂接量化依据（quant_basis）
-- 范围：长江电力（1）、太阳纸业（2）、中国建筑（7）、小米集团（21）四家全部产业链节点
-- 规则：按节点 key_scale 逐条对照 vi_metric_base 现有指标挂接；key_scale 为空且无明确对应指标的节点不挂
-- 不新建指标、不改 key_scale、不写入任何研究推导

BEGIN;

INSERT INTO vi_lnk_value_chain_quant_basis (value_chain_id, metric_id, "createdAt", "updatedAt")
SELECT v.nid, m.id, now(), now()
FROM (VALUES
  -- 长江电力 376 上游·来水与调度
  (376, 'SX.INFLOW.WIND'), (376, 'XJB.INFLOW.WIND'), (376, 'SX.LEVEL'), (376, 'SX.LEVEL.WIND'), (376, '600900.SH-D001'),
  -- 长江电力 377 上游·设备与工程
  (377, '600900.SH-D015'),
  -- 长江电力 378 下游·电网购电
  (378, '600900.SH-D001'), (378, '600900.SH-D003'),
  -- 长江电力 379 下游·受电市场
  (379, '600900.SH-D003'), (379, '600900.SH-D004'),
  -- 长江电力 383 监管·电价与税费
  (383, '600900.SH-D005'), (383, '600900.SH-D006'),
  -- 长江电力 384 互补方·抽蓄与外送
  (384, '600900.SH-D015'),
  -- 长江电力 745 本环节·大型梯级水电发电
  (745, '600900.SH-D001'), (745, '600900.SH-D003'), (745, '600900.SH-D004'), (745, '600900.SH-D006'),
  (745, '600900.SH-D008'), (745, '600900.SH-D021'), (745, '600900.SH-D022'),
  (745, '600900.SH-T001'), (745, '600900.SH-T002'), (745, '600900.SH-T004'),

  -- 太阳纸业 386 上游·商品木浆
  (386, '002078.SZ-D006'), (386, '002078.SZ-T010'),
  -- 太阳纸业 387 上游·林地木片
  (387, '002078.SZ-T010'), (387, '002078.SZ-T011'),
  -- 太阳纸业 389 上游·能源化工
  (389, '002078.SZ-T010'), (389, '002078.SZ-T011'),
  -- 太阳纸业 390 下游·包装纸
  (390, '002078.SZ-D001'), (390, '002078.SZ-D005'),
  -- 太阳纸业 391 下游·文化纸
  (391, '002078.SZ-D001'), (391, '002078.SZ-D003'),
  -- 太阳纸业 392 下游·浆品客户
  (392, '002078.SZ-D001'),
  -- 太阳纸业 396 监管·碳排与税制
  (396, '002078.SZ-D008'),
  -- 太阳纸业 746 本环节·林浆纸一体化制造
  (746, '002078.SZ-D001'), (746, '002078.SZ-D002'), (746, '002078.SZ-D003'), (746, '002078.SZ-D005'),
  (746, '002078.SZ-T008'), (746, '002078.SZ-T009'), (746, '002078.SZ-T010'), (746, '002078.SZ-T011'),

  -- 中国建筑 398 上游·分包与劳务
  (398, '601668.SH-D029'),
  -- 中国建筑 399 上游·建材与构件
  (399, '601668.SH-D029'),
  -- 中国建筑 400 下游·政企工程
  (400, '601668.SH-D022'), (400, '601668.SH-D018'),
  -- 中国建筑 401 下游·住宅总包
  (401, '601668.SH-D007'),
  -- 中国建筑 402 下游·产业工程
  (402, '601668.SH-D007'),
  -- 中国建筑 403 下游·商品住宅
  (403, '601668.SH-D023'), (403, '601668.SH-D026'),
  -- 中国建筑 407 监管·考核与化债
  (407, '601668.SH-D028'),
  -- 中国建筑 747 本环节·大型建筑总包与地产开发
  (747, '601668.SH-D001'), (747, '601668.SH-D002'), (747, '601668.SH-D021'), (747, '601668.SH-D022'),
  (747, '601668.SH-D025'), (747, '601668.SH-D016'), (747, '601668.SH-T001'), (747, '601668.SH-T002'),

  -- 小米 431 上游·存储芯片
  (431, '01810.HK-D009'), (431, '01810.HK-D015'),
  -- 小米 432 上游·手机处理器
  (432, '01810.HK-D009'), (432, '01810.HK-D015'),
  -- 小米 433 上游·动力电池
  (433, '01810.HK-D014'), (433, '01810.HK-D017'),
  -- 小米 435 下游·终端消费者
  (435, '01810.HK-D012'), (435, '01810.HK-D015'),
  -- 小米 436 互补方·应用与广告
  (436, '01810.HK-D006'), (436, '01810.HK-D011'),
  -- 小米 622 下游·渠道与交付（汽车）
  (622, '01810.HK-D016'), (622, '01810.HK-D017'),
  -- 小米 623 下游·购车用户
  (623, '01810.HK-D016'),
  -- 小米 749 本环节·智能手机与 AIoT 整机
  (749, '01810.HK-D002'), (749, '01810.HK-D004'), (749, '01810.HK-D005'), (749, '01810.HK-D012'),
  (749, '01810.HK-D008'), (749, '01810.HK-T005'),
  -- 小米 750 本环节·智能电动汽车整车
  (750, '01810.HK-D003'), (750, '01810.HK-D016'), (750, '01810.HK-D017'), (750, '01810.HK-D014'),
  (750, '01810.HK-D018'), (750, '01810.HK-T001'), (750, '01810.HK-T002'), (750, '01810.HK-T003'), (750, '01810.HK-T004'),
  -- 小米 751 本环节·大模型、自研芯片与具身智能
  (751, '01810.HK-D013')
) AS v(nid, mcode)
JOIN vi_metric_base m ON m.code = v.mcode
WHERE NOT EXISTS (
  SELECT 1 FROM vi_lnk_value_chain_quant_basis l
  WHERE l.value_chain_id = v.nid AND l.metric_id = m.id
);

-- ============================================================
-- 变更日志
-- ============================================================

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 产业链节点挂接量化依据', 'vi_lnk_value_chain_quant_basis 节点 376/377/378/379/383/384/745',
'（无）', '按节点 key_scale 挂接 23 条指标链接', 'Phase 4.2：产业链节点挂 quant_basis',
'vi_metric_base 现有指标（公司披露／报表计算／年报／自动采集／手工整理）', '逐节点对照 key_scale 核验', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 产业链节点挂接量化依据');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 产业链节点挂接量化依据', 'vi_lnk_value_chain_quant_basis 节点 386/387/389/390/391/392/396/746',
'（无）', '按节点 key_scale 挂接 20 条指标链接', 'Phase 4.2：产业链节点挂 quant_basis',
'vi_metric_base 现有指标（公司披露／报表计算／年报／手工整理）', '逐节点对照 key_scale 核验', 2
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 产业链节点挂接量化依据');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 产业链节点挂接量化依据', 'vi_lnk_value_chain_quant_basis 节点 398/399/400/401/402/403/407/747',
'（无）', '按节点 key_scale 挂接 17 条指标链接', 'Phase 4.2：产业链节点挂 quant_basis',
'vi_metric_base 现有指标（公司披露／报表计算／年报／手工整理）', '逐节点对照 key_scale 核验', 7
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 产业链节点挂接量化依据');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米集团 产业链节点挂接量化依据', 'vi_lnk_value_chain_quant_basis 节点 431/432/433/435/436/622/623/749/750/751',
'（无）', '按节点 key_scale 挂接 29 条指标链接', 'Phase 4.2：产业链节点挂 quant_basis',
'vi_metric_base 现有指标（公司披露／报表计算／年报／手工整理）', '逐节点对照 key_scale 核验', 21
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米集团 产业链节点挂接量化依据');

COMMIT;
