-- 2026-12-13 观察出处补挂与备注推导句清理
-- 背景：迁移 2 清零价格回填孤儿行后，库内仍有 3,358 条观察既无 doc_id 也无 raw_capture_id（48 个指标）。
-- 本轮处理：
--   1) 新增 12 条来源：长江电力 2024 年年度报告、5 份发电量完成情况公告、太阳纸业 2018 年年度报告、
--      东方财富 F10 主营构成（中国建筑分行业毛利率），以及 4 条数据平台来源（新浪财报／国家统计局／生意社／新浪期货）。
--   2) 3,336 条观察挂接来源行（22 条长江电力口径占位空值行按用户决定保持不挂）。
--   3) 清理观察与指标备注里的推导句（“解读：来水…”“…说明…”）与元备注。
--   4) 太阳纸业 2018 年浆纸销量改挂 2018 年年度报告（原备注引用卖方研报转引，按严格口径不作出处）。
BEGIN;

-- 1) 新增来源（编号由触发器按公司前缀顺序分配：600900.SH-S045—S050、002078.SZ-S038、601668.SH-S052、GLOBAL-S011—S014）
INSERT INTO vi_source_base (company_id, title, publisher, publish_date, url, classification, verify_status, summary, notes)
SELECT v.company_id, v.title, v.publisher, v.publish_date, v.url, v.classification, v.verify_status, v.summary, v.notes
FROM (VALUES
  (1, 1::bigint, '长江电力 2024 年年度报告', '中国长江电力股份有限公司（三峡集团官网）', DATE '2025-04-30',
   'https://www.ctg.com.cn/cypc/attachDir/2025/05/2025050612554995408.pdf', '财报', '已读原文',
   '2024 年境内水电发电量 29,590,412 万千瓦时（同比 +7.11%）、上网电量 29,428,666 万千瓦时、上网电价 285.52 元/兆瓦时。',
   '2026-12-13 登记：上交所披露日 2025-04-30，本条为公司官网（三峡集团站点）年报 PDF 全文（262 页）。用于 600900.SH-D003 实现售电价 2024 年观察（285.52 元/兆瓦时）与 2023 年观察（由年报“同比增加 4.24 元/兆瓦时”推算：285.52−4.24＝281.28）。'),
  (2, 1::bigint, '长江电力 2024 年第一季度发电量完成情况公告（公告编号 2024-012）', '中国长江电力股份有限公司／上海证券报', DATE '2024-04-09',
   'https://paper.cnstock.com/html/2024-04/09/content_1895654.htm', '公司公告', '已读原文',
   '2024 年第一季度境内所属六座梯级电站总发电量约 527.47 亿千瓦时，较上年同期减少 5.13%；乌东德水库来水偏枯 7.71%、三峡水库来水偏枯 4.14%。',
   '2026-12-13 登记：上海证券报刊载的公告全文；公告日期 2024-04-08。用于 600900.SH-D001 2024Q1 观察。'),
  (3, 1::bigint, '长江电力 2024 年半年度发电量完成情况公告', '中国长江电力股份有限公司／上海证券交易所', DATE '2024-07-05',
   'https://www.sse.com.cn/disclosure/listedinfo/announcement/c/new/2024-07-05/600900_20240705_7XK3.pdf', '公司公告', '已读原文',
   '2024 年上半年境内所属六座梯级电站总发电量约 1,206.18 亿千瓦时（同比 +16.86%），其中第二季度 678.71 亿千瓦时（+42.54%）；乌东德水库来水偏丰 11.40%、三峡水库来水偏丰 19.67%。',
   '2026-12-13 登记：上交所公告 PDF；公告日期 2024-07-04。用于 600900.SH-D001 2024 年第二季度单季观察。'),
  (4, 1::bigint, '长江电力 2024 年三季度发电量完成情况公告', '中国长江电力股份有限公司／上海证券交易所', DATE '2024-10-12',
   'http://www.sse.com.cn/disclosure/listedinfo/announcement/c/new/2024-10-12/600900_20241012_MEJE.pdf', '公司公告', '已读原文',
   '2024 年前三季度境内所属六座梯级电站总发电量约 2,358.14 亿千瓦时（同比 +15.97%），其中第三季度 1,151.96 亿千瓦时（+15.05%）。',
   '2026-12-13 登记：上交所公告 PDF；公告日期 2024-10-11。用于 600900.SH-D001 2024 年第三季度单季观察。'),
  (5, 1::bigint, '长江电力 2025 年第一季度发电量完成情况公告', '中国长江电力股份有限公司／上海证券交易所', DATE '2025-04-08',
   'https://www.sse.com.cn/disclosure/listedinfo/announcement/c/new/2025-04-08/600900_20250408_2YK6.pdf', '公司公告', '已读原文',
   '2025 年第一季度境内所属六座梯级电站总发电量约 576.79 亿千瓦时（同比 +9.35%）；乌东德水库来水偏丰 12.50%、三峡水库来水偏丰 11.56%。',
   '2026-12-13 登记：上交所公告 PDF。用于 600900.SH-D001 2025Q1 观察。'),
  (6, 1::bigint, '长江电力 2025 年半年度发电量完成情况公告（公告编号 2025-031）', '中国长江电力股份有限公司／上海证券交易所', DATE '2025-07-10',
   'http://www.sse.com.cn/disclosure/listedinfo/announcement/c/new/2025-07-10/600900_20250710_RQXA.pdf', '公司公告', '已读原文',
   '2025 年上半年境内所属六座梯级电站总发电量约 1,266.56 亿千瓦时（同比 +5.01%），其中第二季度 689.77 亿千瓦时（+1.63%）；乌东德水库来水偏丰 9.01%、三峡水库来水偏枯 8.39%。',
   '2026-12-13 登记：上交所公告 PDF；公告日期 2025-07-09。用于 600900.SH-D001 2025 年上半年累计观察（库内 1,266.6 为四舍五入）。'),
  (7, 2::bigint, '太阳纸业 2018 年年度报告', '山东太阳纸业股份有限公司／深圳证券交易所', DATE '2019-04-16',
   'http://disc.static.szse.cn:80/download/disc/disk01/finalpage/2019-04-16/2a1d7fdd-7e7c-40a6-891f-4df6af8d3250.PDF', '财报', '已读原文',
   '2018 年主营业务分行业产销量：纸制品销售量 297 万吨（2017 年 279）、生产量 300 万吨、库存量 13 万吨；浆销售量 103 万吨（2017 年 81）、生产量 108 万吨、库存量 11 万吨。2018 年营业收入 217.68 亿元（+15.21%）、归母净利润 22.38 亿元（+10.54%）。',
   '2026-12-13 登记：深交所年报 PDF 全文。用于 002078.SZ-D005 浆纸销量 2018 年观察（纸制品 297＋浆 103＝400 万吨）；原备注引用的卖方研报转引不再作为出处。'),
  (8, 7::bigint, '东方财富 F10 主营构成：中国建筑分行业毛利率（房地产开发与投资）', '东方财富', NULL::date,
   'https://emweb.securities.eastmoney.com', '财报', '待核验',
   '中国建筑 2021—2025 年年报及 2022—2025 年半年报“主营业务分行业”房地产开发与投资毛利率：2021 年 21.07%、2022H1 20.99%、2022 年 18.97%、2023H1 18.10%、2024H1 19.41%、2024 年 17.28%、2025H1 15.96%。',
   '2026-12-13 登记：东方财富 F10“主营构成”页（PC_HSF10/BusinessAnalysis）。数值取自平台对定期报告的整理，尚未逐期与年报／半年报原文核对，状态“待核验”；已与报告原文核对的期间（2023 年、2025 年、2026H1）仍挂各自的报告来源。'),
  (9, NULL::bigint, '新浪财经 A 股财报（akshare stock_financial_report_sina）', '新浪财经（akshare stock_financial_report_sina）', NULL::date,
   NULL::text, '财报', '待核验',
   'A 股上市公司利润表与资产负债表主要科目（营业收入、营业成本、归母净利润、归母权益、负债合计、资产总计等），供跟踪脚本计算同业毛利率、ROE、资产负债率、应收账款周转等。',
   '2026-12-13 登记：数据平台取数，底层为新浪财经财报页面；各指标口径见 vi_metric_base.source_name。数值未逐期与年报原文核对，状态“待核验”；南网储能 2025 年毛利率 50.82%、上海建工 10.31% 已单独与年报复核一致（见 2026-12-13_peer_gross_margin_recheck.sql）。'),
  (10, NULL::bigint, '国家统计局：建筑业与房地产宏观指标（akshare macro_china_nbs_nation）', '国家统计局（akshare macro_china_nbs_nation）', NULL::date,
   NULL::text, '行业资料', '待核验',
   '建筑业商务活动指数、建筑业总产值、全国房地产开发投资、全国房地产新开工施工面积等月度／季度序列。',
   '2026-12-13 登记：数据平台取数，底层为国家统计局数据库；同比按上年同期累计值计算（见指标 source_name）。数值未逐期与统计局发布稿核对，状态“待核验”。'),
  (11, NULL::bigint, '生意社：纸浆现货价（山东地区漂白针叶浆，akshare futures_spot_price_daily）', '生意社（akshare futures_spot_price_daily）', NULL::date,
   NULL::text, '行情', '待核验',
   '山东地区漂白针叶浆现货价日度序列（2024-11-01 至 2026-11-04，486 条）。',
   '2026-12-13 登记：数据平台取数；数值未逐日与生意社页面核对，状态“待核验”。'),
  (12, NULL::bigint, '新浪财经期货行情：SP0／OP0 连续合约（akshare futures_main_sina）', '新浪财经（akshare futures_main_sina）', NULL::date,
   NULL::text, '行情', '待核验',
   '纸浆期货 SP0 连续（2018-11-27 起）与胶版印刷纸期货 OP0 连续（2025-09-10 起）日收盘价序列。',
   '2026-12-13 登记：2026-10-22 以前为跟踪脚本按 akshare 补的日收盘价，之后为采集器（vi_collector_base id 5、12）从新浪行情接口采集；历史值未逐日复核，状态“待核验”。')
) AS v(seq, company_id, title, publisher, publish_date, url, classification, verify_status, summary, notes)
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.title = v.title)
ORDER BY v.seq;

