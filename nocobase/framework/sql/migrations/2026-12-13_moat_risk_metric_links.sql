-- 2026-12-13 Phase 4.2：为非伪壁垒补挂跟踪指标、为重大／重要风险补挂预警指标
-- 口径：
--   1) 只挂接库内已有的 vi_metric_base，不新建指标、不写入任何数值。
--   2) 指标选择依据各条壁垒 monitoring（跟踪什么）与各条风险 monitoring（【预警信号】与持续跟踪）。
--   3) 挂接前逐条校验：指标代码存在、归属公司与壁垒／风险一致（或为全局指标）。
--   4) 指标自身的数据是否已入库不在本次范围：部分「报表计算」类指标目前没有观察值，按缺口另行报告。
BEGIN;

CREATE TEMP TABLE tmp_ml (moat_id bigint, metric_code text) ON COMMIT DROP;
INSERT INTO tmp_ml (moat_id, metric_code) VALUES
-- 长江电力（company_id 1）
-- M1 梯级电站开发权与坝址：ROE 与同业中位数、实现售电价、维持性资本开支、发电量
(284, '600900.SH-T004'), (284, '600900.SH-T002'), (284, '600900.SH-D003'), (284, '600900.SH-D015'), (284, '600900.SH-D001'),
-- M2 零燃料成本与折旧到期后的成本优势：折旧摊销、财务费用、资本开支
(285, '600900.SH-D010'), (285, '600900.SH-D011'), (285, '600900.SH-D015'),
-- M3 六库联合调度：发电量、三峡水库水位
(286, '600900.SH-D001'), (286, 'SX.LEVEL'),
-- M4 央企信用与低成本融资：财务费用、带息负债、10 年国债收益率（融资成本基准）
(287, '600900.SH-D011'), (287, '600900.SH-D018'), (287, 'CGB10Y.CCDC'),
-- M8 抽水蓄能的资源储备与先发优势：资本开支（在建项目投入进度）
(291, '600900.SH-D015'),
-- 太阳纸业（company_id 2）
-- M1 自制浆与林浆纸一体化：毛利率领先同业中位数、吨营业成本、浆价与胶版纸价
(247, '002078.SZ-T008'), (247, '002078.SZ-T010'), (247, 'SP.SHFE.SINA'), (247, 'OP.SHFE.SINA'), (247, 'SP.SPOT.100PPI'),
-- M2 热电联产与能源成本：吨营业成本、吨毛利
(248, '002078.SZ-T010'), (248, '002078.SZ-T011'),
-- M3 老挝林地与低成本木片：吨营业成本、浆纸销量
(249, '002078.SZ-T010'), (249, '002078.SZ-D005'),
-- M4 项目执行与组织能力：营业收入、浆纸销量、吨收入、吨毛利
(250, '002078.SZ-D001'), (250, '002078.SZ-D005'), (250, '002078.SZ-T009'), (250, '002078.SZ-T011'),
-- M5 高端箱板纸的产品优势：吨收入、吨毛利
(251, '002078.SZ-T009'), (251, '002078.SZ-T011'),
-- 中国建筑（company_id 7）
-- M1 央企信用与低成本资金：建筑新签占全国比重、新签合同总额、建筑业务新签、应收与合同资产占收入比、房建新开工、全国建筑业总产值、建筑业 PMI、全国房地产新开工
(269, '601668.SH-D025'), (269, '601668.SH-D022'), (269, '601668.SH-D007'), (269, '601668.SH-T005'),
(269, '601668.SH-D024'), (269, 'NBS.CONSTRUCTION.OUTPUT'), (269, 'NBS.PMI.CONSTRUCTION'), (269, 'NBS.RE.NEWSTART'),
-- M2 规模、研发与总承包能力：地产业务毛利率、同业毛利率中位数、新签合同总额
(270, '601668.SH-D026'), (270, '601668.SH-T001'), (270, '601668.SH-D022'),
-- M3 中海地产的拿地纪律、成本与品牌：地产业务毛利率、地产合约销售额
(271, '601668.SH-D026'), (271, '601668.SH-D023'),
-- M4 选项目与成本管控：地产业务毛利率、同业毛利率中位数、应收与合同资产占收入比
(272, '601668.SH-D026'), (272, '601668.SH-T001'), (272, '601668.SH-T005'),
-- 腾讯音乐（company_id 11）
-- M2 头部华语曲库与长期授权关系：会员收入、在线音乐付费用户、ARPPU
(410, '01698.HK-D003'), (410, '01698.HK-D009'), (410, '01698.HK-D010'),
-- M4 腾讯生态流量与低获客成本：销售费用率、经营费用率、在线音乐月活
(412, '01698.HK-D041'), (412, '01698.HK-D040'), (412, '01698.HK-D011'),
-- 小米集团（company_id 21）
-- M1 生态用户与互联网变现：全球月活、互联网服务收入、互联网服务毛利率、互联网服务经营利润（分摊）
(292, '01810.HK-D023'), (292, '01810.HK-D006'), (292, '01810.HK-D011'), (292, '01810.HK-D040'),
-- M2 成本效率与性价比定价：手机毛利率、手机 ASP、生态营业费用率、手机出货量、传音毛利率（对照）
(293, '01810.HK-D009'), (293, '01810.HK-D015'), (293, '01810.HK-D037'), (293, '01810.HK-D012'), (293, '01810.HK-T005'),
-- M3 自有新零售渠道：销售及分销费用率、手机出货量、手机 ASP
(294, '01810.HK-D063'), (294, '01810.HK-D012'), (294, '01810.HK-D015'),
-- M4 品牌与创始人号召力：汽车交付量、汽车 ASP、汽车及 AI 分部毛利率与经营损益、同业毛利率（理想／小鹏／零跑／蔚来）
(295, '01810.HK-D016'), (295, '01810.HK-D017'), (295, '01810.HK-D014'), (295, '01810.HK-D018'),
(295, '01810.HK-T001'), (295, '01810.HK-T002'), (295, '01810.HK-T003'), (295, '01810.HK-T004'),
-- M5 汽车量产与供应链组织能力：汽车交付量、汽车及 AI 分部毛利率、汽车 ASP
(296, '01810.HK-D016'), (296, '01810.HK-D014'), (296, '01810.HK-D017'),
-- M6 米家家庭设备网络：AIoT 连接设备数、五件及以上设备用户数、IoT 收入、IoT 毛利率
(297, '01810.HK-D061'), (297, '01810.HK-D062'), (297, '01810.HK-D005'), (297, '01810.HK-D010'),
-- M8 自研芯片与 AI 大模型：其他相关业务收入、其他相关业务毛利率、汽车及 AI 分部经营损益
(299, '01810.HK-D032'), (299, '01810.HK-D060'), (299, '01810.HK-D018');