-- 2) 挂接规则（指标 + 可选日期 → 来源；src_code 为既有来源，src_title 为本轮新增来源）
CREATE TEMP TABLE tmp_obs_link (
  grp text,
  metric_code text,
  obs_date date,
  src_code text,
  src_title text
) ON COMMIT DROP;

INSERT INTO tmp_obs_link (grp, metric_code, obs_date, src_code, src_title) VALUES
('G1a','002078.SZ-T001',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1a','002078.SZ-T002',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1a','002078.SZ-T003',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1a','002078.SZ-T004',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1a','002078.SZ-T005',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1a','002078.SZ-T006',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1a','002078.SZ-T007',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1a','002078.SZ-T008',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1a','002078.SZ-T009',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1a','002078.SZ-T010',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1a','002078.SZ-T011',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1b','01810.HK-T005',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1c','600900.SH-T001',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1c','600900.SH-T002',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1c','600900.SH-T003',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1c','600900.SH-T004',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1c','600900.SH-T005',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1d','601668.SH-T001',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1d','601668.SH-T002',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1d','601668.SH-T003',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1d','601668.SH-T004',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G1d','601668.SH-T005',NULL,NULL,'新浪财经 A 股财报（akshare stock_financial_report_sina）'),
('G2','01810.HK-T001',NULL,'01810.HK-S015',NULL),
('G2','01810.HK-T002',NULL,'01810.HK-S015',NULL),
('G2','01810.HK-T003',NULL,'01810.HK-S015',NULL),
('G2','01810.HK-T004',NULL,'01810.HK-S015',NULL),
('G3','NBS.CONSTRUCTION.OUTPUT',NULL,NULL,'国家统计局：建筑业与房地产宏观指标（akshare macro_china_nbs_nation）'),
('G3','NBS.PMI.CONSTRUCTION',NULL,NULL,'国家统计局：建筑业与房地产宏观指标（akshare macro_china_nbs_nation）'),
('G3','NBS.RE.INVEST',NULL,NULL,'国家统计局：建筑业与房地产宏观指标（akshare macro_china_nbs_nation）'),
('G3','NBS.RE.NEWSTART',NULL,NULL,'国家统计局：建筑业与房地产宏观指标（akshare macro_china_nbs_nation）'),
('G4','SP.SPOT.100PPI',NULL,NULL,'生意社：纸浆现货价（山东地区漂白针叶浆，akshare futures_spot_price_daily）'),
('G5','SP.SHFE.SINA',NULL,NULL,'新浪财经期货行情：SP0／OP0 连续合约（akshare futures_main_sina）'),
('G5','OP.SHFE.SINA',NULL,NULL,'新浪财经期货行情：SP0／OP0 连续合约（akshare futures_main_sina）'),
('G6','01810.HK-D063',NULL,'01810.HK-S015',NULL),
('G7','600900.SH-D001',DATE '2024-03-31',NULL,'长江电力 2024 年第一季度发电量完成情况公告（公告编号 2024-012）'),
('G7','600900.SH-D001',DATE '2024-06-30',NULL,'长江电力 2024 年半年度发电量完成情况公告'),
('G7','600900.SH-D001',DATE '2024-09-30',NULL,'长江电力 2024 年三季度发电量完成情况公告'),
('G7','600900.SH-D001',DATE '2025-03-31',NULL,'长江电力 2025 年第一季度发电量完成情况公告'),
('G7','600900.SH-D001',DATE '2025-06-30',NULL,'长江电力 2025 年半年度发电量完成情况公告（公告编号 2025-031）'),
('G8','600900.SH-D003',DATE '2023-12-31',NULL,'长江电力 2024 年年度报告'),
('G8','600900.SH-D003',DATE '2024-12-31',NULL,'长江电力 2024 年年度报告'),
('G8','600900.SH-D003',DATE '2025-12-31','600900.SH-S001',NULL),
('G9','601668.SH-D025',DATE '2024-12-31','601668.SH-S020',NULL),
('G9','601668.SH-D025',DATE '2025-12-31','601668.SH-S020',NULL),
('G10','601668.SH-D026',NULL,NULL,'东方财富 F10 主营构成：中国建筑分行业毛利率（房地产开发与投资）'),
('G11','601668.SH-D027',NULL,'601668.SH-S014',NULL),
('G12','601668.SH-D028',NULL,'601668.SH-S009',NULL),
('G13','002078.SZ-D005',DATE '2018-12-31',NULL,'太阳纸业 2018 年年度报告');

-- 规则完整性：每条规则必须能解析到唯一来源与唯一指标
DO $$
DECLARE v_bad int;
BEGIN
  SELECT count(*) INTO v_bad
  FROM tmp_obs_link t
  WHERE (SELECT count(*) FROM vi_source_base s
         WHERE (t.src_code IS NOT NULL AND s.code = t.src_code)
            OR (t.src_title IS NOT NULL AND s.title = t.src_title)) <> 1
     OR (SELECT count(*) FROM vi_metric_base m WHERE m.code = t.metric_code) <> 1;
  IF v_bad > 0 THEN
    RAISE EXCEPTION 'tmp_obs_link 有 % 条规则未能解析到唯一来源或唯一指标', v_bad;
  END IF;
END $$;

-- 挂接前计数（供变更日志使用）
CREATE TEMP TABLE tmp_counts ON COMMIT DROP AS
SELECT t.grp, count(*) AS n
FROM tmp_obs_link t
JOIN vi_metric_base m ON m.code = t.metric_code
JOIN vi_observation_base o ON o.metric_id = m.id
  AND o.doc_id IS NULL AND o.raw_capture_id IS NULL
  AND (t.obs_date IS NULL OR o.obs_date = t.obs_date)
GROUP BY t.grp;

-- 3) 挂接
UPDATE vi_observation_base o
SET doc_id = s.id
FROM tmp_obs_link t
JOIN vi_metric_base m ON m.code = t.metric_code
JOIN vi_source_base s
  ON s.id = (SELECT id FROM vi_source_base s2
             WHERE (t.src_code IS NOT NULL AND s2.code = t.src_code)
                OR (t.src_title IS NOT NULL AND s2.title = t.src_title))