CREATE TEMP TABLE tmp_rl (risk_id bigint, metric_code text) ON COMMIT DROP;
INSERT INTO tmp_rl (risk_id, metric_code) VALUES
-- 长江电力
-- R3 新增投资回报低于资本成本：资本开支、权益法投资收益、带息负债、现金分红总额
(10, '600900.SH-D015'), (10, '600900.SH-D013'), (10, '600900.SH-D018'), (10, '600900.SH-D021'),
-- R5 税负上升：所得税、利润总额
(12, '600900.SH-D007'), (12, '600900.SH-D006'),
-- R6 更新改造开支吞掉折旧到期释放的现金：折旧摊销、资本开支、经营活动现金流量净额
(13, '600900.SH-D010'), (13, '600900.SH-D015'), (13, '600900.SH-D014'),
-- 太阳纸业
-- R2 新产能爬坡和产品结构转型未达预期：浆纸销量、吨收入、吨毛利
(16, '002078.SZ-D005'), (16, '002078.SZ-T009'), (16, '002078.SZ-T011'),
-- R3 扩产高峰延后，资本开支持续占用现金：资本开支、带息负债、经营活动现金流量净额
(17, '002078.SZ-D015'), (17, '002078.SZ-D018'), (17, '002078.SZ-D014'),
-- R4 扩张后派息率仍未提高：现金分红总额、每股股息、归母净利润
(18, '002078.SZ-D021'), (18, '002078.SZ-D022'), (18, '002078.SZ-D002'),
-- 腾讯音乐
-- R4 喜马拉雅及多元变现的整合回报不足：非订阅音乐收入、社交娱乐及其他收入、毛利率
(26, '01698.HK-D004'), (26, '01698.HK-D005'), (26, '01698.HK-D006'),
-- 小米集团
-- R1 存储涨价后手机毛利率恢复不及预期：手机毛利率、手机 ASP、手机出货量、传音毛利率（对照）、集团毛利率
(28, '01810.HK-D009'), (28, '01810.HK-D015'), (28, '01810.HK-D012'), (28, '01810.HK-T005'), (28, '01810.HK-D007'),
-- R2 汽车交付和稳态利润率低于假设：汽车交付量、汽车 ASP、汽车及 AI 分部毛利率与经营损益、同业毛利率（理想／小鹏／零跑）
(29, '01810.HK-D016'), (29, '01810.HK-D017'), (29, '01810.HK-D014'), (29, '01810.HK-D018'),
(29, '01810.HK-T001'), (29, '01810.HK-T002'), (29, '01810.HK-T003'),
-- R3 AI 直接估值缺少可验证收入支撑：其他相关业务收入、其他相关业务毛利率、汽车及 AI 分部经营损益
(30, '01810.HK-D032'), (30, '01810.HK-D060'), (30, '01810.HK-D018'),
-- R4 生态变现放缓且费用分摊高于预期：AIoT 毛利率（含其他相关业务）、生态营业费用率、互联网服务收入、全球月活
(31, '01810.HK-D035'), (31, '01810.HK-D037'), (31, '01810.HK-D006'), (31, '01810.HK-D023'),
-- R5 账面现金、投资和回购价值无法充分兑现：现金储备、借款、回购、归母净利润
(32, '01810.HK-D024'), (32, '01810.HK-D025'), (32, '01810.HK-D026'), (32, '01810.HK-D046');