WHERE o.metric_id = m.id
  AND o.doc_id IS NULL AND o.raw_capture_id IS NULL
  AND (t.obs_date IS NULL OR o.obs_date = t.obs_date);

-- 挂接完整性：规则覆盖范围内不应再有既无 doc_id 也无 raw_capture_id 的观察
DO $$
DECLARE v_left int;
BEGIN
  SELECT count(*) INTO v_left
  FROM tmp_obs_link t
  JOIN vi_metric_base m ON m.code = t.metric_code
  JOIN vi_observation_base o ON o.metric_id = m.id
    AND o.doc_id IS NULL AND o.raw_capture_id IS NULL
    AND (t.obs_date IS NULL OR o.obs_date = t.obs_date);
  IF v_left > 0 THEN
    RAISE EXCEPTION '挂接后仍有 % 条观察无出处', v_left;
  END IF;
END $$;

-- 4) 太阳纸业 2018 年浆纸销量备注改为年报原文口径
UPDATE vi_observation_base o
SET summary = '纸制品 297 万吨＋浆 103 万吨（2018 年年度报告“主营业务分行业情况”：纸制品销售量 297、生产量 300；浆销售量 103、生产量 108；2017 年 279＋81）。2026-12-13 已对年报原文核对。'
FROM vi_metric_base m
WHERE m.id = o.metric_id AND m.code = '002078.SZ-D005' AND o.obs_date = DATE '2018-12-31';