-- 写入前校验
DO $$
DECLARE n bigint;
BEGIN
  SELECT count(*) INTO n FROM tmp_ml t WHERE NOT EXISTS (SELECT 1 FROM vi_metric_base m WHERE m.code = t.metric_code);
  IF n > 0 THEN RAISE EXCEPTION 'tmp_ml：% 条指标代码不存在', n; END IF;

  SELECT count(*) INTO n
  FROM tmp_ml t JOIN vi_moat_base mo ON mo.id = t.moat_id JOIN vi_metric_base m ON m.code = t.metric_code
  WHERE m.company_id IS NOT NULL AND m.company_id <> mo.company_id;
  IF n > 0 THEN RAISE EXCEPTION 'tmp_ml：% 条指标归属公司与壁垒不一致', n; END IF;

  SELECT count(*) INTO n FROM tmp_ml t WHERE NOT EXISTS (SELECT 1 FROM vi_moat_base mo WHERE mo.id = t.moat_id AND mo.verdict IS DISTINCT FROM '伪壁垒');
  IF n > 0 THEN RAISE EXCEPTION 'tmp_ml：% 条壁垒不存在或为伪壁垒', n; END IF;

  SELECT count(*) INTO n FROM tmp_rl t WHERE NOT EXISTS (SELECT 1 FROM vi_metric_base m WHERE m.code = t.metric_code);
  IF n > 0 THEN RAISE EXCEPTION 'tmp_rl：% 条指标代码不存在', n; END IF;

  SELECT count(*) INTO n
  FROM tmp_rl t JOIN vi_risk_base r ON r.id = t.risk_id JOIN vi_metric_base m ON m.code = t.metric_code
  WHERE m.company_id IS NOT NULL AND m.company_id <> r.company_id;
  IF n > 0 THEN RAISE EXCEPTION 'tmp_rl：% 条指标归属公司与风险不一致', n; END IF;

  SELECT count(*) INTO n FROM tmp_rl t WHERE NOT EXISTS (SELECT 1 FROM vi_risk_calc rc WHERE rc.id = t.risk_id AND rc.level IN ('重大', '重要'));
  IF n > 0 THEN RAISE EXCEPTION 'tmp_rl：% 条风险不存在或非重大／重要', n; END IF;
END $$;

INSERT INTO vi_lnk_moat_metrics (moat_id, metric_id)
SELECT t.moat_id, m.id FROM tmp_ml t JOIN vi_metric_base m ON m.code = t.metric_code
ON CONFLICT DO NOTHING;

-- vi_lnk_risk_metrics 的 createdAt / updatedAt 没有默认值，须显式写入
INSERT INTO vi_lnk_risk_metrics (risk_id, metric_id, "createdAt", "updatedAt")
SELECT t.risk_id, m.id, now(), now() FROM tmp_rl t JOIN vi_metric_base m ON m.code = t.metric_code
ON CONFLICT DO NOTHING;

-- 变更日志：每条壁垒、每条风险各记一条
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13',
       '壁垒 ' || mo.code || ' 补挂跟踪指标：' || mo.title,
       'vi_lnk_moat_metrics（moat_id ' || mo.id || '）',
       '（无挂接）',
       string_agg(m.code || ' ' || m.name, '；' ORDER BY m.code),
       'Phase 4.2：非伪壁垒缺跟踪指标；按该壁垒 monitoring 所列跟踪项复用库内已有指标挂接',
       'monitoring：' || left(regexp_replace(coalesce(mo.monitoring, '（空）'), E'[\n\r]+', ' / ', 'g'), 160),
       '指标均为库内已有 vi_metric_base；未新建指标、未写入数值；指标归属公司与壁垒一致或为全局指标',
       mo.company_id
FROM tmp_ml t
JOIN vi_moat_base mo ON mo.id = t.moat_id
JOIN vi_metric_base m ON m.code = t.metric_code
GROUP BY mo.id, mo.code, mo.title, mo.monitoring, mo.company_id
ORDER BY mo.company_id, mo.id;

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13',
       '风险 ' || r.code || ' 补挂预警指标：' || r.title,
       'vi_lnk_risk_metrics（risk_id ' || r.id || '）',
       '（无挂接）',
       string_agg(m.code || ' ' || m.name, '；' ORDER BY m.code),
       'Phase 4.2：重大／重要风险缺预警指标；按该风险 monitoring 的【预警信号】与持续跟踪项复用库内已有指标挂接',
       'monitoring：' || left(regexp_replace(coalesce(r.monitoring, '（空）'), E'[\n\r]+', ' / ', 'g'), 160),
       '指标均为库内已有 vi_metric_base；未新建指标、未写入数值；指标归属公司与风险一致或为全局指标',
       r.company_id
FROM tmp_rl t
JOIN vi_risk_base r ON r.id = t.risk_id
JOIN vi_metric_base m ON m.code = t.metric_code
GROUP BY r.id, r.code, r.title, r.monitoring, r.company_id
ORDER BY r.company_id, r.id;

COMMIT;