-- 5) 清理观察备注里的推导句
UPDATE vi_observation_base
SET summary = regexp_replace(summary, E'\n解读：.*$', '')
WHERE summary LIKE E'%\n解读：%';

-- 2024 年三行发电量观察的备注改为公告原文数字（原备注只有“来水偏枯／偏丰”的概括）
UPDATE vi_observation_base o
SET summary = '2024 年第一季度总发电量约 527.47 亿千瓦时（同比 −5.13%）；乌东德水库来水偏枯 7.71%、三峡水库来水偏枯 4.14%。'
FROM vi_metric_base m
WHERE m.id = o.metric_id AND m.code = '600900.SH-D001' AND o.obs_date = DATE '2024-03-31';

UPDATE vi_observation_base o
SET summary = '2024 年上半年总发电量约 1,206.18 亿千瓦时（同比 +16.86%），其中第二季度 678.71 亿千瓦时（+42.54%）；乌东德水库来水偏丰 11.40%、三峡水库来水偏丰 19.67%。'
FROM vi_metric_base m
WHERE m.id = o.metric_id AND m.code = '600900.SH-D001' AND o.obs_date = DATE '2024-06-30';

UPDATE vi_observation_base o
SET summary = '2024 年前三季度总发电量约 2,358.14 亿千瓦时（同比 +15.97%），其中第三季度 1,151.96 亿千瓦时（+15.05%）。'
FROM vi_metric_base m
WHERE m.id = o.metric_id AND m.code = '600900.SH-D001' AND o.obs_date = DATE '2024-09-30';

-- 6) 清理指标备注里的推导句与元备注
UPDATE vi_metric_base SET notes = '太阳纸业毛利率 − 七家 A 股造纸同业毛利率的中位数（同一报告期、同一口径）。' WHERE code = '002078.SZ-T008';
UPDATE vi_metric_base SET notes = '网易云音乐；与腾讯音乐同期同口径毛利率对照。' WHERE code = '01698.HK-T001';
UPDATE vi_metric_base SET notes = '网易云音乐；与腾讯音乐同期同口径经营利润率对照。' WHERE code = '01698.HK-T002';
UPDATE vi_metric_base SET notes = '与小米“汽车及AI分部毛利率”同期对照。' WHERE code = '01810.HK-T001';
UPDATE vi_metric_base SET notes = '与小米“汽车及AI分部毛利率”同期对照。' WHERE code = '01810.HK-T002';
UPDATE vi_metric_base SET notes = '与小米“汽车及AI分部毛利率”同期对照。' WHERE code = '01810.HK-T003';
UPDATE vi_metric_base SET notes = '与小米“汽车及AI分部毛利率”同期对照。' WHERE code = '01810.HK-T004';
UPDATE vi_metric_base SET notes = '跟踪用途：看同比；对应检验：M1、J-WC、J-IMP。' WHERE code = '601668.SH-D018';
UPDATE vi_metric_base SET notes = '与公司“房屋建筑新开工面积”对照。' WHERE code = 'NBS.RE.NEWSTART';
UPDATE vi_metric_base SET notes = '与期货价之差＝基差。只代表针叶浆。' WHERE code = 'SP.SPOT.100PPI';

-- 7) 变更日志
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13', v.title, v.target, v.old_value, v.new_value, v.reason, v.basis, v.verification, v.company_id
FROM (VALUES
  ('新增来源：长江电力 2024 年年度报告与 5 份发电量完成情况公告', 'vi_source_base（600900.SH-S045—S050）', '无',
   '新增 6 条来源：2024 年年度报告；2024Q1（2024-012）、2024 半年度、2024 三季度、2025Q1、2025 半年度（2025-031）发电量完成情况公告',
   '观察出处补挂需要报告类来源行；此前库内只有 2023／2025 年报与 2023—2026 年各期发电量公告',
   '公司年报与上交所／上海证券报刊载的公告原文',
   '公告数字与库内观察一致：2024Q1 527.47、2024Q2 单季 678.71、2024Q3 单季 1,151.96、2025Q1 576.79、2025H1 1,266.56（库内 1,266.6）；2024 年上网电价 285.52 元/兆瓦时',
   1::bigint),
  ('新增来源：太阳纸业 2018 年年度报告', 'vi_source_base（002078.SZ-S038）', '无',
   '新增 1 条来源：深交所年报 PDF 全文',
   '2018 年浆纸销量观察的出处原为卖方研报转引年报，按严格口径不作出处，改挂年报原文',
   '深交所年报 PDF“主营业务分行业情况”',
   '纸制品销售量 297 万吨、浆销售量 103 万吨，合计 400 万吨与库内观察一致',
   2::bigint),
  ('新增来源：东方财富 F10 主营构成（中国建筑分行业毛利率）', 'vi_source_base（601668.SH-S052）', '无',
   '新增 1 条来源，状态“待核验”',
   '601668.SH-D026 七条观察的出处为东方财富主营构成，库内无对应来源行',
   '东方财富 F10 主营构成页',
   '平台数值尚未逐期与年报／半年报原文核对，状态“待核验”',
   7::bigint),
  ('新增来源：数据平台取数 4 条（新浪财报／国家统计局／生意社／新浪期货）', 'vi_source_base（GLOBAL-S011—S014）', '无',
   '新增 4 条来源，状态均为“待核验”',
   '跟踪脚本按 akshare 取数的观察此前没有来源行',
   'akshare 接口：stock_financial_report_sina、macro_china_nbs_nation、futures_spot_price_daily、futures_main_sina',
   '数值未逐期与底层页面核对，状态“待核验”',
   NULL::bigint),
  ('观察挂接来源：太阳纸业同业与吨均指标 T001—T011', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 GLOBAL-S011（新浪财经 A 股财报）',
   '出处补挂',
   '指标 source_name 记录的取数口径',
   '见 tmp_counts 计数',
   2::bigint),
  ('观察挂接来源：传音控股同业毛利率 T005', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 GLOBAL-S011（新浪财经 A 股财报）',
   '出处补挂',
   '指标 source_name 记录的取数口径',
   '见 tmp_counts 计数',
   21::bigint),
  ('观察挂接来源：长江电力同业指标 T001—T005', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 GLOBAL-S011（新浪财经 A 股财报）',
   '出处补挂',
   '指标 source_name 记录的取数口径',
   '见 tmp_counts 计数',
   1::bigint),
  ('观察挂接来源：中国建筑同业指标 T001—T005', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 GLOBAL-S011（新浪财经 A 股财报）',
   '出处补挂',
   '指标 source_name 记录的取数口径',
   '见 tmp_counts 计数',
   7::bigint),
  ('观察挂接来源：小米同业毛利率 T001—T004', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 01810.HK-S015（东方财富港股格式三大报表）',
   '出处补挂',
   '指标 source_name 记录的取数口径',
   '见 tmp_counts 计数',
   21::bigint),
  ('观察挂接来源：国家统计局宏观指标 4 项', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 GLOBAL-S012（国家统计局 akshare 取数）',
   '出处补挂',
   '指标 source_name 记录的取数口径',
   '见 tmp_counts 计数',
   NULL::bigint),
  ('观察挂接来源：纸浆现货价', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 GLOBAL-S013（生意社 akshare 取数）',
   '出处补挂',
   '指标 source_name 记录的取数口径',
   '见 tmp_counts 计数',
   NULL::bigint),
  ('观察挂接来源：纸浆与胶版印刷纸期货连续合约历史观察', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 GLOBAL-S014（新浪财经期货行情 akshare 取数）',
   '出处补挂；有采集记录的观察不改',
   '指标 source_name 记录的取数口径',
   '见 tmp_counts 计数',
   NULL::bigint),
  ('观察挂接来源：小米销售及分销费用率 D063', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 01810.HK-S015（东方财富港股格式三大报表）',
   '出处补挂',
   '指标 source_name：利润表计算（vi_fin_stmt_base）',
   '见 tmp_counts 计数',
   21::bigint),
  ('观察挂接来源：长江电力发电量 D001（2024Q1—2025H1 五期）', 'vi_observation_base.doc_id', 'doc_id 为空',
   '按期挂接 600900.SH-S046—S050（发电量完成情况公告）',
   '出处补挂',
   '各期发电量完成情况公告',
   '五期数值与公告一致；2025H1 库内 1,266.6 为公告 1,266.56 的四舍五入',
   1::bigint),
  ('观察挂接来源：长江电力实现售电价 D003（2023—2025）', 'vi_observation_base.doc_id', 'doc_id 为空',
   '2023、2024 年挂接 600900.SH-S045（2024 年年度报告），2025 年挂接 600900.SH-S001（2025 年年度报告）',
   '出处补挂',
   '长江电力 2024 年年度报告、2025 年年度报告',
   '2024 年 285.52 元/兆瓦时与年报一致；2023 年 281.28 由年报“同比增加 4.24 元/兆瓦时”推算',
   1::bigint),
  ('观察挂接来源：中国建筑新签占比 D025', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 601668.SH-S020（中国建筑业协会 2025 年建筑业发展统计分析）',
   '出处补挂',
   '中国建筑业协会统计分析',
   '2025 年 13.2%＝41,510÷315,327 亿元；2024 年 12.2% 由 2025 年公司 +1.7%、全国 −5.51% 反推',
   7::bigint),
  ('观察挂接来源：中国建筑地产业务毛利率 D026', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 601668.SH-S052（东方财富 F10 主营构成）',
   '出处补挂',
   '东方财富 F10 主营构成“按行业分类：房地产开发与投资”',
   '来源状态“待核验”：平台数值未逐期与报告原文核对',
   7::bigint),
  ('观察挂接来源：中国建筑每股现金分红 D027', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 601668.SH-S014（东方财富数据中心历年分红实施方案）',
   '出处补挂',
   '东方财富数据中心历年分红实施方案',
   '2023 年 0.27145、2024 年 0.2715、2025 年 0.2718 元',
   7::bigint),
  ('观察挂接来源：中国建筑清收政府逾期债权 D028', 'vi_observation_base.doc_id', 'doc_id 为空',
   '挂接 601668.SH-S009（2026 年半年度业绩说明会问答）',
   '出处补挂',
   '中国建筑 2026 年半年度业绩说明会问答（2026-08-31）',
   '2026 年上半年清收政府逾期债权超 800 亿元',
   7::bigint),
  ('太阳纸业 2018 年浆纸销量改挂年报原文', 'vi_observation_base（002078.SZ-D005，2018-12-31）', '摘要：纸制品 297 万吨＋浆 103 万吨（中国银河证券研报转引公司 2018 年年报产销量表；三级来源，待与年报原文核对）',
   '挂接 002078.SZ-S038；摘要改为年报“主营业务分行业情况”口径',
   '卖方研报转引不作出处；已取得年报原文',
   '太阳纸业 2018 年年度报告',
   '纸制品销售量 297、浆销售量 103，合计 400 万吨',
   2::bigint),
  ('长江电力发电量观察备注去除推导句', 'vi_observation_base.summary（600900.SH-D001，11 条）', '备注末行“解读：来水偏枯／偏丰／正常”',
   '删除推导句；2024Q1／2024Q2／2024Q3 三条改为公告原文数字',
   '研究推导不是事实',
   '各期发电量完成情况公告与定期报告',
   '删除 11 行“解读：…”；三条备注改为公告数字',
   1::bigint),
  ('指标备注去除推导句与元备注', 'vi_metric_base.notes（10 个指标）', '“…说明…”“说明里写…”“公司跌幅小于全国，说明份额在提升”等',
   '只保留口径定义与对照对象',
   '研究推导不是事实',
   '指标口径见 source_name',
   '002078.SZ-T008、01698.HK-T001／T002、01810.HK-T001—T004、601668.SH-D018、NBS.RE.NEWSTART、SP.SPOT.100PPI',
   NULL::bigint)
) AS v(title, target, old_value, new_value, reason, basis, verification, company_id);

COMMIT;
