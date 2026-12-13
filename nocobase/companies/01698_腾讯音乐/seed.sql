BEGIN;

INSERT INTO vi_company_base (code, name, exchange, industry, currency, volume_label, volume_unit, price_label, price_unit, is_default, profile, notes)
VALUES ('01698.HK', '腾讯音乐', '香港联交所（01698）、纽约证券交易所（TME，1 股 ADS＝2 股）', '在线音乐与音频娱乐', '人民币',
        '在线音乐付费用户（第四季度，2026 年起为年末音乐服务付费用户）', '亿人',
        '每付费用户年收入（总收入÷付费用户）', '元/人/年（含订阅、广告、演出、周边与社交娱乐收入）', FALSE, '中国最大的在线音乐与音频娱乐平台：QQ 音乐、酷狗音乐、酷我音乐、全民 K 歌，2026 年 5 月起并入喜马拉雅（长音频）。腾讯控股是控股股东（不同投票权架构）。2025 年收入 329.0 亿元（+15.8%）：在线音乐 267.3 亿元（订阅 176.6、非订阅 90.7，含广告、演出、艺人周边）、社交娱乐 61.8 亿元（直播打赏，持续收缩）；非国际财务报告准则归母净利 95.9 亿元，国际财务报告准则归母 110.6 亿元（含 23.7 亿元一次性收益）。年末在线音乐付费用户 1.274 亿、单个付费用户月均收入 11.9 元。
怎么赚钱：向唱片公司和版权方买曲库（固定保底＋分成），再通过会员订阅（超级会员 2,000 万以上）、广告、演唱会和周边、直播变现。毛利率约 44%，经营费用率约 15%，核心经营利润率约 29%；轻资产，资本开支每年约 12 亿元。账上现金、定期存款和短期投资 442 亿元（2026 年 6 月），另持有 Spotify、环球音乐、华纳音乐、SM 娱乐股权约 191 亿元。
本质：一个有定价权的“版权聚合＋分发”平台，正从“付费用户和单价双升”的订阅成长股，变成多元变现、大比例回购分红的现金流股。价值取决于两件事：字节跳动的汽水音乐、番茄音乐用免费模式分流轻度用户，会不会蔓延到付费核心用户；以及现金和利润有多少真正回到股东手里。', '主要风险：字节系免费音乐（汽水、番茄）与抖音导流；AI 生成音乐削弱版权稀缺性；版权方改变授权模式；监管（独家版权、直播打赏、未成年人）；季度经营指标从 2026 年起停止披露，订阅内生增长难以跟踪；喜马拉雅整合；境内现金汇出境外受外汇与预提税约束（回购在境外，资金靠美元借款与票据衔接）；不同投票权与腾讯控股的利益安排；港元、美元报价与人民币记账之间的汇率。')
ON CONFLICT (code) DO UPDATE SET name = EXCLUDED.name, exchange = EXCLUDED.exchange, industry = EXCLUDED.industry,
  currency = EXCLUDED.currency, volume_label = EXCLUDED.volume_label, volume_unit = EXCLUDED.volume_unit,
  price_label = EXCLUDED.price_label, price_unit = EXCLUDED.price_unit, profile = EXCLUDED.profile, notes = EXCLUDED.notes;

INSERT INTO vi_metric_base (code, name, unit, category, company_id, source_name, frequency, valid_min, valid_max, notes)
VALUES ('01698.HK.PRICE', '腾讯音乐港股收盘价', '港元', '宏观', (SELECT id FROM vi_company_base WHERE code = '01698.HK'), '腾讯行情（自动采集）；2025-10-20—2026-10-22 日线由腾讯 K 线接口一次性补齐（不复权）',
        '交易日', 1, 300, '港元报价。估值比较时按“港元兑人民币”指标折成人民币（公司表的股价汇率指标）。股价只进入对比层，不进入经营假设。')
ON CONFLICT (code) DO UPDATE SET name = EXCLUDED.name, unit = EXCLUDED.unit, category = EXCLUDED.category, company_id = EXCLUDED.company_id,
  source_name = EXCLUDED.source_name, frequency = EXCLUDED.frequency, valid_min = EXCLUDED.valid_min, valid_max = EXCLUDED.valid_max, notes = EXCLUDED.notes;

UPDATE vi_company_base SET price_metric_id = (SELECT id FROM vi_metric_base WHERE code = '01698.HK.PRICE'),
  price_fx_metric_id = (SELECT id FROM vi_metric_base WHERE code = 'HKDCNY') WHERE code = '01698.HK';

INSERT INTO vi_collector_base (name, metric_id, url, parser, parser_param, enabled, max_lag_days, notes)
SELECT '腾讯音乐港股股价（腾讯行情）', (SELECT id FROM vi_metric_base WHERE code = '01698.HK.PRICE'), 'https://qt.gtimg.cn/q=hk01698', 'tencent_quote', 'hk01698', TRUE, 7, '返回 GBK 编码；港股日期格式为 2026/10/22 16:08:42，解析器只取数字。港股收盘约 16:10，之前采集到的是盘中价。'
WHERE NOT EXISTS (SELECT 1 FROM vi_collector_base WHERE name = '腾讯音乐港股股价（腾讯行情）');
UPDATE vi_collector_base SET metric_id = (SELECT id FROM vi_metric_base WHERE code = '01698.HK.PRICE'), url = 'https://qt.gtimg.cn/q=hk01698', parser = 'tencent_quote', parser_param = 'hk01698',
  max_lag_days = 7, notes = '返回 GBK 编码；港股日期格式为 2026/10/22 16:08:42，解析器只取数字。港股收盘约 16:10，之前采集到的是盘中价。' WHERE name = '腾讯音乐港股股价（腾讯行情）';

DELETE FROM vi_governance_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');
DELETE FROM vi_moat_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');
DELETE FROM vi_entity_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');
DELETE FROM vi_value_chain_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');
DELETE FROM vi_biz_model_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');
DELETE FROM vi_issue_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');
DELETE FROM vi_change_log_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');
DELETE FROM vi_judgment_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');
DELETE FROM vi_fact_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');
DELETE FROM vi_observation_base WHERE metric_id IN (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND source_kind = '公司披露');
DELETE FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');
DELETE FROM vi_lnk_risk_metrics WHERE risk_id IN (SELECT id FROM vi_risk_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK'));  -- 风险是更新不是重建，预警指标按 data_layer.json 重写

INSERT INTO vi_source_base (company_id, title, url, verify_status, summary, notes) SELECT (SELECT id FROM vi_company_base WHERE code = '01698.HK'), '腾讯音乐港股收盘价：腾讯 K 线收盘价（港元，不复权）（2025—2026 年历史数据）', 'https://web.ifzq.gtimg.cn/appstock/app/fqkline/get?param=hk01698,day（不复权日线）', '待核验', '历史日线收盘价', '历史补数：腾讯 K 线收盘价（港元，不复权）' WHERE NOT EXISTS (SELECT 1 FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '腾讯音乐港股收盘价：腾讯 K 线收盘价（港元，不复权）（2025—2026 年历史数据）');

INSERT INTO vi_observation_base (metric_id, obs_date, value, doc_id)
SELECT (SELECT id FROM vi_metric_base WHERE code = '01698.HK.PRICE'), v.d, v.x, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '腾讯音乐港股收盘价：腾讯 K 线收盘价（港元，不复权）（2025—2026 年历史数据）')
FROM (VALUES
('2025-10-20'::date, 87.6),
('2025-10-21'::date, 86.7),
('2025-10-22'::date, 87.5),
('2025-10-23'::date, 88.3),
('2025-10-24'::date, 89.7),
('2025-10-27'::date, 89.8),
('2025-10-28'::date, 90.8),
('2025-10-30'::date, 86.8),
('2025-10-31'::date, 86.85),
('2025-11-03'::date, 88.15),
('2025-11-04'::date, 89.8),
('2025-11-05'::date, 87.65),
('2025-11-06'::date, 88.8),
('2025-11-07'::date, 86.5),
('2025-11-10'::date, 85.05),
('2025-11-11'::date, 83.65),
('2025-11-12'::date, 84.65),
('2025-11-13'::date, 75.6),
('2025-11-14'::date, 74.15),
('2025-11-17'::date, 74.3),
('2025-11-18'::date, 72.2),
('2025-11-19'::date, 72.85),
('2025-11-20'::date, 73.6),
('2025-11-21'::date, 69.2),
('2025-11-24'::date, 72.3),
('2025-11-25'::date, 73.5),
('2025-11-26'::date, 71.9),
('2025-11-27'::date, 71.0),
('2025-11-28'::date, 71.3),
('2025-12-01'::date, 71.85),
('2025-12-02'::date, 71.4),
('2025-12-03'::date, 70.8),
('2025-12-04'::date, 72.15),
('2025-12-05'::date, 73.2),
('2025-12-08'::date, 72.9),
('2025-12-09'::date, 72.55),
('2025-12-10'::date, 71.95),
('2025-12-11'::date, 70.25),
('2025-12-12'::date, 71.95),
('2025-12-15'::date, 71.15),
('2025-12-16'::date, 68.7),
('2025-12-17'::date, 69.25),
('2025-12-18'::date, 69.5),
('2025-12-19'::date, 70.55),
('2025-12-22'::date, 69.95),
('2025-12-23'::date, 69.65),
('2025-12-24'::date, 69.15),
('2025-12-29'::date, 69.0),
('2025-12-30'::date, 69.35),
('2025-12-31'::date, 69.0),
('2026-01-02'::date, 69.65),
('2026-01-05'::date, 70.3),
('2026-01-06'::date, 70.95),
('2026-01-07'::date, 67.05),
('2026-01-08'::date, 66.1),
('2026-01-09'::date, 68.7),
('2026-01-12'::date, 68.5),
('2026-01-13'::date, 68.65),
('2026-01-14'::date, 69.15),
('2026-01-15'::date, 67.45),
('2026-01-16'::date, 64.3),
('2026-01-19'::date, 64.35),
('2026-01-20'::date, 64.55),
('2026-01-21'::date, 63.6),
('2026-01-22'::date, 63.25),
('2026-01-23'::date, 63.55),
('2026-01-26'::date, 67.05),
('2026-01-27'::date, 66.05),
('2026-01-28'::date, 68.45),
('2026-01-29'::date, 66.9),
('2026-01-30'::date, 65.5),
('2026-02-02'::date, 64.2),
('2026-02-03'::date, 64.45),
('2026-02-04'::date, 64.5),
('2026-02-05'::date, 63.4),
('2026-02-06'::date, 62.95),
('2026-02-09'::date, 63.65),
('2026-02-10'::date, 63.55),
('2026-02-11'::date, 66.5),
('2026-02-12'::date, 65.0),
('2026-02-13'::date, 59.0),
('2026-02-16'::date, 61.85),
('2026-02-20'::date, 58.45),
('2026-02-23'::date, 60.5),
('2026-02-24'::date, 57.1),
('2026-02-25'::date, 57.7),
('2026-02-26'::date, 55.65),
('2026-02-27'::date, 56.85),
('2026-03-02'::date, 55.7),
('2026-03-03'::date, 55.95),
('2026-03-04'::date, 55.0),
('2026-03-05'::date, 54.4),
('2026-03-06'::date, 54.95),
('2026-03-09'::date, 53.45),
('2026-03-10'::date, 55.4),
('2026-03-11'::date, 54.35),
('2026-03-12'::date, 52.85),
('2026-03-13'::date, 54.1),
('2026-03-16'::date, 56.85),
('2026-03-17'::date, 57.2),
('2026-03-18'::date, 44.72),
('2026-03-19'::date, 41.12),
('2026-03-20'::date, 40.5),
('2026-03-23'::date, 39.22),
('2026-03-24'::date, 39.34),
('2026-03-25'::date, 39.24),
('2026-03-26'::date, 37.82),
('2026-03-27'::date, 38.38),
('2026-03-30'::date, 37.3),
('2026-03-31'::date, 37.18),
('2026-04-01'::date, 36.48),
('2026-04-02'::date, 35.5),
('2026-04-08'::date, 37.36),
('2026-04-09'::date, 36.7),
('2026-04-10'::date, 36.88),
('2026-04-13'::date, 36.78),
('2026-04-14'::date, 37.34),
('2026-04-15'::date, 38.56),
('2026-04-16'::date, 39.78),
('2026-04-17'::date, 39.68),
('2026-04-20'::date, 39.6),
('2026-04-21'::date, 39.76),
('2026-04-22'::date, 38.3),
('2026-04-23'::date, 37.36),
('2026-04-24'::date, 36.84),
('2026-04-27'::date, 36.52),
('2026-04-28'::date, 35.92),
('2026-04-29'::date, 36.58),
('2026-04-30'::date, 35.08),
('2026-05-04'::date, 35.72),
('2026-05-05'::date, 35.86),
('2026-05-06'::date, 36.18),
('2026-05-07'::date, 37.92),
('2026-05-08'::date, 37.4),
('2026-05-11'::date, 36.72),
('2026-05-12'::date, 36.16),
('2026-05-13'::date, 35.28),
('2026-05-14'::date, 34.2),
('2026-05-15'::date, 33.8),
('2026-05-18'::date, 34.24),
('2026-05-19'::date, 35.94),
('2026-05-20'::date, 36.02),
('2026-05-21'::date, 35.12),
('2026-05-22'::date, 35.84),
('2026-05-26'::date, 34.94),
('2026-05-27'::date, 35.22),
('2026-05-28'::date, 34.92),
('2026-05-29'::date, 35.34),
('2026-06-01'::date, 36.14),
('2026-06-02'::date, 38.02),
('2026-06-03'::date, 36.82),
('2026-06-04'::date, 35.26),
('2026-06-05'::date, 35.9),
('2026-06-08'::date, 35.4),
('2026-06-09'::date, 35.44),
('2026-06-10'::date, 35.36),
('2026-06-11'::date, 35.66),
('2026-06-12'::date, 36.38),
('2026-06-15'::date, 36.02),
('2026-06-16'::date, 35.34),
('2026-06-17'::date, 34.86),
('2026-06-18'::date, 33.94),
('2026-06-22'::date, 33.72),
('2026-06-23'::date, 32.02),
('2026-06-24'::date, 32.62),
('2026-06-25'::date, 32.18),
('2026-06-26'::date, 31.46),
('2026-06-29'::date, 32.88),
('2026-06-30'::date, 32.88),
('2026-07-02'::date, 33.94),
('2026-07-03'::date, 34.74),
('2026-07-06'::date, 34.9),
('2026-07-07'::date, 34.18),
('2026-07-08'::date, 35.22),
('2026-07-09'::date, 34.76),
('2026-07-10'::date, 35.04),
('2026-07-13'::date, 34.6),
('2026-07-14'::date, 35.0),
('2026-07-15'::date, 34.64),
('2026-07-16'::date, 36.2),
('2026-07-17'::date, 36.58),
('2026-07-20'::date, 36.1),
('2026-07-21'::date, 36.3),
('2026-07-22'::date, 34.98),
('2026-07-23'::date, 35.0),
('2026-07-24'::date, 34.3),
('2026-07-27'::date, 35.46),
('2026-07-28'::date, 36.5),
('2026-07-29'::date, 38.18),
('2026-07-30'::date, 38.74),
('2026-07-31'::date, 38.5),
('2026-08-03'::date, 37.32),
('2026-08-04'::date, 37.74),
('2026-08-05'::date, 37.6),
('2026-08-06'::date, 37.4),
('2026-08-07'::date, 37.38),
('2026-08-10'::date, 37.6),
('2026-08-11'::date, 38.56),
('2026-08-12'::date, 33.72),
('2026-08-13'::date, 32.94),
('2026-08-14'::date, 33.6),
('2026-08-17'::date, 34.4),
('2026-08-18'::date, 34.6),
('2026-08-19'::date, 34.24),
('2026-08-20'::date, 35.14),
('2026-08-21'::date, 34.52),
('2026-08-24'::date, 33.78),
('2026-08-25'::date, 33.74),
('2026-08-26'::date, 34.14),
('2026-08-27'::date, 34.0),
('2026-08-28'::date, 34.12),
('2026-08-31'::date, 33.72),
('2026-09-01'::date, 33.14),
('2026-09-02'::date, 32.78),
('2026-09-03'::date, 32.54),
('2026-09-04'::date, 32.58),
('2026-09-07'::date, 32.24),
('2026-09-08'::date, 32.46),
('2026-09-09'::date, 31.52),
('2026-09-10'::date, 31.2),
('2026-09-11'::date, 30.96),
('2026-09-14'::date, 31.78),
('2026-09-15'::date, 31.68),
('2026-09-16'::date, 31.1),
('2026-09-17'::date, 30.88),
('2026-09-18'::date, 31.1),
('2026-09-21'::date, 30.58),
('2026-09-22'::date, 32.28),
('2026-09-23'::date, 31.98),
('2026-09-24'::date, 32.02),
('2026-09-25'::date, 32.38),
('2026-09-28'::date, 33.1),
('2026-09-29'::date, 32.36),
('2026-09-30'::date, 31.5),
('2026-10-02'::date, 30.94),
('2026-10-05'::date, 30.52),
('2026-10-06'::date, 30.94),
('2026-10-07'::date, 31.1),
('2026-10-08'::date, 30.88),
('2026-10-09'::date, 31.84),
('2026-10-12'::date, 32.84),
('2026-10-13'::date, 33.26),
('2026-10-14'::date, 33.58),
('2026-10-15'::date, 32.8),
('2026-10-16'::date, 34.04),
('2026-10-20'::date, 33.44),
('2026-10-21'::date, 32.94),
('2026-10-22'::date, 32.14)) v(d, x)
WHERE NOT EXISTS (SELECT 1 FROM vi_observation_base o WHERE o.metric_id = (SELECT id FROM vi_metric_base WHERE code = '01698.HK.PRICE') AND o.obs_date = v.d);

UPDATE vi_observation_base SET doc_id = (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '腾讯音乐港股收盘价：腾讯 K 线收盘价（港元，不复权）（2025—2026 年历史数据）') WHERE doc_id IS NULL AND raw_capture_id IS NULL AND metric_id = (SELECT price_metric_id FROM vi_company_base WHERE code = '01698.HK');

INSERT INTO vi_source_base (company_id, title, publisher, publish_date, url, verify_status, summary, notes) VALUES
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '腾讯音乐 2025 年年报', '腾讯音乐', '2026-04-17', 'https://www.hkexnews.hk/', '仅定位入口', '以公允价值计量且其变动计入其他综合收益的金融资产 262.31 亿元，主要是 Spotify 与环球音乐（UMG）股权；第四季度在线音乐付费用户 1.274 亿。', '经岗底斯知识库取得片段（file-id 22997104），全文未下载。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2025 年第四季度及全年未经审计财务业绩公告', '腾讯音乐', '2026-03-17', 'https://ir.tencentmusic.com', '已读原文', '2025 年收入 329.0 亿元（+15.8%）、毛利率 44.2%、经营费用率 14.8%、归母净利 110.6 亿元（含视同处置联营公司收益 23.7 亿元）、非国际财务报告准则归母 95.9 亿元；第四季度付费用户 1.274 亿、月活 5.28 亿（−5.0%）、ARPPU 11.9 元；年末现金、定期存款和短期投资 380.4 亿元；2025 年度股息每股 0.12 美元（约 3.68 亿美元）；自 2026 年起停止披露季度月活、付费用户与 ARPPU，改为每年披露年末付费用户总数。', '经岗底斯取得港交所公告原文（file-id 22121779）。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026 年第二季度未经审计财务业绩公告', '腾讯音乐', '2026-08-11', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', '已读原文', '二季度收入 89.3 亿元（+5.8%）：音乐相关服务 76.1 亿元（会员 47.9、营销及消费类 28.1）、社交娱乐 13.3 亿元（−16.4%）；毛利率 44.2%；归母 24.7 亿元、非国际财务报告准则归母 26.9 亿元；喜马拉雅 5 月 18 日起并表；6 月末现金等合计 442.2 亿元，新增借款 131.4 亿元；二季度回购 4.0 亿美元（4,350 万股 ADS，均价 9.2 美元）。附上半年合并报表与附注（附注 18 股本、23 其他应付、25 业务合并）。', '经岗底斯取得港交所公告原文（file-id 85648742）；中期财务报告全文（含附注）见 SEC 6-K 附件 99.1（链接），2026-10-28 读取附注 18、23、25。“在线音乐服务”自 2026 年起更名为“音乐相关服务”，含长音频。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2025 年第一至第三季度未经审计财务业绩公告', '腾讯音乐', '2025-11-12', 'https://ir.tencentmusic.com', '已读原文', '2024、2025 年各季度收入、毛利、归母与非国际财务报告准则归母净利；月活、付费用户、ARPPU 与订阅收入；2025 年一季度回购 6,450 万美元。', '经岗底斯取得港交所公告原文（file-id 14105277、14027065、13861673）。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2022、2023 年第四季度业绩公告与 2023 年年报（经营指标片段）', '腾讯音乐', '2024-04-19', 'https://www.hkexnews.hk/', '数值已核对', '第四季度在线音乐付费用户：2021 年 7,620 万、2022 年 8,850 万、2023 年 1.067 亿；年均付费用户 2021—2023 年 6,860 万、8,420 万、1.009 亿；订阅收入 73.33、86.99、120.96 亿元。', '经岗底斯知识库检索公告片段（file-id 15751942、14874627、14750511），全文未下载。2019、2020 年未取得。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '截至 2025 年 12 月 31 日止年度的股息公告', '腾讯音乐', '2026-03-17', 'https://www.hkexnews.hk/', '已读原文', '2025 年度现金股息每股 0.12 美元（每股 ADS 0.24 美元），记录日 2026-04-02，派发日 2026-04-20。', '经岗底斯取得港交所公告原文（file-id 22121780）。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '收购喜马拉雅：拟议收购（2025-06-10）与完成收购（2026-05-18）公告', '腾讯音乐', '2026-05-18', 'https://www.hkexnews.hk/', '已读原文', '对价：现金最高 12.6 亿美元，加最多 175,288,891 股 A 类普通股（含新发行股份与股权激励相关股份）；交割后喜马拉雅成为全资附属公司。', '经岗底斯取得港交所公告原文（file-id 25242719；拟议收购公告 14080203 未下载）。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '10 亿美元票据发售的定价与完成公告（2026-09）', '腾讯音乐', '2026-09-11', 'https://www.hkexnews.hk/', '已读原文', '发行 5 亿美元 5.050% 2031 年到期与 5 亿美元 5.650% 2036 年到期优先无抵押票据，净额约 9.919 亿美元，用于一般企业用途，包括境外债务再融资及股份回购。', '经岗底斯取得港交所公告原文（file-id 88112885、92568090）。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '腾讯控股 2026 年中期报告（业务合并附注）', '腾讯控股', '2026-08-25', 'https://www.hkexnews.hk/', '已读原文', '腾讯音乐收购喜马拉雅：总对价约 140 亿元＝现金约 80 亿元＋原持有权益公允价值约 11 亿元＋发行或待发行普通股；可辨认净资产约 48 亿元，商誉约 92 亿元。', '经岗底斯知识库取得腾讯控股中报附注 33 片段（file-id 86814917）；是母公司口径的披露，腾讯音乐自身的购买价分摊未取得。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026 年第二季度业绩电话会纪要（2026-08-11）', '岗底斯（业绩电话会纪要）', '2026-08-11', NULL, '待核验', '竞争主要冲击轻度用户，超级会员受影响有限；已接管微信视频号音乐垂类运营；下半年毛利率同比略降；全年销售与管理费用合理增加、净利率小幅承压、经调整 EBITDA 小幅增长；10 亿美元回购计划将按时完成，正积极准备新一轮回购并探讨不同的股东回报方式。', '由岗底斯整理的纪要或第三方研报，是转述口径；关键数字需以公告核对。（file-id 6376186）'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '摩根大通：2026 年二季度业绩后投资者交流会要点（2026-08-16）及 3 月下调评级报告', '岗底斯（外资研报）', '2026-08-16', NULL, '待核验', '剔除喜马拉雅后会员内生增长可能仅持平；管理层把竞争描述为“曲库成本差异”而非需求变化；毛利率下行阈值约 42%；目标价 36 港元/9 美元（9 倍 2027 年市盈率）；3 月报告：订阅增长不再线性、停披季度指标说明旧的估值框架在弱化，下调至中性。', '由岗底斯整理的纪要或第三方研报，是转述口径；关键数字需以公告核对。（file-id 479558633291124736、424730925432705024）'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '岗底斯：卖方 2026 年中报点评（国信、光大、广发、华泰等）与外资估值', '岗底斯', '2026-10-15', NULL, '待核验', '中报后 2026—2028 年经调整归母净利预测：国信 98.6/111.4/124.3、光大 99/110/119、华泰 98.0/108.3/115.5、广发 2026—2027 年 98/107 亿元；目标价 36（摩根大通）、44.9、46（高盛）、52.4（广发）、61.3 港元（华泰）；摩根士丹利对 2.5% Spotify、2% UMG、0.8% WMG、9.7% SM 娱乐（韩国 SM Entertainment，不是索尼音乐）的持股估值 236 亿元，再打七折。', '卖方预测是非国际财务报告准则口径，比本模型的国际财务报告准则归母净利高约 10 亿元（股权激励与收购摊销）。只作对照。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '行业竞争资料：汽水音乐、番茄音乐用户规模与定价', '岗底斯（行业研报、产业公众号）', '2026-09-16', NULL, '待核验', '汽水音乐 2026 年 7 月月活 1.7 亿、日活 5,969 万，iOS 免费榜稳定前 7；番茄音乐月活 4,553 万；汽水 VIP 8 元/月、SVIP 18 元/月（QQ 音乐 20—40 元）；看 80 秒广告换全天免费；分流主要来自酷狗、酷我的下沉与轻度用户（QuestMobile、EP 平台付费用户数据转述）。', '第三方监测数据口径不一，只看趋势。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '东方财富港股/美股格式三大报表（akshare 取数）', '东方财富', '2026-10-22', 'https://emweb.securities.eastmoney.com/PC_HKF10/', '数值已核对', '历史研究曾引用东方财富港股及美股报表。此条记录保留原摘录的出处。', '现行三大报表从 data/fin_stmt.json 导入，来源为公司官方披露。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '腾讯行情 K 线：腾讯音乐港股日线与港元兑人民币（2025-10—2026-10）', '腾讯财经', '2026-10-22', 'https://web.ifzq.gtimg.cn/appstock/app/fqkline/get?param=hk01698,day', '数值已核对', '港股 248 个交易日不复权收盘价：2025-10-20 87.10 港元 → 2026-10-22 32.14 港元（−63%）；港元兑人民币 0.9163 → 0.8507。', NULL),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '卖方行业研究：在线音乐产业链、版权成本与竞争格局（国信、中金、长江、中信建投等，2024-12—2026-09）', '岗底斯（卖方研报）', '2026-09-07', NULL, '待核验', '国内前五大唱片公司份额约 29%、平台付给版权方约 45%—55%（海外 60%—70%）；腾讯音乐约占市场三分之二；三家音乐平台付费率、ARPPU、毛利率对比（中金 2026-09，2026 年起为估算）；汽水音乐曲库约 5,000 万首、热歌 86% 来自抖音（中信建投 2025-12）；自制音乐播放份额 20%—30%（中金 2025-09）；AI 音乐上传约 40%、播放 1%—3%（中金 2026-07）；版权授权 1—3 年、保底＋分成（招股书，外资研报转引）。', '卖方转引的行业数据口径不一，只用于判断结构与方向；2026 年起腾讯音乐的季度用户数据是卖方估算。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '券商组织的行业专家与业内交流纪要（国信 2025-05、06、11；弘则 2025-06；汽水音乐专题 2026-06；中金业绩会纪要与月度交流）', '岗底斯（会议纪要、网络纪要）', '2026-06-10', NULL, '待核验', '前环球音乐人士等业内交流：腾讯音乐续费率 80% 以上、付费墙比例（两种说法：60%—70% 与 20% 多）、付费上限约 1.5—1.7 亿；汽水音乐对三大唱片“必采”、“抖汽互通”授权、会员渗透率不到 10%、30 日留存约 10%、与酷狗用户重合约 60%；中金：2026 年一季度业绩会（管理层称竞争对手用 AI 生成的盗版内容引流）、喜马拉雅收购附条件批准（五年限制）。', '岗底斯帕米尔专家纪要库无权限，这里是券商组织的交流纪要；专家身份与数据无法独立核实。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '网易云音乐 2026 年中期业绩点评（光大、东财、浦银国际、华兴、中金）', '岗底斯（研报、首席观点）', '2026-08-26', NULL, '待核验', '网易云音乐 2026 年上半年收入 39.59 亿元（+3.4%），会员订阅 26.01 亿元（+5.3%），毛利率 37.2%，销售费用率 7.5%，经调整经营利润 −12%；会员规模增长、学生会员摊薄 ARPPU。', '没有读网易云公告原文。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '研究推导：商业模式、产业链、竞争壁垒、多空辩论与适配度评分（2026-10-22）', '本研究', '2026-10-22', NULL, '待核验', '商业模式画布 9 项、产业链 11 个环节（含五力归类）、6 个竞争对手、9 项候选壁垒（含 4 项伪壁垒）、5 场多空辩论与 8 维适配度评分的推导过程。', '岗底斯观点 PK 三次调用均超时、技能脚本未配置授权，辩论由本研究按正反证据组织，裁决是判断。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '研究推导：2026—2035 年经营与现金桥接假设', '本研究', '2026-10-22', NULL, '待核验', '主营三块的收入与利润率见判断 J-S1、J-S2、J-S3，自由现金见 J-CASH。', '判断成分高，需逐项核验。');

INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id) VALUES
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '流通股约 31.6 亿股（中期报告附注推算）', '治理', '中期报告附注 18：6 月末已发行普通股 33.016 亿股（A 类 16.367、B 类 16.649），其中股份奖励信托持有 0.421 亿股；上半年回购 4,348 万 ADS（0.870 亿股）计入库存股。附注 25：喜马拉雅交割发行 1.538 亿股 A 类股，另有 0.022 亿股在交割一周年发行。桥接：33.016 − 信托 0.421 − 2026 年回购 0.870 − 2025 年末库存股约 0.1—0.2（只披露成本 6.64 亿元，未披露股数）＋待发行 0.022 ≈ 31.5—31.6 亿股；用二季度加权平均基本股数 31.28 亿股倒推期末约 31.6 亿股。每股价值的分母用 31.6 亿股（1 股 ADS＝2 股），未计期权与未归属受限股的摊薄；库存股精确股数待 20-F 核对。', '2026-06-30', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2025 年收入 329.0 亿元（+15.8%），订阅 176.6 亿元', '经营', '2025 年总收入 329.02 亿元：在线音乐服务 267.26 亿元（+22.9%；其中订阅 176.6 亿元 +16.0%、非订阅 90.7 亿元 +39.2%，主要是线下演出、广告、艺人周边）、社交娱乐及其他 61.76 亿元（−7.3%）。', '2025', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '付费用户 1.274 亿、ARPPU 11.9 元，月活连续下滑', '经营', '第四季度在线音乐付费用户：2021 年 7,620 万 → 2022 年 8,850 万 → 2023 年 1.067 亿 → 2024 年 1.210 亿 → 2025 年 1.274 亿（+5.3%，增速逐年放缓）；ARPPU 2022 年 8.9 元 → 2025 年 11.9 元。月活 2024 年四季度 5.56 亿 → 2025 年四季度 5.28 亿（−5.0%）。2026 年起停止披露季度月活、付费用户和 ARPPU，只在年报披露年末付费用户总数。', '2025Q4', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '订阅（会员）收入增速：+26% → +16% → 内生约持平', '经营', '订阅收入同比：2024 年 +25.9%（152.3 亿元）、2025 年 +16.0%（176.6 亿元；四个季度 +16.6%、+17.1%、+17.2%、+13.2%）；2026 年起改称“会员服务”（含长音频）：一季度 45.68 亿元 +6.6%、二季度 47.92 亿元 +8.1%（含喜马拉雅）。摩根大通估算剔除喜马拉雅后二季度会员内生增长约持平。', '2026Q2', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026 年上半年：收入 +6.5%、非国际财务报告准则归母 +5.6%', '财务', '2026 年上半年收入 168.28 亿元（+6.5%）、毛利率 44.5%、归母净利 45.62 亿元（2025 年上半年 67.00 亿元含 23.7 亿元一次性收益）、非国际财务报告准则归母 49.59 亿元（+5.6%）；经营现金流 51.96 亿元（+25%）。', '2026H1', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026 年二季度：喜马拉雅并表 4.07 亿元，社交娱乐 −16%', '经营', '二季度收入 89.33 亿元（+5.8%）：会员 47.92 亿元（+8.1%）、营销及消费类服务 28.13 亿元（+16.2%，演出、周边增长，广告承压）、社交娱乐 13.28 亿元（−16.4%）。喜马拉雅 5 月 18 日起并表，贡献收入 4.07 亿元；广发据此估算其年化收入约 34 亿元、经营利润约 5.4 亿元。', '2026Q2', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '毛利率从 2021 年 30% 升到 2025 年 44%，2026 年下半年同比略降', '经营', '毛利率 2021—2025 年 30.1%、31.0%、35.3%、42.3%、44.2%，2026 年一、二季度 44.9%、44.2%：版权成本优化、订阅占比提升和社交娱乐分成比例下降。线下演出与艺人经纪毛利率低，占比上升会拉低毛利率；管理层预计 2026 年下半年同比略降。', '2025', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '经营费用率从 2021 年 21% 降到 2025 年 15%', '财务', '经营费用率 2021 年 21.4%、2022 年 19.6%、2023 年 18.1%、2024 年 16.5%、2025 年 14.8%，2026 年二季度 14.5%（喜马拉雅并表与无形资产摊销使同比 +0.8pt）。核心经营利润率（毛利−经营费用）2025 年 29.4%。', '2025', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2025 年一次性收益 23.7 亿元（UMG 股权实物分派）', '财务', '2025 年 3 月一家联营公司（腾讯牵头的财团）把所持环球音乐股份实物分派给各股东，腾讯音乐直接取得 UMG 约 2% 股权，并确认视同处置收益 23.7 亿元，计入其他收益。剔除后 2025 年归母净利约 86.9 亿元。', '2025Q1', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '现金等 442 亿元，借款与票据约 165 亿元', '债务', '现金、定期存款和短期投资：2024 年末 375.8 亿元、2025 年末 380.4 亿元、2026 年 3 月末 410.0 亿元、6 月末 442.2 亿元。2026 年 6 月末新增借款 131.39 亿元（非流动 71.42、流动 59.97），应付票据 33.90 亿元、租赁负债 3.55 亿元，带息负债约 168.8 亿元，净现金约 273 亿元。借款与上半年喜马拉雅现金对价、回购同期发生；现金大部分在境内，回购与分红在境外支付。', '2026-06-30', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026 年 9 月发行 10 亿美元票据（5.05%、5.65%）', '债务', '2026 年 9 月发行 5 亿美元 5.050%（2031 年到期）与 5 亿美元 5.650%（2036 年到期）优先无抵押票据，净额约 9.92 亿美元，用于境外债务再融资和股份回购。原有 5 亿美元票据（2030 年到期）仍在；2025 年已偿还 3 亿美元票据（21.31 亿元）。', '2026-09', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '10 亿美元票据发售的定价与完成公告（2026-09）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '喜马拉雅：总对价约 140 亿元，现金约 86 亿元，商誉约 92 亿元', '资本开支', '2026 年 5 月 18 日完成收购喜马拉雅。腾讯音乐中期报告附注 25：总对价约 140 亿元，其中现金约 86 亿元，其余为已发行或待发行股份（交割发行 1.538 亿股 A 类股，一周年再发行 0.022 亿股）；可辨认净资产约 47 亿元、商誉约 92 亿元（不可税前扣除）。现金流量表上半年“业务合并现金净支付”74.15 亿元（现金对价扣除取得的现金，含其他小额收购 0.42 亿元）。附注 23：创始人保证股份负债 3.24 亿元（以股份结算）、少数股东卖出期权负债 4.48 亿元、投资应付款 4.10 亿元。腾讯控股中报口径的“现金约 80 亿元”是母公司视角，与此不同，以腾讯音乐自身披露为准。腾讯音乐 6 月末商誉 297.6 亿元（年初 205.2 亿元）、无形资产 59.0 亿元（年初 29.0 亿元）。', '2026-08-11', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '回购与分红：2026 年二季度回购 4 亿美元，新一轮在准备', '分红', '回购（亿元）：2021 年 34.8、2022 年 31.3、2023 年 12.5、2024 年 19.3、2025 年 3.9；2026 年二季度 4.0 亿美元（约 27 亿元，4,350 万 ADS，均价 9.2 美元）。现金股息：2023 年度每股 0.07 美元、2024 年度 0.09 美元、2025 年度 0.12 美元（约 3.68 亿美元）。2025 年 3 月宣布的 10 亿美元回购计划截至 2026-08-27 剩余约 5.44 亿美元（2027 年 3 月到期）；管理层称正积极准备新一轮回购，并探讨不同的股东回报方式。', '2026Q2', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '对外投资 191 亿元：Spotify、UMG、WMG、SM 娱乐', '估值方法', '以公允价值计量且其变动计入其他综合收益的金融资产：2024 年末 144.98 亿元、2025 年末 262.31 亿元、2026 年 6 月末 191.47 亿元（主要是 Spotify 与 UMG，另有 WMG、SM 娱乐）；权益法投资 26.91 亿元。摩根士丹利口径持股比例：Spotify 2.5%、UMG 2%（经腾讯牵头的 Concerto 财团间接持有，公司占财团 9.94%）、WMG 0.8%、SM 娱乐 9.7%（2025 年 5 月从 HYBE 受让，韩国 K-pop 公司）。不持有索尼音乐。这些股权不分红或分红很少，估值里按最新报告账面价值打七折单独计入（见判断 J-INV）。', '2026-06-30', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '汽水音乐月活 1.7 亿，定价约为 QQ 音乐的三分之一', '经营', '字节跳动旗下汽水音乐 2026 年 7 月月活 1.7 亿、日活 5,969 万，iOS 免费榜稳定前 7、音乐类第一；番茄音乐月活 4,553 万。汽水用“每天看约 80 秒广告换全天免费”＋抖音导流，VIP 8 元/月、SVIP 18 元/月，QQ 音乐会员 20—40 元。EP 平台数据显示 2026 年 6、7 月腾讯音乐付费用户净增环比下降，分流主要来自酷狗、酷我。', '2026-07', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '行业竞争资料：汽水音乐、番茄音乐用户规模与定价' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '管理层：竞争冲击轻度用户，超级会员稳定', '经营', '管理层（2026-08）：竞争主要冲击轻度、泛用户，高价值的超级会员受影响有限（超级会员 2025 年末超过 2,000 万）；应对是接管微信视频号音乐垂类运营、推出酷狗免费版、波点音乐等轻量 App、把演唱会优先购票、周边和喜马拉雅长音频放进超级会员权益。不会大水漫灌式投放，7 月起按集团统一 ROI 标准恢复喜马拉雅投放。', '2025Q4', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度业绩电话会纪要（2026-08-11）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026 年指引：净利率小幅承压，经调整 EBITDA 小幅增长', '经营', '2026 年 3 月业绩会口径（首席观点转述）：音乐收入增速约 10%—13%、会员中高个位数、其他 20% 以上、毛利率持平、经调整净利率约 29%。8 月更新：下半年毛利率同比略降，销售与管理费用合理增加，加上借款利息，全年净利率小幅承压，经调整 EBITDA 小幅增长。', '2026-08-11', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度业绩电话会纪要（2026-08-11）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '卖方预期 2026—2028 年经调整归母约 98/109/118 亿元', '估值方法', '中报后卖方 2026—2028 年经调整归母预测：国信 98.6/111.4/124.3、光大 99/110/119、华泰 98.0/108.3/115.5 亿元；网络纪要称公司全年预期约 100 亿元。经调整口径加回股权激励（约 7 亿元）和收购摊销（约 5 亿元），比国际财务报告准则归母高约 10—12 亿元。', '2026E', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '岗底斯：卖方 2026 年中报点评（国信、光大、广发、华泰等）与外资估值' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '股价一年跌 63%：87.1 → 32.14 港元', '估值方法', '港股 2025-10-20 收盘 87.10 港元，2026-03-17 发布 2025 年业绩并宣布停披季度指标后，美股单日 −24.7%、港股 −20% 以上；2026-10-22 收盘 32.14 港元（一年 −63%），美股 ADS 8.44 美元（2026-10-21）。', '2026-10-22', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '腾讯行情 K 线：腾讯音乐港股日线与港元兑人民币（2025-10—2026-10）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '市值约 864 亿元，扣除非经营资产后主营约 508 亿元、约 6 倍核心盈利', '估值方法', '31.6 亿股 × 32.14 港元 × 0.851 ≈ 864 亿元人民币。扣除估值模型的非经营资产净额约 357 亿元（可分配自由现金 212＋对外投资七折 159−投资应付款 4−少数股东份额 11）后，主营三块约 508 亿元，约为 2027 年归母税后核心盈利（90.1 亿元，折回 2026-06-30 为 86.4 亿元）的 5.9 倍。全文只用这一个“核心倍数”口径：分子扣除的资产与分母剔除的利息、投资收益一一对应；随股价变化的实时数见估值模型结论。', '2026-10-22', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '腾讯行情 K 线：腾讯音乐港股日线与港元兑人民币（2025-10—2026-10）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐收入持续收缩', '经营', '社交娱乐及其他收入（直播打赏为主）：2024 年 66.6 亿元、2025 年 61.8 亿元（−7.3%）；2026 年一、二季度 13.81、13.28 亿元（−11.0%、−16.4%），二季度只占总收入的 14.9%。分成比例下降使这块业务的毛利率在改善，但收入在持续收缩。', '2025', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '经营现金流约 100 亿元，与经调整净利相当', '财务', '经营现金流 2021—2025 年 52.4、74.8、73.4、102.8、102.3 亿元，2026 年上半年 52.0 亿元；资本开支（固定资产＋无形资产）每年 10—12 亿元。经营现金流约等于经调整净利：负营运资本（预收会员费、应付版权方）随收入增长释放现金。', '2025', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '东方财富港股/美股格式三大报表（akshare 取数）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '有效税率约 17.5%，少数股东约 3%', '财务', '有效税率 2024 年 18.4%、2025 年 14.5%（剔除不征税的一次性收益约 17.6%）、2026 年上半年 17.2%；少数股东损益占税后利润 2024 年 6.5%、2025 年 2.6%、2026 年上半年 2.7%。', '2026H1', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '股权激励费用约 7 亿元/年', '财务', '以股份为基础的薪酬开支 2024 年 6.81 亿元、2025 年 6.80 亿元、2026 年上半年 3.39 亿元；收购产生的无形资产摊销 2025 年 3.86 亿元、2026 年上半年 2.46 亿元（喜马拉雅并表后上升）。两者在国际财务报告准则利润里已扣除。本模型的处理：股权激励是真实成本，不加回；收购摊销在估值的核心经营利润里加回七成（理由与敏感性见 J-S1），财务预测的经调整归母净利按税后、归母口径加回（J-FIN）。', '2025', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '港元兑人民币 0.851，一年内人民币升值约 7%', '估值方法', '港元兑人民币（腾讯外汇）2025-10-20 0.9163 → 2026-10-22 0.8507；国家外汇管理局中间价 2026-10-22 每 100 港元 85.64 元。人民币升值使同样的港元股价折成人民币更低；港元盯住美元。', '2026-10-22', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '腾讯行情 K 线：腾讯音乐港股日线与港元兑人民币（2025-10—2026-10）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'AI 音乐：供给多但有效播放少', '其他', '管理层与摩根大通转述：AI 音乐在供给端占比高，但没有成熟 IP 的纯 AI 歌曲只吸引很少的有效播放，播放量仍集中在知名歌曲和艺人；中金认为真人版权的核心地位中长期难以撼动。腾讯音乐自己的 AI 作歌工具已赋能 15 万音乐人、1,000 万普通用户。', '2026-09-07', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '摩根大通：2026 年二季度业绩后投资者交流会要点（2026-08-16）及 3 月下调评级报告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '上游分散：国内前五大唱片公司约 29%，平台付给版权方约 45%—55%', '经营', '2022 年全球唱片公司在中国市场收入 CR3、CR5、CR10 为 23.6%、29.1%、35.2%（风华秋实招股书，卖方转引）；全球三大唱片加 Merlin 约 75%。国内平台付给版权方约相关收入的 45%—55%，全球约 60%—70%（录音 50%—55%、词曲 10%—15%）。上游分散、下游集中，是国内平台毛利率高于 Spotify 的结构性原因。', '2022', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '卖方行业研究：在线音乐产业链、版权成本与竞争格局（国信、中金、长江、中信建投等，2024-12—2026-09）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业对比：付费率 24% 对 31%、39%；毛利率 44% 对 37%、30% 出头', '经营', '中金（2026-09-07，2026 年起为估算）2026 年二季度：腾讯音乐月活 5.25 亿、付费 1.28 亿、付费率 24.4%、ARPPU 12.5 元；网易云 2.21 亿、0.69 亿、31.2%、6.4 元；Spotify 7.77 亿、3.00 亿、38.6%、4.9 欧元。毛利率：腾讯音乐 44.2%（2025）、网易云 37.2%（2026H1）、Spotify 30% 出头；2023 年三家分别为 35.3%、26.7%、25.6%。腾讯音乐付费用户 2026 年一、二季度都在约 1.28 亿。', '2026Q2', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '卖方行业研究：在线音乐产业链、版权成本与竞争格局（国信、中金、长江、中信建投等，2024-12—2026-09）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '网易云音乐 2026 年上半年：收入 +3.4%、会员订阅 +5.3%、毛利率 37.2%', '经营', '收入 39.59 亿元（+3.4%）；在线音乐 30.67 亿元，会员订阅 26.01 亿元（+5.3%，会员规模增长约 13%、学生会员占比上升使 ARPPU 约 −7%）；毛利率 37.2%（+0.8pt）；销售费用率 7.5%（上年同期 4.3%）；经调整经营利润 7.97 亿元（−12%）；DAU/MAU 30% 以上，留存率与续费率提升；注册独立音乐人超 125 万；上半年回购约 9.67 亿港元。', '2026H1', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 2026 年中期业绩点评（光大、东财、浦银国际、华兴、中金）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '汽水音乐的打法：抖音热歌、对三大唱片“必采”、曲库约 5,000 万首', '经营', '汽水前 1,000 首热歌 86% 来自抖音、54% 从抖音冷启动走红（2024 年）；“抖汽互通”：版权方只授权抖音不授权汽水，可能影响抖音对其内容的推广；对三大唱片、太合“必采”，即使 ROI 未打正也采购，对头部艺人“单点突破”拿非独家内容。汽水曲库约 5,000 万首，已获三大唱片部分授权（非全曲库）；腾讯音乐约 2.6 亿首、覆盖 95% 以上华语热门（含周杰伦、S.H.E. 等），网易云约 1.6 亿首。', '2024', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '卖方行业研究：在线音乐产业链、版权成本与竞争格局（国信、中金、长江、中信建投等，2024-12—2026-09）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '自制音乐播放份额约 20%—30%，已超过三大唱片', '经营', '中金估计 2025 年二季度腾讯音乐自制音乐播放份额 20%—30%，已超过三大唱片在平台的播放份额（约 20%）；部分自制音乐在付费墙内，有助于毛利率。', '2025Q2', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '卖方行业研究：在线音乐产业链、版权成本与竞争格局（国信、中金、长江、中信建投等，2024-12—2026-09）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '经营性投入资本约等于商誉，剔除商誉后为负', '财务', '2025 年末：归母权益 802.87＋少数股东 27.63＋带息负债 38.13−现金与定期存款 380.43−以公允价值计量的金融资产 262.31−权益法投资 16.59−其他投资 3.86＝205.44 亿元，几乎等于商誉 205.21 亿元。2025 年核心经营利润（毛利−经营费用）96.78 亿元，按 17.5% 税率税后约 79.8 亿元，对含商誉的经营性投入资本回报约 39%（2024 年约 32%）。', '2025', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '销售费用率约 3%，2026 年一季度销售费用 +36%', '财务', '销售及市场推广开支 2024 年 8.65 亿元（收入的 3.0%）、2025 年 9.41 亿元（2.9%）；2026 年一季度 2.71 亿元（+36%，管理层称战略性加大获客，投放广点通、字节等渠道）、二季度 2.36 亿元（+9.3%，2.6%）。网易云 2026 年上半年 7.5%。', '2025', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '版权授权：期限 1—3 年，最低保底＋收入分成', '经营', '与唱片公司的录音分销与授权协议期限 1—3 年，费用为最低保底授权费加收入分成；与音著协为框架协议（保底加按收入比例）；个人艺人以收入分成为主（招股书，外资研报转引）。2020 年起监管要求按保底金加分成支付版权费。', '2025-10-28', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '卖方行业研究：在线音乐产业链、版权成本与竞争格局（国信、中金、长江、中信建投等，2024-12—2026-09）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '续费率 80% 以上；付费墙比例说法不一', '经营', '国信行业交流（2025-06）：腾讯音乐续费率 80% 以上，付费墙比例接近 60%—70%，网易云约 30%；同一机构 2025-05 的另一场交流称腾讯付费墙占比“20% 多”（口径可能不同：歌曲数量占比与播放占比）。两种说法并列，待核验。中金（2025-04）：网易云平均付费墙约为腾讯音乐的一半。', '2025-06-20', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '券商组织的行业专家与业内交流纪要（国信 2025-05、06、11；弘则 2025-06；汽水音乐专题 2026-06；中金业绩会纪要与月度交流）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'AI 音乐：日上传量约 40%，播放只占 1%—3%', '其他', '中金（2026-07）：AI 音乐日上传量占比约 40%，实际播放量占比只有 1%—3%。三大唱片推动 AI 音乐标识与“AI 歌曲上榜准则”，以训练数据合法授权为前提；腾讯音乐、网易云目前不给 AI 歌曲结算版税（产业公众号）。', '2026-08-21', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '卖方行业研究：在线音乐产业链、版权成本与竞争格局（国信、中金、长江、中信建投等，2024-12—2026-09）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '监管：2021 年解除独家版权，2026 年喜马拉雅收购附条件批准', '政策', '2021 年 7 月市场监管总局责令腾讯解除独家音乐版权；2026 年 5 月市场监管总局附加限制性条件批准收购喜马拉雅，限制期五年，涉及免费内容比例和非独家授权等（中金月度交流转述，公告原文未下载）。', '2026-05-21', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '券商组织的行业专家与业内交流纪要（国信 2025-05、06、11；弘则 2025-06；汽水音乐专题 2026-06；中金业绩会纪要与月度交流）' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026 年 6 月末：现金等 442.2 亿元、带息负债 168.8 亿元、对外投资 228.4 亿元', '财务', '2026 年 6 月 30 日合并资产负债表：现金及现金等价物 236.98、定期存款（流动 67.61、非流动 136.40）、短期投资 1.23，合计 442.22 亿元（报表接口的“短期投资”1.95 亿元把流动其他投资 0.72 也并了进去，估值 C1 按接口取 442.94，所以 C7 只计非流动其他投资 9.34，不重复）；借款 131.39（非流动 71.42、流动 59.97）、应付票据 33.90、租赁负债 3.55，带息负债合计 168.84 亿元；以公允价值计量且其变动计入其他综合收益的金融资产 191.47、权益法投资 26.91、其他投资 10.06（非流动 9.34、流动 0.72），对外投资合计 228.44 亿元；少数股东权益 28.01 亿元。2026 年 9 月新发 10 亿美元票据，所得款项用于再融资与回购，发行当时净现金不变。', '2026-06-30', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '境内未分派利润 172.5 亿元，汇出预提税约 17.3 亿元（2025 年末）', '财务', '2025 年年报：截至 2025 年末，中国附属公司及可变利益实体未计入预扣税的未分派利润 172.47 亿元，未确认的所得税负债 17.25 亿元（即按 10% 预提税计）；2024 年末分别为 174.53 亿元、17.45 亿元。境内资金汇出还受外汇管理与法定储备金限制（每年至少提取税后利润的 10%，直到达到注册资本的 50%）。', '2025', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '腾讯音乐 2025 年年报' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '收购摊销：2026 年二季度 1.57 亿元，全年化约 9 亿元', '财务', '收购及企业合并产生的无形资产和其他资产摊销（非国际财务报告准则调整项）：2024 年 4.40、2025 年 3.86 亿元；2026 年一季度 0.89、二季度 1.57 亿元（喜马拉雅自 5 月 18 日并表 44 天）。按喜马拉雅满季度推算约 2.3 亿元/季、2027 年约 9 亿元。口径含“版权公允价值调整”（取得的版权使用权在合同期内摊销），合同到期后需按市价重新采购。', '2026Q2', '已核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1)),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '倍数参照：同业约 10 倍，卖方 9—17 倍，市场隐含核心倍数约 6 倍', '估值方法', '同业：网易云音乐 2026 年 8 月末约 10 倍 2026E 经调整市盈率；卖方对腾讯音乐：摩根大通 9 倍 2027E（目标价 36 港元）、另一家 12 倍 2026E（44.9 港元）、华泰 17 倍 2026E（61.29 港元）、广发分部估值 13.35 美元/ADS；摩根士丹利对对外持股给予 30% 控股折价、美元 WACC 14%。腾讯音乐 2025 年中约 26—28 倍、2026 年 3 月约 15 倍。按估值模型口径（见事实卡“市值约 864 亿元”），市场给主营三块的隐含倍数约 6 倍（零增长下约 17% 的要求回报）。', '2026-10-22', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '岗底斯：卖方 2026 年中报点评（国信、光大、广发、华泰等）与外资估值' LIMIT 1));

INSERT INTO vi_judgment_base (company_id, code, title, fact_layer, judgment, transmission, parameter, change_threshold, no_change_condition, counter_evidence, status) VALUES
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'J-S1', '主营①会员订阅（含长音频会员）：2027 年收入与利润率', '会员收入 2023—2025 年 120.96、152.3、176.6 亿元（+26%、+16%）；2026 年一、二季度 45.68、47.92 亿元，剔除喜马拉雅后约持平（摩根大通）。第四季度付费用户 2025 年 1.274 亿，超级会员 2,000 万以上；2026 年两个季度付费用户没有净增。喜马拉雅年化收入约 34 亿元，2026 年 5 月起并表。公司只有一个经营分部，不披露分业务的成本与利润（2025 年报附注 2.5）。', '逐年（财务预测）：2026E 196、2027E 208、2028E 213 亿元。估值用 2027 年：基准 208 亿元（音乐会员内生每年约 +2%，到约 184 亿元，加喜马拉雅会员约 24 亿元）；悲观 195、乐观 218。利润率＝核心经营利润率＝（毛利 − 销售费用 − 管理费用 ＋ 七成收购摊销）÷ 收入，税前，不含利息收入、投资收益与融资成本（这些在自由现金、对外投资里单独计价），股权激励作为成本扣除。会员的利润率：基准 42%、悲观 35%、乐观 45%。会员是利润最高的一块：版权按分成付费，没有演出、周边那样的直接制作成本。三块的利润率是分摊估算，约束是加总必须等于财务模型：基准三块合计税前 112.6 亿元、利润率 30.2%，等于财务模型 2027E 核心经营利润 106.3 亿元加回七成收购摊销 6.3 亿元。为什么是七成：收购摊销 2027 年约 9 亿元，其中“版权公允价值调整”是买来的版权在合同期内摊销，合同到期后要按市价重新采购，是持续成本，不加回；其余是商标、用户关系、技术等购买价分摊，不需要再花钱，加回。公司没有披露两者的拆分（喜马拉雅带来的可辨认无形资产 34 亿元也未分类），七成是判断，所以并列给出敏感性；年报披露分类后核对（Q04）。敏感性（基准，港元/股）：不加回 51.6、七成 54.0、全部加回 55.0。税率 17.5%，归母 97%（少数股东约 3%）。', '收入每 ±10 亿元，基准每股约 ±1.3 元；利润率每 ±1 个百分点，每股约 ±0.7 元。', '经营分部·S1 收入、利润率；财务预测·会员订阅收入', '年报会员服务收入偏离 2027 年路径 5% 以上；剔除喜马拉雅后连续两个季度同比为负。', '单季波动。', '超级会员提价与长音频捆绑若成功，收入可能达到乐观的 218 亿元；若汽水的分流蔓延到付费核心，悲观的 195 亿元也不算保守。利润率是分摊值，不能直接验证，只能用公司整体利润率校核。', '已形成建议'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'J-S2', '主营②非订阅音乐（广告、演出、周边、艺人经纪）：2027 年收入与利润率', '非订阅音乐收入 2025 年 90.7 亿元（+39%）；2026 年上半年 47.6 亿元（上年同期 40.6 亿元，+17%）。构成（摩根大通 2026-08）：广告约 45%（个位数增长）、演出与艺人管理约 30%（+70%—80%）、粉丝经济与数字专辑约 15%—20%（+20%—30%）。演出与周边毛利率低，占比上升使管理层预计 2026 年下半年毛利率同比略降。', '逐年（财务预测）：2026E 106、2027E 117、2028E 126 亿元。估值用 2027 年：基准 117 亿元（2026 年约 106 亿元，再 +10%，含喜马拉雅广告约 10 亿元）；悲观 105、乐观 125。利润率（定义见 J-S1）：基准 15%、悲观 12%、乐观 17%。广告利润率高，但演出、周边要付制作、场馆与代理成本，整块利润薄。倍数与会员相同（见 J-R），质量差异已体现在利润率里。', '收入每 ±10 亿元，基准每股约 ±0.5 元；利润率每 ±1 个百分点，每股约 ±0.4 元。', '经营分部·S2 收入、利润率；财务预测·非订阅音乐收入', '年报非订阅收入偏离 2027 年路径 10% 以上；毛利率单季低于 42%。', '演出档期带来的季度波动。', '演出依赖头部艺人档期（如 G-Dragon 巡演），年度波动大；广告预算向抖音、视频号集中，广告只有个位数增长。', '已形成建议'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'J-S3', '主营③社交娱乐（直播打赏）：持续收缩', '社交娱乐收入 2024 年 66.6 亿元、2025 年 61.8 亿元（−7%）；2026 年一、二季度 13.81、13.28 亿元（同比 −11%、−16%）。监管收紧与公司主动收缩。', '逐年（财务预测）：2026E 53、2027E 48、2028E 44 亿元。估值用 2027 年：基准 48 亿元（2026 年约 53 亿元，再 −10%）；悲观 42、乐观 50。利润率（定义见 J-S1）：基准 16%、悲观 10%、乐观 18%：主播分成后毛利低，规模萎缩时费用难以同步下降。倍数不用增长公式，按持续萎缩的永续年金 1÷(r−g)：g 基准 −8%、悲观 −10%、乐观 −5% → 6.0、5.0、7.9 倍。', '整块基准价值约 33 亿元，约每股 1 元：即使归零，影响也有限。', '经营分部·S3 收入、利润率、倍数；财务预测·社交娱乐收入', '单季同比降幅超过 25%，或公司宣布关停、出售。', '季度波动。', '若监管进一步收紧或公司关停，这块价值归零（每股约 −1 元）；若收缩放缓，倍数偏低。', '已形成建议'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'J-FIN', '财务预测：毛利率、费用率、利息与现金（2026E—2028E）', '毛利率 2023—2025 年 35.3%、42.3%、44.2%，2026 年上半年 44.5%；销售费用率 2025 年 2.9%、上半年 3.0%；管理费用率（行政开支，含研发、股权激励与收购摊销）2025 年 11.9%、上半年 11.9%。其他收入及收益 2025 年 36.9 亿元（含 23.7 亿元一次性收益）；融资成本上半年 0.51 亿元，6 月末借款 131.4 亿元，9 月再发 10 亿美元票据。经营现金流÷归母净利 2023—2025 年 1.49、1.55、0.93（剔除一次性约 1.18）；资本开支 10—12 亿元；净现金 2025 年末 342 亿元、2026 年 6 月末 273 亿元。', '毛利率 44.0%（管理层称下半年同比略降，演出占比上升）；销售费用率 3.1%、3.0%、3.0%；管理费用率 12.4%、12.5%、12.3%（喜马拉雅的费用与收购摊销全年计入）。2027E 核心经营利润 106.3 亿元、利润率 28.5%。其他收入及收益（利息收入为主）12、9、8 亿元；融资成本 4、7.5、7.5 亿元；税率 17.5%，少数股东 3%；经调整口径按公司非国际财务报告准则做法：股权激励全额加回（按不可抵税处理），收购摊销按税后（×82.5%）加回，两者再乘归母 97%，2027E 约 100.7 亿元。现金：经营现金流＝归母净利×1.15；资本开支 12—13 亿元；股东回报（现金口径）78、80、85 亿元；2026 年其他现金变动 −74 亿元（上半年业务合并现金净支付 74.15 亿元＝喜马拉雅现金对价约 86 亿元扣除取得的现金；借款同时增加现金与负债，不影响净现金）。', '估值模型不读这里的利润，只用三块收入与利润率；校核：2027E 核心经营利润＋七成收购摊销，应等于估值模型三块合计的税前利润（112.6 亿元）。', '财务预测·毛利率、费用率、其他收入、融资成本、税率、股权激励与收购摊销、现金转化、资本开支、股东回报、其他现金变动', '季报毛利率或费用率偏离 1 个百分点以上；新回购计划或大额并购。', '单季波动。', '卖方经调整归母 2026—2028 年约 98、109、118 亿元，与这里的经调整口径可比但更乐观；若演出占比继续上升，毛利率可能降到 43% 以下。', '已形成建议'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'J-R', '折现率与倍数', '中债 10 年 1.64%（2026-10-22）。净现金、轻资产，但面对字节的免费模式与 AI 冲击；开曼注册、协议控制、境外上市，腾讯控股不同投票权。价值驱动公式：市盈率＝(1−g÷新增投资回报率)÷(r−g)。有机增长几乎不需要资本（经营性投入资本约等于商誉），新增长主要靠并购：喜马拉雅初始回报约 4%。同业约 10 倍，卖方 9—17 倍，市场隐含核心约 6 倍（估值模型口径）。', '风险溢价 7.0%：基准折现率 8.6%，悲观 10.0%、乐观 7.6%。会员订阅与非订阅音乐：永续增长基准 2%、悲观 0、乐观 3%，新增投资回报率 15%、15%、20% → 13.1、10.0、18.5 倍。社交娱乐另按萎缩年金（见 J-S3）。2027 年盈利折回资产负债日（2026-06-30）半年。不手填倍数，倍数随折现率与增长率联动。', '折现率 +1 个百分点，基准每股约 −4 元；会员与非订阅的倍数每 ±1 倍，每股约 ±2.6 元。敏感性（基准，其他输入不变，港元/股；2026-10-28 市价 33.1）：折现率 8.6% 54.0、10% 46.9、11% 43.2、12% 40.2；自由现金只计五折（R3 治理低把握）50.2；收购摊销不加回 51.6。组合压力：11%＋现金五折＋摊销不加回 37.6，再加盈利 −10% 34.6，仍略高于市价；悲观情景＋12%＋现金五折 29.0，低于市价。结论：基准结论对单一假设不敏感，但几项不利假设同时成立时安全边际会消失。', '估值模型·无风险利率、风险溢价；情景·折现率、永续增长率、新增投资回报率', '长期利率变化超过 0.5 个百分点；竞争格局或增长判断改变（M1、M3）；新的大额并购。', '市场情绪带来的倍数波动。', '外资常用 12%—14% 的美元 WACC（摩根士丹利 14%），换成人民币约 10%—11%；市场只给约 6 倍，隐含约 17% 的回报或利润持续萎缩。', '已形成建议'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'J-OPCASH', '经营所需现金：先收钱、后付钱，主营只需约 40 亿元周转', '收付结构（2025 年报附注）：会员费预收，递延收入 38.4 亿元（2026 年 6 月 48.9 亿元，含喜马拉雅）；版权费后付，应付账款 62.8 亿元，约为 125 天的营业成本；应收账款 39.0 亿元（约 43 天收入），其中 22.5 亿元是腾讯支付渠道代收、尚未转来的用户付款；存货 0.4 亿元（周边商品）；预付款项主要是预付版权保底金 23.8 亿元。浮存金（应付账款＋递延收入＋其他应付及应计费用＋应付税项＋长期应付，减应收、预付及其他应收、存货）2021—2025 年末 42、61、57、72、70 亿元，2026 年 6 月 85 亿元，约为收入的 20%—24%；2021—2023 年收入降 11% 时反而增加。其他应付及应计费用年末 35.6 亿元，主要是应付工资福利、广告营销与租金等预提费用（24.5 亿元），都是经营项；但每年一季度末跳升 15—19 亿元、二季度回落，与 3 月宣派股息的时间吻合（推测含已宣派未付的股息，年报只披露年末明细）。付现成本（营业成本＋销售费用＋管理费用−折旧摊销）2021—2025 年 275、240、220、201、219 亿元，每月 17—23 亿元；2027E 约 250 亿元，每月约 21 亿元。', '主营几乎不占用营运资金：会员费先收、版权费后付；应收大部分是渠道代收的用户付款，风险低；没有实质库存。所以要从现金里留给主营的只有三块：①日常周转：一个月付现成本，约 21 亿元；②季节性波动：剔除股息应付后，浮存金季度之间最大一次回落约 11 亿元（2025 年一季度到二季度），取 10 亿元；③压力缓冲：收入下降 10% 时浮存金约收回 8 亿元（373×10%×22%）。合计约 40 亿元。浮存金本身（约 85 亿元）不扣：它随业务滚动存在，由以后的经营现金偿还，主营的盈利×倍数已经承担了这部分成本；需要全部扣除的是业务大幅萎缩，那时主营价值本身已大幅下降，不重复扣。', '经营所需现金每 ±10 亿元，每股约 ∓0.32 元（约 0.38 港元）；从原来的 20 亿元调到 40 亿元，基准每股约 −0.75 港元。', '分部估值项·C3 经营所需现金', '浮存金占收入比例跌破 15%；应收账款天数超过 60 天；版权付款改为以预付为主。', '季度波动。', '压力幅度是设定值：按收入下降 20% 计，③约 16 亿元，合计约 47 亿元。公司实际持有的现金及等价物近两年在 85—237 亿元之间，远高于此，那是公司愿意留多少钱，不代表经营需要。', '已形成建议'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'J-CASH', '可分配的自由现金：扣掉有息负债与经营所需', '2026 年 6 月末：现金等 442.22 亿元、带息负债 168.84 亿元。境内未分派利润 172.5 亿元，对应 10% 预提税 17.3 亿元（2025 年末），2026 年上半年境内利润约 45 亿元。浮存金（应付账款、递延收入、其他应付、应付税项、长期应付，减应收、预付与存货）：2021—2025 年末 35、54、51、67、67 亿元，2026 年 6 月 81 亿元（含喜马拉雅）；2021—2023 年收入降 11%，浮存金反而增加。核心自由现金流 2022—2025 年合计 275 亿元，为税后核心经营利润的 1.33 倍；同期实际现金股息＋回购合计 101.8 亿元（约 37%），净现金从 194 亿元增至 343 亿元。', '自由现金＝现金 442.9（C1，报表接口口径，含流动其他投资 0.72）− 带息负债 168.8 − 经营所需 40 − 汇出预提税 21.7 ≈ 212 亿元，三情景相同。①带息负债全额扣除：借款与票据要还，借来的钱不是股东的。②经营所需现金 40 亿元：日常周转、季节性波动与压力缓冲三块，测算与“为什么不扣全部浮存金”见 J-OPCASH。③汇出预提税：现金大部分在境内，分给境外股东前要缴 10% 预提税（17.3＋上半年约 4.5 亿元）。④存量与流量不重复：6 月末之前攒下的现金算在这里，之后产生的现金在主营价值里。⑤这是“能分的钱”，不是“会分的钱”：过去四年实际现金回报约占核心自由现金流的 37%，能否回到股东手里见 R3。', '每 10 亿元自由现金约合每股 0.32 元（约 0.38 港元）；若把浮存金全部扣除（再减约 45 亿元），每股约 −1.4 元。', '分部估值项·C1 现金、C2 带息负债、C4 资金汇出成本（C3 经营所需现金见 J-OPCASH）', '季度现金或借款变化超过 30 亿元；资金汇出安排变化。', '季度内的回购与股息（同时减少现金与股本，按市价回购对每股价值影响小）。', '如果现金被拿去做低回报并购（喜马拉雅初始回报约 4%）而不是回报股东，这部分价值要打折。', '已形成建议'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'J-INV', '对外投资：按最新报告的账面价值打七折', '2026 年 6 月末：以公允价值计量的上市股权（Spotify、UMG、WMG 等）191.47 亿元，权益法投资 26.91、其他投资 10.06 亿元（流动 0.72 已在现金 C1 里，这里只计非流动 9.34），合计 227.7 亿元。持股 0.8%—9.7%，没有控制权；2025 年投资所得股息 1.73 亿元。摩根士丹利按 236 亿元（2026 年 8 月）再打七折。', '全部按最新报告的账面价值打 7 折（扣 30%：控股折价、处置税费与流动性），三情景相同，约 159 亿元。每季报告出来后更新账面价值，不跟踪股价的日常波动。', '账面价值每 ±10%，每股约 ±0.5 元。', '分部估值项·C5 上市股权、C6 权益法投资、C7 其他投资', '新的季报或年报（更新金额）；出售或增持。', '持股市值的日常波动。', '这些股权多年未出售、分红很少，可能长期不变现，这正是打七折的原因；若出售并用于回购，折价可以收窄。', '已形成建议');

INSERT INTO vi_lnk_judgment_qual_basis (judgment_id, fact_id, "createdAt", "updatedAt")
SELECT j.id, f.id, now(), now() FROM (VALUES ('J-S1', '订阅（会员）收入增速：+26% → +16% → 内生约持平'), ('J-S1', '付费用户 1.274 亿、ARPPU 11.9 元，月活连续下滑'), ('J-S1', '2026 年二季度：喜马拉雅并表 4.07 亿元，社交娱乐 −16%'), ('J-S1', '喜马拉雅：总对价约 140 亿元，现金约 86 亿元，商誉约 92 亿元'), ('J-S1', '管理层：竞争冲击轻度用户，超级会员稳定'), ('J-S2', '毛利率从 2021 年 30% 升到 2025 年 44%，2026 年下半年同比略降'), ('J-S2', '2026 年上半年：收入 +6.5%、非国际财务报告准则归母 +5.6%'), ('J-S2', '2026 年指引：净利率小幅承压，经调整 EBITDA 小幅增长'), ('J-S3', '社交娱乐收入持续收缩'), ('J-S3', '2026 年二季度：喜马拉雅并表 4.07 亿元，社交娱乐 −16%'), ('J-FIN', '毛利率从 2021 年 30% 升到 2025 年 44%，2026 年下半年同比略降'), ('J-FIN', '经营费用率从 2021 年 21% 降到 2025 年 15%'), ('J-FIN', '现金等 442 亿元，借款与票据约 165 亿元'), ('J-FIN', '2026 年 9 月发行 10 亿美元票据（5.05%、5.65%）'), ('J-FIN', '经营现金流约 100 亿元，与经调整净利相当'), ('J-FIN', '回购与分红：2026 年二季度回购 4 亿美元，新一轮在准备'), ('J-FIN', '卖方预期 2026—2028 年经调整归母约 98/109/118 亿元'), ('J-FIN', '收购摊销：2026 年二季度 1.57 亿元，全年化约 9 亿元'), ('J-R', '股价一年跌 63%：87.1 → 32.14 港元'), ('J-R', '倍数参照：同业约 10 倍，卖方 9—17 倍，市场隐含核心倍数约 6 倍'), ('J-R', '经营性投入资本约等于商誉，剔除商誉后为负'), ('J-R', '喜马拉雅：总对价约 140 亿元，现金约 86 亿元，商誉约 92 亿元'), ('J-OPCASH', '现金等 442 亿元，借款与票据约 165 亿元'), ('J-OPCASH', '2026 年 6 月末：现金等 442.2 亿元、带息负债 168.8 亿元、对外投资 228.4 亿元'), ('J-OPCASH', '版权授权：期限 1—3 年，最低保底＋收入分成'), ('J-CASH', '2026 年 6 月末：现金等 442.2 亿元、带息负债 168.8 亿元、对外投资 228.4 亿元'), ('J-CASH', '境内未分派利润 172.5 亿元，汇出预提税约 17.3 亿元（2025 年末）'), ('J-CASH', '现金等 442 亿元，借款与票据约 165 亿元'), ('J-CASH', '2026 年 9 月发行 10 亿美元票据（5.05%、5.65%）'), ('J-CASH', '经营现金流约 100 亿元，与经调整净利相当'), ('J-CASH', '经营性投入资本约等于商誉，剔除商誉后为负'), ('J-INV', '对外投资 191 亿元：Spotify、UMG、WMG、SM 娱乐'), ('J-INV', '2026 年 6 月末：现金等 442.2 亿元、带息负债 168.8 亿元、对外投资 228.4 亿元')) v(jc, ft)
JOIN vi_judgment_base j ON j.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND j.code = v.jc JOIN vi_fact_base f ON f.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND f.title = v.ft;

INSERT INTO vi_business_base (company_id,code,name,boundary,in_analysis,sort)
SELECT (SELECT id FROM vi_company_base WHERE code = '01698.HK'),v.* FROM (VALUES
('B1', '在线音乐与音频娱乐平台', '覆盖 QQ 音乐、酷狗、酷我、全民 K 歌和喜马拉雅等。', TRUE, 0)) AS v(code,name,boundary,in_analysis,sort)
ON CONFLICT (company_id,code) DO NOTHING;

INSERT INTO vi_biz_model_base (company_id,business_id,code,element,title,content,trend)
SELECT (SELECT id FROM vi_company_base WHERE code = '01698.HK'),b.id,v.code,v.element,v.title,v.content,v.trend
FROM (VALUES
('B1', 'B1', '产品价值', '从音乐订阅到粉丝消费', '听众分为免费用户、大众付费用户及超级会员。正版曲库、推荐、多端播放和粉丝权益驱动使用与订阅，广告主采购触达，演出与周边面向艺人粉丝。', '按会员层级和产品跟踪使用、续订及付费转化。'),
('B1', 'B2', '获客交付', '分发、内容运营与多端留存', '通过应用商店、腾讯生态、手机及车机入口触达听众。推荐、歌单、收藏及会员权益支持留存；演出、商品与长音频采用相应的履约方式。', '跟踪获客成本、续订与付费墙，统一可比口径。'),
('B1', 'B3', '盈利公式', '会员、营销消费和社交娱乐的收入公式', '会员服务：付费用户 × 每付费用户收入，区分音乐与长音频并表贡献。
营销及消费服务：广告由流量、填充率和价格驱动，演出与周边由销量和客单价驱动。
社交娱乐及其他：虚拟礼物和互动服务取决于用户活跃、付费强度及分成。', '按披露分项对账，区分并表、涨价以及用户和权益结构变化。'),
('B1', 'B4', '成本结构', '内容采购、分成与单位利润', '版权和自制内容是在线音乐的核心成本，保底与收入分成的组合决定采购成本对收入增量的敏感度。主播分成、演出履约、商品与渠道成本随业务组合变化。', '跟踪版权成本、毛利率及会员价量变化，区分业务组合效应。'),
('B1', 'B5', '资本循环', '会员预收与内容结算形成现金循环', '现金回收受会员预收、版权与内容的结算周期、演出与商品垫资影响。资本需求按平台研发、内容投入与单独计价的投资区分。', '用经营现金流、应收预收和资本开支核对利润到自由现金流的转化。')) AS v(business,code,element,title,content,trend)
JOIN vi_business_base b ON b.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND b.code=v.business;

INSERT INTO vi_value_chain_base (company_id,business_id,position,name,participant,trend,key_scale,analysis)
SELECT (SELECT id FROM vi_company_base WHERE code = '01698.HK'),b.id,v.position,v.name,v.participant,v.trend,v.key_scale,v.analysis
FROM (VALUES
('B1', '上游', '版权授权', '环球、索尼、华纳；杰威尔、华研、太合、滚石、摩登天空；独立音乐人；音著协', '承压', '国内平台付给版权方约 45%—55%（全球 60%—70%）；国内前五大唱片公司份额约 29%，全球三大唱片加 Merlin 约 75%', '交易或作用：录音与词曲版权授权（期限 1—3 年，最低保底＋收入分成）。

中国的结构和海外相反：上游分散、下游集中（腾讯音乐约占市场三分之二）。版权方离不开腾讯音乐，所以平台拿到的分成比海外高，这是腾讯音乐毛利率高于 Spotify 的根本原因（这一结构怎样变成壁垒见 M1）。

上游也有重新集中的力量：取消独家后可以多平台授权，三大唱片借 AI 授权规则争取更高分成，“抖汽互通”让版权方有动力授权给汽水（能否改变结构见 M1 反方）。'),
('B1', '下游', '付费会员', '付费用户（超级会员、大众会员、价格敏感用户）', '承压', '会员收入约占总收入 54%', '交易或作用：会员订阅：QQ 音乐 20—40 元/月，各类折扣与年卡。

单个用户没有议价力，但免费替代品（汽水看广告免费、8 元会员）给了价格敏感用户“退出选项”，这一层用户的议价力在上升；超级会员的议价力仍弱（核心层是否守得住见 M3）。

超级会员稳定、ARPPU 仍在升（11.9 元），说明核心层还在接受定价。'),
('B1', '下游', '广告投放', '广告主', '承压', '广告在营销及消费类收入里（营销及消费类约占 31%）', '交易或作用：开屏、信息流、激励广告与广告会员。

广告预算向抖音、视频号等短视频平台集中，音乐 App 流量下降，eCPM 与广告收入承压（2026 年二季度管理层口径）。

公司在推激励广告与广告会员模式，以弥补流量下降。'),
('B1', '上游', '流量与发现渠道', '抖音（音乐发现的起点）', '承压', '汽水音乐前 1,000 首热歌中 86% 来自抖音，54% 从抖音冷启动走红', '交易或作用：短视频 BGM 曝光、热歌宣发。

爆款的发现已从音乐 App 移到抖音。字节借“抖汽互通”掌握了发现入口，并把用户直接导到汽水：这是对腾讯音乐最实质的结构性威胁。

但抖音不提供完整收听与收藏体验，重复收听仍发生在音乐 App；版权方也需要腾讯音乐的付费分成。'),
('B1', '上游', '流量与发现渠道', '腾讯生态（微信、QQ、视频号、元宝），应用商店与手机、车机预装', '稳定', '销售费用率约 3%（网易云 7.5%）', '交易或作用：社交入口、内容分发、支付与预装。

腾讯生态让腾讯音乐长期几乎不用花钱获客；苹果渠道费汇率下降也在改善成本（管理层口径）。2026 年接管的视频号音乐垂类能否补上“发现”这一环，见 M4。

流量也开始不够用：2026 年一季度销售费用 +36%，并向字节等渠道买量（M4 反方）。'),
('B1', '互补方', '演出与票务', '场馆、票务平台、艺人经纪（SM 娱乐、Black Label、太合等）', '向好', '营销及消费类收入 2025 年 +39%（演出、周边为主）', '交易或作用：演唱会、周边、艺人合作。

腾讯音乐用演唱会优先购票、周边把粉丝绑进超级会员，并投资艺人经纪向上游延伸。

演出与经纪毛利率低、季度波动大，票务和场馆也不在腾讯音乐手里。'),
('B1', '监管', '版权与合规', '市场监管总局、国家版权局、网信部门', '承压', NULL, '交易或作用：版权竞争规则、并购审查、直播与未成年人监管。

2021 年被责令解除独家版权（伪壁垒 M7）；2026 年收购喜马拉雅获附条件批准（限制期五年，涉及免费内容比例与非独家授权）；直播打赏与未成年人保护持续收紧（社交娱乐 2025 年 61.8 亿元，2026 年二季度同比 −16%，伪壁垒 M9）；AI 内容的版权规则尚未落地。

版权保护加强（打击 AI 翻唱侵权）则对正版平台有利。')) AS v(business,position,name,participant,trend,key_scale,analysis)
JOIN vi_business_base b ON b.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND b.code=v.business;

INSERT INTO vi_entity_base (company_id,business_id,name,ticker,relation,segment,key_metrics,strategy,vs_us,threat,trend)
SELECT (SELECT id FROM vi_company_base WHERE code = '01698.HK'),b.id,v.name,v.ticker,v.relation,v.segment,v.key_metrics,v.strategy,v.vs_us,v.threat,v.trend
FROM (VALUES
('B1', '网易云音乐', '9899.HK', '直接竞争', '在线音乐（年轻用户、社区）', '月活（2026H1）：2.21 亿人
付费率（2026H1）：31.2%
价格（2026H1）：黑胶 VIP 约 18 元/月；学生会员、88VIP 更低
毛利率（2026H1）：37.2%
增速（2026H1）：3.4%', '社区与评论、独立音乐人（注册超 125 万）、学生与家庭会员追求规模；2026 年上半年加大品牌与获客投放。', '强：社区氛围与年轻用户、付费率更高（31% 对 24%）、受汽水冲击小（用户重合约 30%）。弱：ARPPU 约为腾讯音乐一半（6.4 对 12.5 元）、头部版权少、毛利率低约 7 个百分点、销售费用率 7.5%。', '中', '稳定'),
('B1', '汽水音乐', NULL, '直接竞争', '免费听歌（下沉、轻度、男性用户为主）', '月活（2026-07）：1.7 亿人
价格（2026-07）：VIP 8 元/月、SVIP 18 元/月；每天看约 80 秒广告换全天免费
增速（2026-07）：68.7%', '抖音导流（“抖汽互通”）、免费＋广告变现、热歌优先（Top1000 中 86% 来自抖音）；对三大唱片“必采”，对周杰伦等头部艺人“单点突破”获取非独家版权；翻唱与 UGC 约占版权成本的 30%。', '强：发现入口在抖音、免费、热歌更新快、背靠字节的广告系统。弱：曲库约 5,000 万首、经典与港台版权缺口大；30 日留存约 10%、主动打开率不到 20%；会员渗透率不到 10%（含激励兑换水分）；内部自负盈亏考核。', '高', '上升'),
('B1', '番茄音乐', NULL, '替代品', '下沉与中老年用户、听书与短剧一体', '月活（2026-07）：0.4553 亿人
价格（2026-07）：免费为主', '依托番茄小说、红果短剧导流，音乐与有声书、短剧打通。', '强：字节全家桶流量。弱：音乐是附属功能，2026 年二季度各月月活环比为负。', '低', '下降'),
('B1', '抖音（作为音乐发现与收听场景）', NULL, '替代品', '短视频 BGM、热歌发现', '价格（2026-09）：免费', '版权方的宣发主阵地；用户在短视频里“听过”热歌，部分需求不再需要打开音乐 App。', '强：掌握发现入口与年轻用户时长。弱：不提供完整收听、歌单与收藏体验。', '高', '上升'),
('B1', 'Spotify', 'SPOT.N', '标杆对标', '全球在线音乐（订阅＋广告）', '月活（2026H1）：7.77 亿人
付费率（2026H1）：38.6%
价格（2026H1）：美国约 11.99 美元/月', '全球扩张、提价、把播客与有声书打包进会员；付给版权方约 60%—70%。', '对照意义：付费率比腾讯音乐高约 14 个百分点，说明国内付费率还有空间；但毛利率只有 30% 出头，说明腾讯音乐的毛利率优势来自中国的产业结构（上游分散），而不只是公司自身。', '低', '稳定'),
('B1', 'AI 音乐生成平台（Suno、音潮等）', NULL, '替代品', '内容供给', '价格（2026-08）：按创作次数或会员收费', '一句话写歌、照片写歌；单首成本可低至几毛钱。', '强：供给成本趋近于零。弱：版权与授权规则未定，播放占比只有 1%—3%，平台目前不给 AI 歌曲结算版税。', '低', '上升')) AS v(business,name,ticker,relation,segment,key_metrics,strategy,vs_us,threat,trend)
JOIN vi_business_base b ON b.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND b.code=v.business;

INSERT INTO vi_lnk_biz_model_qual_basis (biz_model_id,fact_id)
SELECT x.id,f.id FROM (VALUES
('B1', 'B1', '付费用户 1.274 亿、ARPPU 11.9 元，月活连续下滑'),
('B1', 'B1', '同业对比：付费率 24% 对 31%、39%；毛利率 44% 对 37%、30% 出头'),
('B1', 'B1', '汽水音乐月活 1.7 亿，定价约为 QQ 音乐的三分之一'),
('B1', 'B1', '汽水音乐的打法：抖音热歌、对三大唱片“必采”、曲库约 5,000 万首'),
('B1', 'B2', 'AI 音乐：日上传量约 40%，播放只占 1%—3%'),
('B1', 'B2', '管理层：竞争冲击轻度用户，超级会员稳定'),
('B1', 'B2', '经营费用率从 2021 年 21% 降到 2025 年 15%'),
('B1', 'B2', '续费率 80% 以上；付费墙比例说法不一'),
('B1', 'B2', '销售费用率约 3%，2026 年一季度销售费用 +36%'),
('B1', 'B3', '2025 年收入 329.0 亿元（+15.8%），订阅 176.6 亿元'),
('B1', 'B3', '2026 年二季度：喜马拉雅并表 4.07 亿元，社交娱乐 −16%'),
('B1', 'B3', '付费用户 1.274 亿、ARPPU 11.9 元，月活连续下滑'),
('B1', 'B3', '同业对比：付费率 24% 对 31%、39%；毛利率 44% 对 37%、30% 出头'),
('B1', 'B3', '毛利率从 2021 年 30% 升到 2025 年 44%，2026 年下半年同比略降'),
('B1', 'B3', '社交娱乐收入持续收缩'),
('B1', 'B3', '经营费用率从 2021 年 21% 降到 2025 年 15%'),
('B1', 'B3', '续费率 80% 以上；付费墙比例说法不一'),
('B1', 'B4', '2025 年收入 329.0 亿元（+15.8%），订阅 176.6 亿元'),
('B1', 'B4', '上游分散：国内前五大唱片公司约 29%，平台付给版权方约 45%—55%'),
('B1', 'B4', '付费用户 1.274 亿、ARPPU 11.9 元，月活连续下滑'),
('B1', 'B4', '同业对比：付费率 24% 对 31%、39%；毛利率 44% 对 37%、30% 出头'),
('B1', 'B4', '毛利率从 2021 年 30% 升到 2025 年 44%，2026 年下半年同比略降'),
('B1', 'B4', '经营性投入资本约等于商誉，剔除商誉后为负'),
('B1', 'B4', '经营现金流约 100 亿元，与经调整净利相当'),
('B1', 'B4', '经营费用率从 2021 年 21% 降到 2025 年 15%'),
('B1', 'B4', '续费率 80% 以上；付费墙比例说法不一'),
('B1', 'B5', '2025 年收入 329.0 亿元（+15.8%），订阅 176.6 亿元'),
('B1', 'B5', '上游分散：国内前五大唱片公司约 29%，平台付给版权方约 45%—55%'),
('B1', 'B5', '付费用户 1.274 亿、ARPPU 11.9 元，月活连续下滑'),
('B1', 'B5', '同业对比：付费率 24% 对 31%、39%；毛利率 44% 对 37%、30% 出头'),
('B1', 'B5', '对外投资 191 亿元：Spotify、UMG、WMG、SM 娱乐'),
('B1', 'B5', '毛利率从 2021 年 30% 升到 2025 年 44%，2026 年下半年同比略降'),
('B1', 'B5', '版权授权：期限 1—3 年，最低保底＋收入分成'),
('B1', 'B5', '经营性投入资本约等于商誉，剔除商誉后为负'),
('B1', 'B5', '经营现金流约 100 亿元，与经调整净利相当'),
('B1', 'B5', '经营费用率从 2021 年 21% 降到 2025 年 15%'),
('B1', 'B5', '续费率 80% 以上；付费墙比例说法不一'),
('B1', 'B5', '自制音乐播放份额约 20%—30%，已超过三大唱片')) AS v(business,key,title)
JOIN vi_business_base b ON b.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND b.code=v.business
JOIN vi_biz_model_base x ON x.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code=v.key AND x.business_id=b.id
JOIN vi_fact_base f ON f.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND f.title=v.title ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_biz_model_qual_basis (biz_model_id,fact_id)
SELECT x.id,f.id FROM (VALUES
('B1', 'B2', '毛利率从 2021 年 30% 升到 2025 年 44%，2026 年下半年同比略降'),
('B1', 'B2', '自制音乐播放份额约 20%—30%，已超过三大唱片')) AS v(business,key,title)
JOIN vi_business_base b ON b.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND b.code=v.business
JOIN vi_biz_model_base x ON x.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code=v.key AND x.business_id=b.id
JOIN vi_fact_base f ON f.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND f.title=v.title ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_value_chain_qual_basis (value_chain_id,fact_id)
SELECT x.id,f.id FROM (VALUES
('B1', '付费用户（超级会员、大众会员、价格敏感用户）', '付费用户 1.274 亿、ARPPU 11.9 元，月活连续下滑'),
('B1', '付费用户（超级会员、大众会员、价格敏感用户）', '汽水音乐月活 1.7 亿，定价约为 QQ 音乐的三分之一'),
('B1', '场馆、票务平台、艺人经纪（SM 娱乐、Black Label、太合等）', '2025 年收入 329.0 亿元（+15.8%），订阅 176.6 亿元'),
('B1', '场馆、票务平台、艺人经纪（SM 娱乐、Black Label、太合等）', '毛利率从 2021 年 30% 升到 2025 年 44%，2026 年下半年同比略降'),
('B1', '市场监管总局、国家版权局、网信部门', '监管：2021 年解除独家版权，2026 年喜马拉雅收购附条件批准'),
('B1', '市场监管总局、国家版权局、网信部门', '社交娱乐收入持续收缩'),
('B1', '广告主', '2026 年二季度：喜马拉雅并表 4.07 亿元，社交娱乐 −16%'),
('B1', '抖音（音乐发现的起点）', '汽水音乐的打法：抖音热歌、对三大唱片“必采”、曲库约 5,000 万首'),
('B1', '环球、索尼、华纳；杰威尔、华研、太合、滚石、摩登天空；独立音乐人；音著协', '上游分散：国内前五大唱片公司约 29%，平台付给版权方约 45%—55%'),
('B1', '环球、索尼、华纳；杰威尔、华研、太合、滚石、摩登天空；独立音乐人；音著协', '版权授权：期限 1—3 年，最低保底＋收入分成'),
('B1', '腾讯生态（微信、QQ、视频号、元宝），应用商店与手机、车机预装', '管理层：竞争冲击轻度用户，超级会员稳定'),
('B1', '腾讯生态（微信、QQ、视频号、元宝），应用商店与手机、车机预装', '销售费用率约 3%，2026 年一季度销售费用 +36%')) AS v(business,key,title)
JOIN vi_business_base b ON b.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND b.code=v.business
JOIN vi_value_chain_base x ON x.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.participant=v.key AND x.business_id=b.id
JOIN vi_fact_base f ON f.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND f.title=v.title ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_entity_qual_basis (entity_id,fact_id)
SELECT x.id,f.id FROM (VALUES
('B1', 'AI 音乐生成平台（Suno、音潮等）', 'AI 音乐：供给多但有效播放少'),
('B1', 'AI 音乐生成平台（Suno、音潮等）', 'AI 音乐：日上传量约 40%，播放只占 1%—3%'),
('B1', 'Spotify', '上游分散：国内前五大唱片公司约 29%，平台付给版权方约 45%—55%'),
('B1', 'Spotify', '同业对比：付费率 24% 对 31%、39%；毛利率 44% 对 37%、30% 出头'),
('B1', '抖音（作为音乐发现与收听场景）', '汽水音乐的打法：抖音热歌、对三大唱片“必采”、曲库约 5,000 万首'),
('B1', '汽水音乐', '汽水音乐月活 1.7 亿，定价约为 QQ 音乐的三分之一'),
('B1', '汽水音乐', '汽水音乐的打法：抖音热歌、对三大唱片“必采”、曲库约 5,000 万首'),
('B1', '番茄音乐', '汽水音乐月活 1.7 亿，定价约为 QQ 音乐的三分之一'),
('B1', '网易云音乐', '同业对比：付费率 24% 对 31%、39%；毛利率 44% 对 37%、30% 出头'),
('B1', '网易云音乐', '网易云音乐 2026 年上半年：收入 +3.4%、会员订阅 +5.3%、毛利率 37.2%')) AS v(business,key,title)
JOIN vi_business_base b ON b.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND b.code=v.business
JOIN vi_entity_base x ON x.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.name=v.key AND x.business_id=b.id
JOIN vi_fact_base f ON f.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND f.title=v.title ON CONFLICT DO NOTHING;

INSERT INTO vi_moat_base (company_id, business_id, code, title, moat_type, verdict, strength, trend, mechanism, financial_link, evidence, counter, replication, threats, check_metric, check_op, check_threshold, check_years) VALUES
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), (SELECT id FROM vi_business_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code='B1'), 'M1', '规模采购下的上游议价权（国内版权方分散、平台集中）', '规模经济', '真实壁垒', '强', '稳定', '在上游分散、下游集中的结构里（V2），腾讯音乐约占下游三分之二，是版权方离不开的买家：平台付给版权方的比例（约 45%—55%）低于海外（60%—70%）；规模越大，最低保底金摊得越薄。', '毛利率高出同业 7—12 个百分点（B9）；经营性投入资本约等于商誉，按含商誉的投入资本算税后经营回报约 39%（B9）。', '毛利率 2021—2025 年 30% → 44%，取消独家后版权成本率下降；自制音乐播放份额 20%—30% 已超过三大唱片；腾讯系与三大唱片交叉持股、长期续约。', '优势主要来自产业结构，网易云同样受益（见 M1 反方）；上游有重新集中的力量（V2）。', '需要数亿付费规模和多年保底金。字节有资本也有流量，但付费用户规模短期复制不了（汽水会员渗透率不到 10%）。对照对手：Spotify。', '上游集中化（三大唱片、AI 授权规则，V2）；“抖汽互通”让版权方转向字节（V5）；监管限制非独家授权条款（V11）。', '毛利率', '<', 0.4, 2),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), (SELECT id FROM vi_business_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code='B1'), 'M2', '头部华语曲库与长期授权关系', '牌照与资源', '局部优势', '中', '削弱', '周杰伦（杰威尔）、华研等头部华语版权与约 2.6 亿首曲库，覆盖 95% 以上华语热门。行业观点是：核心曲库只占约 1%，却撬动了较高的付费转化。', '付费墙歌曲比例与付费转化；QQ 音乐 20—40 元的定价。', '曲库约 2.6 亿首，网易云约 1.6 亿首，汽水约 5,000 万首；汽水在经典曲目、港台与韩国厂牌上仍有明显缺口。', '2021 年起不能独家，曲库差距可以用钱缩小（论证见 M1 反方）；轻度用户只听抖音热歌，不在乎曲库是否完整。', '头部华语艺人的非独家授权可以用钱买到，两到三年能补齐主要曲库；难复制的是老歌长尾和港台小厂牌的完整授权。', '授权到期（1—3 年）续约时版权方要价；字节高价采购；喜马拉雅收购附条件要求非独家授权。', NULL, NULL, NULL, NULL),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), (SELECT id FROM vi_business_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code='B1'), 'M3', '转换成本（歌单收藏、曲库差异、超级会员权益）', '转换成本', '局部优势', '中', '削弱', '三层叠加：1）歌单、收藏与多年听歌记录：重度用户积累越久越难搬；2）曲库差异（M2）放大前者：导入工具只能搬“歌名”，新平台没有授权的歌会变灰，推荐也要重新学习；3）超级会员权益（M5）：演唱会优先购票、Bubble、周边，换平台就要放弃。付费习惯属于整个品类，不属于腾讯音乐，免费模式会直接瓦解它，不算壁垒。', '2022—2025 年 ARPPU 从 8.9 元升到 11.9 元，主要靠回收折扣，付费用户同期仍在增长：涨价没赶走用户。超级会员 2,000 万以上 × 约 20 元/月（摩根大通估算）≈ 48 亿元/年，约占 2025 年订阅收入 176.6 亿元的 27%：这部分锁定最强。', 'QQ 音乐月活同比只降 0.7%，酷狗、酷我降 10% 以上（中金月度跟踪）：流失集中在积累少的轻度用户。管理层称超级会员未受影响；汽水冲击网易云大于腾讯音乐（国信 2025-11）（论证见 M3 正方）。', '轻度、价格敏感用户（酷狗、酷我为主）积累少，转换成本接近零，与汽水重合约 60%；付费用户 2026 年两个季度没有净增；摩根大通模型季度留存约 78%，“续费率 80%”无周期与口径，不作证据；2026 年一季度销售费用 +36%、推出酷狗免费版，说明要花钱留人（见 M3 反方）。', '—（转换成本属于用户，不是对手能直接复制的资产；对手靠免费与导流绕开它）。对照对手：汽水音乐。', '免费模式拉低价格锚；歌单迁移工具降低转换成本（待核验）。', '业务量同比', '<', 0, 2),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), NULL, 'M4', '腾讯生态流量与低获客成本', '生态与渠道', '局部优势', '中', '稳定', '微信、QQ 的账号与入口让获客几乎不花钱，腾讯不单独收流量费（年报关联交易里没有购买流量一项）。视频号是腾讯自己掌握开关的期权：识曲一键跳转 QQ 音乐、音乐垂类由腾讯音乐运营，需要时可以像抖音一样加码导流，不用花钱、也不受制于对手；元宝也已接入。', '销售费用率约 3%，网易云 7.5%：按网易云的费率获客，每年要多花约 15 亿元，约为 2027 年核心盈利的 17%。', '2025 年销售费用 9.41 亿元（收入的 2.9%）；已接管视频号音乐垂类运营，《缠缚》经视频号推广单日播放峰值超 600 万（2025 年年报）；视频号日活约 6.5 亿、总时长约为抖音主站的 60%，仍在增长（专家交流，2026-04）。', '音乐的发现起点在抖音（V5）；2026 年一季度销售费用 +36%。视频号能放大导流，但未必能“造爆款”：45 岁以上用户约占一半，新歌走红靠年轻用户与创作者自发使用（论证见 M4）。', '只有字节能复制，而且已经复制（抖音→汽水）。', '抖音流量优势扩大；腾讯集团可能让腾讯音乐承担生态任务（R3）。', NULL, NULL, NULL, NULL),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), (SELECT id FROM vi_business_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code='B1'), 'M5', 'IP 与粉丝经济（演唱会、周边、艺人经纪、超级会员权益）', '工艺与组织', '待验证', '弱', '增强', '把演唱会、周边、粉丝俱乐部、Bubble 打包进超级会员，用 IP 锁定高价值用户；投资 SM 娱乐、Black Label 向上游延伸。', '营销及消费类收入高速增长（B5）、ARPPU 提升；但演出拉低了毛利率。', '超级会员 2025 年末超过 2,000 万；为 G-DRAGON 操盘 20 场亚太巡演。', '演出与经纪毛利率低，正在拉低毛利率；业务可被复制，公司也没有披露超级会员留存数据（论证见 M5）。', '一到两年可复制演出与周边业务；难复制的是与唱片公司和艺人的长期关系。', '演出市场周期与监管；粉丝经济集中于少数艺人。', NULL, NULL, NULL, NULL),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), (SELECT id FROM vi_business_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code='B1'), 'M6', '伪壁垒：用户规模（5 亿月活）', '网络效应', '伪壁垒', '无', '削弱', '用户多本身并不让每个用户得到更多价值，音乐播放没有网络效应；规模的作用只是摊薄版权保底金（已计入 M1）。', '—', '月活 5.56 亿 → 5.28 亿仍在流失，规模没能阻止汽水一年拿到 1.7 亿月活。', '社交功能（全民 K 歌、评论、Bubble）有弱网络效应，但规模有限。', '—', '—', NULL, NULL, NULL, NULL),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), (SELECT id FROM vi_business_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code='B1'), 'M7', '伪壁垒：历史独家版权', '牌照与资源', '伪壁垒', '无', '削弱', '2021 年以前靠独家版权锁定用户；这一优势已被监管取消。', '—', '2021 年 7 月被责令解除独家版权；2026 年收购喜马拉雅也附带非独家授权的条件。', '长期合作关系和持股仍有残余影响（已计入 M2）。', '—', '—', NULL, NULL, NULL, NULL),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), NULL, 'M8', '伪壁垒：账上净现金与对外股权', '牌照与资源', '伪壁垒', '无', '稳定', '净现金约 273 亿元、对外股权约 191 亿元是资源，不是竞争优势：它们不阻止竞争者，价值取决于会不会回到股东手里。', '见判断 J-CASH 与 J-INV。', '2026 年刚用约 86 亿元现金收购喜马拉雅；同时单季回购 4 亿美元。', '现金让公司能在竞争中持续投入与回购，是“防守弹药”。', '—', '—', NULL, NULL, NULL, NULL),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), (SELECT id FROM vi_business_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code='B1'), 'M9', '伪壁垒：社交娱乐（直播打赏）', '生态与渠道', '伪壁垒', '无', '削弱', '直播打赏收入依赖监管尺度和流量，不是可持续的竞争优势。', '—', '社交娱乐收入 2025 年 −7.3%，2026 年二季度 −16.4%，占总收入降到 15%。', '分成比例下降让这块毛利率改善。', '—', '直播监管。', NULL, NULL, NULL, NULL);

INSERT INTO vi_lnk_moat_qual_basis (moat_id, fact_id, "createdAt", "updatedAt")
SELECT x.id, y.id, now(), now() FROM (VALUES ('M1', '上游分散：国内前五大唱片公司约 29%，平台付给版权方约 45%—55%'), ('M1', '毛利率从 2021 年 30% 升到 2025 年 44%，2026 年下半年同比略降'), ('M1', '自制音乐播放份额约 20%—30%，已超过三大唱片'), ('M1', '同业对比：付费率 24% 对 31%、39%；毛利率 44% 对 37%、30% 出头'), ('M1', '经营性投入资本约等于商誉，剔除商誉后为负'), ('M2', '汽水音乐的打法：抖音热歌、对三大唱片“必采”、曲库约 5,000 万首'), ('M2', '版权授权：期限 1—3 年，最低保底＋收入分成'), ('M2', '汽水音乐月活 1.7 亿，定价约为 QQ 音乐的三分之一'), ('M3', '付费用户 1.274 亿、ARPPU 11.9 元，月活连续下滑'), ('M3', '续费率 80% 以上；付费墙比例说法不一'), ('M3', '管理层：竞争冲击轻度用户，超级会员稳定'), ('M3', '同业对比：付费率 24% 对 31%、39%；毛利率 44% 对 37%、30% 出头'), ('M4', '销售费用率约 3%，2026 年一季度销售费用 +36%'), ('M4', '管理层：竞争冲击轻度用户，超级会员稳定'), ('M4', '汽水音乐的打法：抖音热歌、对三大唱片“必采”、曲库约 5,000 万首'), ('M5', '2025 年收入 329.0 亿元（+15.8%），订阅 176.6 亿元'), ('M5', '毛利率从 2021 年 30% 升到 2025 年 44%，2026 年下半年同比略降'), ('M5', '管理层：竞争冲击轻度用户，超级会员稳定'), ('M6', '付费用户 1.274 亿、ARPPU 11.9 元，月活连续下滑'), ('M6', '汽水音乐月活 1.7 亿，定价约为 QQ 音乐的三分之一'), ('M7', '监管：2021 年解除独家版权，2026 年喜马拉雅收购附条件批准'), ('M8', '现金等 442 亿元，借款与票据约 165 亿元'), ('M8', '对外投资 191 亿元：Spotify、UMG、WMG、SM 娱乐'), ('M9', '社交娱乐收入持续收缩')) v(k1, k2)
JOIN vi_moat_base x ON x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = v.k1 JOIN vi_fact_base y ON y.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND y.title = v.k2;

INSERT INTO vi_governance_base (company_id,element,title,analysis,counter)
SELECT (SELECT id FROM vi_company_base WHERE code = '01698.HK'),v.* FROM (VALUES
('股权治理', '腾讯控股、不同投票权、开曼注册加协议控制', '公司 2018 年 12 月在纽交所上市、2022 年 9 月以介绍方式在港交所交易，控股股东为腾讯控股，采用不同投票权架构并以协议控制境内运营实体。监管层面：2021 年 7 月被责令解除独家音乐版权，2026 年 5 月收购喜马拉雅获附条件批准。', '不同投票权与协议控制结构下，中小股东对资本运作与关联交易缺少制衡；境内资金汇出受外汇管理与法定储备金限制，截至 2025 年末未计入预扣税的未分派利润 172.47 亿元、未确认所得税负债 17.25 亿元；少数股东权益与损益见依据指标。'),
('管理激励', '激励以股份结算为主，并购对价中含创始人保证股份', '收购喜马拉雅的对价里包含以股份结算的创始人保证股份负债 3.24 亿元，另有少数股东卖出期权负债 4.48 亿元、投资应付款 4.10 亿元；国际财务报告准则利润与经调整利润的差异主要来自股权激励、收购摊销与一次性收益。', '现有底稿未记录管理层股权激励的考核门槛与摊薄上限，无法判断激励是否与股东回报对齐；股份对价与期权负债会稀释中小股东。'),
('资本配置', '2026 年回购与分红加码，但靠境外发债衔接，回报政策尚未制度化', '2025 年 3 月宣布 10 亿美元回购计划（2027 年 3 月到期），截至 2026-08-27 剩余约 5.44 亿美元；2026 年 9 月发行 5 亿美元 5.050%（2031 年到期）与 5 亿美元 5.650%（2036 年到期）优先无抵押票据，净额约 9.92 亿美元，用于境外债务再融资和股份回购。收购喜马拉雅总对价约 140 亿元，其中现金约 86 亿元；对外持有 Spotify、环球音乐、华纳音乐与 SM 娱乐等股权，2025 年取得环球音乐约 2% 股权并确认视同处置收益 23.7 亿元。', '现金大部分在境内，而回购与分红在境外支付，需要境外融资衔接；没有正式的股东回报政策，历史股东回报率偏低；喜马拉雅商誉约 92 亿元且不可税前扣除，回报尚未证明。利润和超额现金未按预期回到股东的下行风险在风险分析 R3 立项。'),
('披露财务', '轻资产、负营运资本，现金转化清晰，但 2026 年起停披季度经营指标', '预收会员费与应付版权方构成负营运资本，经营现金流约等于经调整净利，资本开支很轻；剔除商誉后经营性投入资本为负；授权期限与付费方式在 20-F 中披露（主要为 1—3 年非独家授权）。', '自 2026 年起停止披露季度在线音乐月活、付费用户和 ARPPU，只在年报披露年末付费用户总数；2026 年起"订阅收入"改称"会员服务"并并入喜马拉雅长音频会员，与 2025 年及以前不完全可比。停披之后内生增长难以按季跟踪，是估值跟踪上的实质缺口。')) AS v(element,title,analysis,counter)
ON CONFLICT (company_id,element) DO NOTHING;

INSERT INTO vi_lnk_governance_qual_basis (governance_id,fact_id)
SELECT g.id,f.id FROM (VALUES
('披露财务', '会员收入口径改变'),
('披露财务', '停披决定'),
('披露财务', '剔除商誉后投入资本为负'),
('披露财务', '授权期限与付费方式'),
('披露财务', '负营运资本释放现金'),
('管理激励', '交易对价与商誉'),
('股权治理', '上市与资本运作历程'),
('股权治理', '利润汇出的预提税与外汇限制'),
('股权治理', '反垄断附条件批准'),
('股权治理', '解除独家版权'),
('资本配置', '交易对价与商誉'),
('资本配置', '借款与对价、回购同期发生'),
('资本配置', '发行美元票据'),
('资本配置', '回购计划进展'),
('资本配置', '持股构成'),
('资本配置', '环球音乐股份实物分派')) AS v(element,title)
JOIN vi_governance_base g ON g.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND g.element=v.element
JOIN vi_fact_base f ON f.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND f.title=v.title ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_governance_quant_basis (governance_id,metric_id)
SELECT g.id,m.id FROM (VALUES
('披露财务', '01698.HK-D008'),
('披露财务', '01698.HK-D009'),
('披露财务', '01698.HK-D010'),
('披露财务', '01698.HK-D011'),
('披露财务', '01698.HK-D028'),
('披露财务', '01698.HK-D029'),
('管理激励', '01698.HK-D007'),
('管理激励', '01698.HK-D008'),
('股权治理', '01698.HK-D018'),
('股权治理', '01698.HK-D023'),
('资本配置', '01698.HK-D013'),
('资本配置', '01698.HK-D014'),
('资本配置', '01698.HK-D015'),
('资本配置', '01698.HK-D031'),
('资本配置', '01698.HK-D034'),
('资本配置', '01698.HK-D035'),
('资本配置', '01698.HK-D036'),
('资本配置', '01698.HK-D037')) AS v(element,code)
JOIN vi_governance_base g ON g.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND g.element=v.element
JOIN vi_metric_base m ON m.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND m.code=v.code ON CONFLICT DO NOTHING;

UPDATE vi_company_base SET layer_reason = '轻资产平台，资产价值说明不了价值；增长取决于超额回报能维持多久（J-GROW-N）与新增投入能赚多少（J-GROW-R），两者尚未定论，先以不增长的盈利能力价值作结论，增长只作参照。见 J-LAYER。
估计误差与跟踪难点：停止披露季度经营指标；增长路径区间很宽；价值对股东回报率极其敏感。'
WHERE id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '营业收入', '单季', '亿元', '2024Q1', '2024-03-31', 67.68, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '单季', '亿元', '2024Q1', '2024-03-31', 36.2, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '单季', '亿元', '2024Q1', '2024-03-31', 13.87, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '单季', '亿元', '2024Q1', '2024-03-31', 17.61, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '毛利率', '单季', '%', '2024Q1', '2024-03-31', 40.94, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '归母净利润', '单季', '亿元', '2024Q1', '2024-03-31', 14.22, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非国际财务报告准则归母净利润', '单季', '亿元', '2024Q1', '2024-03-31', 17.04, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐付费用户', '时点', '百万人', '2024Q1', '2024-03-31', 113.5, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '单个付费用户月均收入（ARPPU）', '单季', '元', '2024Q1', '2024-03-31', 10.6, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐月活跃用户', '时点', '百万人', '2024Q1', '2024-03-31', 578, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '营业收入', '单季', '亿元', '2024Q2', '2024-06-30', 71.6, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '单季', '亿元', '2024Q2', '2024-06-30', 37.4, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '单季', '亿元', '2024Q2', '2024-06-30', 16.84, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '单季', '亿元', '2024Q2', '2024-06-30', 17.36, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '毛利率', '单季', '%', '2024Q2', '2024-06-30', 42.04, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '归母净利润', '单季', '亿元', '2024Q2', '2024-06-30', 16.82, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非国际财务报告准则归母净利润', '单季', '亿元', '2024Q2', '2024-06-30', 18.73, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐付费用户', '时点', '百万人', '2024Q2', '2024-06-30', 117.0, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '单个付费用户月均收入（ARPPU）', '单季', '元', '2024Q2', '2024-06-30', 10.7, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐月活跃用户', '时点', '百万人', '2024Q2', '2024-06-30', 571, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '营业收入', '单季', '亿元', '2024Q3', '2024-09-30', 70.15, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '单季', '亿元', '2024Q3', '2024-09-30', 38.4, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '单季', '亿元', '2024Q3', '2024-09-30', 16.4, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '单季', '亿元', '2024Q3', '2024-09-30', 15.35, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '毛利率', '单季', '%', '2024Q3', '2024-09-30', 42.64, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '归母净利润', '单季', '亿元', '2024Q3', '2024-09-30', 15.83, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非国际财务报告准则归母净利润', '单季', '亿元', '2024Q3', '2024-09-30', 18.14, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐付费用户', '时点', '百万人', '2024Q3', '2024-09-30', 119.0, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '单个付费用户月均收入（ARPPU）', '单季', '元', '2024Q3', '2024-09-30', 10.8, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐月活跃用户', '时点', '百万人', '2024Q3', '2024-09-30', 576, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '营业收入', '单季', '亿元', '2024Q4', '2024-12-31', 74.58, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '单季', '亿元', '2024Q4', '2024-12-31', 40.3, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '单季', '亿元', '2024Q4', '2024-12-31', 18.01, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '单季', '亿元', '2024Q4', '2024-12-31', 16.27, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '毛利率', '单季', '%', '2024Q4', '2024-12-31', 43.62, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '归母净利润', '单季', '亿元', '2024Q4', '2024-12-31', 19.57, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非国际财务报告准则归母净利润', '单季', '亿元', '2024Q4', '2024-12-31', 22.8, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐付费用户', '时点', '百万人', '2024Q4', '2024-12-31', 121.0, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '单个付费用户月均收入（ARPPU）', '单季', '元', '2024Q4', '2024-12-31', 11.1, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐月活跃用户', '时点', '百万人', '2024Q4', '2024-12-31', 556, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '营业收入', '单季', '亿元', '2025Q1', '2025-03-31', 73.56, 0.086879, '归母含 UMG 实物分派带来的视同处置收益 23.7 亿元。', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '单季', '亿元', '2025Q1', '2025-03-31', 42.2, 0.165746, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '单季', '亿元', '2025Q1', '2025-03-31', 15.84, 0.142033, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '单季', '亿元', '2025Q1', '2025-03-31', 15.52, -0.118683, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '毛利率', '单季', '%', '2025Q1', '2025-03-31', 44.07, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '归母净利润', '单季', '亿元', '2025Q1', '2025-03-31', 42.91, 2.017581, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非国际财务报告准则归母净利润', '单季', '亿元', '2025Q1', '2025-03-31', 21.24, 0.246479, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐付费用户', '时点', '百万人', '2025Q1', '2025-03-31', 122.9, 0.082819, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '单个付费用户月均收入（ARPPU）', '单季', '元', '2025Q1', '2025-03-31', 11.4, 0.075472, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐月活跃用户', '时点', '百万人', '2025Q1', '2025-03-31', 555, -0.039792, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '营业收入', '单季', '亿元', '2025Q2', '2025-06-30', 84.42, 0.17905, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '单季', '亿元', '2025Q2', '2025-06-30', 43.8, 0.171123, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '单季', '亿元', '2025Q2', '2025-06-30', 24.74, 0.469121, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '单季', '亿元', '2025Q2', '2025-06-30', 15.88, -0.085253, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '毛利率', '单季', '%', '2025Q2', '2025-06-30', 44.41, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '归母净利润', '单季', '亿元', '2025Q2', '2025-06-30', 24.09, 0.432224, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非国际财务报告准则归母净利润', '单季', '亿元', '2025Q2', '2025-06-30', 25.74, 0.374266, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐付费用户', '时点', '百万人', '2025Q2', '2025-06-30', 124.4, 0.063248, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '单个付费用户月均收入（ARPPU）', '单季', '元', '2025Q2', '2025-06-30', 11.7, 0.093458, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐月活跃用户', '时点', '百万人', '2025Q2', '2025-06-30', 553, -0.031524, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '营业收入', '单季', '亿元', '2025Q3', '2025-09-30', 84.63, 0.206415, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '单季', '亿元', '2025Q3', '2025-09-30', 45.0, 0.171875, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '单季', '亿元', '2025Q3', '2025-09-30', 24.69, 0.505488, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '单季', '亿元', '2025Q3', '2025-09-30', 14.94, -0.02671, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '毛利率', '单季', '%', '2025Q3', '2025-09-30', 43.51, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '归母净利润', '单季', '亿元', '2025Q3', '2025-09-30', 21.53, 0.360076, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非国际财务报告准则归母净利润', '单季', '亿元', '2025Q3', '2025-09-30', 24.05, 0.325799, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐付费用户', '时点', '百万人', '2025Q3', '2025-09-30', 125.7, 0.056303, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '单个付费用户月均收入（ARPPU）', '单季', '元', '2025Q3', '2025-09-30', 11.9, 0.101852, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐月活跃用户', '时点', '百万人', '2025Q3', '2025-09-30', 551, -0.043403, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '营业收入', '单季', '亿元', '2025Q4', '2025-12-31', 86.41, 0.158622, '2026-03-17 发布：宣布停止披露季度月活、付费用户和 ARPPU；美股次日 −24.7%。', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '单季', '亿元', '2025Q4', '2025-12-31', 45.6, 0.131514, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '单季', '亿元', '2025Q4', '2025-12-31', 25.39, 0.409772, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '单季', '亿元', '2025Q4', '2025-12-31', 15.42, -0.052243, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '毛利率', '单季', '%', '2025Q4', '2025-12-31', 44.69, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '归母净利润', '单季', '亿元', '2025Q4', '2025-12-31', 22.03, 0.125703, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非国际财务报告准则归母净利润', '单季', '亿元', '2025Q4', '2025-12-31', 24.85, 0.089912, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐付费用户', '时点', '百万人', '2025Q4', '2025-12-31', 127.4, 0.052893, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '单个付费用户月均收入（ARPPU）', '单季', '元', '2025Q4', '2025-12-31', 11.9, 0.072072, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '在线音乐月活跃用户', '时点', '百万人', '2025Q4', '2025-12-31', 528, -0.05036, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '营业收入', '单季', '亿元', '2026Q1', '2026-03-31', 78.95, 0.073274, '“在线音乐服务”更名为“音乐相关服务”（含长音频）；会员服务同比 +6.6%（重述口径）。', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '单季', '亿元', '2026Q1', '2026-03-31', 45.68, 0.066293, '2026 年起为“会员服务”（含长音频）；同比按重述后的 2025Q1 数 42.84 亿元计算。', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '单季', '亿元', '2026Q1', '2026-03-31', 19.46, 0.280263, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '单季', '亿元', '2026Q1', '2026-03-31', 13.81, -0.11018, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '毛利率', '单季', '%', '2026Q1', '2026-03-31', 44.91, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '归母净利润', '单季', '亿元', '2026Q1', '2026-03-31', 20.91, -0.512701, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非国际财务报告准则归母净利润', '单季', '亿元', '2026Q1', '2026-03-31', 22.73, 0.070151, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '营业收入', '单季', '亿元', '2026Q2', '2026-06-30', 89.33, 0.058162, '喜马拉雅 5 月 18 日起并表，贡献收入 4.07 亿元；剔除后会员内生增长约持平（摩根大通估算）；回购 4.0 亿美元。', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '单季', '亿元', '2026Q2', '2026-06-30', 47.92, 0.08074, '2026 年起为“会员服务”（含长音频）；同比按重述后的 2025Q2 数 44.34 亿元计算。', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '单季', '亿元', '2026Q2', '2026-06-30', 28.13, 0.162397, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '单季', '亿元', '2026Q2', '2026-06-30', 13.28, -0.163728, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '毛利率', '单季', '%', '2026Q2', '2026-06-30', 44.21, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '归母净利润', '单季', '亿元', '2026Q2', '2026-06-30', 24.71, 0.025737, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非国际财务报告准则归母净利润', '单季', '亿元', '2026Q2', '2026-06-30', 26.86, 0.043512, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '全年', '亿元', '2021', '2021-12-31', 73.33, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2022、2023 年第四季度业绩公告与 2023 年年报（经营指标片段）' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '全年', '亿元', '2022', '2022-12-31', 86.99, 0.186281, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2022、2023 年第四季度业绩公告与 2023 年年报（经营指标片段）' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '全年', '亿元', '2023', '2023-12-31', 120.96, 0.390505, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2022、2023 年第四季度业绩公告与 2023 年年报（经营指标片段）' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '全年', '亿元', '2024', '2024-12-31', 152.3, 0.259094, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '会员（订阅）收入', '全年', '亿元', '2025', '2025-12-31', 176.6, 0.159554, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '全年', '亿元', '2023', '2023-12-31', 52.29, NULL, '在线音乐 173.25 − 订阅 120.96。', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2022、2023 年第四季度业绩公告与 2023 年年报（经营指标片段）' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '全年', '亿元', '2024', '2024-12-31', 65.12, 0.245, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '非订阅音乐收入（广告、演出、周边）', '全年', '亿元', '2025', '2025-12-31', 90.66, 0.392, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '全年', '亿元', '2023', '2023-12-31', 104.27, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2022、2023 年第四季度业绩公告与 2023 年年报（经营指标片段）' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '全年', '亿元', '2024', '2024-12-31', 66.59, -0.361, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '社交娱乐及其他收入', '全年', '亿元', '2025', '2025-12-31', 61.76, -0.073, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '现金、定期存款和短期投资', '时点', '亿元', '2025Q3', '2025-09-30', 360.8, NULL, '季末余额', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '现金、定期存款和短期投资', '时点', '亿元', '2025Q4', '2025-12-31', 380.4, NULL, '季末余额', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '现金、定期存款和短期投资', '时点', '亿元', '2026Q1', '2026-03-31', 410.0, NULL, '季末余额', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '现金、定期存款和短期投资', '时点', '亿元', '2026Q2', '2026-06-30', 442.2, NULL, '季末余额；同期新增借款 131.4 亿元。', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '带息负债（借款＋票据＋租赁）', '时点', '亿元', '2026Q2', '2026-06-30', 168.84, NULL, '季末余额：借款 131.39＋应付票据 33.90＋租赁负债 3.55。', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '回购金额', '单季', '亿美元', '2025Q1', '2025-03-31', 0.645, NULL, '590 万股 ADS，均价 10.8 美元。', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第一至第三季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '回购金额', '单季', '亿美元', '2026Q2', '2026-06-30', 4.0, NULL, '4,350 万股 ADS，均价 9.2 美元。', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2026 年第二季度未经审计财务业绩公告' LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '竞品月活：汽水音乐', '时点', '百万人', '2026M07', '2026-07-31', 170, NULL, '2026 年 7 月数据（第三方监测）：日活 5,969 万；番茄音乐月活 4,553 万。', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '行业竞争资料：汽水音乐、番茄音乐用户规模与定价' LIMIT 1));

INSERT INTO vi_issue_base (company_id, code, title, severity, impact, done_condition, status, progress) VALUES
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'Q01', '安全边际选 10% 还是 30%', '策略', '关注价', '用户确定交易纪律后在估值模型里只保留一档。', '待处理', '两档并列展示（与其他三家公司一致）。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'Q02', '主营三块的 2027 年假设待核验（收入、利润率）', '关键', '主营业务价值（三情景）', '三季报（2026 年 11 月中旬）与年报出来后，对照三块收入与公司整体利润率修正 J-S1—J-S3。', '待处理', '三季报重点：剔除喜马拉雅后的会员收入同比、毛利率是否守住 43%、新一轮回购计划。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'Q03', '流通股数：库存股精确股数待核对', '一般', '每股价值', '取得 2025 年末库存股股数（20-F 或年报），完成股本桥接。', '处理中', '2026-10-28 读取中期报告附注 18、25：已发行 33.016、信托 0.421、回购 0.870、喜马拉雅已发行 1.538＋待发行 0.022 亿股；推算 31.5—31.6，模型用 31.6。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'Q04', '喜马拉雅购买价分摊：版权类无形资产占比', '一般', '收购摊销加回比例（J-S1）', '年报或 20-F 披露无形资产分类后，核对七成加回。', '处理中', '中期报告附注 25：现金对价约 86 亿元、可辨认净资产约 47 亿元、商誉约 92 亿元；现金流量表业务合并现金净支付 74.15 亿元。无形资产分类未披露。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'Q05', '停披季度经营指标后的替代跟踪', '关键', '论点 M3', '用会员服务收入（剔除喜马拉雅）、第三方监测的付费用户与竞品月活替代；年报核对年末付费用户。', '处理中', '2019—2020 年第四季度付费用户也未取得。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'Q06', '境内现金能否回到股东手里', '关键', '股东回报率、超额现金', '确认境内外现金分布、预提税率与外汇安排；跟踪美元票据与借款用途。', '待处理', '2026 年用美元借款和票据支付喜马拉雅现金对价与回购，境内保留人民币存款。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'Q07', '对外投资按最新报告更新', '一般', '对外投资（C5—C7）', '每季报告出来后更新 C5—C7 的账面价值，统一打七折（J-INV）；不跟踪股价日常波动。', '处理中', '当前按 2026 年 6 月末账面价值 227.7 亿元打七折，约 159 亿元（流动其他投资 0.72 在 C1）。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'Q09', '经营所需现金与汇出成本的口径', '一般', '分部加总', '用年报的境内外现金分布与未分派利润更新 C3、C4。', '待处理', '三情景统一扣经营所需现金 40 亿元（J-OPCASH）、预提税 21.7 亿元（J-CASH）。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), 'Q08', '电话会、研报与第三方监测为三级来源', '一般', '事实摘录', '竞争数据、指引转述以公告核对；第三方月活只看趋势。', '待处理', NULL);

INSERT INTO vi_change_log_base (company_id, change_date, title, target, old_value, new_value, reason, basis, verification) VALUES
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026-10-22', '纳入价值投资框架（独立项目，第一家境外上市公司）', '公司、论点、事实、判断、历史财务、估值模型、跟踪；框架增加股价汇率换算', '—', '10 条论点（6 条自动证伪）、27 张事实卡、16 条判断、2017—2025 年历史财务、10 个季度经营数据与付费用户/ARPPU/月活、DDM（股息＋回购）＋现金桥接模型（2026—2035 年逐年假设、三情景、6 个单参数试验）、11 个跟踪事项；港股股价与港元兑人民币自动采集', '用户要求按同一架构再做腾讯音乐，作为独立项目', '2025 年四季度及全年、2025 年一至三季度、2026 年二季度业绩公告；股息、喜马拉雅、美元票据公告；腾讯控股中报；业绩会纪要与卖方、外资研报；东方财富报表；腾讯行情', '2024、2025 年季度收入与归母净利合计与年度公告一致；东方财富 2025 年报表与业绩公告一致；Python 复算与数据库视图结果核对'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026-10-22', '补充商业与壁垒：商业模式、产业链与五力、竞争对手、竞争壁垒、多空辩论、适配度', '新增六张表的内容；新增 4 个来源、11 张事实卡', '框架没有商业模式、产业链、竞对与壁垒的结构化分析', '商业模式 9 个要素；产业链 11 个环节（含五力归类）；竞争对手 6 个；候选壁垒 9 项（真实 1：上游议价权；局部优势 3：曲库、转换成本、腾讯生态；待验证 1：IP 与粉丝经济；伪壁垒 4）；多空辩论 5 场（正方占优 1、势均力敌 2、反方占优 2）；适配度 25/40（合适，更偏现金流价值）', '用户要求补充竞争壁垒、商业模式、竞对和产业链分析，并用辩论方式对抗检验', '岗底斯：卖方行业深度（国信、中金、长江、中信建投）、行业交流纪要、网易云中报点评、汽水音乐专题；公司公告。岗底斯观点 PK 三次调用均超时，辩论由本研究组织', '新增关联 11 张表的条数与脚本预期一致；壁垒自动检查（毛利率、付费用户同比）未触发；估值与论点检查结果不变'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026-10-22', '主估值改为分部加总，股息贴现作交叉验证', '估值模型、情景、分部估值项；新增判断 J-SOTP-E、J-SOTP-M、J-SOTP-C、J-SOTP-I', '股息贴现（股息＋回购）为唯一估值：基准 44.58 元；现金只释放约 100 亿元，对外投资不计入', '核心盈利 90.1 亿元（2027 年）×13.1 倍＋可用净现金 231.7 亿元＋对外投资（折后）159.9 亿元−少数股东 28.0 亿元：基准每股 49.10 元；悲观 29.27 元、乐观 72.84 元；市场隐含核心倍数约 5.5 倍', '用户要求按“核心业务盈利×合理倍数＋可用净现金＋对外投资”估值，并做深度优化', '2026 年二季报资产负债表；2025 年年报未分派利润与预提税；收购摊销；同业与卖方倍数；价值驱动公式', 'Python 独立复算三情景的核心盈利、倍数、可用净现金、对外投资与每股价值，与数据库视图一致'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026-10-23', '商业模式分析重构：论点与多空辩论合并，同一观点只写一处', '论点与辩论、竞争壁垒、商业模式、产业链与五力、适配度的关联，参数判断与跟踪事项里的论点编号', '投资论点 10 条＋多空辩论 5 场，分在“研究”“商业与壁垒”两组；同一观点在论点、辩论、壁垒、产业链里重复（例如版权护城河同时写在 T1、D1、M1、M2、V2）', '论点与辩论 7 条（辩论过 5 条，带自动检查 6 条）：T1 上游议价权与曲库（原 T1＋D1）、T2 腾讯生态入口（原 D4）、T3 免费模式只分流轻度用户（原 T2＋D2＋T8）、T4 多元变现（原 T3＋D3＋T7）、T5 治理与股东回报（原 T5＋D5＋T9）、T6 利润是真现金（原 T4）、T7 借钱回购但保持净现金（原 T6）；原 T10（监管）并入产业链 V11。商业模式、产业链、竞争壁垒里与论点重复的论证改成按编号引用；产业链的同业、进入者、替代品关联到具体对手。原 T2 标“存疑”与辩论 D2 的“势均力敌”不一致，按辩论记为“观察”。', '用户要求把“研究”和“商业与壁垒”合并为“商业模式分析”，尽量减少冗余、确保内容完整', '框架迁移 2026-10-23d（多空辩论并入论点：正方占优→成立、势均力敌→观察、反方占优→存疑）；内容来自原论点、辩论与各表，没有新增研究结论', 'tools/content_audit.py：重构前研究文字里 432 个带单位的数字，重构后只有 1 个找不到（“28 元”，J-PAYOUT 里写作“28.0 元”）；行与行之间共有的长片段从 57 对降到 38 对（剩下的多是事实卡与引用它的行）。估值不变：股息贴现 24.51、44.59、66.65 元，分部加总 29.27、49.10、72.84 元；C09、C14、C15、C16 通过，5 项非伪壁垒都关联了辩论过的论点。'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026-10-27', '分部加总：补充“能拆开算”的论证与多余现金测算（估值不变）', '判断 J-REL、J-SOTP-C、J-CASH 的文字', '只写了核心盈利不含利息；可用净现金只有余额拆分，浮存金只扣 20 亿元的理由一句话带过；J-CASH 写“真正的超额现金约 190 亿元”，与分部加总基准口径不一致', 'J-REL：拆开算的三个条件；整体市盈率（约 36.1 元）、股息贴现（44.6 元）、分部加总（49.1 元）对应现金回到股东的三种程度；卖方 9 倍换成核心口径约 6.7 倍。J-SOTP-C：浮存金 2021—2026 年逐年核对、核心自由现金流 2022—2025 年对税后核心经营利润 1.33 倍、往后每年多余现金约 78 亿元、过去只还 38%。J-CASH：说明股息贴现与分部加总对浮存金的不同口径。', '有人质疑“净利润已含投资部分，分部估值重复”；用户要求补强多余现金测算并论证主业单独估值', '旧版东方财富报表（2021—2026 年中）；当时的 2027 年模型预测', '分部加总 29.30、49.12、72.87 元与股息贴现 24.54、44.63、66.70 元与修改前一致（只改文字）'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026-10-28', '估值重构为三块：主营三块盈利×倍数＋可分配自由现金＋对外投资七折；删除逐年预测与股息贴现', '估值模型、情景、经营分部（新增 S1—S3）、分部估值项、判断（20 条减为 6 条）、假设依据与风险的跟踪指标、逐年假设与单参数试验（删除）', '核心盈利 90.1 亿元（2027 年，整体一个数）×13.1 倍＋可用净现金（悲观、乐观另设经营所需与预提税）＋对外投资（悲观五折、乐观八五折）；股息贴现交叉验证；判断 20 条', '主营三块（2027 年基准）：会员订阅 208 亿元×42%、非订阅音乐 117 亿元×15%（13.1 倍）、社交娱乐 48 亿元×15%（萎缩年金 6.0 倍），折回 2026-06-30 半年；自由现金＝442.2−168.8−20−21.7；对外投资 228.4×70%；三情景只改主营。判断 6 条：J-S1、J-S2、J-S3、J-R、J-CASH、J-INV。跟踪指标 8 个。', '用户要求估值与财务模型分成三块（主营分三部分、可分配的自由现金、对外投资统一按最新报告打七折），删掉股息贴现，并精简假设与跟踪', '2025 年报（只有一个经营分部，不披露分业务成本）；季度收入构成；摩根大通非订阅收入构成（2026-08）；原模型 2027 年核心经营利润 106.3 亿元', '三块合计收入 373 亿元、税前 112.1 亿元，与原模型 2027 年核心经营利润加回收购摊销一致；三情景每股价值见估值结论'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026-10-28', '页面合并为「估值模型」；「财务模型」改为券商研报式预测（2026E—2028E）', '估值、估值模型、情景三页合并；新增财务预测表与判断 J-FIN；三块收入判断补逐年数', '估值、模型底稿 / 估值模型、模型底稿 / 情景三页内容重复；财务模型页只显示三块估值', '「估值模型」：总览＋业务估值、资产估值与调整、情景、模型参数四个编辑标签。「财务模型」：2023A—2028E 利润表与现金摘要，2026E—2028E 收入 355、373、383 亿元，归母 87.8、86.7、88.8 亿元，经调整 100.8、102.7、104.8 亿元，期末净现金 273、280、285 亿元。判断 7 条。', '用户要求估值模型保持简单的三块框架给出直观结论，财务模型做成券商研报后面那种具体的财报数据预测', '三大报表 2023—2025 年；季度收入构成；2026 年上半年实际；原模型 2027 年口径', '2027E 核心经营利润 106.3＋七成收购摊销 6.3＝112.6 亿元，与估值模型三块合计税前 112.1 亿元相差 0.4%；2026E 期末净现金 273.2 亿元与 6 月末实际 273.4 亿元一致'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026-10-28', '经营所需现金从 20 亿元改为 40 亿元，新增判断 J-OPCASH', '分部估值项 C3；判断 J-OPCASH（新增）、J-CASH', '经营所需现金 20 亿元（约一个月付现成本，经验值）；可分配自由现金约 232 亿元', '经营所需现金 40 亿元＝日常周转约 21（一个月付现成本）＋季节性波动约 10（浮存金季度间最大回落，剔除股息应付）＋压力缓冲约 8（收入下降 10%）；可分配自由现金约 212 亿元', '用户要求用一条假设依据专门论证主营需要的资金体量，并说明先收钱、后分钱的模式资金需求小', '2025 年报附注 26（其他应付及应计费用构成）、附注 27（递延收入）、附注 32（应收腾讯集团 22.5 亿元为支付渠道代收）；2021—2026 年季度资产负债表', '浮存金各季末按报表科目逐项复算；付现成本按利润表与现金流量表的折旧摊销复算'),
((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2026-10-28', '提交前审查修正：现金重复、少数股东口径、股本与喜马拉雅附注、摊销口径、T2 降为观察、敏感性', '分部估值项 C1、C7、C8、新增 C9；股本；事实卡（股本、喜马拉雅、股权激励、资产负债表、市值、倍数参照）；判断 J-S1、J-FIN、J-R、J-CASH、J-INV；论点 T2、T4、T5；财务预测 2026E 其他现金与经调整归母公式；跟踪 Q03、Q04', 'C7 含流动其他投资 0.72（C1 报表口径已含，重复）；C8 扣账面少数股东权益 28.01；股本 31.5 亿股（估算）；喜马拉雅现金约 80 亿元（腾讯控股口径）；经调整归母＝归母＋股权激励＋收购摊销；事实卡写“不加回”与估值加回七成矛盾；核心倍数 4.2、5.5、6.3 倍三种说法；T2 成立。基准 45.63 元 / 53.70 港元', 'C7 只计非流动 9.34；C8＝非经营资产净额×3%（11.03，与主营归母 97% 同口径）；C9 投资应付款 −4.10；股本 31.6 亿股（附注 18、25 桥接）；喜马拉雅现金约 86 亿元、业务合并现金净支付 74.15 亿元（2026E 其他现金 −74）；经调整归母＝归母＋（股权激励＋收购摊销×(1−税率)）×97%；七成加回写明理由与三档敏感性；核心倍数只保留估值模型口径（约 6 倍）；T2 观察（现有获客优势与视频号期权分开）；J-R 增加折现率、现金五折与组合压力敏感性。基准 45.87 元 / 53.99 港元，悲观 36.85、乐观 78.68 港元', '提交面试官前的外部审查（checks/tencent_presubmit_20261028/提交前审查.md）：现金重复计价、口径矛盾、少数股东桥接、股本与并购附注、T2 证据强度、敏感性', '腾讯音乐 2026 年中期报告附注 13、15、18、23、25 与现金流量表（SEC 6-K 附件 99.1）', 'Python 独立复算三情景（基准 53.99 港元）与数据库视图一致；质量自检 19 项结果与修改前相同');

DELETE FROM vi_fin_stmt_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK');

INSERT INTO vi_fin_stmt_base
(company_id,period,period_end,stmt,item,seq,amount,currency,unit,doc_id,notes)
SELECT (SELECT id FROM vi_company_base WHERE code = '01698.HK'), v.period,v.period_end::date,v.stmt,v.item,v.seq::integer,v.amount::double precision,
       v.currency,v.unit,(SELECT min(id) FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND url=v.url),v.notes
FROM (VALUES ('2018Q4', '2018-12-31', '资产负债表', '物业厂房及设备', '1', '1.68', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '无形资产', '2', '17.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '商誉', '3', '170.88', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '按权益法核算的投资', '4', '2.36', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '可供出售金融资产', '5', '0.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '其他投资（非流动）', '6', '2.17', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '33.31', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '预付款项', '8', '9.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '递延税项资产', '9', '1.23', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '非流动资产合计', '10', '238.27', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '存货', '11', '0.35', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '应收账款', '12', '14.83', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '预付款、按金及其他资产（流动）', '13', '18.23', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '其他投资（流动）', '14', '0.39', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '短期投资', '15', '0.42', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '现金及现金等价物', '16', '173.56', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '流动资产合计', '17', '207.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '总资产', '18', '446.05', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '股本', '19', '0.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '资本公积', '20', '337.76', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '其他储备', '21', '9.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '保留盈利', '22', '30.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '归属于母公司股东权益合计', '23', '377.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '非控股权益', '24', '0.51', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '总权益', '25', '377.72', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '其他应付款项及其他负债（非流动）', '26', '2.41', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '递延税项负债', '27', '3.54', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '非流动负债合计', '28', '5.95', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '应付账款', '29', '18.3', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '其他应付款项及其他负债（流动）', '30', '27.42', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '应交所得税', '31', '2.35', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '递延收入（流动）', '32', '14.31', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '流动负债合计', '33', '62.38', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '总负债', '34', '68.33', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '资产负债表', '总权益及总负债', '35', '446.05', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '在线音乐服务收入', '1', '55.36', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '社交娱乐服务及其他收入', '2', '134.49', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '营业收入', '3', '189.85', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '营业成本', '4', '-117.08', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '毛利', '5', '72.77', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '销售及营销费用', '6', '-17.14', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '一般及行政费用', '7', '-22.58', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '经营费用合计', '8', '-39.72', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '利息收入', '9', '2.82', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '其他利得及损失净额', '10', '-0.29', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '向音乐版权合作方发行普通股的股份支付', '11', '-15.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '经营利润', '12', '20.39', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '应占权益法投资净损益', '13', '-0.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '可回售股份公允价值变动', '14', '-0.35', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '税前利润', '15', '20.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '所得税费用', '16', '-1.71', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '净利润', '17', '18.32', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '归属于母公司股东的净利润', '18', '18.33', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '非控股权益应占净利润', '19', '-0.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '基本每股收益', '20', '0.6', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '稀释每股收益', '21', '0.58', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '其他综合收益：Fair value changes on financial assets at fair value through other comprehensive income', '22', '-6.75', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '其他综合收益：Currency translation differences', '23', '5.52', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '综合收益总额', '24', '17.09', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '归属于母公司股东的综合收益', '25', '17.1', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '归属于非控股股东的综合收益', '26', '-0.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '经营产生的现金', '1', '56.04', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '已收利息（经营）', '2', '2.49', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '已付所得税', '3', '-2.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '经营活动现金流量净额', '4', '56.32', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '企业合并支付的现金净额', '5', '-10.9', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', '原报英文：Net cash acquired from/(payment for) business combination'),
('2018Q4', '2018-12-31', '现金流量表', '同一控制下企业合并取得的现金', '6', '3.97', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', '原报英文：Cash acquired from business combinations under common control'),
('2018Q4', '2018-12-31', '现金流量表', '支付收购前 CMC 应付股息款项', '7', '-0.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', '原报英文：Payments for settlement of pre-acquisition dividends payables of CMC'),
('2018Q4', '2018-12-31', '现金流量表', '购置物业厂房及设备', '8', '-1.32', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '购置无形资产', '9', '-0.12', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '短期投资净收回／投放', '10', '0.11', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', '原报英文：Net proceeds from short term investments'),
('2018Q4', '2018-12-31', '现金流量表', '处置权益法投资收到的款项', '11', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', '原报英文：Proceeds from disposal of investments accounted for using equity method；原报列示：—'),
('2018Q4', '2018-12-31', '现金流量表', '购入权益法投资支付的款项', '12', '-1.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '购入公允价值变动计入损益的金融资产支付的款项', '13', '-1.99', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '向第三方发放贷款', '14', '-0.05', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', '原报英文：Loan to a third party'),
('2018Q4', '2018-12-31', '现金流量表', '增购子公司股权支付的款项（投资活动）', '15', '-0.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', '原报英文：Purchase of additional equity interests in a subsidiary'),
('2018Q4', '2018-12-31', '现金流量表', '投资活动现金流量净额', '16', '-11.9', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '发行普通股所得款项', '17', '24.33', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', '原报英文：Proceeds from issues of ordinary shares'),
('2018Q4', '2018-12-31', '现金流量表', '发行可回售股份所得款项', '18', '4.22', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', '原报英文：Proceeds from issues of puttable shares'),
('2018Q4', '2018-12-31', '现金流量表', '向音乐版权合作方发行普通股所得款项', '19', '13.86', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', '原报英文：Proceeds from issues of ordinary shares to Music Label Partners'),
('2018Q4', '2018-12-31', '现金流量表', '首次公开发行普通股所得款项净额', '20', '35.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '腾讯音乐业务分拆视同出资／分配', '21', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', '原报英文：Deemed (distribution)/contributions arising from carve out of Tencent PRC Music Business；原报列示：—'),
('2018Q4', '2018-12-31', '现金流量表', '行使购股权所得款项', '22', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', '原报英文：Exercise of share options；原报列示：—'),
('2018Q4', '2018-12-31', '现金流量表', '融资活动现金流量净额', '23', '77.41', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '现金及现金等价物净变动', '24', '121.83', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '期初现金及现金等价物', '25', '51.74', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '26', '-0.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '期末现金及现金等价物', '27', '173.56', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2018Q4', '2018-12-31', '现金流量表', '折旧及摊销（现金流附注）', '28', '3.69', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL),
('2019Q1', '2019-03-31', '资产负债表', '物业厂房及设备', '1', '1.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '无形资产', '2', '16.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '使用权资产', '3', '0.92', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '商誉', '4', '170.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '按权益法核算的投资', '5', '1.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '6', '39.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '其他投资（非流动）', '7', '2.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '预付款项', '8', '8.25', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '递延税项资产', '9', '1.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '非流动资产合计', '10', '243.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '存货', '11', '0.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '应收账款', '12', '18.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '预付款、按金及其他资产（流动）', '13', '21.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '其他投资（流动）', '14', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '短期投资', '15', '0.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '短期存款', '16', '34.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '现金及现金等价物', '17', '147.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '流动资产合计', '18', '221.74', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '总资产', '19', '465.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '股本', '20', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '资本公积', '21', '337.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '其他储备', '22', '14.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '保留盈利', '23', '40.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '归属于母公司股东权益合计', '24', '393.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '非控股权益', '25', '0.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '总权益', '26', '393.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '其他应付款项及其他负债（非流动）', '27', '3.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '递延税项负债', '28', '3.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '租赁负债（非流动）', '29', '0.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '非流动负债合计', '30', '7.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '应付账款', '31', '21.24', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '其他应付款项及其他负债（流动）', '32', '25.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '应交所得税', '33', '3.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '租赁负债（流动）', '34', '0.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '递延收入（流动）', '35', '13.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '流动负债合计', '36', '64.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '总负债', '37', '71.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '资产负债表', '总权益及总负债', '38', '465.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '在线音乐服务收入', '1', '16.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '社交娱乐服务及其他收入', '2', '41.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '营业收入', '3', '57.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '营业成本', '4', '-37.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '毛利', '5', '20.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '销售及营销费用', '6', '-4.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '一般及行政费用', '7', '-6.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '经营费用合计', '8', '-10.39', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '利息收入', '9', '1.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '其他利得及损失净额', '10', '0.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '向音乐版权合作方发行普通股的股份支付', '11', '0.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '经营利润', '12', '11.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '应占权益法投资净损益', '13', '-0.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '财务费用', '14', '-0.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '税前利润', '15', '11.25', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '所得税费用', '16', '-1.39', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '净利润', '17', '9.86', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '归属于母公司股东的净利润', '18', '9.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '非控股权益应占净利润', '19', '-0.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '基本每股收益', '20', '0.3', 'CNY', '元/股', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '稀释每股收益', '21', '0.29', 'CNY', '元/股', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '基本每ADS收益', '22', '0.61', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '稀释每ADS收益', '23', '0.59', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '基本加权平均普通股数', '24', '3246992158.0', 'CNY', '股', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '稀释加权平均普通股数', '25', '3346787749.0', 'CNY', '股', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '基本加权平均ADS数', '26', '1623496079.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '利润表', '稀释加权平均ADS数', '27', '1673393874.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '现金流量表', '经营活动现金流量净额', '1', '9.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '现金流量表', '投资活动现金流量净额', '2', '-34.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '现金流量表', '融资活动现金流量净额', '3', '0.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '现金流量表', '现金及现金等价物净变动', '4', '-24.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '现金流量表', '期初现金及现金等价物', '5', '173.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '-1.85', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q1', '2019-03-31', '现金流量表', '期末现金及现金等价物', '7', '147.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '物业厂房及设备', '1', '1.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '无形资产', '2', '16.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '使用权资产', '3', '1.39', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '商誉', '4', '171.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '按权益法核算的投资', '5', '4.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '6', '42.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '其他投资（非流动）', '7', '2.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '预付款项', '8', '8.92', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '递延税项资产', '9', '1.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '非流动资产合计', '10', '250.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '存货', '11', '0.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '应收账款', '12', '16.85', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '预付款、按金及其他资产（流动）', '13', '21.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '其他投资（流动）', '14', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '短期投资', '15', '0.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '短期存款', '16', '5.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '现金及现金等价物', '17', '193.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '流动资产合计', '18', '238.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '总资产', '19', '488.92', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '股本', '20', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '资本公积', '21', '341.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '股份激励计划持股', '22', '-0.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '其他储备', '23', '18.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '保留盈利', '24', '49.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '归属于母公司股东权益合计', '25', '409.25', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '非控股权益', '26', '0.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '总权益', '27', '410.24', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '其他应付款项及其他负债（非流动）', '28', '3.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '递延税项负债', '29', '2.58', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '租赁负债（非流动）', '30', '0.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '非流动负债合计', '31', '6.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '应付账款', '32', '24.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '其他应付款项及其他负债（流动）', '33', '28.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '应交所得税', '34', '3.57', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '租赁负债（流动）', '35', '0.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '递延收入（流动）', '36', '14.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '流动负债合计', '37', '72.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '总负债', '38', '78.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '资产负债表', '总权益及总负债', '39', '488.92', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '在线音乐服务收入', '1', '31.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '社交娱乐服务及其他收入', '2', '84.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '营业收入', '3', '116.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '营业成本', '4', '-76.6', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '毛利', '5', '39.74', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '销售及营销费用', '6', '-8.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '一般及行政费用', '7', '-12.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '经营费用合计', '8', '-20.89', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '利息收入', '9', '2.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '其他利得及损失净额', '10', '0.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '经营利润', '11', '22.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '应占权益法投资净损益', '12', '-0.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '财务费用', '13', '-0.39', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '税前利润', '14', '21.85', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '所得税费用', '15', '-2.71', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '净利润', '16', '19.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '归属于母公司股东的净利润', '17', '19.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '非控股权益应占净利润', '18', '0.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '基本每股收益', '19', '0.59', 'CNY', '元/股', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '稀释每股收益', '20', '0.57', 'CNY', '元/股', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '基本每ADS收益', '21', '1.18', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '稀释每ADS收益', '22', '1.15', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '基本加权平均普通股数', '23', '3250730997.0', 'CNY', '股', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '稀释加权平均普通股数', '24', '3336152109.0', 'CNY', '股', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '基本加权平均ADS数', '25', '1625365498.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '利润表', '稀释加权平均ADS数', '26', '1668076055.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '现金流量表', '经营活动现金流量净额', '1', '28.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '现金流量表', '投资活动现金流量净额', '2', '-8.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '现金流量表', '融资活动现金流量净额', '3', '0.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '现金流量表', '现金及现金等价物净变动', '4', '19.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '现金流量表', '期初现金及现金等价物', '5', '173.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '0.24', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q2', '2019-06-30', '现金流量表', '期末现金及现金等价物', '7', '193.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '物业厂房及设备', '1', '1.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '无形资产', '2', '16.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '使用权资产', '3', '1.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '商誉', '4', '171.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '按权益法核算的投资', '5', '4.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '6', '34.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '其他投资（非流动）', '7', '2.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '预付款项', '8', '8.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '递延税项资产', '9', '1.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '中长期存款', '10', '5.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '非流动资产合计', '11', '246.75', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '存货', '12', '0.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '应收账款', '13', '17.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '预付款、按金及其他资产（流动）', '14', '28.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '其他投资（流动）', '15', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '短期投资', '16', '0.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '短期存款', '17', '6.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '现金及现金等价物', '18', '200.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '流动资产合计', '19', '252.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '总资产', '20', '499.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '股本', '21', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '资本公积', '22', '343.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '股份激励计划持股', '23', '-0.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '其他储备', '24', '12.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '保留盈利', '25', '59.8', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '归属于母公司股东权益合计', '26', '415.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '非控股权益', '27', '0.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '总权益', '28', '416.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '其他应付款项及其他负债（非流动）', '29', '3.46', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '递延税项负债', '30', '2.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '租赁负债（非流动）', '31', '0.86', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '非流动负债合计', '32', '6.74', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '应付账款', '33', '24.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '其他应付款项及其他负债（流动）', '34', '30.85', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '应交所得税', '35', '3.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '租赁负债（流动）', '36', '0.57', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '递延收入（流动）', '37', '16.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '流动负债合计', '38', '76.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '总负债', '39', '83.06', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '资产负债表', '总权益及总负债', '40', '499.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '在线音乐服务收入', '1', '50.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '社交娱乐服务及其他收入', '2', '131.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '营业收入', '3', '181.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '营业成本', '4', '-119.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '毛利', '5', '61.85', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '销售及营销费用', '6', '-13.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '一般及行政费用', '7', '-19.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '经营费用合计', '8', '-33.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '利息收入', '9', '4.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '其他利得及损失净额', '10', '1.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '经营利润', '11', '34.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '应占权益法投资净损益', '12', '-0.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '财务费用', '13', '-0.57', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '税前利润', '14', '33.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '所得税费用', '15', '-4.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '净利润', '16', '29.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '归属于母公司股东的净利润', '17', '29.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '非控股权益应占净利润', '18', '-0.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '基本每股收益', '19', '0.9', 'CNY', '元/股', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '稀释每股收益', '20', '0.88', 'CNY', '元/股', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '基本每ADS收益', '21', '1.8', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '稀释每ADS收益', '22', '1.76', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '基本加权平均普通股数', '23', '3264217250.0', 'CNY', '股', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '稀释加权平均普通股数', '24', '3342280671.0', 'CNY', '股', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '基本加权平均ADS数', '25', '1632108625.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '利润表', '稀释加权平均ADS数', '26', '1671140336.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '现金流量表', '经营活动现金流量净额', '1', '41.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '现金流量表', '投资活动现金流量净额', '2', '-15.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '现金流量表', '融资活动现金流量净额', '3', '0.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '现金流量表', '现金及现金等价物净变动', '4', '26.79', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '现金流量表', '期初现金及现金等价物', '5', '173.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '0.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q3', '2019-09-30', '现金流量表', '期末现金及现金等价物', '7', '200.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL),
('2019Q4', '2019-12-31', '资产负债表', '物业厂房及设备', '1', '1.79', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '使用权资产', '2', '1.48', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '无形资产', '3', '16.22', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '商誉', '4', '171.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '按权益法核算的投资', '5', '4.89', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '6', '44.61', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '其他投资（非流动）', '7', '2.17', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '预付款项', '8', '8.16', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '递延税项资产', '9', '1.92', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '中长期存款', '10', '5.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '非流动资产合计', '11', '257.64', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '存货', '12', '0.26', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '应收账款', '13', '21.98', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '预付款、按金及其他资产（流动）', '14', '22.2', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '其他投资（流动）', '15', '0.38', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '短期投资', '16', '0.06', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '短期存款', '17', '70.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '现金及现金等价物', '18', '154.26', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '流动资产合计', '19', '269.14', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '总资产', '20', '526.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '股本', '21', '0.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '资本公积', '22', '344.25', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '股份激励计划持股', '23', '-0.31', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '其他储备', '24', '21.87', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '保留盈利', '25', '70.07', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '归属于母公司股东权益合计', '26', '435.9', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '非控股权益', '27', '0.88', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '总权益', '28', '436.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '其他应付款项及其他负债（非流动）', '29', '0.68', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '递延税项负债', '30', '2.97', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '租赁负债（非流动）', '31', '0.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '递延收入（非流动）', '32', '0.67', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '非流动负债合计', '33', '5.1', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '应付账款', '34', '25.59', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '其他应付款项及其他负债（流动）', '35', '37.82', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '应交所得税', '36', '3.86', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '租赁负债（流动）', '37', '0.69', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '递延收入（流动）', '38', '16.94', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '流动负债合计', '39', '84.9', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '总负债', '40', '90.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '资产负债表', '总权益及总负债', '41', '526.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '在线音乐服务收入', '1', '71.52', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '社交娱乐服务及其他收入', '2', '182.82', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '营业收入', '3', '254.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '营业成本', '4', '-167.61', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '毛利', '5', '86.73', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '销售及营销费用', '6', '-20.41', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '一般及行政费用', '7', '-27.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '经营费用合计', '8', '-47.44', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '利息收入', '9', '6.15', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '其他利得及损失净额', '10', '0.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '向音乐版权合作方发行普通股的股份支付', '11', '0.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '经营利润', '12', '46.22', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '应占权益法投资净损益', '13', '-0.18', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '财务费用', '14', '-0.64', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '税前利润', '15', '45.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '所得税费用', '16', '-5.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '净利润', '17', '39.77', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '归属于母公司股东的净利润', '18', '39.82', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '非控股权益应占净利润', '19', '-0.05', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '基本每股收益', '20', '1.22', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '稀释每股收益', '21', '1.19', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '基本每ADS收益', '22', '2.43', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '稀释每ADS收益', '23', '2.38', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '其他综合收益：Fair value changes on financial assets at fair value through other comprehensive income', '24', '10.31', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '其他综合收益：Currency translation differences', '25', '2.61', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '其他综合收益：Share of other comprehensive loss of an associate', '26', '-0.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '综合收益总额', '27', '52.68', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '归属于母公司股东的综合收益', '28', '52.73', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '归属于非控股股东的综合收益', '29', '-0.05', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '经营产生的现金', '1', '61.88', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '已收利息（经营）', '2', '5.76', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '已付所得税', '3', '-5.64', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '经营活动现金流量净额', '4', '62.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '企业合并支付的现金净额', '5', '-0.45', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '支付收购前 CMC 应付股息款项', '6', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', '原报英文：Payments for settlement of pre-acquisition dividends payables of CMC；原报列示：—'),
('2019Q4', '2019-12-31', '现金流量表', '同一控制下企业合并取得的现金', '7', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', '原报英文：Cash acquired from business combinations under common control；原报列示：—'),
('2019Q4', '2019-12-31', '现金流量表', '购置物业厂房及设备', '8', '-0.95', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '购置无形资产', '9', '-1.91', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '短期投资净收回／投放', '10', '0.36', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', '原报英文：Net proceeds from short term investments'),
('2019Q4', '2019-12-31', '现金流量表', '存入原期限超过三个月的定期存款', '11', '-120.5', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '收回原期限超过三个月的定期存款', '12', '45.5', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '处置权益法投资收到的款项', '13', '0.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '购入权益法投资支付的款项', '14', '-2.94', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '购入公允价值变动计入损益的金融资产支付的款项', '15', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', '原报英文：Payments for acquisition of investments accounted for as financial assets at fair value through profit or loss；原报列示：—'),
('2019Q4', '2019-12-31', '现金流量表', '向第三方发放贷款', '16', '-0.46', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '投资收到的股息', '17', '0.32', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '其他投资活动', '18', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', '原报英文：Other investing activities；原报列示：—'),
('2019Q4', '2019-12-31', '现金流量表', '投资活动现金流量净额', '19', '-81.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '发行普通股所得款项', '20', '0.12', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', '原报英文：Proceeds from issues of ordinary shares'),
('2019Q4', '2019-12-31', '现金流量表', '发行可回售股份所得款项', '21', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', '原报英文：Proceeds from issues of puttable shares；原报列示：—'),
('2019Q4', '2019-12-31', '现金流量表', '向音乐版权合作方发行普通股所得款项', '22', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', '原报英文：Proceeds from issues of ordinary shares to Music Label Partners；原报列示：—'),
('2019Q4', '2019-12-31', '现金流量表', '行使购股权所得款项', '23', '1.27', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '首次公开发行普通股所得款项净额', '24', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', '原报英文：Net proceeds from issues of ordinary shares upon initial public offering；原报列示：—'),
('2019Q4', '2019-12-31', '现金流量表', '腾讯音乐业务分拆视同出资／分配', '25', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', '原报英文：Deemed contributions arising from carve out of Tencent Music Business；原报列示：—'),
('2019Q4', '2019-12-31', '现金流量表', '收购非全资子公司非控股权益支付的款项', '26', '-0.79', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '股份激励计划预扣股份支付的款项', '27', '-0.31', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '非全资子公司发行额外股权的所得款项', '28', '0.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '支付租赁负债本金及利息', '29', '-0.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', '原报英文：Payments of principal elements and related interest of lease'),
('2019Q4', '2019-12-31', '现金流量表', '融资活动现金流量净额', '30', '-0.31', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '现金及现金等价物净变动', '31', '-19.33', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '期初现金及现金等价物', '32', '173.56', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '33', '0.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '期末现金及现金等价物', '34', '154.26', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2019Q4', '2019-12-31', '现金流量表', '折旧及摊销（现金流附注）', '35', '5.83', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL),
('2020Q1', '2020-03-31', '资产负债表', '物业厂房及设备', '1', '1.71', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '使用权资产', '2', '1.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '无形资产', '3', '16.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '商誉', '4', '171.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '按权益法核算的投资', '5', '20.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '6', '36.79', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '其他投资（非流动）', '7', '2.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '预付款项', '8', '9.83', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '递延税项资产', '9', '1.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '中长期存款', '10', '10.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '非流动资产合计', '11', '271.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '存货', '12', '0.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '应收账款', '13', '20.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '预付款、按金及其他资产（流动）', '14', '22.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '其他投资（流动）', '15', '0.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '短期投资', '16', '0.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '短期存款', '17', '86.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '现金及现金等价物', '18', '122.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '流动资产合计', '19', '252.86', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '总资产', '20', '524.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '股本', '21', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '资本公积', '22', '345.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '股份激励计划持股', '23', '-0.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '库存股', '24', '-1.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '其他储备', '25', '15.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '保留盈利', '26', '78.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '归属于母公司股东权益合计', '27', '438.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '非控股权益', '28', '0.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '总权益', '29', '439.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '其他应付款项及其他负债（非流动）', '30', '1.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '递延税项负债', '31', '2.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '租赁负债（非流动）', '32', '0.65', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '递延收入（非流动）', '33', '0.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '非流动负债合计', '34', '4.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '应付账款', '35', '26.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '其他应付款项及其他负债（流动）', '36', '31.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '应交所得税', '37', '4.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '租赁负债（流动）', '38', '0.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '递延收入（流动）', '39', '16.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '流动负债合计', '40', '80.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '总负债', '41', '85.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '资产负债表', '总权益及总负债', '42', '524.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '在线音乐服务收入', '1', '20.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '社交娱乐服务及其他收入', '2', '42.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '营业收入', '3', '63.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '营业成本', '4', '-43.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '毛利', '5', '19.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '销售及营销费用', '6', '-4.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '一般及行政费用', '7', '-6.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '经营费用合计', '8', '-11.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '利息收入', '9', '1.74', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '其他利得及损失净额', '10', '0.58', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '经营利润', '11', '10.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '应占权益法投资净损益', '12', '-0.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '财务费用', '13', '-0.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '税前利润', '14', '10.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '所得税费用', '15', '-1.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '净利润', '16', '8.86', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '归属于母公司股东的净利润', '17', '8.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '非控股权益应占净利润', '18', '-0.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '基本每股收益', '19', '0.27', 'CNY', '元/股', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '稀释每股收益', '20', '0.26', 'CNY', '元/股', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '基本每ADS收益', '21', '0.54', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '稀释每ADS收益', '22', '0.53', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '基本加权平均普通股数', '23', '3306901002.0', 'CNY', '股', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '稀释加权平均普通股数', '24', '3350941875.0', 'CNY', '股', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '基本加权平均ADS数', '25', '1653450501.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '利润表', '稀释加权平均ADS数', '26', '1675470937.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '现金流量表', '经营活动现金流量净额', '1', '10.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '现金流量表', '投资活动现金流量净额', '2', '-40.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '现金流量表', '融资活动现金流量净额', '3', '-1.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '现金流量表', '现金及现金等价物净变动', '4', '-31.61', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '现金流量表', '期初现金及现金等价物', '5', '154.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '0.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q1', '2020-03-31', '现金流量表', '期末现金及现金等价物', '7', '122.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '物业厂房及设备', '1', '1.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '使用权资产', '2', '1.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '无形资产', '3', '19.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '商誉', '4', '171.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '按权益法核算的投资', '5', '22.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '6', '86.52', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '其他投资（非流动）', '7', '2.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '预付款项', '8', '9.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '递延税项资产', '9', '2.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '中长期存款', '10', '10.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '非流动资产合计', '11', '327.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '存货', '12', '0.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '应收账款', '13', '19.89', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '预付款、按金及其他资产（流动）', '14', '22.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '其他投资（流动）', '15', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '短期投资', '16', '0.12', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '短期存款', '17', '95.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '现金及现金等价物', '18', '117.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '流动资产合计', '19', '256.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '总资产', '20', '583.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '股本', '21', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '资本公积', '22', '347.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '股份激励计划持股', '23', '-0.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '库存股', '24', '-1.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '其他储备', '25', '58.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '保留盈利', '26', '88.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '归属于母公司股东权益合计', '27', '492.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '非控股权益', '28', '1.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '总权益', '29', '493.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '应付账款（非流动）', '30', '1.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '其他应付款项及其他负债（非流动）', '31', '1.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '递延税项负债', '32', '2.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '租赁负债（非流动）', '33', '0.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '递延收入（非流动）', '34', '0.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '非流动负债合计', '35', '6.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '应付账款', '36', '30.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '其他应付款项及其他负债（流动）', '37', '33.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '应交所得税', '38', '3.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '租赁负债（流动）', '39', '0.74', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '递延收入（流动）', '40', '15.83', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '流动负债合计', '41', '84.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '总负债', '42', '90.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '资产负债表', '总权益及总负债', '43', '583.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '在线音乐服务收入', '1', '42.65', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '社交娱乐服务及其他收入', '2', '89.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '营业收入', '3', '132.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '营业成本', '4', '-90.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '毛利', '5', '41.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '销售及营销费用', '6', '-10.6', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '一般及行政费用', '7', '-14.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '经营费用合计', '8', '-24.65', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '利息收入', '9', '3.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '其他利得及损失净额', '10', '1.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '经营利润', '11', '21.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '应占权益法投资净损益', '12', '-0.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '财务费用', '13', '-0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '税前利润', '14', '20.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '所得税费用', '15', '-2.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '净利润', '16', '18.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '归属于母公司股东的净利润', '17', '18.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '非控股权益应占净利润', '18', '0.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '基本每股收益', '19', '0.55', 'CNY', '元/股', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '稀释每股收益', '20', '0.55', 'CNY', '元/股', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '基本每ADS收益', '21', '1.1', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '稀释每ADS收益', '22', '1.09', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '基本加权平均普通股数', '23', '3308207122.0', 'CNY', '股', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '稀释加权平均普通股数', '24', '3350000985.0', 'CNY', '股', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '基本加权平均ADS数', '25', '1654103561.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '利润表', '稀释加权平均ADS数', '26', '1675000493.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '现金流量表', '经营活动现金流量净额', '1', '25.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '现金流量表', '投资活动现金流量净额', '2', '-61.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '现金流量表', '融资活动现金流量净额', '3', '-1.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '现金流量表', '现金及现金等价物净变动', '4', '-38.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '现金流量表', '期初现金及现金等价物', '5', '154.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '1.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q2', '2020-06-30', '现金流量表', '期末现金及现金等价物', '7', '117.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '物业厂房及设备', '1', '1.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '使用权资产', '2', '1.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '无形资产', '3', '19.12', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '商誉', '4', '171.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '按权益法核算的投资', '5', '23.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '6', '78.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '其他投资（非流动）', '7', '2.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '预付款项', '8', '10.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '递延税项资产', '9', '2.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '中长期存款', '10', '29.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '非流动资产合计', '11', '340.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '存货', '12', '0.25', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '应收账款', '13', '21.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '预付款、按金及其他资产（流动）', '14', '30.46', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '其他投资（流动）', '15', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '短期投资', '16', '0.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '短期存款', '17', '151.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '现金及现金等价物', '18', '96.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '流动资产合计', '19', '300.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '总资产', '20', '640.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '股本', '21', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '资本公积', '22', '349.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '股份激励计划持股', '23', '-0.75', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '库存股', '24', '-1.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '其他储备', '25', '46.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '保留盈利', '26', '99.65', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '归属于母公司股东权益合计', '27', '493.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '非控股权益', '28', '1.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '总权益', '29', '494.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '应付票据（非流动）', '30', '53.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '应付账款（非流动）', '31', '1.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '其他应付款项及其他负债（非流动）', '32', '0.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '递延税项负债', '33', '2.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '租赁负债（非流动）', '34', '0.6', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '递延收入（非流动）', '35', '0.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '非流动负债合计', '36', '60.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '应付账款', '37', '32.07', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '其他应付款项及其他负债（流动）', '38', '34.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '应交所得税', '39', '3.6', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '租赁负债（流动）', '40', '0.75', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '递延收入（流动）', '41', '15.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '流动负债合计', '42', '86.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '总负债', '43', '146.24', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '资产负债表', '总权益及总负债', '44', '640.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '在线音乐服务收入', '1', '65.89', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '社交娱乐服务及其他收入', '2', '142.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '营业收入', '3', '208.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '营业成本', '4', '-142.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '毛利', '5', '66.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '销售及营销费用', '6', '-17.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '一般及行政费用', '7', '-21.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '经营费用合计', '8', '-38.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '利息收入', '9', '4.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '其他利得及损失净额', '10', '2.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '经营利润', '11', '34.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '应占权益法投资净损益', '12', '0.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '财务费用', '13', '-0.79', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '税前利润', '14', '33.49', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '所得税费用', '15', '-3.85', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '净利润', '16', '29.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '归属于母公司股东的净利润', '17', '29.58', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '非控股权益应占净利润', '18', '0.06', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '基本每股收益', '19', '0.89', 'CNY', '元/股', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '稀释每股收益', '20', '0.88', 'CNY', '元/股', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '基本每ADS收益', '21', '1.79', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '稀释每ADS收益', '22', '1.76', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '基本加权平均普通股数', '23', '3311071890.0', 'CNY', '股', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '稀释加权平均普通股数', '24', '3355906494.0', 'CNY', '股', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '基本加权平均ADS数', '25', '1655535945.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '利润表', '稀释加权平均ADS数', '26', '1677953247.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '现金流量表', '经营活动现金流量净额', '1', '30.21', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '现金流量表', '投资活动现金流量净额', '2', '-140.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '现金流量表', '融资活动现金流量净额', '3', '52.73', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '现金流量表', '现金及现金等价物净变动', '4', '-57.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '现金流量表', '期初现金及现金等价物', '5', '154.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '-0.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q3', '2020-09-30', '现金流量表', '期末现金及现金等价物', '7', '96.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL),
('2020Q4', '2020-12-31', '资产负债表', '物业厂房及设备', '1', '1.76', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '使用权资产', '2', '3.11', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '无形资产', '3', '20.2', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '商誉', '4', '174.92', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '按权益法核算的投资', '5', '22.55', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '6', '97.71', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '其他投资（非流动）', '7', '3.49', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '预付款项', '8', '9.56', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '递延税项资产', '9', '3.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '中长期存款', '10', '29.53', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '非流动资产合计', '11', '365.86', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '存货', '12', '0.18', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '应收账款', '13', '28.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '预付款、按金及其他资产（流动）', '14', '28.46', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '其他投资（流动）', '15', '0.37', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '短期存款', '16', '148.58', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '现金及现金等价物', '17', '111.28', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '流动资产合计', '18', '316.87', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '总资产', '19', '682.73', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '股本', '20', '0.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '资本公积', '21', '350.44', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '股份激励计划持股', '22', '-0.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '库存股', '23', '-1.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '其他储备', '24', '63.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '保留盈利', '25', '111.11', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '归属于母公司股东权益合计', '26', '522.45', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '非控股权益', '27', '4.86', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '总权益', '28', '527.31', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '应付票据（非流动）', '29', '51.75', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '其他应付款项及其他负债（非流动）', '30', '0.68', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '递延税项负债', '31', '2.65', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '租赁负债（非流动）', '32', '2.18', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '递延收入（非流动）', '33', '0.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '非流动负债合计', '34', '59.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '应付账款', '35', '35.65', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '其他应付款项及其他负债（流动）', '36', '38.81', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '应交所得税', '37', '4.45', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '租赁负债（流动）', '38', '1.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '递延收入（流动）', '39', '16.08', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '流动负债合计', '40', '96.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '总负债', '41', '155.42', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '资产负债表', '总权益及总负债', '42', '682.73', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '在线音乐服务收入', '1', '93.49', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '社交娱乐服务及其他收入', '2', '198.04', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '营业收入', '3', '291.53', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '营业成本', '4', '-198.51', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '毛利', '5', '93.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '销售及营销费用', '6', '-24.75', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '一般及行政费用', '7', '-31.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '经营费用合计', '8', '-55.76', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '利息收入', '9', '6.22', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '其他利得及损失净额', '10', '3.62', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '经营利润', '11', '47.1', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '应占权益法投资净损益', '12', '0.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '财务费用', '13', '-0.97', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '税前利润', '14', '46.32', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '所得税费用', '15', '-4.56', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '净利润', '16', '41.76', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '归属于母公司股东的净利润', '17', '41.55', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '非控股权益应占净利润', '18', '0.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '基本每股收益', '19', '1.25', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '稀释每股收益', '20', '1.24', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '基本每ADS收益', '21', '2.51', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '稀释每ADS收益', '22', '2.47', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '其他综合收益：Fair value changes on financial assets at fair value through other comprehensive income', '23', '52.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '其他综合收益：Currency translation differences', '24', '0.77', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '其他综合收益：Share of other comprehensive loss of an associate', '25', '-0.09', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '综合收益总额', '26', '81.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '归属于母公司股东的综合收益', '27', '80.79', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '归属于非控股股东的综合收益', '28', '0.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '经营产生的现金', '1', '49.45', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '已收利息（经营）', '2', '5.77', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '已付所得税', '3', '-6.37', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '经营活动现金流量净额', '4', '48.85', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '企业合并支付的现金净额', '5', '-5.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '支付收购前 CMC 应付股息款项', '6', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Payments for settlement of pre-acquisition dividends payable of CMC；原报列示：—'),
('2020Q4', '2020-12-31', '现金流量表', '同一控制下企业合并取得的现金', '7', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Cash acquired from business combinations under common control；原报列示：—'),
('2020Q4', '2020-12-31', '现金流量表', '购置物业厂房及设备', '8', '-1.08', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '购置无形资产', '9', '-3.93', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '短期投资净收回／投放', '10', '0.06', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Net proceeds from short term investments'),
('2020Q4', '2020-12-31', '现金流量表', '存入原期限超过三个月的定期存款', '11', '-306.43', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '收回原期限超过三个月的定期存款', '12', '203.32', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '处置权益法投资收到的款项', '13', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Proceeds from disposal of investments accounted for using equity method；原报列示：—'),
('2020Q4', '2020-12-31', '现金流量表', '处置子公司收回的款项', '14', '0.15', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Proceeds from disposal of a subsidiary'),
('2020Q4', '2020-12-31', '现金流量表', '购入权益法投资支付的款项', '15', '-20.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '购入公允价值变动计入损益的金融资产支付的款项', '16', '-2.11', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '购入公允价值变动计入其他综合收益的金融资产支付的款项', '17', '-7.08', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Payments for acquisition of investments accounted for as financial assets at fair value through other comprehensive income'),
('2020Q4', '2020-12-31', '现金流量表', '向第三方发放贷款', '18', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Payment for loans to a third party；原报列示：—'),
('2020Q4', '2020-12-31', '现金流量表', '收回第三方贷款', '19', '0.45', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Receipts from repayments of loans to a third party'),
('2020Q4', '2020-12-31', '现金流量表', '投资收到的股息', '20', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Dividend received；原报列示：—'),
('2020Q4', '2020-12-31', '现金流量表', '其他投资活动', '21', '0.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '投资活动现金流量净额', '22', '-142.06', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '非控股股东借款所得款项', '23', '0.1', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Loans from non-controlling interests'),
('2020Q4', '2020-12-31', '现金流量表', '发行普通股所得款项', '24', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Proceeds from issues of ordinary shares；原报列示：—'),
('2020Q4', '2020-12-31', '现金流量表', '发行可回售股份所得款项', '25', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Proceeds from issues of puttable shares；原报列示：—'),
('2020Q4', '2020-12-31', '现金流量表', '向音乐版权合作方发行普通股所得款项', '26', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Proceeds from issues of ordinary shares to Music Label Partners；原报列示：—'),
('2020Q4', '2020-12-31', '现金流量表', '行使购股权所得款项', '27', '1.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '首次公开发行普通股所得款项净额', '28', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Net proceeds from issues of ordinary shares upon initial public offering；原报列示：—'),
('2020Q4', '2020-12-31', '现金流量表', '收购非全资子公司非控股权益支付的款项', '29', '-0.06', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '股份激励计划预扣股份支付的款项', '30', '-0.46', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '回购普通股支付的款项', '31', '-1.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Payment for repurchase of ordinary shares'),
('2020Q4', '2020-12-31', '现金流量表', '非全资子公司发行额外股权的所得款项', '32', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Proceeds from issuance of additional equity of non-wholly owned subsidiaries；原报列示：—'),
('2020Q4', '2020-12-31', '现金流量表', '已付利息（融资）', '33', '-0.15', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '偿还租赁负债本金', '34', '-0.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '发行票据所得款项净额', '35', '54.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '偿还非控股股东贷款', '36', '-0.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', '原报英文：Payment for loan from non-controlling interests'),
('2020Q4', '2020-12-31', '现金流量表', '融资活动现金流量净额', '37', '52.92', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '现金及现金等价物净变动', '38', '-40.29', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '期初现金及现金等价物', '39', '154.26', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '40', '-2.69', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '期末现金及现金等价物', '41', '111.28', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '现金流量表', '折旧及摊销（现金流附注）', '42', '8.24', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2021Q1', '2021-03-31', '资产负债表', '物业厂房及设备', '1', '1.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '使用权资产', '2', '2.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '无形资产', '3', '25.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '商誉', '4', '190.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '按权益法核算的投资', '5', '35.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '6', '84.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '其他投资（非流动）', '7', '3.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '预付款项', '8', '9.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '递延税项资产', '9', '3.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '中长期存款', '10', '34.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '非流动资产合计', '11', '391.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '存货', '12', '0.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '应收账款', '13', '28.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '预付款、按金及其他资产（流动）', '14', '25.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '其他投资（流动）', '15', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '短期投资', '16', '25.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '短期存款', '17', '107.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '现金及现金等价物', '18', '102.74', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '流动资产合计', '19', '289.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '总资产', '20', '681.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '股本', '21', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '资本公积', '22', '358.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '股份激励计划持股', '23', '-1.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '库存股', '24', '-4.61', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '其他储备', '25', '49.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '保留盈利', '26', '120.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '归属于母公司股东权益合计', '27', '522.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '非控股权益', '28', '5.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '总权益', '29', '527.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '应付票据（非流动）', '30', '52.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '应付账款（非流动）', '31', '1.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '其他应付款项及其他负债（非流动）', '32', '0.58', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '递延税项负债', '33', '2.07', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '租赁负债（非流动）', '34', '2.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '递延收入（非流动）', '35', '0.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '非流动负债合计', '36', '58.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '应付账款', '37', '39.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '其他应付款项及其他负债（流动）', '38', '29.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '应交所得税', '39', '6.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '租赁负债（流动）', '40', '1.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '递延收入（流动）', '41', '19.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '流动负债合计', '42', '94.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '总负债', '43', '153.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '资产负债表', '总权益及总负债', '44', '681.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '在线音乐服务收入', '1', '27.49', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '社交娱乐服务及其他收入', '2', '50.75', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '营业收入', '3', '78.24', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '营业成本', '4', '-53.58', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '毛利', '5', '24.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '销售及营销费用', '6', '-6.72', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '一般及行政费用', '7', '-8.83', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '经营费用合计', '8', '-15.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '利息收入', '9', '1.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '其他利得及损失净额', '10', '0.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '经营利润', '11', '11.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '应占权益法投资净损益', '12', '-0.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '财务费用', '13', '-0.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '税前利润', '14', '11.06', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '所得税费用', '15', '-1.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '净利润', '16', '9.79', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '归属于母公司股东的净利润', '17', '9.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '非控股权益应占净利润', '18', '0.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '基本每股收益', '19', '0.28', 'CNY', '元/股', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '稀释每股收益', '20', '0.27', 'CNY', '元/股', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '基本每ADS收益', '21', '0.55', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '稀释每ADS收益', '22', '0.54', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '基本加权平均普通股数', '23', '3354845726.0', 'CNY', '股', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '稀释加权平均普通股数', '24', '3403590157.0', 'CNY', '股', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '基本加权平均ADS数', '25', '1677422863.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '利润表', '稀释加权平均ADS数', '26', '1701795078.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '现金流量表', '经营活动现金流量净额', '1', '18.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '现金流量表', '投资活动现金流量净额', '2', '-23.82', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '现金流量表', '融资活动现金流量净额', '3', '-3.72', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '现金流量表', '现金及现金等价物净变动', '4', '-8.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '现金流量表', '期初现金及现金等价物', '5', '111.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '0.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q1', '2021-03-31', '现金流量表', '期末现金及现金等价物', '7', '102.74', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '物业厂房及设备', '1', '1.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '使用权资产', '2', '3.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '无形资产', '3', '27.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '商誉', '4', '190.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '按权益法核算的投资', '5', '35.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '6', '85.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '其他投资（非流动）', '7', '3.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '预付款项', '8', '11.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '递延税项资产', '9', '3.39', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '中长期存款', '10', '34.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '非流动资产合计', '11', '396.82', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '存货', '12', '0.21', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '应收账款', '13', '25.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '预付款、按金及其他资产（流动）', '14', '34.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '其他投资（流动）', '15', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '短期投资', '16', '23.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '短期存款', '17', '131.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '现金及现金等价物', '18', '68.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '流动资产合计', '19', '283.73', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '总资产', '20', '680.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '股本', '21', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '资本公积', '22', '361.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '股份激励计划持股', '23', '-1.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '库存股', '24', '-18.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '其他储备', '25', '47.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '保留盈利', '26', '128.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '归属于母公司股东权益合计', '27', '517.75', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '非控股权益', '28', '5.83', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '总权益', '29', '523.58', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '应付票据（非流动）', '30', '51.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '应付账款（非流动）', '31', '0.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '其他应付款项及其他负债（非流动）', '32', '0.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '递延税项负债', '33', '2.82', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '租赁负债（非流动）', '34', '2.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '递延收入（非流动）', '35', '0.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '非流动负债合计', '36', '58.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '应付账款', '37', '44.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '其他应付款项及其他负债（流动）', '38', '31.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '应交所得税', '39', '4.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '租赁负债（流动）', '40', '1.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '递延收入（流动）', '41', '17.89', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '流动负债合计', '42', '98.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '总负债', '43', '156.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '资产负债表', '总权益及总负债', '44', '680.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '在线音乐服务收入', '1', '56.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '社交娱乐服务及其他收入', '2', '101.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '营业收入', '3', '158.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '营业成本', '4', '-109.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '毛利', '5', '49.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '销售及营销费用', '6', '-13.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '一般及行政费用', '7', '-18.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '经营费用合计', '8', '-32.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '利息收入', '9', '2.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '其他利得及损失净额', '10', '2.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '经营利润', '11', '21.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '应占权益法投资净损益', '12', '-0.49', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '财务费用', '13', '-0.6', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '税前利润', '14', '20.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '所得税费用', '15', '-2.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '净利润', '16', '18.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '归属于母公司股东的净利润', '17', '17.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '非控股权益应占净利润', '18', '0.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '基本每股收益', '19', '0.52', 'CNY', '元/股', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '稀释每股收益', '20', '0.52', 'CNY', '元/股', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '基本每ADS收益', '21', '1.05', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '稀释每ADS收益', '22', '1.03', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '基本加权平均普通股数', '23', '3348467092.0', 'CNY', '股', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '稀释加权平均普通股数', '24', '3388178977.0', 'CNY', '股', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '基本加权平均ADS数', '25', '1674233546.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '利润表', '稀释加权平均ADS数', '26', '1694089489.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '现金流量表', '经营活动现金流量净额', '1', '28.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '现金流量表', '投资活动现金流量净额', '2', '-53.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '现金流量表', '融资活动现金流量净额', '3', '-17.73', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '现金流量表', '现金及现金等价物净变动', '4', '-42.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '现金流量表', '期初现金及现金等价物', '5', '111.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '-0.52', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q2', '2021-06-30', '现金流量表', '期末现金及现金等价物', '7', '68.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '物业厂房及设备', '1', '2.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '使用权资产', '2', '2.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '无形资产', '3', '27.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '商誉', '4', '191.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '按权益法核算的投资', '5', '36.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '6', '71.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '其他投资（非流动）', '7', '2.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '预付款项', '8', '22.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '递延税项资产', '9', '3.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '中长期存款', '10', '42.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '非流动资产合计', '11', '402.86', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '存货', '12', '0.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '应收账款', '13', '26.86', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '预付款、按金及其他资产（流动）', '14', '31.52', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '其他投资（流动）', '15', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '短期投资', '16', '11.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '短期存款', '17', '139.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '现金及现金等价物', '18', '50.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '流动资产合计', '19', '261.06', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '总资产', '20', '663.92', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '股本', '21', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '资本公积', '22', '362.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '股份激励计划持股', '23', '-1.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '库存股', '24', '-33.61', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '其他储备', '25', '35.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '保留盈利', '26', '136.6', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '归属于母公司股东权益合计', '27', '499.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '非控股权益', '28', '6.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '总权益', '29', '506.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '应付票据（非流动）', '30', '51.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '应付账款（非流动）', '31', '0.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '其他应付款项及其他负债（非流动）', '32', '0.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '递延税项负债', '33', '2.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '租赁负债（非流动）', '34', '2.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '递延收入（非流动）', '35', '0.8', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '非流动负债合计', '36', '58.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '应付账款', '37', '44.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '其他应付款项及其他负债（流动）', '38', '32.74', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '应交所得税', '39', '4.07', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '租赁负债（流动）', '40', '1.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '递延收入（流动）', '41', '16.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '流动负债合计', '42', '99.6', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '总负债', '43', '157.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '资产负债表', '总权益及总负债', '44', '663.92', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '在线音乐服务收入', '1', '85.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '社交娱乐服务及其他收入', '2', '150.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '营业收入', '3', '236.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '营业成本', '4', '-164.25', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '毛利', '5', '72.12', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '销售及营销费用', '6', '-19.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '一般及行政费用', '7', '-29.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '经营费用合计', '8', '-48.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '利息收入', '9', '4.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '其他利得及损失净额', '10', '3.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '经营利润', '11', '31.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '应占权益法投资净损益', '12', '-0.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '财务费用', '13', '-0.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '税前利润', '14', '29.8', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '所得税费用', '15', '-3.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '净利润', '16', '26.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '归属于母公司股东的净利润', '17', '24.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '非控股权益应占净利润', '18', '1.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '基本每股收益', '19', '0.75', 'CNY', '元/股', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '稀释每股收益', '20', '0.74', 'CNY', '元/股', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '基本每ADS收益', '21', '1.5', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '稀释每ADS收益', '22', '1.47', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '基本加权平均普通股数', '23', '3334040031.0', 'CNY', '股', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '稀释加权平均普通股数', '24', '3382627682.0', 'CNY', '股', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '基本加权平均ADS数', '25', '1667020016.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '利润表', '稀释加权平均ADS数', '26', '1691313841.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '现金流量表', '经营活动现金流量净额', '1', '44.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '现金流量表', '投资活动现金流量净额', '2', '-69.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '现金流量表', '融资活动现金流量净额', '3', '-34.24', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '现金流量表', '现金及现金等价物净变动', '4', '-60.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '现金流量表', '期初现金及现金等价物', '5', '111.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '-0.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q3', '2021-09-30', '现金流量表', '期末现金及现金等价物', '7', '50.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL),
('2021Q4', '2021-12-31', '资产负债表', '物业厂房及设备', '1', '2.43', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '土地使用权', '2', '14.95', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '使用权资产', '3', '2.83', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '无形资产', '4', '28.29', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '商誉', '5', '191.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '按权益法核算的投资', '6', '35.99', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '73.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '其他投资（非流动）', '8', '1.99', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '预付款项', '9', '7.43', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '递延税项资产', '10', '3.46', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '中长期存款', '11', '43.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '非流动资产合计', '12', '404.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '存货', '13', '0.24', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '应收账款', '14', '36.1', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '预付款、按金及其他资产（流动）', '15', '27.31', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '其他投资（流动）', '16', '0.37', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '短期投资', '17', '10.29', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '短期存款', '18', '127.69', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '现金及现金等价物', '19', '65.91', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '流动资产合计', '20', '267.91', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '总资产', '21', '672.54', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '资本公积', '23', '362.38', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '股份激励计划持股', '24', '-1.83', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '库存股', '25', '-36.6', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '其他储备', '26', '37.26', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '保留盈利', '27', '141.94', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '归属于母公司股东权益合计', '28', '503.17', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '非控股权益', '29', '7.38', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '总权益', '30', '510.55', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '应付票据（非流动）', '31', '50.62', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '应付账款（非流动）', '32', '0.93', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '其他应付款项及其他负债（非流动）', '33', '0.32', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '递延税项负债', '34', '2.71', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '租赁负债（非流动）', '35', '2.05', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '递延收入（非流动）', '36', '0.86', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '非流动负债合计', '37', '57.49', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '应付账款', '38', '43.29', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '其他应付款项及其他负债（流动）', '39', '38.32', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '应交所得税', '40', '3.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '租赁负债（流动）', '41', '0.92', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '递延收入（流动）', '42', '18.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '流动负债合计', '43', '104.5', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '总负债', '44', '161.99', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '资产负债表', '总权益及总负债', '45', '672.54', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '在线音乐服务收入', '1', '114.67', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '社交娱乐服务及其他收入', '2', '197.77', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '营业收入', '3', '312.44', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '营业成本', '4', '-218.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '毛利', '5', '94.04', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '销售及营销费用', '6', '-26.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '一般及行政费用', '7', '-40.09', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '经营费用合计', '8', '-66.87', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '利息收入', '9', '5.3', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '其他利得及损失净额', '10', '5.53', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '经营利润', '11', '38.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '应占权益法投资净损益', '12', '-0.47', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '财务费用', '13', '-1.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '税前利润', '14', '36.32', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '所得税费用', '15', '-4.17', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '净利润', '16', '32.15', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '归属于母公司股东的净利润', '17', '30.29', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '非控股权益应占净利润', '18', '1.86', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '基本每股收益', '19', '0.91', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '稀释每股收益', '20', '0.9', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '基本每ADS收益', '21', '1.82', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '稀释每ADS收益', '22', '1.8', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '其他综合收益：Fair value changes on financial assets at fair value through other comprehensive income', '23', '-21.28', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '其他综合收益：Currency translation differences', '24', '-3.97', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '其他综合收益：货币折算差额（可重分类）', '25', '0.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '其他综合收益：Share of other comprehensive (losses)/income of associates', '26', '0.04', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '综合收益总额', '27', '7.13', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '归属于母公司股东的综合收益', '28', '5.27', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '归属于非控股股东的综合收益', '29', '1.86', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '经营产生的现金', '1', '53.7', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '已收利息（经营）', '2', '4.58', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '已付所得税', '3', '-5.89', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '经营活动现金流量净额', '4', '52.39', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '企业合并支付的现金净额', '5', '-20.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '购置物业厂房及设备', '6', '-1.59', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '购置无形资产', '7', '-10.95', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '购置土地使用权', '8', '-15.04', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '短期投资净收回／投放', '9', '-8.77', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', '原报英文：Net proceeds/(placements) from/(to) short term investments (2021: including total placement of RMB5,616 million and receipt of RMB4,739 million)'),
('2021Q4', '2021-12-31', '现金流量表', '存入原期限超过三个月的定期存款', '10', '-151.53', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '收回原期限超过三个月的定期存款', '11', '158.92', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '处置子公司收回的款项', '12', '0.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '处置公允价值变动计入损益或其他综合收益的金融资产收到的款项', '13', '3.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', '原报英文：Proceeds from disposal of investments accounted for as financial assets at fair value through profit or loss or other comprehensive income'),
('2021Q4', '2021-12-31', '现金流量表', '购入权益法投资支付的款项', '14', '-14.8', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '购入公允价值变动计入损益的金融资产支付的款项', '15', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', '原报英文：Payments for acquisition of investments accounted for as financial assets at fair value through profit or loss；原报列示：—'),
('2021Q4', '2021-12-31', '现金流量表', '购入公允价值变动计入其他综合收益的金融资产支付的款项', '16', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', '原报英文：Payments for acquisition of investments accounted for as financial assets at fair value through other comprehensive income；原报列示：—'),
('2021Q4', '2021-12-31', '现金流量表', '向第三方发放贷款', '17', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', '原报英文：Payment for loans to a third party；原报列示：—'),
('2021Q4', '2021-12-31', '现金流量表', '收回第三方贷款', '18', '0.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', '原报英文：Receipts from repayments of loans to a third party'),
('2021Q4', '2021-12-31', '现金流量表', '投资收到的股息', '19', '0.88', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '其他投资活动', '20', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', '原报英文：Other investing activities；原报列示：—'),
('2021Q4', '2021-12-31', '现金流量表', '投资活动现金流量净额', '21', '-59.99', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '非控股股东借款所得款项', '22', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', '原报英文：Loans from non-controlling interests；原报列示：—'),
('2021Q4', '2021-12-31', '现金流量表', '发行普通股所得款项', '23', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', '原报英文：Proceeds from issuance of ordinary shares；原报列示：—'),
('2021Q4', '2021-12-31', '现金流量表', '行使购股权所得款项', '24', '1.04', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '收购非全资子公司非控股权益支付的款项', '25', '-0.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '股份激励计划预扣股份支付的款项', '26', '-1.05', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '回购普通股支付的款项', '27', '-34.79', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '支付给非控股股东的股息', '28', '-0.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '非全资子公司发行额外股权的所得款项', '29', '0.13', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '已付利息（融资）', '30', '-1.05', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '偿还租赁负债本金', '31', '-1.16', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '发行票据所得款项净额', '32', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', '原报英文：Net proceeds from issuance of notes；原报列示：—'),
('2021Q4', '2021-12-31', '现金流量表', '偿还非控股股东贷款', '33', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', '原报英文：Payment for loan from non-controlling interests；原报列示：—'),
('2021Q4', '2021-12-31', '现金流量表', '融资活动现金流量净额', '34', '-37.1', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '现金及现金等价物净变动', '35', '-44.7', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '期初现金及现金等价物', '36', '111.28', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '37', '-0.67', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '期末现金及现金等价物', '38', '65.91', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2021Q4', '2021-12-31', '现金流量表', '折旧及摊销（现金流附注）', '39', '10.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL),
('2022Q1', '2022-03-31', '资产负债表', '物业厂房及设备', '1', '2.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '土地使用权', '2', '25.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '使用权资产', '3', '2.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '无形资产', '4', '26.92', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '商誉', '5', '191.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '按权益法核算的投资', '6', '36.52', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '49.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '其他投资（非流动）', '8', '3.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '预付款项', '9', '6.75', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '递延税项资产', '10', '3.57', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '中长期存款', '11', '59.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '非流动资产合计', '12', '407.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '存货', '13', '0.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '应收账款', '14', '25.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '预付款、按金及其他资产（流动）', '15', '26.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '其他投资（流动）', '16', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '短期投资', '17', '10.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '短期存款', '18', '105.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '现金及现金等价物', '19', '83.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '流动资产合计', '20', '252.6', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '总资产', '21', '659.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '资本公积', '23', '361.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '股份激励计划持股', '24', '-1.86', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '库存股', '25', '-36.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '其他储备', '26', '12.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '保留盈利', '27', '148.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '归属于母公司股东权益合计', '28', '484.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '非控股权益', '29', '7.89', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '总权益', '30', '492.21', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '应付票据（非流动）', '31', '50.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '应付账款（非流动）', '32', '0.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '其他应付款项及其他负债（非流动）', '33', '0.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '递延税项负债', '34', '2.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '租赁负债（非流动）', '35', '1.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '递延收入（非流动）', '36', '1.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '非流动负债合计', '37', '57.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '应付账款', '38', '51.79', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '其他应付款项及其他负债（流动）', '39', '35.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '应交所得税', '40', '4.25', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '租赁负债（流动）', '41', '0.86', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '递延收入（流动）', '42', '18.72', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '流动负债合计', '43', '110.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '总负债', '44', '167.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '资产负债表', '总权益及总负债', '45', '659.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '在线音乐服务收入', '1', '26.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '社交娱乐服务及其他收入', '2', '40.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '营业收入', '3', '66.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '营业成本', '4', '-47.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '毛利', '5', '18.6', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '销售及营销费用', '6', '-3.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '一般及行政费用', '7', '-10.12', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '经营费用合计', '8', '-13.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '利息收入', '9', '1.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '其他利得及损失净额', '10', '0.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '经营利润', '11', '7.49', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '应占权益法投资净损益', '12', '0.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '财务费用', '13', '-0.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '税前利润', '14', '7.39', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '所得税费用', '15', '-0.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '净利润', '16', '6.49', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '归属于母公司股东的净利润', '17', '6.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '非控股权益应占净利润', '18', '0.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '基本每股收益', '19', '0.19', 'CNY', '元/股', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '稀释每股收益', '20', '0.18', 'CNY', '元/股', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '基本每ADS收益', '21', '0.37', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '稀释每ADS收益', '22', '0.37', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '基本加权平均普通股数', '23', '3273281390.0', 'CNY', '股', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '稀释加权平均普通股数', '24', '3302130101.0', 'CNY', '股', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '基本加权平均ADS数', '25', '1636640695.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '利润表', '稀释加权平均ADS数', '26', '1651065051.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '现金流量表', '经营活动现金流量净额', '1', '24.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '现金流量表', '投资活动现金流量净额', '2', '-3.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '现金流量表', '融资活动现金流量净额', '3', '-3.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '现金流量表', '现金及现金等价物净变动', '4', '17.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '现金流量表', '期初现金及现金等价物', '5', '65.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '-0.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q1', '2022-03-31', '现金流量表', '期末现金及现金等价物', '7', '83.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '物业厂房及设备', '1', '2.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '土地使用权', '2', '25.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '使用权资产', '3', '4.65', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '无形资产', '4', '27.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '商誉', '5', '194.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '按权益法核算的投资', '6', '41.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '32.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '其他投资（非流动）', '8', '2.85', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '预付款项', '9', '6.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '递延税项资产', '10', '3.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '中长期存款', '11', '44.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '非流动资产合计', '12', '385.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '存货', '13', '0.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '应收账款', '14', '28.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '预付款、按金及其他资产（流动）', '15', '33.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '其他投资（流动）', '16', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '短期投资', '17', '11.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '短期存款', '18', '102.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '现金及现金等价物', '19', '100.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '流动资产合计', '20', '277.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '总资产', '21', '663.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '资本公积', '23', '363.79', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '股份激励计划持股', '24', '-1.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '库存股', '25', '-46.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '其他储备', '26', '0.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '保留盈利', '27', '156.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '归属于母公司股东权益合计', '28', '472.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '非控股权益', '29', '10.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '总权益', '30', '482.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '应付票据（非流动）', '31', '53.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '应付账款（非流动）', '32', '0.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '其他应付款项及其他负债（非流动）', '33', '0.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '递延税项负债', '34', '2.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '租赁负债（非流动）', '35', '3.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '递延收入（非流动）', '36', '1.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '非流动负债合计', '37', '61.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '应付账款', '38', '57.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '其他应付款项及其他负债（流动）', '39', '37.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '应交所得税', '40', '3.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '租赁负债（流动）', '41', '0.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '递延收入（流动）', '42', '18.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '流动负债合计', '43', '119.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '总负债', '44', '180.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '资产负债表', '总权益及总负债', '45', '663.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '在线音乐服务收入', '1', '54.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '社交娱乐服务及其他收入', '2', '80.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '营业收入', '3', '135.49', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '营业成本', '4', '-96.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '毛利', '5', '39.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '销售及营销费用', '6', '-6.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '一般及行政费用', '7', '-21.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '经营费用合计', '8', '-27.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '利息收入', '9', '3.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '其他利得及损失净额', '10', '3.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '经营利润', '11', '17.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '应占权益法投资净损益', '12', '0.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '财务费用', '13', '-0.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '税前利润', '14', '17.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '所得税费用', '15', '-2.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '净利润', '16', '15.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '归属于母公司股东的净利润', '17', '14.65', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '非控股权益应占净利润', '18', '0.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '基本每股收益', '19', '0.45', 'CNY', '元/股', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '稀释每股收益', '20', '0.45', 'CNY', '元/股', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '基本每ADS收益', '21', '0.9', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '稀释每ADS收益', '22', '0.9', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '基本加权平均普通股数', '23', '3249655648.0', 'CNY', '股', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '稀释加权平均普通股数', '24', '3272858914.0', 'CNY', '股', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '基本加权平均ADS数', '25', '1624827824.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '利润表', '稀释加权平均ADS数', '26', '1636429457.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '现金流量表', '经营活动现金流量净额', '1', '37.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '现金流量表', '投资活动现金流量净额', '2', '9.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '现金流量表', '融资活动现金流量净额', '3', '-13.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '现金流量表', '现金及现金等价物净变动', '4', '32.72', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '现金流量表', '期初现金及现金等价物', '5', '65.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '1.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q2', '2022-06-30', '现金流量表', '期末现金及现金等价物', '7', '100.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '物业厂房及设备', '1', '2.89', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '土地使用权', '2', '24.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '使用权资产', '3', '4.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '无形资产', '4', '24.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '商誉', '5', '194.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '按权益法核算的投资', '6', '43.86', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '31.72', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '其他投资（非流动）', '8', '2.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '预付款项', '9', '6.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '递延税项资产', '10', '3.92', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '中长期存款', '11', '65.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '非流动资产合计', '12', '406.85', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '存货', '13', '0.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '应收账款', '14', '29.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '预付款、按金及其他资产（流动）', '15', '42.21', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '其他投资（流动）', '16', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '短期投资', '17', '0.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '短期存款', '18', '102.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '现金及现金等价物', '19', '85.82', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '流动资产合计', '20', '260.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '总资产', '21', '667.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '资本公积', '23', '364.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '股份激励计划持股', '24', '-2.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '库存股', '25', '-54.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '其他储备', '26', '54.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '保留盈利', '27', '109.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '归属于母公司股东权益合计', '28', '472.24', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '非控股权益', '29', '10.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '总权益', '30', '482.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '应付票据（非流动）', '31', '56.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '应付账款（非流动）', '32', '0.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '其他应付款项及其他负债（非流动）', '33', '0.06', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '递延税项负债', '34', '2.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '租赁负债（非流动）', '35', '3.49', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '递延收入（非流动）', '36', '1.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '非流动负债合计', '37', '63.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '应付账款', '38', '48.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '其他应付款项及其他负债（流动）', '39', '44.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '应交所得税', '40', '4.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '租赁负债（流动）', '41', '0.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '递延收入（流动）', '42', '22.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '流动负债合计', '43', '121.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '总负债', '44', '184.61', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '资产负债表', '总权益及总负债', '45', '667.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '在线音乐服务收入', '1', '89.24', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '社交娱乐服务及其他收入', '2', '119.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '营业收入', '3', '209.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '营业成本', '4', '-145.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '毛利', '5', '63.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '销售及营销费用', '6', '-8.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '一般及行政费用', '7', '-33.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '经营费用合计', '8', '-41.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '利息收入', '9', '4.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '其他利得及损失净额', '10', '4.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '经营利润', '11', '30.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '应占权益法投资净损益', '12', '0.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '财务费用', '13', '-0.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '税前利润', '14', '30.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '所得税费用', '15', '-3.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '净利润', '16', '26.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '归属于母公司股东的净利润', '17', '25.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '非控股权益应占净利润', '18', '1.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '基本每股收益', '19', '0.78', 'CNY', '元/股', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '稀释每股收益', '20', '0.78', 'CNY', '元/股', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '基本每ADS收益', '21', '1.57', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '稀释每ADS收益', '22', '1.55', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '基本加权平均普通股数', '23', '3224870392.0', 'CNY', '股', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '稀释加权平均普通股数', '24', '3255991564.0', 'CNY', '股', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '基本加权平均ADS数', '25', '1612435196.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '利润表', '稀释加权平均ADS数', '26', '1627995782.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '现金流量表', '经营活动现金流量净额', '1', '49.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '现金流量表', '投资活动现金流量净额', '2', '-3.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '现金流量表', '融资活动现金流量净额', '3', '-30.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '现金流量表', '现金及现金等价物净变动', '4', '16.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '现金流量表', '期初现金及现金等价物', '5', '65.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '3.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q3', '2022-09-30', '现金流量表', '期末现金及现金等价物', '7', '85.82', 'CNY', '亿元', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL),
('2022Q4', '2022-12-31', '资产负债表', '物业厂房及设备', '1', '3.23', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '土地使用权', '2', '24.8', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '使用权资产', '3', '3.98', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '无形资产', '4', '23.68', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '商誉', '5', '194.93', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '按权益法核算的投资', '6', '43.3', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '31.68', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '其他投资（非流动）', '8', '3.04', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '预付款项', '9', '7.09', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '递延税项资产', '10', '3.47', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '中长期存款', '11', '65.3', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '非流动资产合计', '12', '404.5', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '存货', '13', '0.14', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '应收账款', '14', '26.7', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '预付款、按金及其他资产（流动）', '15', '29.58', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '其他投资（流动）', '16', '0.37', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '短期投资', '17', '0.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '短期存款', '18', '112.91', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '受限现金', '19', '0.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '现金及现金等价物', '20', '95.55', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '流动资产合计', '21', '265.59', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '总资产', '22', '670.09', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '股本', '23', '0.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '资本公积', '24', '364.56', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '股份激励计划持股', '25', '-2.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '库存股', '26', '-63.49', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '其他储备', '27', '61.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '保留盈利', '28', '120.52', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '归属于母公司股东权益合计', '29', '480.99', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '非控股权益', '30', '10.28', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '总权益', '31', '491.27', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '应付票据（非流动）', '32', '55.36', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '应付账款（非流动）', '33', '0.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '其他应付款项及其他负债（非流动）', '34', '0.06', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '递延税项负债', '35', '2.11', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '租赁负债（非流动）', '36', '3.06', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '递延收入（非流动）', '37', '1.06', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '非流动负债合计', '38', '61.65', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '应付账款', '39', '49.98', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '其他应付款项及其他负债（流动）', '40', '40.22', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '应交所得税', '41', '4.04', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '租赁负债（流动）', '42', '1.23', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '递延收入（流动）', '43', '21.7', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '流动负债合计', '44', '117.17', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '总负债', '45', '178.82', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '资产负债表', '总权益及总负债', '46', '670.09', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '在线音乐服务收入', '1', '124.83', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '社交娱乐服务及其他收入', '2', '158.56', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '营业收入', '3', '283.39', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '营业成本', '4', '-195.66', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '毛利', '5', '87.73', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '销售及营销费用', '6', '-11.44', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '一般及行政费用', '7', '-44.13', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '经营费用合计', '8', '-55.57', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '利息收入', '9', '7.11', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '其他利得及损失净额', '10', '5.16', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '经营利润', '11', '44.43', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '应占权益法投资净损益', '12', '0.38', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '财务费用', '13', '-1.08', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '税前利润', '14', '43.73', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '所得税费用', '15', '-5.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '净利润', '16', '38.39', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '归属于母公司股东的净利润', '17', '36.77', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '非控股权益应占净利润', '18', '1.62', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '基本每股收益', '19', '1.15', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '稀释每股收益', '20', '1.14', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '基本每ADS收益', '21', '2.3', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '稀释每ADS收益', '22', '2.27', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '其他综合收益：Fair value changes on financial assets at fair value through other comprehensive income', '23', '-45.17', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '其他综合收益：Currency translation differences', '24', '10.5', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '其他综合收益：货币折算差额（可重分类）', '25', '-1.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '其他综合收益：Share of other comprehensive (loss)/income of associates', '26', '0.75', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '综合收益总额', '27', '3.13', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '归属于母公司股东的综合收益', '28', '1.51', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '归属于非控股股东的综合收益', '29', '1.62', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '经营产生的现金', '1', '76.27', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '已收利息（经营）', '2', '5.87', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '已付所得税', '3', '-7.33', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '经营活动现金流量净额', '4', '74.81', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '企业合并支付的现金净额', '5', '-1.65', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '购置物业厂房及设备', '6', '-0.85', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '购置无形资产', '7', '-4.42', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '购置土地使用权', '8', '-5.26', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '认购短期投资', '9', '-1.6', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '收回短期投资', '10', '12.15', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '存入原期限超过三个月的定期存款', '11', '-339.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '收回原期限超过三个月的定期存款', '12', '331.7', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '处置子公司收回的款项', '13', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', '原报英文：Proceeds from disposal of subsidiaries；原报列示：—'),
('2022Q4', '2022-12-31', '现金流量表', '处置公允价值变动计入损益或其他综合收益的金融资产收到的款项', '14', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', '原报英文：Proceeds from disposal of investments accounted for as financial assets at fair value through profit or loss or other comprehensive income；原报列示：—'),
('2022Q4', '2022-12-31', '现金流量表', '购入权益法投资支付的款项', '15', '-4.73', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '购入公允价值变动计入损益的金融资产支付的款项', '16', '-1.6', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '购入公允价值变动计入其他综合收益的金融资产支付的款项', '17', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', '原报英文：Payments for acquisition of investments accounted for as financial assets at fair value through other comprehensive income；原报列示：—'),
('2022Q4', '2022-12-31', '现金流量表', '收回第三方贷款', '18', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', '原报英文：Receipts from repayments of loans to a third party；原报列示：—'),
('2022Q4', '2022-12-31', '现金流量表', '投资收到的股息', '19', '0.74', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '联营企业减资收款', '20', '0.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '其他投资活动', '21', '0.04', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '投资活动现金流量净额', '22', '-14.46', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '非控股股东借款所得款项', '23', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', '原报英文：Loans from non-controlling interests；原报列示：—'),
('2022Q4', '2022-12-31', '现金流量表', '行使购股权所得款项', '24', '0.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '收购非全资子公司非控股权益支付的款项', '25', '-0.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '股份激励计划预扣股份支付的款项', '26', '-0.18', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '回购普通股支付的款项', '27', '-31.27', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '支付给非控股股东的股息', '28', '-0.7', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '非全资子公司发行额外股权的所得款项', '29', '0.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '已付利息（融资）', '30', '-1.15', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '偿还租赁负债本金', '31', '-1.3', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '发行票据所得款项净额', '32', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', '原报英文：Net proceeds from issuance of notes；原报列示：—'),
('2022Q4', '2022-12-31', '现金流量表', '偿还非控股股东贷款', '33', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', '原报英文：Repayment for loan from non-controlling interests；原报列示：—'),
('2022Q4', '2022-12-31', '现金流量表', '其他权益交易所得款项', '34', '0.75', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', '原报英文：Proceeds from other equity transactions'),
('2022Q4', '2022-12-31', '现金流量表', '融资活动现金流量净额', '35', '-34.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '现金及现金等价物净变动', '36', '26.16', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '期初现金及现金等价物', '37', '65.91', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '38', '3.48', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '期末现金及现金等价物', '39', '95.55', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '现金流量表', '折旧及摊销（现金流附注）', '40', '11.6', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2023Q1', '2023-03-31', '资产负债表', '物业厂房及设备', '1', '3.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '土地使用权', '2', '24.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '使用权资产', '3', '3.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '无形资产', '4', '22.89', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '商誉', '5', '195.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '按权益法核算的投资', '6', '42.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '46.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '其他投资（非流动）', '8', '3.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '预付款项', '9', '5.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '递延税项资产', '10', '3.52', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '中长期存款', '11', '80.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '非流动资产合计', '12', '432.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '存货', '13', '0.12', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '应收账款', '14', '27.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '预付款、按金及其他资产（流动）', '15', '25.79', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '其他投资（流动）', '16', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '短期存款', '17', '83.25', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '受限现金', '18', '0.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '现金及现金等价物', '19', '121.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '流动资产合计', '20', '258.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '总资产', '21', '691.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '资本公积', '23', '364.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '股份激励计划持股', '24', '-2.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '库存股', '25', '-60.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '其他储备', '26', '76.46', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '保留盈利', '27', '132.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '归属于母公司股东权益合计', '28', '509.8', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '非控股权益', '29', '10.83', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '总权益', '30', '520.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '应付票据（非流动）', '31', '54.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '其他应付款项及其他负债（非流动）', '32', '0.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '递延税项负债', '33', '1.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '租赁负债（非流动）', '34', '2.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '递延收入（非流动）', '35', '1.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '非流动负债合计', '36', '60.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '应付账款', '37', '53.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '其他应付款项及其他负债（流动）', '38', '27.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '应交所得税', '39', '4.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '租赁负债（流动）', '40', '1.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '递延收入（流动）', '41', '23.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '流动负债合计', '42', '109.8', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '总负债', '43', '170.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '资产负债表', '总权益及总负债', '44', '691.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '在线音乐服务收入', '1', '35.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '社交娱乐服务及其他收入', '2', '35.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '营业收入', '3', '70.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '营业成本', '4', '-46.89', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '毛利', '5', '23.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '销售及营销费用', '6', '-2.12', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '一般及行政费用', '7', '-10.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '经营费用合计', '8', '-12.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '利息收入', '9', '2.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '其他利得及损失净额', '10', '0.58', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '经营利润', '11', '13.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '应占权益法投资净损益', '12', '0.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '财务费用', '13', '-0.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '税前利润', '14', '13.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '所得税费用', '15', '-1.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '净利润', '16', '12.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '归属于母公司股东的净利润', '17', '11.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '非控股权益应占净利润', '18', '0.52', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '基本每股收益', '19', '0.37', 'CNY', '元/股', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '稀释每股收益', '20', '0.36', 'CNY', '元/股', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '基本每ADS收益', '21', '0.74', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '稀释每ADS收益', '22', '0.73', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '基本加权平均普通股数', '23', '3120690738.0', 'CNY', '股', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '稀释加权平均普通股数', '24', '3165297869.0', 'CNY', '股', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '基本加权平均ADS数', '25', '1560345369.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '利润表', '稀释加权平均ADS数', '26', '1582648934.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '现金流量表', '经营活动现金流量净额', '1', '18.52', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '现金流量表', '投资活动现金流量净额', '2', '8.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '现金流量表', '融资活动现金流量净额', '3', '-0.8', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '现金流量表', '现金及现金等价物净变动', '4', '25.83', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '现金流量表', '期初现金及现金等价物', '5', '95.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '-0.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q1', '2023-03-31', '现金流量表', '期末现金及现金等价物', '7', '121.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '物业厂房及设备', '1', '4.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '土地使用权', '2', '24.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '使用权资产', '3', '3.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '无形资产', '4', '21.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '商誉', '5', '195.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '按权益法核算的投资', '6', '44.83', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '55.92', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '其他投资（非流动）', '8', '3.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '预付款项', '9', '6.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '递延税项资产', '10', '3.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '中长期存款', '11', '75.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '非流动资产合计', '12', '438.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '存货', '13', '0.06', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '应收账款', '14', '24.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '预付款、按金及其他资产（流动）', '15', '31.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '其他投资（流动）', '16', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '短期存款', '17', '100.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '受限现金', '18', '0.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '现金及现金等价物', '19', '129.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '流动资产合计', '20', '286.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '总资产', '21', '724.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '资本公积', '23', '365.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '股份激励计划持股', '24', '-2.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '库存股', '25', '-59.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '其他储备', '26', '87.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '保留盈利', '27', '144.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '归属于母公司股东权益合计', '28', '535.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '非控股权益', '29', '11.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '总权益', '30', '547.12', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '应付票据（非流动）', '31', '57.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '其他应付款项及其他负债（非流动）', '32', '0.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '递延税项负债', '33', '1.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '租赁负债（非流动）', '34', '2.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '递延收入（非流动）', '35', '1.65', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '非流动负债合计', '36', '63.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '应付账款', '37', '52.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '其他应付款项及其他负债（流动）', '38', '32.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '应交所得税', '39', '4.61', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '租赁负债（流动）', '40', '1.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '递延收入（流动）', '41', '24.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '流动负债合计', '42', '114.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '总负债', '43', '177.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '资产负债表', '总权益及总负债', '44', '724.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '在线音乐服务收入', '1', '77.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '社交娱乐服务及其他收入', '2', '65.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '营业收入', '3', '142.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '营业成本', '4', '-94.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '毛利', '5', '48.12', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '销售及营销费用', '6', '-4.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '一般及行政费用', '7', '-20.61', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '经营费用合计', '8', '-24.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '利息收入', '9', '5.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '其他利得及损失净额', '10', '0.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '经营利润', '11', '29.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '应占权益法投资净损益', '12', '0.58', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '财务费用', '13', '-0.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '税前利润', '14', '29.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '所得税费用', '15', '-3.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '净利润', '16', '25.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '归属于母公司股东的净利润', '17', '24.46', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '非控股权益应占净利润', '18', '1.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '基本每股收益', '19', '0.78', 'CNY', '元/股', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '稀释每股收益', '20', '0.77', 'CNY', '元/股', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '基本每ADS收益', '21', '1.57', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '稀释每ADS收益', '22', '1.54', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '基本加权平均普通股数', '23', '3124169951.0', 'CNY', '股', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '稀释加权平均普通股数', '24', '3175466290.0', 'CNY', '股', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '基本加权平均ADS数', '25', '1562084975.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '利润表', '稀释加权平均ADS数', '26', '1587733145.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '现金流量表', '经营活动现金流量净额', '1', '39.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '现金流量表', '投资活动现金流量净额', '2', '-5.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '现金流量表', '融资活动现金流量净额', '3', '-1.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '现金流量表', '现金及现金等价物净变动', '4', '32.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '现金流量表', '期初现金及现金等价物', '5', '95.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '1.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q2', '2023-06-30', '现金流量表', '期末现金及现金等价物', '7', '129.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '物业厂房及设备', '1', '4.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '土地使用权', '2', '24.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '使用权资产', '3', '3.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '无形资产', '4', '21.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '商誉', '5', '195.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '按权益法核算的投资', '6', '43.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '55.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '其他投资（非流动）', '8', '3.21', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '预付款项', '9', '5.8', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '递延税项资产', '10', '3.75', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '中长期存款', '11', '87.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '非流动资产合计', '12', '448.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '存货', '13', '0.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '应收账款', '14', '25.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '预付款、按金及其他资产（流动）', '15', '33.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '其他投资（流动）', '16', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '短期存款', '17', '98.06', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '受限现金', '18', '0.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '现金及现金等价物', '19', '123.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '流动资产合计', '20', '280.79', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '总资产', '21', '729.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '资本公积', '23', '365.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '股份激励计划持股', '24', '-2.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '库存股', '25', '-65.39', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '其他储备', '26', '85.07', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '保留盈利', '27', '156.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '归属于母公司股东权益合计', '28', '539.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '非控股权益', '29', '12.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '总权益', '30', '551.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '应付票据（非流动）', '31', '57.12', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '其他应付款项及其他负债（非流动）', '32', '0.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '递延税项负债', '33', '2.06', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '租赁负债（非流动）', '34', '3.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '递延收入（非流动）', '35', '1.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '非流动负债合计', '36', '63.75', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '应付账款', '37', '50.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '其他应付款项及其他负债（流动）', '38', '32.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '应交所得税', '39', '4.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '租赁负债（流动）', '40', '1.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '递延收入（流动）', '41', '25.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '流动负债合计', '42', '114.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '总负债', '43', '177.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '资产负债表', '总权益及总负债', '44', '729.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '在线音乐服务收入', '1', '123.03', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '社交娱乐服务及其他收入', '2', '85.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '营业收入', '3', '208.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '营业成本', '4', '-137.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '毛利', '5', '71.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '销售及营销费用', '6', '-6.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '一般及行政费用', '7', '-31.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '经营费用合计', '8', '-37.52', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '利息收入', '9', '7.75', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '其他利得及损失净额', '10', '1.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '经营利润', '11', '43.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '应占权益法投资净损益', '12', '1.07', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '财务费用', '13', '-1.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '税前利润', '14', '43.41', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '所得税费用', '15', '-5.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '净利润', '16', '38.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '归属于母公司股东的净利润', '17', '36.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '非控股权益应占净利润', '18', '1.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '基本每股收益', '19', '1.16', 'CNY', '元/股', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '稀释每股收益', '20', '1.14', 'CNY', '元/股', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '基本每ADS收益', '21', '2.31', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '稀释每ADS收益', '22', '2.28', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '基本加权平均普通股数', '23', '3127809736.0', 'CNY', '股', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '稀释加权平均普通股数', '24', '3172090075.0', 'CNY', '股', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '基本加权平均ADS数', '25', '1563904868.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '利润表', '稀释加权平均ADS数', '26', '1586045038.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '现金流量表', '经营活动现金流量净额', '1', '53.6', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '现金流量表', '投资活动现金流量净额', '2', '-16.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '现金流量表', '融资活动现金流量净额', '3', '-9.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '现金流量表', '现金及现金等价物净变动', '4', '27.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '现金流量表', '期初现金及现金等价物', '5', '95.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '0.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q3', '2023-09-30', '现金流量表', '期末现金及现金等价物', '7', '123.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL),
('2023Q4', '2023-12-31', '资产负债表', '物业厂房及设备', '1', '4.9', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '土地使用权', '2', '24.37', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '使用权资产', '3', '3.67', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '无形资产', '4', '20.32', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '商誉', '5', '195.42', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '按权益法核算的投资', '6', '42.74', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '65.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '其他投资（非流动）', '8', '3.07', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '预付款项', '9', '5.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '递延税项资产', '10', '3.52', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '中长期存款', '11', '87.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '非流动资产合计', '12', '456.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '存货', '13', '0.08', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '应收账款', '14', '29.18', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '预付款、按金及其他资产（流动）', '15', '34.38', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '其他投资（流动）', '16', '0.37', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '短期存款', '17', '99.37', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '受限现金', '18', '0.31', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '现金及现金等价物', '19', '135.67', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '流动资产合计', '20', '299.36', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '总资产', '21', '755.36', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '资本公积', '23', '365.76', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '股份激励计划持股', '24', '-3.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '库存股', '25', '-69.96', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '其他储备', '26', '96.58', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '保留盈利', '27', '169.69', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '归属于母公司股东权益合计', '28', '559.07', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '非控股权益', '29', '12.95', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '总权益', '30', '572.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '应付票据（非流动）', '31', '56.36', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '其他应付款项及其他负债（非流动）', '32', '0.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '递延税项负债', '33', '2.39', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '租赁负债（非流动）', '34', '2.97', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '递延收入（非流动）', '35', '1.48', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '非流动负债合计', '36', '63.2', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '应付账款', '37', '50.06', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '其他应付款项及其他负债（流动）', '38', '34.72', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '应交所得税', '39', '5.67', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '租赁负债（流动）', '40', '1.15', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '递延收入（流动）', '41', '28.54', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '流动负债合计', '42', '120.14', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '总负债', '43', '183.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '资产负债表', '总权益及总负债', '44', '755.36', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '在线音乐服务收入', '1', '173.25', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '社交娱乐服务及其他收入', '2', '104.27', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '营业收入', '3', '277.52', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '营业成本', '4', '-179.57', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '毛利', '5', '97.95', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '销售及营销费用', '6', '-8.97', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '一般及行政费用', '7', '-41.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '经营费用合计', '8', '-50.18', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '利息收入', '9', '10.52', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '其他利得及损失净额', '10', '2.3', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '经营利润', '11', '60.59', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '应占权益法投资净损益', '12', '1.27', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '财务费用', '13', '-1.41', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '税前利润', '14', '60.45', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '所得税费用', '15', '-8.25', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '净利润', '16', '52.2', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '归属于母公司股东的净利润', '17', '49.2', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '非控股权益应占净利润', '18', '3.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '基本每股收益', '19', '1.58', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '稀释每股收益', '20', '1.55', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '基本每ADS收益', '21', '3.15', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '稀释每ADS收益', '22', '3.11', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '其他综合收益：Fair value changes on financial assets at fair value through other comprehensive income', '23', '32.7', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '其他综合收益：Currency translation differences', '24', '2.14', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '其他综合收益：货币折算差额（可重分类）', '25', '-0.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '其他综合收益：Share of other comprehensive income of associates', '26', '0.04', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '综合收益总额', '27', '86.87', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '归属于母公司股东的综合收益', '28', '83.87', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '归属于非控股股东的综合收益', '29', '3.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '经营产生的现金', '1', '74.55', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '已收利息（经营）', '2', '7.07', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '已付所得税', '3', '-8.25', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '经营活动现金流量净额', '4', '73.37', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '企业合并支付的现金净额', '5', '-0.09', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '购置物业厂房及设备', '6', '-1.65', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '购置无形资产', '7', '-4.56', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '购置土地使用权', '8', '-5.43', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '认购短期投资', '9', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', '原报英文：Placement of short-term investments；原报列示：—'),
('2023Q4', '2023-12-31', '现金流量表', '收回短期投资', '10', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', '原报英文：Receipt from short-term investments；原报列示：—'),
('2023Q4', '2023-12-31', '现金流量表', '存入原期限超过三个月的定期存款', '11', '-136.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '收回原期限超过三个月的定期存款', '12', '128.28', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '处置子公司收回的款项', '13', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', '原报英文：Proceeds from disposal of subsidiaries；原报列示：—'),
('2023Q4', '2023-12-31', '现金流量表', '处置权益法投资收到的款项', '14', '0.59', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '处置公允价值变动计入损益或其他综合收益的金融资产收到的款项', '15', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', '原报英文：Proceeds from disposal of investments accounted for as financial assets at fair value through profit or loss or other comprehensive income；原报列示：—'),
('2023Q4', '2023-12-31', '现金流量表', '购入权益法投资支付的款项', '16', '-0.15', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '购入公允价值变动计入损益的金融资产支付的款项', '17', '-0.1', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '向第三方发放贷款', '18', '-0.7', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', '原报英文：Payment for loan to third parties'),
('2023Q4', '2023-12-31', '现金流量表', '收回第三方贷款', '19', '0.46', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '投资收到的股息', '20', '1.26', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '联营企业减资收款', '21', '0.07', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '其他投资活动', '22', '0.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '投资活动现金流量净额', '23', '-18.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '行使购股权所得款项', '24', '0.57', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '收购非全资子公司非控股权益支付的款项', '25', '-0.23', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '股份激励计划预扣股份支付的款项', '26', '-1.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '回购普通股支付的款项', '27', '-12.49', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '支付给非控股股东的股息', '28', '-0.42', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '非全资子公司发行额外股权的所得款项', '29', '0.52', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '已付利息（融资）', '30', '-1.17', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '偿还租赁负债本金', '31', '-1.16', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '其他权益交易所得款项', '32', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', '原报英文：Proceeds from other equity transactions；原报列示：—'),
('2023Q4', '2023-12-31', '现金流量表', '融资活动现金流量净额', '33', '-15.38', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '现金及现金等价物净变动', '34', '39.36', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '期初现金及现金等价物', '35', '95.55', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '36', '0.76', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '期末现金及现金等价物', '37', '135.67', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2023Q4', '2023-12-31', '现金流量表', '折旧及摊销（现金流附注）', '38', '10.04', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL),
('2024Q1', '2024-03-31', '资产负债表', '物业厂房及设备', '1', '5.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '土地使用权', '2', '24.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '使用权资产', '3', '3.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '无形资产', '4', '20.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '商誉', '5', '195.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '按权益法核算的投资', '6', '42.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '87.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '其他投资（非流动）', '8', '3.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '预付款项', '9', '4.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '递延税项资产', '10', '3.6', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '中长期存款', '11', '75.89', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '非流动资产合计', '12', '466.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '存货', '13', '0.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '应收账款', '14', '28.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '预付款、按金及其他资产（流动）', '15', '30.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '其他投资（流动）', '16', '0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '短期存款', '17', '163.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '受限现金', '18', '0.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '现金及现金等价物', '19', '102.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '流动资产合计', '20', '325.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '总资产', '21', '791.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '资本公积', '23', '365.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '股份激励计划持股', '24', '-3.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '库存股', '25', '-71.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '其他储备', '26', '118.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '保留盈利', '27', '183.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '归属于母公司股东权益合计', '28', '593.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '非控股权益', '29', '14.39', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '总权益', '30', '607.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '应付票据（非流动）', '31', '56.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '递延税项负债', '32', '1.74', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '租赁负债（非流动）', '33', '2.57', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '递延收入（非流动）', '34', '1.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '非流动负债合计', '35', '62.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '应付账款', '36', '54.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '其他应付款项及其他负债（流动）', '37', '29.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '应交所得税', '38', '6.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '租赁负债（流动）', '39', '0.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '递延收入（流动）', '40', '29.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '流动负债合计', '41', '121.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '总负债', '42', '184.21', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '资产负债表', '总权益及总负债', '43', '791.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '在线音乐服务收入', '1', '50.07', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '社交娱乐服务及其他收入', '2', '17.61', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '营业收入', '3', '67.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '营业成本', '4', '-39.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '毛利', '5', '27.71', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '销售及营销费用', '6', '-1.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '一般及行政费用', '7', '-9.49', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '经营费用合计', '8', '-11.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '利息收入', '9', '2.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '其他利得及损失净额', '10', '0.46', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '经营利润', '11', '19.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '应占权益法投资净损益', '12', '-0.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '财务费用', '13', '-0.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '税前利润', '14', '19.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '所得税费用', '15', '-3.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '净利润', '16', '15.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '归属于母公司股东的净利润', '17', '14.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '非控股权益应占净利润', '18', '1.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '基本每股收益', '19', '0.46', 'CNY', '元/股', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '稀释每股收益', '20', '0.46', 'CNY', '元/股', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '基本每ADS收益', '21', '0.92', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '稀释每ADS收益', '22', '0.91', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '基本加权平均普通股数', '23', '3081992364.0', 'CNY', '股', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '稀释加权平均普通股数', '24', '3123242656.0', 'CNY', '股', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '基本加权平均ADS数', '25', '1540996182.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '利润表', '稀释加权平均ADS数', '26', '1561621328.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '现金流量表', '经营活动现金流量净额', '1', '26.86', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '现金流量表', '投资活动现金流量净额', '2', '-54.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '现金流量表', '融资活动现金流量净额', '3', '-5.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '现金流量表', '现金及现金等价物净变动', '4', '-33.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '现金流量表', '期初现金及现金等价物', '5', '135.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '-0.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q1', '2024-03-31', '现金流量表', '期末现金及现金等价物', '7', '102.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', NULL),
('2024Q2', '2024-06-30', '资产负债表', '物业厂房及设备', '1', '5.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '土地使用权', '2', '24.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '使用权资产', '3', '3.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '无形资产', '4', '20.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '商誉', '5', '196.46', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '按权益法核算的投资', '6', '46.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '102.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '其他投资（非流动）', '8', '3.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '预付款项', '9', '4.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '递延税项资产', '10', '3.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '中长期存款', '11', '105.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '非流动资产合计', '12', '516.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '存货', '13', '0.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '应收账款', '14', '30.24', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '预付款、按金及其他资产（流动）', '15', '31.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '其他投资（流动）', '16', '0.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '短期投资', '17', '10.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '短期存款', '18', '112.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '受限现金', '19', '0.07', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '现金及现金等价物', '20', '122.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '流动资产合计', '21', '307.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '总资产', '22', '824.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '股本', '23', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '资本公积', '24', '366.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '股份激励计划持股', '25', '-3.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '库存股', '26', '-70.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '其他储备', '27', '154.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '保留盈利', '28', '165.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '归属于母公司股东权益合计', '29', '612.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '非控股权益', '30', '16.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '总权益', '31', '628.79', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '应付票据（非流动）', '32', '56.74', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '递延税项负债', '33', '2.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '租赁负债（非流动）', '34', '2.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '递延收入（非流动）', '35', '1.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '非流动负债合计', '36', '63.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '应付账款', '37', '62.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '其他应付款项及其他负债（流动）', '38', '32.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '应交所得税', '39', '6.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '租赁负债（流动）', '40', '1.12', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '递延收入（流动）', '41', '29.52', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '流动负债合计', '42', '131.79', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '总负债', '43', '195.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '资产负债表', '总权益及总负债', '44', '824.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '在线音乐服务收入', '1', '104.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '社交娱乐服务及其他收入', '2', '34.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '营业收入', '3', '139.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '营业成本', '4', '-81.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '毛利', '5', '57.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '销售及营销费用', '6', '-3.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '一般及行政费用', '7', '-18.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '经营费用合计', '8', '-22.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '利息收入', '9', '5.82', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '其他利得及损失净额', '10', '0.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '经营利润', '11', '41.57', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '应占权益法投资净损益', '12', '0.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '财务费用', '13', '-0.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '税前利润', '14', '41.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '所得税费用', '15', '-8.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '净利润', '16', '33.24', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '归属于母公司股东的净利润', '17', '31.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '非控股权益应占净利润', '18', '2.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '基本每股收益', '19', '1.01', 'CNY', '元/股', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '稀释每股收益', '20', '0.99', 'CNY', '元/股', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '基本每ADS收益', '21', '2.02', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '稀释每ADS收益', '22', '1.99', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '基本加权平均普通股数', '23', '3072305455.0', 'CNY', '股', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '稀释加权平均普通股数', '24', '3122535463.0', 'CNY', '股', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '基本加权平均ADS数', '25', '1536152727.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '利润表', '稀释加权平均ADS数', '26', '1561267731.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '现金流量表', '经营活动现金流量净额', '1', '56.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '现金流量表', '投资活动现金流量净额', '2', '-48.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '现金流量表', '融资活动现金流量净额', '3', '-21.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '现金流量表', '现金及现金等价物净变动', '4', '-13.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '现金流量表', '期初现金及现金等价物', '5', '135.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '-0.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q2', '2024-06-30', '现金流量表', '期末现金及现金等价物', '7', '122.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '物业厂房及设备', '1', '7.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '土地使用权', '2', '23.82', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '使用权资产', '3', '3.12', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '无形资产', '4', '19.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '商誉', '5', '196.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '按权益法核算的投资', '6', '45.71', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '117.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '其他投资（非流动）', '8', '3.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '预付款项', '9', '4.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '递延税项资产', '10', '3.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '中长期存款', '11', '75.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '非流动资产合计', '12', '500.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '存货', '13', '0.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '应收账款', '14', '29.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '预付款、按金及其他资产（流动）', '15', '30.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '其他投资（流动）', '16', '0.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '短期存款', '17', '183.06', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '受限现金', '18', '0.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '现金及现金等价物', '19', '102.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '流动资产合计', '20', '345.26', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '总资产', '21', '846.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '资本公积', '23', '367.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '股份激励计划持股', '24', '-5.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '库存股', '25', '-75.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '其他储备', '26', '167.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '保留盈利', '27', '181.06', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '归属于母公司股东权益合计', '28', '634.85', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '非控股权益', '29', '17.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '总权益', '30', '652.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '应付票据（非流动）', '31', '34.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '递延税项负债', '32', '2.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '租赁负债（非流动）', '33', '2.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '递延收入（非流动）', '34', '1.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '非流动负债合计', '35', '41.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '应付账款', '36', '65.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '其他应付款项及其他负债（流动）', '37', '27.86', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '应付票据（流动）', '38', '20.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '应交所得税', '39', '8.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '租赁负债（流动）', '40', '1.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '递延收入（流动）', '41', '29.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '流动负债合计', '42', '152.71', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '总负债', '43', '193.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '资产负债表', '总权益及总负债', '44', '846.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '在线音乐服务收入', '1', '159.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '社交娱乐服务及其他收入', '2', '50.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '营业收入', '3', '209.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '营业成本', '4', '-121.71', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '毛利', '5', '87.72', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '销售及营销费用', '6', '-6.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '一般及行政费用', '7', '-28.85', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '经营费用合计', '8', '-35.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '利息收入', '9', '8.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '其他利得及损失净额', '10', '1.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '经营利润', '11', '63.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '应占权益法投资净损益', '12', '0.65', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '财务费用', '13', '-1.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '税前利润', '14', '62.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '所得税费用', '15', '-11.8', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '净利润', '16', '50.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '归属于母公司股东的净利润', '17', '46.87', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '非控股权益应占净利润', '18', '3.46', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '基本每股收益', '19', '1.52', 'CNY', '元/股', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '稀释每股收益', '20', '1.5', 'CNY', '元/股', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '基本每ADS收益', '21', '3.04', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '稀释每ADS收益', '22', '2.99', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '基本加权平均普通股数', '23', '3087337746.0', 'CNY', '股', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '稀释加权平均普通股数', '24', '3132654290.0', 'CNY', '股', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '基本加权平均ADS数', '25', '1543668873.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '利润表', '稀释加权平均ADS数', '26', '1566327145.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '现金流量表', '经营活动现金流量净额', '1', '77.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '现金流量表', '投资活动现金流量净额', '2', '-81.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '现金流量表', '融资活动现金流量净额', '3', '-30.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '现金流量表', '现金及现金等价物净变动', '4', '-33.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '现金流量表', '期初现金及现金等价物', '5', '135.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '0.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q3', '2024-09-30', '现金流量表', '期末现金及现金等价物', '7', '102.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', NULL),
('2024Q4', '2024-12-31', '资产负债表', '物业厂房及设备', '1', '8.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '土地使用权', '2', '23.64', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '使用权资产', '3', '2.95', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '无形资产', '4', '20.49', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '商誉', '5', '196.47', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '按权益法核算的投资', '6', '46.69', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '144.98', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '其他投资（非流动）', '8', '3.09', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '预付款项', '9', '4.25', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '递延税项资产', '10', '4.22', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '中长期存款', '11', '104.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '非流动资产合计', '12', '559.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '存货', '13', '0.23', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '应收账款', '14', '35.08', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '预付款、按金及其他资产（流动）', '15', '37.93', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '其他投资（流动）', '16', '0.46', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '短期存款', '17', '139.99', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '受限现金', '18', '0.11', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '现金及现金等价物', '19', '131.64', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '流动资产合计', '20', '345.44', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '总资产', '21', '904.44', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '资本公积', '23', '290.35', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '股份激励计划持股', '24', '-5.2', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '库存股', '25', '-5.5', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '其他储备', '26', '198.45', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '保留盈利', '27', '200.51', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '归属于母公司股东权益合计', '28', '678.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '非控股权益', '29', '18.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '总权益', '30', '697.26', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '应付票据（非流动）', '31', '35.72', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '递延税项负债', '32', '1.98', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '租赁负债（非流动）', '33', '2.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '递延收入（非流动）', '34', '1.79', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '非流动负债合计', '35', '41.68', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '应付账款', '36', '68.79', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '其他应付款项及其他负债（流动）', '37', '33.81', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '应付票据（流动）', '38', '21.54', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '应交所得税', '39', '9.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '租赁负债（流动）', '40', '1.06', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '递延收入（流动）', '41', '30.96', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '流动负债合计', '42', '165.5', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '总负债', '43', '207.18', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '资产负债表', '总权益及总负债', '44', '904.44', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '在线音乐服务收入', '1', '217.42', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '社交娱乐服务及其他收入', '2', '66.59', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '营业收入', '3', '284.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '营业成本', '4', '-163.76', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '毛利', '5', '120.25', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '销售及营销费用', '6', '-8.65', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '一般及行政费用', '7', '-38.11', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '经营费用合计', '8', '-46.76', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '利息收入', '9', '11.96', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '其他利得及损失净额', '10', '1.65', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '经营利润', '11', '87.1', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '应占权益法投资净损益', '12', '0.96', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '财务费用', '13', '-0.94', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '税前利润', '14', '87.12', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '所得税费用', '15', '-16.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '净利润', '16', '71.09', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '归属于母公司股东的净利润', '17', '66.44', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '非控股权益应占净利润', '18', '4.65', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '基本每股收益', '19', '2.15', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '稀释每股收益', '20', '2.12', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '基本每ADS收益', '21', '4.31', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '稀释每ADS收益', '22', '4.24', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '其他综合收益：Fair value changes on financial assets at fair value through other comprehensive income', '23', '77.86', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '其他综合收益：Currency translation differences', '24', '2.35', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '其他综合收益：货币折算差额（可重分类）', '25', '-1.15', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '其他综合收益：Share of other comprehensive income of associates', '26', '1.12', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '综合收益总额', '27', '151.27', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '归属于母公司股东的综合收益', '28', '146.62', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '归属于非控股股东的综合收益', '29', '4.65', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '经营产生的现金', '1', '107.17', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '已收利息（经营）', '2', '9.13', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '已付所得税', '3', '-13.55', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '经营活动现金流量净额', '4', '102.75', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '企业合并支付的现金净额', '5', '-0.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '购置物业厂房及设备', '6', '-3.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '购置无形资产', '7', '-7.13', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '购置土地使用权', '8', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', '原报英文：Purchase of land use right；原报列示：—'),
('2024Q4', '2024-12-31', '现金流量表', '认购短期投资', '9', '-120.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '收回短期投资', '10', '120.35', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '存入原期限超过三个月的定期存款', '11', '-244.58', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '收回原期限超过三个月的定期存款', '12', '188.51', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '处置子公司支付的款项', '13', '-0.25', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '处置权益法投资收到的款项', '14', '0.18', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '购入权益法投资支付的款项', '15', '-2.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '购入公允价值变动计入损益的金融资产支付的款项', '16', '-0.22', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '向第三方发放贷款', '17', '-0.11', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '收回第三方贷款', '18', '0.2', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '投资收到的股息', '19', '0.61', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '联营企业减资收款', '20', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', '原报英文：Capital reduction of an associate；原报列示：—'),
('2024Q4', '2024-12-31', '现金流量表', '其他投资活动', '21', '0.13', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '投资活动现金流量净额', '22', '-68.18', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '行使购股权所得款项', '23', '1.56', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '收购非全资子公司非控股权益支付的款项', '24', '-0.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '股份激励计划预扣股份支付的款项', '25', '-2.17', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '回购普通股支付的款项', '26', '-19.25', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '支付给母公司股东的股息', '27', '-15.08', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '支付给非控股股东的股息', '28', '-0.68', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '非全资子公司发行额外股权的所得款项', '29', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', '原报英文：Proceeds from issuance of additional equity of non-wholly owned subsidiaries；原报列示：—'),
('2024Q4', '2024-12-31', '现金流量表', '非控股股东注资', '30', '0.06', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '已付利息（融资）', '31', '-1.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '偿还租赁负债本金', '32', '-1.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '其他权益交易所得款项', '33', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', '原报英文：Proceeds from other equity transactions；原报列示：—'),
('2024Q4', '2024-12-31', '现金流量表', '融资活动现金流量净额', '34', '-38.3', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '现金及现金等价物净变动', '35', '-3.73', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '期初现金及现金等价物', '36', '135.67', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '37', '-0.3', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '期末现金及现金等价物', '38', '131.64', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2024Q4', '2024-12-31', '现金流量表', '折旧及摊销（现金流附注）', '39', '9.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL),
('2025Q1', '2025-03-31', '资产负债表', '物业厂房及设备', '1', '8.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '土地使用权', '2', '23.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '使用权资产', '3', '3.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '无形资产', '4', '20.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '商誉', '5', '196.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '按权益法核算的投资', '6', '18.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '247.8', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '其他投资（非流动）', '8', '3.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '预付款项', '9', '3.12', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '递延税项资产', '10', '3.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '中长期存款', '11', '110.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '非流动资产合计', '12', '639.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '存货', '13', '0.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '应收账款', '14', '32.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '预付款、按金及其他资产（流动）', '15', '42.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '其他投资（流动）', '16', '0.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '短期存款', '17', '146.21', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '受限现金', '18', '0.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '现金及现金等价物', '19', '120.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '流动资产合计', '20', '341.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '总资产', '21', '980.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '资本公积', '23', '291.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '股份激励计划持股', '24', '-5.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '库存股', '25', '-10.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '其他储备', '26', '229.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '保留盈利', '27', '226.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '归属于母公司股东权益合计', '28', '732.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '非控股权益', '29', '19.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '总权益', '30', '751.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '应付票据（非流动）', '31', '35.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '递延税项负债', '32', '2.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '租赁负债（非流动）', '33', '2.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '递延收入（非流动）', '34', '2.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '非流动负债合计', '35', '42.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '应付账款', '36', '72.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '其他应付款项及其他负债（流动）', '37', '48.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '应付票据（流动）', '38', '21.52', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '应交所得税', '39', '9.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '租赁负债（流动）', '40', '1.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '递延收入（流动）', '41', '33.13', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '流动负债合计', '42', '186.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '总负债', '43', '228.85', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '资产负债表', '总权益及总负债', '44', '980.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '在线音乐服务收入', '1', '58.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '社交娱乐服务及其他收入', '2', '15.52', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '营业收入', '3', '73.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '营业成本', '4', '-41.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '毛利', '5', '32.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '销售及营销费用', '6', '-1.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '一般及行政费用', '7', '-9.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '经营费用合计', '8', '-11.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '利息收入', '9', '2.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '其他利得及损失净额', '10', '24.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '经营利润', '11', '48.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '应占权益法投资净损益', '12', '0.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '财务费用', '13', '-0.25', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '税前利润', '14', '48.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '所得税费用', '15', '-4.46', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '净利润', '16', '43.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '归属于母公司股东的净利润', '17', '42.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '非控股权益应占净利润', '18', '0.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '基本每股收益', '19', '1.4', 'CNY', '元/股', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '稀释每股收益', '20', '1.39', 'CNY', '元/股', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '基本每ADS收益', '21', '2.81', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '稀释每ADS收益', '22', '2.77', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '基本加权平均普通股数', '23', '3054522173.0', 'CNY', '股', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '稀释加权平均普通股数', '24', '3093008542.0', 'CNY', '股', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '基本加权平均ADS数', '25', '1527261087.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '利润表', '稀释加权平均ADS数', '26', '1546504271.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', NULL),
('2025Q1', '2025-03-31', '现金流量表', '经营活动现金流量净额', '1', '25.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q1', '2025-03-31', '现金流量表', '投资活动现金流量净额', '2', '-32.21', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q1', '2025-03-31', '现金流量表', '融资活动现金流量净额', '3', '-4.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q1', '2025-03-31', '现金流量表', '现金及现金等价物净变动', '4', '-11.58', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q1', '2025-03-31', '现金流量表', '期初现金及现金等价物', '5', '131.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q1', '2025-03-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '0.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q1', '2025-03-31', '现金流量表', '期末现金及现金等价物', '7', '120.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q2', '2025-06-30', '资产负债表', '物业厂房及设备', '1', '9.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '土地使用权', '2', '23.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '使用权资产', '3', '3.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '无形资产', '4', '30.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '商誉', '5', '204.65', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '按权益法核算的投资', '6', '18.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '342.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '其他投资（非流动）', '8', '3.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '预付款项', '9', '2.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '递延税项资产', '10', '4.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '中长期存款', '11', '127.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '非流动资产合计', '12', '769.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '存货', '13', '0.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '应收账款', '14', '37.29', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '预付款、按金及其他资产（流动）', '15', '49.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '其他投资（流动）', '16', '0.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '短期存款', '17', '111.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '受限现金', '18', '0.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '现金及现金等价物', '19', '109.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '流动资产合计', '20', '308.77', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '总资产', '21', '1078.73', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '资本公积', '23', '294.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '股份激励计划持股', '24', '-5.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '库存股', '25', '-9.39', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '其他储备', '26', '308.61', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '保留盈利', '27', '250.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '归属于母公司股东权益合计', '28', '838.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '非控股权益', '29', '24.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '总权益', '30', '863.75', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '应付票据（非流动）', '31', '35.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '其他应付款项及其他负债（非流动）', '32', '3.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '递延税项负债', '33', '6.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '租赁负债（非流动）', '34', '2.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '递延收入（非流动）', '35', '2.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '非流动负债合计', '36', '50.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '应付账款', '37', '69.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '其他应付款项及其他负债（流动）', '38', '30.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '应付票据（流动）', '39', '21.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '应交所得税', '40', '8.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '租赁负债（流动）', '41', '1.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '递延收入（流动）', '42', '34.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '流动负债合计', '43', '164.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '总负债', '44', '214.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '资产负债表', '总权益及总负债', '45', '1078.73', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '在线音乐服务收入', '1', '126.58', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '社交娱乐服务及其他收入', '2', '31.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '营业收入', '3', '157.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '营业成本', '4', '-88.07', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '毛利', '5', '69.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '销售及营销费用', '6', '-4.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '一般及行政费用', '7', '-18.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '经营费用合计', '8', '-22.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '利息收入', '9', '5.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '其他利得及损失净额', '10', '25.71', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '经营利润', '11', '78.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '应占权益法投资净损益', '12', '0.39', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '财务费用', '13', '-0.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '税前利润', '14', '78.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '所得税费用', '15', '-9.61', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '净利润', '16', '68.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '归属于母公司股东的净利润', '17', '67.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '非控股权益应占净利润', '18', '1.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '基本每股收益', '19', '2.19', 'CNY', '元/股', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '稀释每股收益', '20', '2.16', 'CNY', '元/股', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '基本每ADS收益', '21', '4.38', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '稀释每ADS收益', '22', '4.32', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', NULL),
('2025Q2', '2025-06-30', '利润表', '其他综合收益：Fair value changes on financial assets at fair value through other comprehensive income', '23', '116.1', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '其他综合收益：Currency translation differences', '24', '-0.97', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '其他综合收益：货币折算差额（可重分类）', '25', '-0.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '其他综合收益：Share of other comprehensive (loss)/income of associates', '26', '-0.38', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '综合收益总额', '27', '182.9', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '归属于母公司股东的综合收益', '28', '181.35', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '归属于非控股股东的综合收益', '29', '1.55', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2025Q2', '2025-06-30', '现金流量表', '经营产生的现金', '1', '44.77', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '已收利息（经营）', '2', '5.97', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '已付所得税', '3', '-9.17', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '经营活动现金流量净额', '4', '41.57', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '企业合并支付的现金净额', '5', '-10.53', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Net cash payment for business combinations'),
('2025Q2', '2025-06-30', '现金流量表', '购置物业厂房及设备', '6', '-1.31', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '购置无形资产', '7', '-4.27', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '认购短期投资', '8', '-23.0', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '收回短期投资', '9', '23.39', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '存入原期限超过三个月的定期存款', '10', '-57.06', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '收回原期限超过三个月的定期存款', '11', '61.89', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '处置权益法投资收到的款项', '12', '0.32', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '购入权益法投资支付的款项', '13', '-18.19', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '处置公允价值变动计入损益的金融资产收到的款项', '14', NULL, 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Proceeds from disposal of investments accounted for as financial assets at fair value through profit or loss；原报列示：—'),
('2025Q2', '2025-06-30', '现金流量表', '购入公允价值变动计入损益的金融资产支付的款项', '15', '-0.03', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '购入公允价值变动计入其他综合收益的金融资产支付的款项', '16', '-12.3', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '向第三方发放贷款', '17', '-0.02', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '投资收到的股息', '18', '2.52', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '其他投资活动', '19', '0.05', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '投资活动现金流量净额', '20', '-38.54', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '短期借款所得款项', '21', NULL, 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Proceeds from short-term borrowings；原报列示：—'),
('2025Q2', '2025-06-30', '现金流量表', '偿还短期借款', '22', NULL, 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Repayments of short-term borrowings；原报列示：—'),
('2025Q2', '2025-06-30', '现金流量表', '长期借款所得款项', '23', NULL, 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Proceeds from long-term borrowings；原报列示：—'),
('2025Q2', '2025-06-30', '现金流量表', '行使购股权所得款项', '24', '0.57', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '收购非全资子公司非控股权益支付的款项', '25', NULL, 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Payments for acquisition of non-controlling interests in non-wholly owned subsidiaries；原报列示：—'),
('2025Q2', '2025-06-30', '现金流量表', '股份激励计划预扣股份支付的款项', '26', '-0.24', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '回购普通股支付的款项', '27', '-3.91', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '支付给母公司股东的股息', '28', '-19.81', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '支付给非控股股东的股息', '29', '-0.39', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '已付利息（融资）', '30', '-0.58', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '偿还租赁负债本金', '31', '-0.76', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '融资活动现金流量净额', '32', '-25.12', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '现金及现金等价物净变动', '33', '-22.09', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '期初现金及现金等价物', '34', '131.64', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '35', '0.44', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q2', '2025-06-30', '现金流量表', '期末现金及现金等价物', '36', '109.99', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '物业厂房及设备', '1', '10.49', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '土地使用权', '2', '23.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '使用权资产', '3', '3.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '无形资产', '4', '29.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '商誉', '5', '205.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '按权益法核算的投资', '6', '18.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '309.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '其他投资（非流动）', '8', '3.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '预付款项', '9', '3.73', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '递延税项资产', '10', '5.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '中长期存款', '11', '138.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '非流动资产合计', '12', '749.49', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '存货', '13', '0.57', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '应收账款', '14', '36.82', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '预付款、按金及其他资产（流动）', '15', '38.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '其他投资（流动）', '16', '0.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '短期存款', '17', '110.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '受限现金', '18', '0.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '现金及现金等价物', '19', '112.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '流动资产合计', '20', '299.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '总资产', '21', '1048.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '资本公积', '23', '298.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '股份激励计划持股', '24', '-7.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '库存股', '25', '-6.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '其他储备', '26', '271.24', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '保留盈利', '27', '271.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '归属于母公司股东权益合计', '28', '827.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '非控股权益', '29', '26.82', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '总权益', '30', '854.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '应付票据（非流动）', '31', '35.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '其他应付款项及其他负债（非流动）', '32', '3.65', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '递延税项负债', '33', '6.79', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '租赁负债（非流动）', '34', '2.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '递延收入（非流动）', '35', '2.8', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '非流动负债合计', '36', '50.85', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '应付账款', '37', '66.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '其他应付款项及其他负债（流动）', '38', '32.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '应付票据（流动）', '39', '0.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '应交所得税', '40', '9.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '租赁负债（流动）', '41', '1.04', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '递延收入（流动）', '42', '34.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '流动负债合计', '43', '143.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '总负债', '44', '194.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '资产负债表', '总权益及总负债', '45', '1048.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '在线音乐服务收入', '1', '196.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '社交娱乐服务及其他收入', '2', '46.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '营业收入', '3', '242.61', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '营业成本', '4', '-135.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '毛利', '5', '106.73', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '销售及营销费用', '6', '-6.75', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '一般及行政费用', '7', '-29.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '经营费用合计', '8', '-36.1', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '利息收入', '9', '7.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '其他利得及损失净额', '10', '26.65', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '经营利润', '11', '105.24', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '应占权益法投资净损益', '12', '0.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '财务费用', '13', '-0.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '税前利润', '14', '105.05', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '所得税费用', '15', '-14.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '净利润', '16', '90.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '归属于母公司股东的净利润', '17', '88.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '非控股权益应占净利润', '18', '2.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '基本每股收益', '19', '2.89', 'CNY', '元/股', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '稀释每股收益', '20', '2.85', 'CNY', '元/股', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '基本每ADS收益', '21', '5.78', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '利润表', '稀释每ADS收益', '22', '5.71', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', NULL),
('2025Q3', '2025-09-30', '现金流量表', '经营活动现金流量净额', '1', '78.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q3', '2025-09-30', '现金流量表', '投资活动现金流量净额', '2', '-50.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q3', '2025-09-30', '现金流量表', '融资活动现金流量净额', '3', '-46.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q3', '2025-09-30', '现金流量表', '现金及现金等价物净变动', '4', '-18.92', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q3', '2025-09-30', '现金流量表', '期初现金及现金等价物', '5', '131.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q3', '2025-09-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '-0.17', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q3', '2025-09-30', '现金流量表', '期末现金及现金等价物', '7', '112.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/2025-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2025-Unaudited-Financial-Results', NULL),
('2025Q4', '2025-12-31', '资产负债表', '物业厂房及设备', '1', '12.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '土地使用权', '2', '22.9', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '使用权资产', '3', '2.87', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '无形资产', '4', '28.99', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '商誉', '5', '205.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '按权益法核算的投资', '6', '16.59', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '262.31', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '其他投资（非流动）', '8', '3.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '预付款项', '9', '3.65', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '递延税项资产', '10', '4.98', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '中长期存款', '11', '138.1', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '非流动资产合计', '12', '700.64', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '存货', '13', '0.41', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '应收账款', '14', '39.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '预付款、按金及其他资产（流动）', '15', '41.83', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '其他投资（流动）', '16', '0.83', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '短期存款', '17', '157.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '受限现金', '18', '0.15', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '现金及现金等价物', '19', '84.7', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '流动资产合计', '20', '324.58', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '总资产', '21', '1025.22', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '资本公积', '23', '299.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '股份激励计划持股', '24', '-8.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '库存股', '25', '-6.64', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '其他储备', '26', '224.5', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '保留盈利', '27', '293.81', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '归属于母公司股东权益合计', '28', '802.87', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '非控股权益', '29', '27.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '总权益', '30', '830.5', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '应付票据（非流动）', '31', '34.97', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '其他应付款项及其他负债（非流动）', '32', '3.79', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '递延税项负债', '33', '5.04', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '租赁负债（非流动）', '34', '2.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '递延收入（非流动）', '35', '3.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '非流动负债合计', '36', '48.83', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '应付账款', '37', '62.84', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '其他应付款项及其他负债（流动）', '38', '35.58', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '应付票据（流动）', '39', '0.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '应交所得税', '40', '10.92', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '租赁负债（流动）', '41', '1.16', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '递延收入（流动）', '42', '35.39', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '流动负债合计', '43', '145.89', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '总负债', '44', '194.72', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '资产负债表', '总权益及总负债', '45', '1025.22', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '在线音乐服务收入', '1', '267.26', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '社交娱乐服务及其他收入', '2', '61.76', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '营业收入', '3', '329.02', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '营业成本', '4', '-183.67', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '毛利', '5', '145.35', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '销售及营销费用', '6', '-9.41', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '一般及行政费用', '7', '-39.16', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '经营费用合计', '8', '-48.57', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '利息收入', '9', '10.54', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '其他利得及损失净额', '10', '26.32', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '经营利润', '11', '133.64', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '应占权益法投资净损益', '12', '0.42', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '财务费用', '13', '-1.29', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '税前利润', '14', '132.77', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '所得税费用', '15', '-19.24', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '净利润', '16', '113.53', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '归属于母公司股东的净利润', '17', '110.56', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '非控股权益应占净利润', '18', '2.97', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '基本每股收益', '19', '3.6', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '稀释每股收益', '20', '3.56', 'CNY', '元/股', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '基本每ADS收益', '21', '7.21', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '稀释每ADS收益', '22', '7.11', 'CNY', '元/ADS', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '其他综合收益：Fair value changes on financial assets at fair value through other comprehensive income', '23', '40.94', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '其他综合收益：Currency translation differences', '24', '-5.16', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '其他综合收益：货币折算差额（可重分类）', '25', '-3.06', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '其他综合收益：Share of other comprehensive income/(loss) of associates', '26', '-0.38', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '综合收益总额', '27', '145.87', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '归属于母公司股东的综合收益', '28', '142.9', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '归属于非控股股东的综合收益', '29', '2.97', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '经营产生的现金', '1', '108.12', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '已收利息（经营）', '2', '12.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '已付所得税', '3', '-18.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '经营活动现金流量净额', '4', '102.31', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '企业合并支付的现金净额', '5', '-10.56', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '购置物业厂房及设备', '6', '-3.05', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '购置无形资产', '7', '-8.83', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '购置土地使用权', '8', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', '原报英文：Purchase of land use right；原报列示：—'),
('2025Q4', '2025-12-31', '现金流量表', '认购短期投资', '9', '-38.0', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '收回短期投资', '10', '38.51', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '存入原期限超过三个月的定期存款', '11', '-178.8', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '收回原期限超过三个月的定期存款', '12', '125.9', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '处置子公司支付的款项', '13', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', '原报英文：Payments for disposal of subsidiaries；原报列示：—'),
('2025Q4', '2025-12-31', '现金流量表', '处置权益法投资收到的款项', '14', '0.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '购入权益法投资支付的款项', '15', '-18.41', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '购入公允价值变动计入损益的金融资产支付的款项', '16', '-0.39', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '购入公允价值变动计入其他综合收益的金融资产支付的款项', '17', '-12.44', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '向第三方发放贷款', '18', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', '原报英文：Payments for loan to third parties；原报列示：—'),
('2025Q4', '2025-12-31', '现金流量表', '收回第三方贷款', '19', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', '原报英文：Receipts from repayments of loans to third parties；原报列示：—'),
('2025Q4', '2025-12-31', '现金流量表', '投资收到的股息', '20', '3.32', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '联营企业减资收款', '21', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', '原报英文：Capital reduction of an associate；原报列示：—'),
('2025Q4', '2025-12-31', '现金流量表', '其他投资活动', '22', '0.08', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '投资活动现金流量净额', '23', '-102.27', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '行使购股权所得款项', '24', '4.3', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '收购非全资子公司非控股权益支付的款项', '25', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', '原报英文：Payments for acquisition of non-controlling interests in non-wholly owned subsidiaries；原报列示：—'),
('2025Q4', '2025-12-31', '现金流量表', '股份激励计划预扣股份支付的款项', '26', '-2.81', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '回购普通股支付的款项', '27', '-3.9', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '支付给母公司股东的股息', '28', '-19.81', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '支付给非控股股东的股息', '29', '-0.54', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '非全资子公司发行额外股权的所得款项', '30', NULL, 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', '原报英文：Proceeds from issuance of additional equity of non-wholly owned subsidiaries；原报列示：—'),
('2025Q4', '2025-12-31', '现金流量表', '非控股股东注资', '31', '0.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '已付利息（融资）', '32', '-1.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '偿还租赁负债本金', '33', '-1.24', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '偿还应付票据', '34', '-21.31', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '融资活动现金流量净额', '35', '-46.49', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '现金及现金等价物净变动', '36', '-46.45', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '期初现金及现金等价物', '37', '131.64', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '38', '-0.49', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '期末现金及现金等价物', '39', '84.7', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '现金流量表', '折旧及摊销（现金流附注）', '40', '13.75', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2026Q1', '2026-03-31', '资产负债表', '物业厂房及设备', '1', '13.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '土地使用权', '2', '22.72', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '使用权资产', '3', '2.72', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '无形资产', '4', '27.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '商誉', '5', '205.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '按权益法核算的投资', '6', '25.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '198.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '其他投资（非流动）', '8', '2.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '预付款项', '9', '4.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '递延税项资产', '10', '5.35', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '中长期存款', '11', '143.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '非流动资产合计', '12', '651.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '存货', '13', '0.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '应收账款', '14', '38.25', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '预付款、按金及其他资产（流动）', '15', '40.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '其他投资（流动）', '16', '0.73', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '短期存款', '17', '82.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '受限现金', '18', '0.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '现金及现金等价物', '19', '184.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '流动资产合计', '20', '346.67', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '总资产', '21', '998.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '资本公积', '23', '300.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '股份激励计划持股', '24', '-8.21', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '库存股', '25', '-6.64', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '其他储备', '26', '171.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '保留盈利', '27', '286.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '归属于母公司股东权益合计', '28', '743.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '非控股权益', '29', '27.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '总权益', '30', '771.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '长期借款', '31', '11.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '应付票据（非流动）', '32', '34.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '其他应付款项及其他负债（非流动）', '33', '4.25', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '递延税项负债', '34', '5.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '租赁负债（非流动）', '35', '1.88', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '递延收入（非流动）', '36', '3.56', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '非流动负债合计', '37', '61.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '应付账款', '38', '61.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '其他应付款项及其他负债（流动）', '39', '54.6', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '应交所得税', '40', '10.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '租赁负债（流动）', '41', '1.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '递延收入（流动）', '42', '38.15', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '流动负债合计', '43', '166.21', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '总负债', '44', '227.21', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '资产负债表', '总权益及总负债', '45', '998.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '音乐相关服务收入', '1', '65.14', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '社交娱乐服务及其他收入', '2', '13.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '营业收入', '3', '78.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '营业成本', '4', '-43.49', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '毛利', '5', '35.46', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '销售及营销费用', '6', '-2.71', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '一般及行政费用', '7', '-9.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '经营费用合计', '8', '-12.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '利息收入', '9', '2.46', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '其他利得及损失净额', '10', '0.66', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '经营利润', '11', '26.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '应占权益法投资净损益', '12', '-0.07', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '财务费用', '13', '-0.46', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '税前利润', '14', '25.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '所得税费用', '15', '-4.57', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '净利润', '16', '21.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '归属于母公司股东的净利润', '17', '20.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '非控股权益应占净利润', '18', '0.46', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '基本每股收益', '19', '0.68', 'CNY', '元/股', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '稀释每股收益', '20', '0.67', 'CNY', '元/股', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '基本每ADS收益', '21', '1.36', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '稀释每ADS收益', '22', '1.34', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '基本加权平均普通股数', '23', '3081340243.0', 'CNY', '股', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '稀释加权平均普通股数', '24', '3111369968.0', 'CNY', '股', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '基本加权平均ADS数', '25', '1540670122.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '利润表', '稀释加权平均ADS数', '26', '1555684984.0', 'CNY', '份ADS', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', NULL),
('2026Q1', '2026-03-31', '现金流量表', '经营活动现金流量净额', '1', '23.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-05-12-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q1', '2026-03-31', '现金流量表', '投资活动现金流量净额', '2', '66.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-05-12-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q1', '2026-03-31', '现金流量表', '融资活动现金流量净额', '3', '10.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-05-12-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q1', '2026-03-31', '现金流量表', '现金及现金等价物净变动', '4', '99.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-05-12-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q1', '2026-03-31', '现金流量表', '期初现金及现金等价物', '5', '84.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-05-12-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q1', '2026-03-31', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '-0.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-05-12-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q1', '2026-03-31', '现金流量表', '期末现金及现金等价物', '7', '184.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-05-12-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q2', '2026-06-30', '资产负债表', '物业厂房及设备', '1', '15.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '土地使用权', '2', '22.54', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '使用权资产', '3', '3.22', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '无形资产', '4', '58.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '商誉', '5', '297.57', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '按权益法核算的投资', '6', '26.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '191.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '其他投资（非流动）', '8', '9.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '预付款项', '9', '4.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '递延税项资产', '10', '6.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '中长期存款', '11', '136.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '非流动资产合计', '12', '772.58', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '存货', '13', '0.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '应收账款', '14', '41.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '预付款、按金及其他资产（流动）', '15', '47.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '其他投资（流动）', '16', '0.72', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '短期投资', '17', '1.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '短期存款', '18', '67.61', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '受限现金', '19', '0.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '现金及现金等价物', '20', '236.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '流动资产合计', '21', '396.89', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '总资产', '22', '1169.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '股本', '23', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '资本公积', '24', '349.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '股份激励计划持股', '25', '-8.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '库存股', '26', '-33.89', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '其他储备', '27', '164.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '保留盈利', '28', '311.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '归属于母公司股东权益合计', '29', '782.72', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '非控股权益', '30', '28.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '总权益', '31', '810.73', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '长期借款', '32', '71.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '应付票据（非流动）', '33', '33.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '其他应付款项及其他负债（非流动）', '34', '4.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '递延税项负债', '35', '14.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '租赁负债（非流动）', '36', '2.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '递延收入（非流动）', '37', '4.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '非流动负债合计', '38', '131.27', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '应付账款', '39', '67.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '其他应付款项及其他负债（流动）', '40', '44.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '短期借款', '41', '59.97', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '应交所得税', '42', '9.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '租赁负债（流动）', '43', '1.37', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '递延收入（流动）', '44', '44.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '流动负债合计', '45', '227.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '总负债', '46', '358.74', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '资产负债表', '总权益及总负债', '47', '1169.47', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '音乐相关服务收入', '1', '141.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '社交娱乐服务及其他收入', '2', '27.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '营业收入', '3', '168.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '营业成本', '4', '-93.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '毛利', '5', '74.95', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '销售及营销费用', '6', '-5.07', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '一般及行政费用', '7', '-19.99', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '经营费用合计', '8', '-25.06', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '利息收入', '9', '4.75', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '其他利得及损失净额', '10', '2.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '经营利润', '11', '56.82', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '应占权益法投资净损益', '12', '0.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '财务费用', '13', '-0.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '税前利润', '14', '56.61', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '所得税费用', '15', '-9.71', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '净利润', '16', '46.9', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '归属于母公司股东的净利润', '17', '45.62', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '非控股权益应占净利润', '18', '1.28', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '基本每股收益', '19', '1.47', 'CNY', '元/股', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '稀释每股收益', '20', '1.46', 'CNY', '元/股', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '基本每ADS收益', '21', '2.94', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '稀释每ADS收益', '22', '2.91', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', NULL),
('2026Q2', '2026-06-30', '利润表', '其他综合收益：Fair value changes on financial assets at fair value through other comprehensive income', '23', '-54.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '其他综合收益：Currency translation differences', '24', '-5.52', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '其他综合收益：货币折算差额（可重分类）', '25', '-5.46', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '其他综合收益：Share of other comprehensive (loss)/income of associates', '26', '0.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '综合收益总额', '27', '-18.47', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '归属于母公司股东的综合收益', '28', '-19.68', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '归属于非控股股东的综合收益', '29', '1.21', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '现金流量表', '经营产生的现金', '1', '49.77', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '已收利息（经营）', '2', '6.06', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '已付所得税', '3', '-3.87', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '经营活动现金流量净额', '4', '51.96', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '企业合并支付的现金净额', '5', '-74.15', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Net cash payment for business combinations'),
('2026Q2', '2026-06-30', '现金流量表', '购置物业厂房及设备', '6', '-1.93', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '购置无形资产', '7', '-2.39', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '认购短期投资', '8', '-40.12', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '收回短期投资', '9', '48.8', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '存入原期限超过三个月的定期存款', '10', '-61.02', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '收回原期限超过三个月的定期存款', '11', '161.02', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '处置权益法投资收到的款项', '12', '0.04', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '购入权益法投资支付的款项', '13', '-0.7', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '处置公允价值变动计入损益的金融资产收到的款项', '14', '0.12', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Proceeds from disposal of investments accounted for as financial assets at fair value through profit or loss'),
('2026Q2', '2026-06-30', '现金流量表', '购入公允价值变动计入损益的金融资产支付的款项', '15', '-2.29', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '购入公允价值变动计入其他综合收益的金融资产支付的款项', '16', NULL, 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Payments for acquisition of investments accounted for as financial assets at fair value through other comprehensive income；原报列示：—'),
('2026Q2', '2026-06-30', '现金流量表', '向第三方发放贷款', '17', NULL, 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Payments for loan to third parties；原报列示：—'),
('2026Q2', '2026-06-30', '现金流量表', '投资收到的股息', '18', '1.98', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '其他投资活动', '19', '-0.04', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '投资活动现金流量净额', '20', '29.32', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '短期借款所得款项', '21', '57.7', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Proceeds from short-term borrowings'),
('2026Q2', '2026-06-30', '现金流量表', '偿还短期借款', '22', '-0.55', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Repayments of short-term borrowings'),
('2026Q2', '2026-06-30', '现金流量表', '长期借款所得款项', '23', '70.0', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', '原报英文：Proceeds from long-term borrowings'),
('2026Q2', '2026-06-30', '现金流量表', '行使购股权所得款项', '24', '0.04', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '收购非全资子公司非控股权益支付的款项', '25', '-0.09', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '股份激励计划预扣股份支付的款项', '26', '-0.23', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '回购普通股支付的款项', '27', '-27.25', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '支付给母公司股东的股息', '28', '-25.39', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '支付给非控股股东的股息', '29', '-0.41', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '已付利息（融资）', '30', '-0.48', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '偿还租赁负债本金', '31', '-0.61', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '融资活动现金流量净额', '32', '72.73', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '现金及现金等价物净变动', '33', '154.01', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '期初现金及现金等价物', '34', '84.7', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '35', '-1.73', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q2', '2026-06-30', '现金流量表', '期末现金及现金等价物', '36', '236.98', 'CNY', '亿元', 'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '物业厂房及设备', '1', '16.45', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '土地使用权', '2', '22.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '使用权资产', '3', '2.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '无形资产', '4', '55.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '商誉', '5', '297.73', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '按权益法核算的投资', '6', '27.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '以公允价值计量且其变动计入其他综合收益的金融资产', '7', '186.08', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '其他投资（非流动）', '8', '10.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '预付款项', '9', '4.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '递延税项资产', '10', '5.74', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '中长期存款', '11', '161.4', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '非流动资产合计', '12', '790.63', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '存货', '13', '0.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '应收账款', '14', '36.59', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '预付款、按金及其他资产（流动）', '15', '41.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '其他投资（流动）', '16', '0.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '短期存款', '17', '127.19', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '受限现金', '18', '0.0', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '现金及现金等价物', '19', '226.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '流动资产合计', '20', '432.94', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '总资产', '21', '1223.57', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '股本', '22', '0.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '资本公积', '23', '353.49', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '股份激励计划持股', '24', '-9.43', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '库存股', '25', '-54.2', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '其他储备', '26', '154.58', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '保留盈利', '27', '332.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '归属于母公司股东权益合计', '28', '777.42', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '非控股权益', '29', '28.39', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '总权益', '30', '805.81', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '长期借款', '31', '58.78', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '应付票据（非流动）', '32', '100.34', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '其他应付款项及其他负债（非流动）', '33', '5.73', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '递延税项负债', '34', '15.84', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '租赁负债（非流动）', '35', '2.06', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '递延收入（非流动）', '36', '4.8', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '非流动负债合计', '37', '187.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '应付账款', '38', '70.98', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '其他应付款项及其他负债（流动）', '39', '42.32', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '短期借款', '40', '58.55', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '应交所得税', '41', '8.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '租赁负债（流动）', '42', '1.23', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '递延收入（流动）', '43', '48.44', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '流动负债合计', '44', '230.21', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '总负债', '45', '417.76', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '资产负债表', '总权益及总负债', '46', '1223.57', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '音乐相关服务收入', '1', '218.01', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '社交娱乐服务及其他收入', '2', '39.68', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '营业收入', '3', '257.69', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '营业成本', '4', '-144.51', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '毛利', '5', '113.18', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '销售及营销费用', '6', '-8.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '一般及行政费用', '7', '-32.36', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '经营费用合计', '8', '-40.38', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '利息收入', '9', '7.31', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '其他利得及损失净额', '10', '3.91', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '经营利润', '11', '84.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '应占权益法投资净损益', '12', '0.57', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '财务费用', '13', '-1.48', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '税前利润', '14', '83.11', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '所得税费用', '15', '-14.02', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '净利润', '16', '69.09', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '归属于母公司股东的净利润', '17', '67.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '非控股权益应占净利润', '18', '1.93', 'CNY', '亿元', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '基本每股收益', '19', '2.16', 'CNY', '元/股', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '稀释每股收益', '20', '2.14', 'CNY', '元/股', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '基本每ADS收益', '21', '4.31', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '利润表', '稀释每ADS收益', '22', '4.28', 'CNY', '元/ADS', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', NULL),
('2026Q3', '2026-09-30', '现金流量表', '经营活动现金流量净额', '1', '103.96', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-11-17-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q3', '2026-09-30', '现金流量表', '投资活动现金流量净额', '2', '-62.3', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-11-17-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q3', '2026-09-30', '现金流量表', '融资活动现金流量净额', '3', '102.5', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-11-17-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q3', '2026-09-30', '现金流量表', '现金及现金等价物净变动', '4', '144.16', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-11-17-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q3', '2026-09-30', '现金流量表', '期初现金及现金等价物', '5', '84.7', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-11-17-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q3', '2026-09-30', '现金流量表', '汇率变动对现金及现金等价物的影响', '6', '-2.53', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-11-17-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2026-Unaudited-Financial-Results', NULL),
('2026Q3', '2026-09-30', '现金流量表', '期末现金及现金等价物', '7', '226.33', 'CNY', '亿元', 'https://ir.tencentmusic.com/2026-11-17-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2026-Unaudited-Financial-Results', NULL),
('2023Q4', '2023-12-31', '利润表', '广告服务收入（附注）', '101', '30.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '服务成本（附注）', '103', '141.76', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '广告代理费（附注）', '104', '7.9', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '员工福利费用（附注）', '105', '39.9', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '推广及广告开支（附注）', '106', '6.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '广告服务收入（附注）', '101', '39.78', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '服务成本（附注）', '103', '119.74', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '广告代理费（附注）', '104', '10.15', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '员工福利费用（附注）', '105', '38.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '推广及广告开支（附注）', '106', '6.11', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '广告服务收入（附注）', '101', '49.29', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '服务成本（附注）', '103', '113.49', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '广告代理费（附注）', '104', '12.25', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '员工福利费用（附注）', '105', '41.27', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '推广及广告开支（附注）', '106', '6.72', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '广告服务收入（附注）', '101', '23.48', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '服务成本（附注）', '103', '57.2', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '广告代理费（附注）', '104', '6.03', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '员工福利费用（附注）', '105', '19.95', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '推广及广告开支（附注）', '106', '2.87', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '广告服务收入（附注）', '101', '25.24', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '服务成本（附注）', '103', '56.1', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '广告代理费（附注）', '104', '5.81', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '员工福利费用（附注）', '105', '21.98', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '推广及广告开支（附注）', '106', '3.55', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '其他经营成本费用（测算差额）', '107', '34.16', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '其他经营成本费用（测算差额）', '107', '36.33', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '其他经营成本费用（测算差额）', '107', '58.51', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '其他经营成本费用（测算差额）', '107', '25.01', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '其他经营成本费用（测算差额）', '107', '30.95', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '会员及订阅收入（附注）', '100', '24.99', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2018Q4', '2018-12-31', '利润表', '营销及消费服务收入', '101', '30.37', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '会员及订阅收入（附注）', '100', '35.63', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2019Q4', '2019-12-31', '利润表', '营销及消费服务收入', '101', '35.89', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '会员及订阅收入（附注）', '100', '55.6', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2020Q4', '2020-12-31', '利润表', '营销及消费服务收入', '101', '37.89', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '会员及订阅收入（附注）', '100', '73.33', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2021Q4', '2021-12-31', '利润表', '营销及消费服务收入', '101', '41.34', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '会员及订阅收入（附注）', '100', '86.99', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2022Q4', '2022-12-31', '利润表', '营销及消费服务收入', '101', '37.84', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '会员及订阅收入（附注）', '100', '120.96', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2023Q4', '2023-12-31', '利润表', '营销及消费服务收入', '101', '52.29', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '会员及订阅收入（附注）', '100', '152.27', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2024Q4', '2024-12-31', '利润表', '营销及消费服务收入', '101', '65.15', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL),
('2025Q1', '2025-03-31', '利润表', '会员及订阅收入（附注）', '100', '42.84', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326012141/dp251620_ex9901.htm', NULL),
('2025Q1', '2025-03-31', '利润表', '营销及消费服务收入', '101', '15.2', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326012141/dp251620_ex9901.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '会员及订阅收入（附注）', '100', '87.18', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326012141/dp251620_ex9901.htm', NULL),
('2025Q2', '2025-06-30', '利润表', '营销及消费服务收入', '101', '39.4', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326012141/dp251620_ex9901.htm', NULL),
('2025Q3', '2025-09-30', '利润表', '会员及订阅收入（附注）', '100', '132.82', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326017589/dp256931_ex9901.htm', NULL),
('2025Q3', '2025-09-30', '利润表', '营销及消费服务收入', '101', '63.45', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326017589/dp256931_ex9901.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '会员及订阅收入（附注）', '100', '179.07', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326007081/dp246528_ex9901.htm', NULL),
('2025Q4', '2025-12-31', '利润表', '营销及消费服务收入', '101', '88.19', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326007081/dp246528_ex9901.htm', NULL),
('2026Q1', '2026-03-31', '利润表', '会员及订阅收入（附注）', '100', '45.68', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326012141/dp251620_ex9901.htm', NULL),
('2026Q1', '2026-03-31', '利润表', '营销及消费服务收入', '101', '19.46', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326012141/dp251620_ex9901.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '会员及订阅收入（附注）', '100', '93.6', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326012141/dp251620_ex9901.htm', NULL),
('2026Q2', '2026-06-30', '利润表', '营销及消费服务收入', '101', '47.59', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326012141/dp251620_ex9901.htm', NULL),
('2026Q3', '2026-09-30', '利润表', '会员及订阅收入（附注）', '100', '143.45', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326017589/dp256931_ex9901.htm', NULL),
('2026Q3', '2026-09-30', '利润表', '营销及消费服务收入', '101', '74.56', 'CNY', '亿元', 'https://www.sec.gov/Archives/edgar/data/1744676/000095010326017589/dp256931_ex9901.htm', NULL)) v(period,period_end,stmt,item,seq,amount,currency,unit,url,notes);

SELECT vi_merge_company_metrics((SELECT id FROM vi_company_base WHERE code = '01698.HK'));

DELETE FROM vi_fact_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2017 年度数据口径与说明';

INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id) VALUES ((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2017 年度数据口径与说明', '财务', '财务数据：东方财富（国际财务报告准则）；“分红总额”为股东现金回报＝当年实际支付给本公司股东的现金股息＋当年现金回购支出（20-F现金流量表）；货币资金为现金、现金等价物与定期存款（公司口径）；带息负债＝应付票据＋租赁负债＋借款；投资收益栏＝利息收入＋其他收益净额。；美股格式报表（东方财富）；腾讯音乐 2018 年 12 月在纽交所上市。；付费用户（第四季度）未取得。', '2017', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '东方财富港股/美股格式三大报表（akshare 取数）' ORDER BY id LIMIT 1));

DELETE FROM vi_fact_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2018 年度数据口径与说明';

INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id) VALUES ((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2018 年度数据口径与说明', '财务', '财务数据：东方财富（国际财务报告准则）；“分红总额”为股东现金回报＝当年实际支付给本公司股东的现金股息＋当年现金回购支出（20-F现金流量表）；货币资金为现金、现金等价物与定期存款（公司口径）；带息负债＝应付票据＋租赁负债＋借款；投资收益栏＝利息收入＋其他收益净额。；美股格式报表（东方财富）；纽交所上市募资约 77 亿元。；付费用户（第四季度）未取得。', '2018', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '东方财富港股/美股格式三大报表（akshare 取数）' ORDER BY id LIMIT 1));

DELETE FROM vi_fact_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2019 年度数据口径与说明';

INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id) VALUES ((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2019 年度数据口径与说明', '财务', '财务数据：东方财富（国际财务报告准则）；“分红总额”为股东现金回报＝当年实际支付给本公司股东的现金股息＋当年现金回购支出（20-F现金流量表）；货币资金为现金、现金等价物与定期存款（公司口径）；带息负债＝应付票据＋租赁负债＋借款；投资收益栏＝利息收入＋其他收益净额。；付费用户（第四季度）未取得。', '2019', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '东方财富港股/美股格式三大报表（akshare 取数）' ORDER BY id LIMIT 1));

DELETE FROM vi_fact_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2020 年度数据口径与说明';

INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id) VALUES ((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2020 年度数据口径与说明', '财务', '财务数据：东方财富（国际财务报告准则）；“分红总额”为股东现金回报＝当年实际支付给本公司股东的现金股息＋当年现金回购支出（20-F现金流量表）；货币资金为现金、现金等价物与定期存款（公司口径）；带息负债＝应付票据＋租赁负债＋借款；投资收益栏＝利息收入＋其他收益净额。；发行 8 亿美元票据（54.0 亿元）；开始回购。；付费用户（第四季度）未取得。', '2020', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '东方财富港股/美股格式三大报表（akshare 取数）' ORDER BY id LIMIT 1));

DELETE FROM vi_fact_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2021 年度数据口径与说明';

INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id) VALUES ((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2021 年度数据口径与说明', '财务', '财务数据：东方财富（国际财务报告准则）；“分红总额”为股东现金回报＝当年实际支付给本公司股东的现金股息＋当年现金回购支出（20-F现金流量表）；货币资金为现金、现金等价物与定期存款（公司口径）；带息负债＝应付票据＋租赁负债＋借款；投资收益栏＝利息收入＋其他收益净额。；市场监管总局责令解除独家版权（2021 年 7 月）；回购 34.8 亿元。', '2021', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '东方财富港股/美股格式三大报表（akshare 取数）' ORDER BY id LIMIT 1));

DELETE FROM vi_fact_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2022 年度数据口径与说明';

INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id) VALUES ((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2022 年度数据口径与说明', '财务', '财务数据：东方财富（国际财务报告准则）；“分红总额”为股东现金回报＝当年实际支付给本公司股东的现金股息＋当年现金回购支出（20-F现金流量表）；货币资金为现金、现金等价物与定期存款（公司口径）；带息负债＝应付票据＋租赁负债＋借款；投资收益栏＝利息收入＋其他收益净额。；收入下降 9.3%；在港交所以介绍方式上市（2022 年 9 月）。', '2022', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '东方财富港股/美股格式三大报表（akshare 取数）' ORDER BY id LIMIT 1));

DELETE FROM vi_fact_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2023 年度数据口径与说明';

INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id) VALUES ((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2023 年度数据口径与说明', '财务', '财务数据：东方财富（国际财务报告准则）；“分红总额”为股东现金回报＝当年实际支付给本公司股东的现金股息＋当年现金回购支出（20-F现金流量表）；货币资金为现金、现金等价物与定期存款（公司口径）；带息负债＝应付票据＋租赁负债＋借款；投资收益栏＝利息收入＋其他收益净额。；首次宣派年度现金股息（每股 0.07 美元）；毛利率升到 35.3%。', '2023', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '东方财富港股/美股格式三大报表（akshare 取数）' ORDER BY id LIMIT 1));

DELETE FROM vi_fact_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2024 年度数据口径与说明';

INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id) VALUES ((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2024 年度数据口径与说明', '财务', '财务数据：东方财富（国际财务报告准则）；“分红总额”为股东现金回报＝当年实际支付给本公司股东的现金股息＋当年现金回购支出（20-F现金流量表）；货币资金为现金、现金等价物与定期存款（公司口径）；带息负债＝应付票据＋租赁负债＋借款；投资收益栏＝利息收入＋其他收益净额。；订阅收入 +25.9%；毛利率 42.3%。', '2024', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' ORDER BY id LIMIT 1));

DELETE FROM vi_fact_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年度数据口径与说明';

INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id) VALUES ((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '2025 年度数据口径与说明', '财务', '财务数据：东方财富（国际财务报告准则）；“分红总额”为股东现金回报＝当年实际支付给本公司股东的现金股息＋当年现金回购支出（20-F现金流量表）；货币资金为现金、现金等价物与定期存款（公司口径）；带息负债＝应付票据＋租赁负债＋借款；投资收益栏＝利息收入＋其他收益净额。；模型基准年。归母净利含 UMG 实物分派带来的视同处置收益 23.7 亿元（剔除后约 86.9 亿元，实际现金回报占剔除一次性收益后归母净利润约 27.3%）；偿还 3 亿美元票据。', '2025', '待核验', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '2025 年第四季度及全年未经审计财务业绩公告' ORDER BY id LIMIT 1));

UPDATE vi_metric_base SET notes = '跟踪用途：看剔除喜马拉雅后的同比', source_name = '季度业绩公告、业绩会' WHERE id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '会员（订阅）收入' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1);

UPDATE vi_metric_base SET source_name = '季度业绩公告' WHERE id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '毛利率' AND unit IS NOT DISTINCT FROM '%' ORDER BY id LIMIT 1);

UPDATE vi_metric_base SET source_name = '业绩公告、港交所回购公告' WHERE id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '回购金额' AND unit IS NOT DISTINCT FROM '亿美元' ORDER BY id LIMIT 1);

UPDATE vi_metric_base SET source_name = '资产负债表' WHERE id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '现金、定期存款和短期投资' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1);

UPDATE vi_metric_base SET source_name = '资产负债表' WHERE id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '带息负债（借款＋票据＋租赁）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1);

UPDATE vi_metric_base SET source_name = 'QuestMobile、行业研报', frequency = '月' WHERE id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '竞品月活：汽水音乐' AND unit IS NOT DISTINCT FROM '百万人' ORDER BY id LIMIT 1);

UPDATE vi_metric_base SET source_name = '年报（2027 年 3 月）' WHERE id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '在线音乐付费用户' AND unit IS NOT DISTINCT FROM '百万人' ORDER BY id LIMIT 1);

SELECT vi_metric_to_stmt((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '毛利率', '%', '毛利 ÷ 营业收入', '单季');

SELECT vi_metric_to_stmt((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '现金、定期存款和短期投资', '亿元', '现金及现金等价物 + 短期存款 + 短期投资 + 中长期存款', '时点');

SELECT vi_metric_to_stmt((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '带息负债（借款＋票据＋租赁）', '亿元', '短期借款 + 长期借款 + 应付票据（流动） + 应付票据（非流动） + 租赁负债（流动） + 租赁负债（非流动）', '时点');

SELECT vi_metric_to_stmt((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '营业收入', '亿元', '营业收入', '单季');

SELECT vi_metric_to_stmt((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '归母净利润', '亿元', '归属于母公司股东的净利润', '单季');

INSERT INTO vi_lnk_judgment_metrics (judgment_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '会员（订阅）收入' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), now(), now() FROM vi_judgment_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'J-S1' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '会员（订阅）收入' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_judgment_metrics (judgment_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '在线音乐付费用户' AND unit IS NOT DISTINCT FROM '百万人' ORDER BY id LIMIT 1), now(), now() FROM vi_judgment_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'J-S1' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '在线音乐付费用户' AND unit IS NOT DISTINCT FROM '百万人' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_judgment_metrics (judgment_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '毛利率' AND unit IS NOT DISTINCT FROM '%' ORDER BY id LIMIT 1), now(), now() FROM vi_judgment_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'J-S1' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '毛利率' AND unit IS NOT DISTINCT FROM '%' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_judgment_metrics (judgment_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '非订阅音乐收入（广告、演出、周边）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), now(), now() FROM vi_judgment_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'J-S2' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '非订阅音乐收入（广告、演出、周边）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_judgment_metrics (judgment_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '社交娱乐及其他收入' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), now(), now() FROM vi_judgment_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'J-S3' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '社交娱乐及其他收入' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_judgment_metrics (judgment_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '现金、定期存款和短期投资' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), now(), now() FROM vi_judgment_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'J-CASH' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '现金、定期存款和短期投资' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_judgment_metrics (judgment_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '带息负债（借款＋票据＋租赁）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), now(), now() FROM vi_judgment_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'J-CASH' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '带息负债（借款＋票据＋租赁）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_judgment_metrics (judgment_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '对外上市股权（公允价值）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), now(), now() FROM vi_judgment_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'J-INV' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '对外上市股权（公允价值）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_risk_metrics (risk_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '会员（订阅）收入' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), now(), now() FROM vi_risk_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'R1' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '会员（订阅）收入' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_risk_metrics (risk_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '在线音乐付费用户' AND unit IS NOT DISTINCT FROM '百万人' ORDER BY id LIMIT 1), now(), now() FROM vi_risk_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'R1' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '在线音乐付费用户' AND unit IS NOT DISTINCT FROM '百万人' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_risk_metrics (risk_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '毛利率' AND unit IS NOT DISTINCT FROM '%' ORDER BY id LIMIT 1), now(), now() FROM vi_risk_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'R2' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '毛利率' AND unit IS NOT DISTINCT FROM '%' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_risk_metrics (risk_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '现金、定期存款和短期投资' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), now(), now() FROM vi_risk_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'R3' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '现金、定期存款和短期投资' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_risk_metrics (risk_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '带息负债（借款＋票据＋租赁）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), now(), now() FROM vi_risk_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'R3' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '带息负债（借款＋票据＋租赁）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_risk_metrics (risk_id, metric_id, "createdAt", "updatedAt") SELECT x.id, (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '对外上市股权（公允价值）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), now(), now() FROM vi_risk_base x WHERE x.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code = 'R5' AND (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '对外上市股权（公允价值）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) IS NOT NULL ON CONFLICT DO NOTHING;

UPDATE vi_risk_base SET early_warning = '会员服务收入同比（剔除喜马拉雅）：连续两个季度同比为负
汽水音乐、番茄音乐月活与付费：汽水月活超过 2.5 亿或推出更低价会员
年末付费用户总数：2026 年末低于 1.22 亿（−4%）
持续跟踪：番茄音乐月活、汽水音乐付费情况（月；来源：QuestMobile、行业研报）' WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code = 'R1';

UPDATE vi_risk_base SET early_warning = '毛利率：单季毛利率低于 42%
AI 音乐与版权政策：AI 翻唱或生成音乐的版权规则落地
持续跟踪：AI 音乐与版权政策（季；来源：监管部门、行业协会、唱片公司）' WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code = 'R2';

UPDATE vi_risk_base SET early_warning = '回购执行与新回购计划：新一轮回购计划公布（规模、期限）；或回购明显放缓而股价低于 9 美元
现金、借款与美元票据：净现金低于 150 亿元，或带息负债超过 250 亿元
持续跟踪：新回购计划（季；来源：业绩公告、港交所回购公告）' WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code = 'R3';

UPDATE vi_risk_base SET early_warning = '喜马拉雅收入与利润贡献：整合后收入下降或出现商誉减值
持续跟踪：喜马拉雅收入与利润贡献（季；来源：业绩公告、年报分部或附注）' WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code = 'R4';

UPDATE vi_risk_base SET early_warning = '港元兑人民币：一个月内变动超过 3%
对外持股市值（Spotify、UMG）：金融资产较上季变动超过 20%
持续跟踪：对外持股市值（Spotify、UMG）（季；来源：资产负债表的金融资产；Spotify、UMG 股价）' WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code = 'R5';

UPDATE vi_fact_base SET notes = NULL WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '付费用户 1.274 亿、ARPPU 11.9 元，月活连续下滑';

UPDATE vi_fact_base SET notes = NULL WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '回购与分红：2026 年二季度回购 4 亿美元，新一轮在准备';

UPDATE vi_fact_base SET notes = '原“数值”字段：20 百万人（2025Q4），为正文数字的推算或合计' WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '管理层：竞争冲击轻度用户，超级会员稳定';

UPDATE vi_fact_base SET notes = '原“数值”字段：0.25 比率（2025Q2），为正文数字的推算或合计' WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '自制音乐播放份额约 20%—30%，已超过三大唱片';

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '对外上市股权（公允价值）', '亿元', '财务', '报表计算', '时点', c.id, '财务数据（三大报表）：以公允价值计量且其变动计入其他综合收益的金融资产', '季', '以公允价值计量且其变动计入其他综合收益的金融资产'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '对外上市股权（公允价值）' AND unit IS NOT DISTINCT FROM '亿元');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '少数股东权益', '亿元', '财务', '报表计算', '时点', c.id, '财务数据（三大报表）：非控股权益', '季', '非控股权益'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '少数股东权益' AND unit IS NOT DISTINCT FROM '亿元');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '在线音乐付费用户', '百万人', '经营', '年报', '时点', c.id, '年报', '年', NULL
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '在线音乐付费用户' AND unit IS NOT DISTINCT FROM '百万人');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '在线音乐付费用户' AND unit IS NOT DISTINCT FROM '百万人' ORDER BY id LIMIT 1) AND basis = '时点' AND period = '2021Q4';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '在线音乐付费用户' AND unit IS NOT DISTINCT FROM '百万人' ORDER BY id LIMIT 1), '2021-12-31', '2021Q4', '时点', 76.2, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '在线音乐付费用户' AND unit IS NOT DISTINCT FROM '百万人' ORDER BY id LIMIT 1) AND basis = '时点' AND period = '2022Q4';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '在线音乐付费用户' AND unit IS NOT DISTINCT FROM '百万人' ORDER BY id LIMIT 1), '2022-12-31', '2022Q4', '时点', 88.5, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '在线音乐付费用户' AND unit IS NOT DISTINCT FROM '百万人' ORDER BY id LIMIT 1) AND basis = '时点' AND period = '2023Q4';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '在线音乐付费用户' AND unit IS NOT DISTINCT FROM '百万人' ORDER BY id LIMIT 1), '2023-12-31', '2023Q4', '时点', 106.7, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '营业收入', '亿元', '财务', '报表计算', '全年', c.id, '财务数据（三大报表）：营业收入', '年', '营业收入'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '营业收入' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '营业收入' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '营业收入' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 109.81, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '营业收入' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '营业收入' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', 189.85, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '营业成本', '亿元', '财务', '报表计算', '全年', c.id, '财务数据（三大报表）：营业收入 − 毛利', '年', '营业收入 − 毛利'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '营业成本' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '营业成本' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '营业成本' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 71.71, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '营业成本' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '营业成本' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', 117.08, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '利润总额', '亿元', '财务', '报表计算', '全年', c.id, '财务数据（三大报表）：税前利润', '年', '税前利润'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '利润总额' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '利润总额' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '利润总额' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 15.97, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '利润总额' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '利润总额' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', 20.03, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '所得税', '亿元', '财务', '报表计算', '全年', c.id, '财务数据（三大报表）：−所得税费用', '年', '−所得税费用'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '所得税' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '所得税' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '所得税' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 2.78, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '所得税' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '所得税' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', 1.71, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '归母净利润', '亿元', '财务', '报表计算', '全年', c.id, '财务数据（三大报表）：归属于母公司股东的净利润', '年', '归属于母公司股东的净利润'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '归母净利润' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '归母净利润' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '归母净利润' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 13.26, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '归母净利润' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '归母净利润' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', 18.33, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '少数股东损益', '亿元', '财务', '报表计算', '全年', c.id, '财务数据（三大报表）：非控股权益应占净利润', '年', '非控股权益应占净利润'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '少数股东损益' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '少数股东损益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '少数股东损益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', -0.07, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '少数股东损益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '少数股东损益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', -0.01, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '折旧摊销', '亿元', '财务', '报表计算', '全年', c.id, '财务数据（三大报表）：折旧及摊销（现金流附注）', '年', '折旧及摊销（现金流附注）'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '折旧摊销' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '折旧摊销' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '折旧摊销' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 3.79, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '折旧摊销' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '折旧摊销' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', 3.69, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '财务费用', '亿元', '财务', '报表计算', '全年', c.id, '财务数据（三大报表）：−财务费用', '年', '−财务费用'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '财务费用' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '财务费用' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '财务费用' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', 0.35, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '投资收益', '亿元', '财务', '年报', '全年', c.id, '年报', '年', NULL
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 2.17, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', -12.66, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2019';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2019-12-31', '2019', '全年', 6.93, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2020';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2020-12-31', '2020', '全年', 9.84, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2021';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2021-12-31', '2021', '全年', 10.83, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2022';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2022-12-31', '2022', '全年', 12.27, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2023';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2023-12-31', '2023', '全年', 12.82, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2024';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2024-12-31', '2024', '全年', 13.61, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2025';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2025-12-31', '2025', '全年', 36.86, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '权益法投资收益', '亿元', '财务', '报表计算', '全年', c.id, '财务数据（三大报表）：应占权益法投资净损益', '年', '应占权益法投资净损益'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '权益法投资收益' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '权益法投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '权益法投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 0.04, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '权益法投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '权益法投资收益' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', -0.01, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '经营活动现金流量净额', '亿元', '财务', '报表计算', '全年', c.id, '财务数据（三大报表）：经营活动现金流量净额', '年', '经营活动现金流量净额'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '经营活动现金流量净额' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '经营活动现金流量净额' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '经营活动现金流量净额' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 25, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '经营活动现金流量净额' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '经营活动现金流量净额' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', 56.32, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '资本开支', '亿元', '财务', '报表计算', '全年', c.id, '财务数据（三大报表）：−购置物业厂房及设备 − 购置无形资产 − 购置土地使用权', '年', '−购置物业厂房及设备 − 购置无形资产 − 购置土地使用权'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '资本开支' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '资本开支' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '资本开支' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 1.38, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '资本开支' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '资本开支' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', 4.83, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '收到投资分红', '亿元', '财务', '报表计算', '全年', c.id, '财务数据（三大报表）：投资收到的股息', '年', '投资收到的股息'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '收到投资分红' AND unit IS NOT DISTINCT FROM '亿元');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '净借款', '亿元', '财务', '年报', '全年', c.id, '年报', '年', NULL
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2019';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2019-12-31', '2019', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2020';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2020-12-31', '2020', '全年', 54, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2021';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2021-12-31', '2021', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2022';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2022-12-31', '2022', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2023';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2023-12-31', '2023', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2024';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2024-12-31', '2024', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2025';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '净借款' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2025-12-31', '2025', '全年', -21.31, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '带息负债（借款＋票据＋租赁）', '亿元', '财务', '报表计算', '时点', c.id, '财务数据（三大报表）：短期借款 + 长期借款 + 应付票据（流动） + 应付票据（非流动） + 租赁负债（流动） + 租赁负债（非流动）', '年', '短期借款 + 长期借款 + 应付票据（流动） + 应付票据（非流动） + 租赁负债（流动） + 租赁负债（非流动）'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '带息负债（借款＋票据＋租赁）' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '带息负债（借款＋票据＋租赁）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '时点' AND period = '2017Q4';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '带息负债（借款＋票据＋租赁）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017Q4', '时点', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '带息负债（借款＋票据＋租赁）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '时点' AND period = '2018Q4';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '带息负债（借款＋票据＋租赁）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018Q4', '时点', 0, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '货币资金', '亿元', '财务', '报表计算', '时点', c.id, '财务数据（三大报表）：现金及现金等价物 + 短期存款 + 中长期存款', '年', '现金及现金等价物 + 短期存款 + 中长期存款'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '货币资金' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '货币资金' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '时点' AND period = '2017Q4';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '货币资金' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017Q4', '时点', 64.8, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '货币资金' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '时点' AND period = '2018Q4';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '货币资金' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018Q4', '时点', 200.8, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '归母净资产', '亿元', '财务', '报表计算', '时点', c.id, '财务数据（三大报表）：归属于母公司股东权益合计', '年', '归属于母公司股东权益合计'
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '归母净资产' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '归母净资产' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '时点' AND period = '2017Q4';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '归母净资产' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017Q4', '时点', 261.41, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '归母净资产' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '时点' AND period = '2018Q4';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '归母净资产' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018Q4', '时点', 377.21, '历史年度原值；口径：合并口径');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '股东现金回报总额（实付股息＋回购）', '亿元', '财务', '年报', '全年', c.id, '年报', '年', NULL
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2019';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2019-12-31', '2019', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2020';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2020-12-31', '2020', '全年', 1.34, '实际现金支付口径：本公司股东现金股息＋现金回购支出；20-F合并现金流量表，详见 shareholder_cash_returns.json。');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2021';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2021-12-31', '2021', '全年', 34.79, '实际现金支付口径：本公司股东现金股息＋现金回购支出；20-F合并现金流量表，详见 shareholder_cash_returns.json。');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2022';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2022-12-31', '2022', '全年', 31.27, '实际现金支付口径：本公司股东现金股息＋现金回购支出；20-F合并现金流量表，详见 shareholder_cash_returns.json。');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2023';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2023-12-31', '2023', '全年', 12.49, '实际现金支付口径：本公司股东现金股息＋现金回购支出；20-F合并现金流量表，详见 shareholder_cash_returns.json。');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2024';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2024-12-31', '2024', '全年', 34.33, '实际现金支付口径：本公司股东现金股息＋现金回购支出；20-F合并现金流量表，详见 shareholder_cash_returns.json。');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2025';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '股东现金回报总额（实付股息＋回购）' AND unit IS NOT DISTINCT FROM '亿元' ORDER BY id LIMIT 1), '2025-12-31', '2025', '全年', 23.71, '实际现金支付口径：本公司股东现金股息＋现金回购支出；20-F合并现金流量表，详见 shareholder_cash_returns.json。');

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\.D(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       '每股股息', '元', '财务', '年报', '全年', c.id, '年报', '年', NULL
FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2017';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1), '2017-12-31', '2017', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2018';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1), '2018-12-31', '2018', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2019';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1), '2019-12-31', '2019', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2020';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1), '2020-12-31', '2020', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2021';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1), '2021-12-31', '2021', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2022';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1), '2022-12-31', '2022', '全年', 0, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2023';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1), '2023-12-31', '2023', '全年', 0.5, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2024';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1), '2024-12-31', '2024', '全年', 0.65, '历史年度原值；口径：合并口径');

DELETE FROM vi_observation_base WHERE metric_id = (SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1) AND basis = '全年' AND period = '2025';

INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES ((SELECT id FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '每股股息' AND unit IS NOT DISTINCT FROM '元' ORDER BY id LIMIT 1), '2025-12-31', '2025', '全年', 0.82, '历史年度原值；口径：合并口径');

INSERT INTO vi_source_base
(company_id, title, publisher, publish_date, url, verify_status, summary)
SELECT (SELECT id FROM vi_company_base WHERE code = '01698.HK'), '腾讯音乐 2022 年 20-F（股东现金回报）', '腾讯音乐', '2023-04-25', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm',
       '已读原文', '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。'
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2022 年 20-F（股东现金回报）');

INSERT INTO vi_source_base
(company_id, title, publisher, publish_date, url, verify_status, summary)
SELECT (SELECT id FROM vi_company_base WHERE code = '01698.HK'), '腾讯音乐 2024 年 20-F（股东现金回报）', '腾讯音乐', '2025-04-23', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm',
       '已读原文', '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。'
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2024 年 20-F（股东现金回报）');

INSERT INTO vi_source_base
(company_id, title, publisher, publish_date, url, verify_status, summary)
SELECT (SELECT id FROM vi_company_base WHERE code = '01698.HK'), '腾讯音乐 2025 年 20-F（股东现金回报）', '腾讯音乐', '2026-04-23', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm',
       '已读原文', '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。'
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2025 年 20-F（股东现金回报）');

INSERT INTO vi_metric_base
(code, name, unit, category, source_kind, display_basis, source_name, frequency, notes, company_id)
SELECT '01698.HK.CASH_DIV_PAID', '实付本公司股东现金股息', '亿元', '财务', '公司披露', '全年', '20-F合并现金流量表', '年',
       '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_company_base WHERE code = '01698.HK')
WHERE NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息');

DELETE FROM vi_observation_base WHERE metric_id=(SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息' LIMIT 1) AND basis='全年' AND period='2020';

INSERT INTO vi_observation_base
(metric_id, obs_date, period, basis, value, summary, doc_id)
VALUES ((SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息' LIMIT 1), '2020-12-31', '2020', '全年', 0.0,
        '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2022 年 20-F（股东现金回报）' LIMIT 1));

DELETE FROM vi_observation_base WHERE metric_id=(SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息' LIMIT 1) AND basis='全年' AND period='2021';

INSERT INTO vi_observation_base
(metric_id, obs_date, period, basis, value, summary, doc_id)
VALUES ((SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息' LIMIT 1), '2021-12-31', '2021', '全年', 0.0,
        '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2022 年 20-F（股东现金回报）' LIMIT 1));

DELETE FROM vi_observation_base WHERE metric_id=(SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息' LIMIT 1) AND basis='全年' AND period='2022';

INSERT INTO vi_observation_base
(metric_id, obs_date, period, basis, value, summary, doc_id)
VALUES ((SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息' LIMIT 1), '2022-12-31', '2022', '全年', 0.0,
        '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2024 年 20-F（股东现金回报）' LIMIT 1));

DELETE FROM vi_observation_base WHERE metric_id=(SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息' LIMIT 1) AND basis='全年' AND period='2023';

INSERT INTO vi_observation_base
(metric_id, obs_date, period, basis, value, summary, doc_id)
VALUES ((SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息' LIMIT 1), '2023-12-31', '2023', '全年', 0.0,
        '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2025 年 20-F（股东现金回报）' LIMIT 1));

DELETE FROM vi_observation_base WHERE metric_id=(SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息' LIMIT 1) AND basis='全年' AND period='2024';

INSERT INTO vi_observation_base
(metric_id, obs_date, period, basis, value, summary, doc_id)
VALUES ((SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息' LIMIT 1), '2024-12-31', '2024', '全年', 15.08,
        '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2025 年 20-F（股东现金回报）' LIMIT 1));

DELETE FROM vi_observation_base WHERE metric_id=(SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息' LIMIT 1) AND basis='全年' AND period='2025';

INSERT INTO vi_observation_base
(metric_id, obs_date, period, basis, value, summary, doc_id)
VALUES ((SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='实付本公司股东现金股息' LIMIT 1), '2025-12-31', '2025', '全年', 19.81,
        '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2025 年 20-F（股东现金回报）' LIMIT 1));

INSERT INTO vi_metric_base
(code, name, unit, category, source_kind, display_basis, source_name, frequency, notes, company_id)
SELECT '01698.HK.BUYBACK_CASH_PAID', '现金回购支出', '亿元', '财务', '公司披露', '全年', '20-F合并现金流量表', '年',
       '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_company_base WHERE code = '01698.HK')
WHERE NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出');

DELETE FROM vi_observation_base WHERE metric_id=(SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出' LIMIT 1) AND basis='全年' AND period='2020';

INSERT INTO vi_observation_base
(metric_id, obs_date, period, basis, value, summary, doc_id)
VALUES ((SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出' LIMIT 1), '2020-12-31', '2020', '全年', 1.34,
        '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2022 年 20-F（股东现金回报）' LIMIT 1));

DELETE FROM vi_observation_base WHERE metric_id=(SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出' LIMIT 1) AND basis='全年' AND period='2021';

INSERT INTO vi_observation_base
(metric_id, obs_date, period, basis, value, summary, doc_id)
VALUES ((SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出' LIMIT 1), '2021-12-31', '2021', '全年', 34.79,
        '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2022 年 20-F（股东现金回报）' LIMIT 1));

DELETE FROM vi_observation_base WHERE metric_id=(SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出' LIMIT 1) AND basis='全年' AND period='2022';

INSERT INTO vi_observation_base
(metric_id, obs_date, period, basis, value, summary, doc_id)
VALUES ((SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出' LIMIT 1), '2022-12-31', '2022', '全年', 31.27,
        '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2024 年 20-F（股东现金回报）' LIMIT 1));

DELETE FROM vi_observation_base WHERE metric_id=(SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出' LIMIT 1) AND basis='全年' AND period='2023';

INSERT INTO vi_observation_base
(metric_id, obs_date, period, basis, value, summary, doc_id)
VALUES ((SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出' LIMIT 1), '2023-12-31', '2023', '全年', 12.49,
        '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2025 年 20-F（股东现金回报）' LIMIT 1));

DELETE FROM vi_observation_base WHERE metric_id=(SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出' LIMIT 1) AND basis='全年' AND period='2024';

INSERT INTO vi_observation_base
(metric_id, obs_date, period, basis, value, summary, doc_id)
VALUES ((SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出' LIMIT 1), '2024-12-31', '2024', '全年', 19.25,
        '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2025 年 20-F（股东现金回报）' LIMIT 1));

DELETE FROM vi_observation_base WHERE metric_id=(SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出' LIMIT 1) AND basis='全年' AND period='2025';

INSERT INTO vi_observation_base
(metric_id, obs_date, period, basis, value, summary, doc_id)
VALUES ((SELECT id FROM vi_metric_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name='现金回购支出' LIMIT 1), '2025-12-31', '2025', '全年', 3.9,
        '当年实际支付给本公司股东的现金股息＋现金流量表回购股份付款；不含向非控股股东派息；回购为现金支出毛额，不扣员工行权所得。', (SELECT id FROM vi_source_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title='腾讯音乐 2025 年 20-F（股东现金回报）' LIMIT 1));

-- 腾讯音乐：重要事实 → 定性事实（2026-11-04）。按名称、编号定位，可重复执行；种子（seed.py）在最后执行本文件。
-- 1. 补两个报表计算指标：经营费用率、销售费用率（与原事实里的数字逐年一致）
-- 2. 引用了“数字事实”的上层判断，改为（或另外）关联对应的“依据指标”
-- 3. 精简 12 条（只留定性部分）；删除数字已在指标里的 10 条；9 条年度口径备注并入一条数据来源，其中的资本运作事件合成一条定性事实
-- 4. 卖方预测、倍数参照、同业对比这类外部参照保留为定性事实

-- 1. 报表计算指标
INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula, notes)
SELECT v.code, v.name, '%', '财务', '报表计算', '单季', c.id, '财务数据（三大报表）：' || v.formula, '季', v.formula, v.notes
FROM vi_company_base c, (VALUES
  ('01698.HK.OPEX_RATIO', '经营费用率（销售＋管理）', '（销售及分销费用 + 行政开支）÷ 营业额',
   '销售及市场推广开支与一般及行政开支合计占收入的比例；2026 年二季度起含喜马拉雅并表与收购摊销的影响。'),
  ('01698.HK.SELL_RATIO', '销售费用率', '销售及分销费用 ÷ 营业额', '销售及市场推广开支占收入的比例。')
) v(code, name, formula, notes)
WHERE c.code = '01698.HK'
ON CONFLICT (code) DO NOTHING;

-- 2. 引用改接指标：事实（新旧标题都认）→ 指标名称（编号随建库顺序变化，按名称定位，2026-11-05 修正）；引用它的 8 类上层记录都补上“依据指标”
CREATE TEMP TABLE tme_fact_metric (title text, new_title text, metrics text[]) ON COMMIT DROP;
INSERT INTO tme_fact_metric VALUES
  ('2025 年收入 329.0 亿元（+15.8%），订阅 176.6 亿元', NULL, ARRAY['营业收入', '会员（订阅）收入', '非订阅音乐收入（广告、演出、周边）', '社交娱乐及其他收入']),
  ('付费用户 1.274 亿、ARPPU 11.9 元，月活连续下滑', '2026 年起停止披露季度月活、付费用户和 ARPPU', ARRAY['在线音乐付费用户', '单个付费用户月均收入（ARPPU）', '在线音乐月活跃用户']),
  ('订阅（会员）收入增速：+26% → +16% → 内生约持平', '“订阅收入”2026 年起改称“会员服务”，剔除喜马拉雅后内生约持平', ARRAY['会员（订阅）收入']),
  ('2026 年上半年：收入 +6.5%、非国际财务报告准则归母 +5.6%', NULL, ARRAY['营业收入', '毛利率', '归母净利润', '非国际财务报告准则归母净利润', '经营活动现金流量净额']),
  ('2026 年二季度：喜马拉雅并表 4.07 亿元，社交娱乐 −16%', '喜马拉雅 2026 年 5 月 18 日起并表', ARRAY['营业收入', '会员（订阅）收入', '非订阅音乐收入（广告、演出、周边）', '社交娱乐及其他收入']),
  ('毛利率从 2021 年 30% 升到 2025 年 44%，2026 年下半年同比略降', '毛利率提升的原因与 2026 年下半年展望', ARRAY['毛利率']),
  ('经营费用率从 2021 年 21% 降到 2025 年 15%', NULL, ARRAY['经营费用率（销售＋管理）']),
  ('现金等 442 亿元，借款与票据约 165 亿元', '借款与喜马拉雅对价、回购同期发生；现金多在境内，回报在境外支付', ARRAY['现金、定期存款和短期投资', '带息负债（借款＋票据＋租赁）']),
  ('回购与分红：2026 年二季度回购 4 亿美元，新一轮在准备', '回购计划：10 亿美元计划剩余约 5.44 亿美元，新一轮在准备',
   ARRAY['回购金额', '现金回购支出', '实付本公司股东现金股息', '每股股息']),
  ('对外投资 191 亿元：Spotify、UMG、WMG、SM 娱乐', '对外持股：Spotify、UMG、WMG、SM 娱乐，基本不分红', ARRAY['对外上市股权（公允价值）']),
  ('股价一年跌 63%：87.1 → 32.14 港元', '2026-03-17 宣布停披季度指标，股价单日大跌', ARRAY['腾讯音乐港股收盘价']),
  ('社交娱乐收入持续收缩', '社交娱乐（直播打赏）收入持续收缩，毛利率改善', ARRAY['社交娱乐及其他收入']),
  ('经营现金流约 100 亿元，与经调整净利相当', '经营现金流约等于经调整净利：负营运资本释放现金', ARRAY['经营活动现金流量净额', '资本开支']),
  ('有效税率约 17.5%，少数股东约 3%', NULL, ARRAY['利润总额', '所得税', '少数股东损益']),
  ('港元兑人民币 0.851，一年内人民币升值约 7%', NULL, ARRAY['港元兑人民币']),
  ('经营性投入资本约等于商誉，剔除商誉后为负', '剔除商誉后经营性投入资本为负', ARRAY['归母净资产', '带息负债（借款＋票据＋租赁）', '现金、定期存款和短期投资']),
  ('销售费用率约 3%，2026 年一季度销售费用 +36%', '2026 年一季度加大获客投放', ARRAY['销售费用率']),
  ('2026 年 6 月末：现金等 442.2 亿元、带息负债 168.8 亿元、对外投资 228.4 亿元', NULL,
   ARRAY['现金、定期存款和短期投资', '带息负债（借款＋票据＋租赁）', '对外上市股权（公允价值）', '少数股东权益']);

DO $relink$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['judgment', 'moat', 'biz_model'] LOOP
    EXECUTE format($q$
      INSERT INTO vi_lnk_%1$s_quant_basis (%1$s_id, metric_id, "createdAt", "updatedAt")
      SELECT DISTINCT l.%1$s_id, m.id, now(), now()
      FROM tme_fact_metric x
      JOIN vi_fact_base f ON f.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
                         AND f.title IN (x.title, coalesce(x.new_title, x.title))
      JOIN vi_lnk_%1$s_qual_basis l ON l.fact_id = f.id
      JOIN vi_metric_base m ON (m.company_id = f.company_id OR m.company_id IS NULL) AND m.name = ANY (x.metrics)
      ON CONFLICT DO NOTHING$q$, t);
  END LOOP;
END
$relink$;

-- 3a. 精简：只留定性部分（数字在依据指标里）
CREATE TEMP TABLE tme_fact_text (title text, new_title text, statement text) ON COMMIT DROP;
INSERT INTO tme_fact_text VALUES
  ('付费用户 1.274 亿、ARPPU 11.9 元，月活连续下滑', '2026 年起停止披露季度月活、付费用户和 ARPPU',
   '2026 年 3 月发布 2025 年业绩时宣布：自 2026 年起停止披露季度在线音乐月活、付费用户和单个付费用户月均收入（ARPPU），只在年报披露年末付费用户总数。此后订阅的内生增长难以按季跟踪。'),
  ('订阅（会员）收入增速：+26% → +16% → 内生约持平', '“订阅收入”2026 年起改称“会员服务”，剔除喜马拉雅后内生约持平',
   '2026 年起公司把“订阅收入”改称“会员服务”，口径并入喜马拉雅长音频会员，与 2025 年及以前不完全可比。摩根大通估算剔除喜马拉雅后，2026 年二季度会员内生增长约持平。'),
  ('2026 年二季度：喜马拉雅并表 4.07 亿元，社交娱乐 −16%', '喜马拉雅 2026 年 5 月 18 日起并表',
   '喜马拉雅自 2026 年 5 月 18 日起并表，二季度贡献收入 4.07 亿元；广发据此估算其年化收入约 34 亿元、经营利润约 5.4 亿元。同季营销及消费类服务里演出、周边增长，广告承压。'),
  ('毛利率从 2021 年 30% 升到 2025 年 44%，2026 年下半年同比略降', '毛利率提升的原因与 2026 年下半年展望',
   '2021—2025 年毛利率持续提升，原因是版权成本优化、订阅占比提升和社交娱乐分成比例下降。线下演出与艺人经纪毛利率低，占比上升会拉低毛利率；管理层（2026-08）预计 2026 年下半年毛利率同比略降。'),
  ('现金等 442 亿元，借款与票据约 165 亿元', '借款与喜马拉雅对价、回购同期发生；现金多在境内，回报在境外支付',
   '2026 年上半年新增借款与喜马拉雅现金对价、股份回购同期发生。现金大部分在境内，而回购与分红在境外支付，需要境外融资衔接。'),
  ('回购与分红：2026 年二季度回购 4 亿美元，新一轮在准备', '回购计划：10 亿美元计划剩余约 5.44 亿美元，新一轮在准备',
   '2025 年 3 月宣布 10 亿美元回购计划（2027 年 3 月到期），截至 2026-08-27 剩余约 5.44 亿美元；管理层称正积极准备新一轮回购，并探讨不同的股东回报方式。'),
  ('对外投资 191 亿元：Spotify、UMG、WMG、SM 娱乐', '对外持股：Spotify、UMG、WMG、SM 娱乐，基本不分红',
   '以公允价值计量的对外投资主要是 Spotify（约 2.5%）、环球音乐 UMG（约 2%，经腾讯牵头的 Concerto 财团间接持有，公司占财团 9.94%）、华纳音乐 WMG（约 0.8%）和 SM 娱乐（约 9.7%，2025 年 5 月从 HYBE 受让，韩国 K-pop 公司）；持股比例为摩根士丹利口径。不持有索尼音乐。这些股权不分红或分红很少。'),
  ('股价一年跌 63%：87.1 → 32.14 港元', '2026-03-17 宣布停披季度指标，股价单日大跌',
   '2026 年 3 月 17 日发布 2025 年业绩并宣布停止披露季度用户指标后，美股单日下跌 24.7%、港股下跌超过 20%。'),
  ('社交娱乐收入持续收缩', '社交娱乐（直播打赏）收入持续收缩，毛利率改善',
   '社交娱乐及其他收入以直播打赏为主。分成比例下降使这块业务的毛利率在改善，但收入从 2024 年起持续收缩。'),
  ('经营现金流约 100 亿元，与经调整净利相当', '经营现金流约等于经调整净利：负营运资本释放现金',
   '预收会员费和应付版权方构成负营运资本，随收入增长释放现金，所以经营现金流约等于经调整净利；资本开支（固定资产＋无形资产）很轻。'),
  ('经营性投入资本约等于商誉，剔除商誉后为负', '剔除商誉后经营性投入资本为负',
   '2025 年末经营性投入资本（权益＋带息负债−现金−对外投资）约等于商誉，剔除商誉后为负：主营靠预收会员费和应付版权方占用上下游资金运转，有机增长几乎不需要资本。'),
  ('销售费用率约 3%，2026 年一季度销售费用 +36%', '2026 年一季度加大获客投放',
   '2026 年一季度销售费用同比 +36%，管理层称战略性加大获客，投放广点通、字节等渠道；二季度增速回落到 +9.3%。');

UPDATE vi_fact_base f SET title = x.new_title, statement = x.statement
FROM tme_fact_text x
WHERE f.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND f.title = x.title;

-- 3b. 挪走：股本桥接写进估值模型备注（原来写“见事实卡”），收购摊销与股权激励的数写进对应假设依据
-- （2026-11-11 估值重构：估值模型已删除，股本说明在公司备注里）

UPDATE vi_judgment_base SET fact_layer = fact_layer || '收购摊销（非国际财务报告准则调整项，含版权公允价值调整，合同到期后需按市价重新采购）：2024 年 4.40、2025 年 3.86 亿元，2026 年一、二季度 0.89、1.57 亿元；喜马拉雅满季度后约 2.3 亿元/季，2027 年约 9 亿元。'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code = 'J-S1' AND fact_layer NOT LIKE '%合同到期后需按市价重新采购%';
UPDATE vi_judgment_base SET fact_layer = fact_layer || '股权激励费用 2024、2025 年各约 6.8 亿元，2026 年上半年 3.39 亿元，作为真实成本不加回。'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code = 'J-FIN' AND fact_layer NOT LIKE '%作为真实成本不加回%';

-- 3c. 年度口径备注：通用口径并入数据来源；年份里的资本运作事件合成一条定性事实
INSERT INTO vi_source_base (company_id, title, publisher, verify_status, summary, notes)
SELECT c.id, '腾讯音乐历史年度数据口径（2017—2025）', '东方财富（akshare）、20-F', '数值已核对',
  '历史年度数据及补充指标的来源与口径。',
  '2018 年度起，报表计算指标以官方披露快照为准；2017 年及早期手工保留的补充数据沿用历史来源。“分红总额”为股东现金回报＝当年实际支付给本公司股东的现金股息＋当年现金回购支出（20-F 现金流量表）；货币资金为现金、现金等价物与定期存款（公司口径）；带息负债＝应付票据＋租赁负债＋借款；投资收益栏＝利息收入＋其他收益净额。2017—2020 年第四季度付费用户未取得。2025 年归母净利含 UMG 实物分派带来的视同处置收益 23.7 亿元。'
FROM vi_company_base c
WHERE c.code = '01698.HK' AND NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.company_id = c.id AND s.title = '腾讯音乐历史年度数据口径（2017—2025）');

INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id)
SELECT c.id, '上市与资本运作历程（2018—2025）', '治理',
  '2018 年 12 月在纽交所上市（募资约 77 亿元）；2020 年发行 8 亿美元票据（54.0 亿元）并开始回购；2022 年 9 月以介绍方式在港交所上市；2023 年度首次宣派年度现金股息（每股 0.07 美元）；2025 年偿还 3 亿美元票据。',
  '2018—2025', '待核验', s.id
FROM vi_company_base c LEFT JOIN vi_source_base s ON s.company_id = c.id AND s.title = '腾讯音乐历史年度数据口径（2017—2025）'
WHERE c.code = '01698.HK' AND NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.company_id = c.id AND f.title = '上市与资本运作历程（2018—2025）');

-- 3d. 删除：数字已在指标里（引用已在第 2 步改接），或内容已写进估值模型、资产项、假设依据
DELETE FROM vi_fact_base
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
  AND (title IN ('2025 年收入 329.0 亿元（+15.8%），订阅 176.6 亿元',
                 '2026 年上半年：收入 +6.5%、非国际财务报告准则归母 +5.6%',
                 '经营费用率从 2021 年 21% 降到 2025 年 15%',
                 '有效税率约 17.5%，少数股东约 3%',
                 '港元兑人民币 0.851，一年内人民币升值约 7%',
                 '2026 年 6 月末：现金等 442.2 亿元、带息负债 168.8 亿元、对外投资 228.4 亿元',
                 '流通股约 31.6 亿股（中期报告附注推算）',
                 '市值约 864 亿元，扣除非经营资产后主营约 508 亿元、约 6 倍核心盈利',
                 '股权激励费用约 7 亿元/年',
                 '收购摊销：2026 年二季度 1.57 亿元，全年化约 9 亿元')
       OR title ~ '^\d{4} 年度数据口径与说明$');


-- 腾讯音乐：定性事实按“事项 → 侧面”两层组织（2026-11-04）。按名称定位，可重复执行；种子（seed.py）在最后执行本文件。
-- 1. 建 13 个事项（短名称＋简介）；2. 原来混在一条里的“解除独家版权（2021）”与“喜马拉雅收购获批（2026）”拆成两个侧面；
-- 3. 每条定性事实改成短的侧面名称并挂到事项下（“续费率与付费墙”不挂事项）；4. 修正一处引用已删除事实卡的文字。

INSERT INTO vi_event_base (company_id, name, status, occurred_at, summary)
SELECT c.id, v.name, v.status, v.occurred_at, v.summary
FROM vi_company_base c, (VALUES
  ('喜马拉雅收购', '跟踪中', '2026',
   '2026 年 5 月收购长音频平台喜马拉雅，总对价约 140 亿元（现金约 86 亿元，其余为股份），形成商誉约 92 亿元。市场监管总局附条件批准，限制期五年，涉及免费内容比例和非独家授权。5 月 18 日起并表；并表后“订阅收入”改称“会员服务”并包含长音频会员，与 2025 年及以前不完全可比。整合进行中：长音频放进超级会员权益，7 月起按集团统一的投放回报标准恢复喜马拉雅投放。'),
  ('版权格局', '跟踪中', '2020—2026',
   '2021 年 7 月市场监管总局责令腾讯解除独家音乐版权，此后平台之间比的是曲库广度、自制内容和产品。版权费自 2020 年起按“最低保底＋收入分成”支付，与唱片公司的授权期限 1—3 年。国内上游较分散，平台付给版权方的比例低于海外，这是国内平台毛利率高于 Spotify 的结构性原因；腾讯音乐的自制音乐播放份额已超过三大唱片。'),
  ('免费音乐竞争', '跟踪中', '2024—2026',
   '字节跳动旗下汽水音乐用“看广告换全天免费”和抖音导流快速扩张，会员定价约为 QQ 音乐的三分之一，番茄音乐也在追赶。分流主要发生在酷狗、酷我的轻度用户。管理层称高价值的超级会员受影响有限，应对办法是接管微信视频号音乐垂类、推出免费版和轻量 App、扩充超级会员权益，不搞大水漫灌式投放。'),
  ('AI 音乐', '跟踪中', '2026',
   'AI 生成音乐在上传端占比很高，但实际播放占比很小，播放仍集中在知名歌曲和艺人。三大唱片推动 AI 音乐标识与上榜准则，腾讯音乐、网易云目前不给 AI 歌曲结算版税。短期对版权价值的冲击有限，要看播放占比是否上升。'),
  ('停止披露季度用户指标', '已结束', '2026',
   '2026 年 3 月 17 日发布 2025 年业绩时宣布：自 2026 年起不再按季披露在线音乐月活、付费用户和 ARPPU，只在年报披露年末付费用户总数。消息公布后股价单日大跌。此后会员的内生增长难以按季跟踪，需要依赖年报和第三方数据。'),
  ('资本运作与股东回报', '跟踪中', '2018—2026',
   '2018 年 12 月在纽交所上市，2022 年 9 月以介绍方式在港交所上市。2020 年开始回购，2023 年度起派发年度现金股息。2025 年 3 月宣布 10 亿美元回购计划（2027 年 3 月到期），管理层称正准备新一轮回购。境外的回购与分红靠美元票据衔接：2025 年偿还 3 亿美元票据，2026 年 9 月新发 10 亿美元票据用于再融资和回购。'),
  ('境内资金汇出约束', '跟踪中', '2025—2026',
   '现金大部分在境内，而回购与分红在境外支付。境内利润汇出要交 10% 预提税，还受外汇管理和法定储备金限制。2026 年上半年新增借款与喜马拉雅现金对价、股份回购同期发生，境外支出靠借款和票据衔接。'),
  ('对外持股', '跟踪中', '2025—2026',
   '以公允价值计量的对外持股主要是 Spotify、环球音乐（经腾讯牵头的财团间接持有）、华纳音乐和韩国 SM 娱乐，这些股权基本不分红。2025 年 3 月财团把环球音乐股份实物分派给各股东，腾讯音乐直接取得约 2% 股权，并确认一次性收益。'),
  ('预收款经营模式', '跟踪中', '2021—2025',
   '会员费先收、版权费后付，形成负营运资本：收入增长时释放现金，所以经营现金流约等于经调整净利，资本开支很轻。剔除并购商誉后经营性投入资本为负，有机增长几乎不需要资本，新增长主要靠并购。'),
  ('盈利结构变化', '跟踪中', '2021—2026',
   '2021—2025 年毛利率持续提升，来自版权成本优化、订阅占比提升和社交娱乐分成比例下降；社交娱乐（直播打赏）收入从 2024 年起收缩。2026 年演出、艺人经纪等低毛利业务占比上升，一季度加大获客投放；管理层 8 月表示下半年毛利率同比略降，全年净利率小幅承压、经调整 EBITDA 小幅增长。'),
  ('卖方观点与估值参照', '跟踪中', '2026',
   '中报后卖方对 2026—2028 年经调整归母净利的预测相当集中；卖方给的估值倍数在 9—17 倍之间，同业网易云约 10 倍，而按估值模型口径，市场给主营的隐含倍数明显更低。这些是外部参照，估值以本框架的模型为准。'),
  ('同业对比', '跟踪中', '2023—2026',
   '与网易云音乐、Spotify 相比，腾讯音乐付费率较低，但毛利率更高，差距来自国内上游更分散、版权成本占比更低。网易云 2026 年上半年收入与会员增速放缓，销售费用率上升。')
) v(name, status, occurred_at, summary)
WHERE c.code = '01698.HK'
ON CONFLICT (company_id, name) DO UPDATE SET status = EXCLUDED.status,
  occurred_at = EXCLUDED.occurred_at, summary = EXCLUDED.summary;

-- 拆分：原来一条里讲了两件事（2021 年解除独家版权；2026 年喜马拉雅收购获批）
INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id)
SELECT f.company_id, '解除独家版权', '政策',
  '2021 年 7 月市场监管总局责令腾讯解除独家音乐版权，此后各平台不能再靠独家曲库锁定用户。',
  '2021-07-24', f.verify_status, f.source_id
FROM vi_fact_base f
WHERE f.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
  AND f.title = '监管：2021 年解除独家版权，2026 年喜马拉雅收购附条件批准'
  AND NOT EXISTS (SELECT 1 FROM vi_fact_base x WHERE x.company_id = f.company_id AND x.title = '解除独家版权');
DO $copy$
DECLARE t text; old_id bigint; new_id bigint;
BEGIN
  SELECT id INTO old_id FROM vi_fact_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
    AND title IN ('监管：2021 年解除独家版权，2026 年喜马拉雅收购附条件批准', '反垄断附条件批准');
  SELECT id INTO new_id FROM vi_fact_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '解除独家版权';
  IF old_id IS NULL OR new_id IS NULL THEN RETURN; END IF;
  FOREACH t IN ARRAY ARRAY['judgment', 'risk', 'moat', 'biz_model', 'value_chain', 'entity'] LOOP
    EXECUTE format('INSERT INTO vi_lnk_%1$s_qual_basis (%1$s_id, fact_id, "createdAt", "updatedAt")
                    SELECT %1$s_id, $2, now(), now() FROM vi_lnk_%1$s_qual_basis WHERE fact_id = $1 ON CONFLICT DO NOTHING', t)
      USING old_id, new_id;
  END LOOP;
END
$copy$;
UPDATE vi_fact_base SET statement = '2026 年 5 月市场监管总局附加限制性条件批准腾讯音乐收购喜马拉雅，限制期五年，涉及免费内容比例和非独家授权等（中金月度交流转述，公告原文未下载）。',
  occurred_at = '2026-05-18'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
  AND title = '监管：2021 年解除独家版权，2026 年喜马拉雅收购附条件批准';

-- 侧面：旧标题 → 新的短名称、所属事项（新旧标题都认，可重复执行）
CREATE TEMP TABLE tme_facet (old_title text, title text, event text) ON COMMIT DROP;
INSERT INTO tme_facet VALUES
  ('喜马拉雅：总对价约 140 亿元，现金约 86 亿元，商誉约 92 亿元', '交易对价与商誉', '喜马拉雅收购'),
  ('监管：2021 年解除独家版权，2026 年喜马拉雅收购附条件批准', '反垄断附条件批准', '喜马拉雅收购'),
  ('喜马拉雅 2026 年 5 月 18 日起并表', '并表与收入贡献', '喜马拉雅收购'),
  ('“订阅收入”2026 年起改称“会员服务”，剔除喜马拉雅后内生约持平', '会员收入口径改变', '喜马拉雅收购'),
  ('解除独家版权', '解除独家版权', '版权格局'),
  ('版权授权：期限 1—3 年，最低保底＋收入分成', '授权期限与付费方式', '版权格局'),
  ('上游分散：国内前五大唱片公司约 29%，平台付给版权方约 45%—55%', '上游分散与版权分成', '版权格局'),
  ('自制音乐播放份额约 20%—30%，已超过三大唱片', '自制音乐份额', '版权格局'),
  ('汽水音乐月活 1.7 亿，定价约为 QQ 音乐的三分之一', '汽水音乐规模与定价', '免费音乐竞争'),
  ('汽水音乐的打法：抖音热歌、对三大唱片“必采”、曲库约 5,000 万首', '汽水音乐打法', '免费音乐竞争'),
  ('管理层：竞争冲击轻度用户，超级会员稳定', '管理层应对', '免费音乐竞争'),
  ('AI 音乐：供给多但有效播放少', '有效播放少', 'AI 音乐'),
  ('AI 音乐：日上传量约 40%，播放只占 1%—3%', '上传占比与版税结算', 'AI 音乐'),
  ('2026 年起停止披露季度月活、付费用户和 ARPPU', '停披决定', '停止披露季度用户指标'),
  ('2026-03-17 宣布停披季度指标，股价单日大跌', '股价反应', '停止披露季度用户指标'),
  ('上市与资本运作历程（2018—2025）', '上市与资本运作历程', '资本运作与股东回报'),
  ('2026 年 9 月发行 10 亿美元票据（5.05%、5.65%）', '发行美元票据', '资本运作与股东回报'),
  ('回购计划：10 亿美元计划剩余约 5.44 亿美元，新一轮在准备', '回购计划进展', '资本运作与股东回报'),
  ('境内未分派利润 172.5 亿元，汇出预提税约 17.3 亿元（2025 年末）', '利润汇出的预提税与外汇限制', '境内资金汇出约束'),
  ('借款与喜马拉雅对价、回购同期发生；现金多在境内，回报在境外支付', '借款与对价、回购同期发生', '境内资金汇出约束'),
  ('对外持股：Spotify、UMG、WMG、SM 娱乐，基本不分红', '持股构成', '对外持股'),
  ('2025 年一次性收益 23.7 亿元（UMG 股权实物分派）', '环球音乐股份实物分派', '对外持股'),
  ('经营现金流约等于经调整净利：负营运资本释放现金', '负营运资本释放现金', '预收款经营模式'),
  ('剔除商誉后经营性投入资本为负', '剔除商誉后投入资本为负', '预收款经营模式'),
  ('毛利率提升的原因与 2026 年下半年展望', '毛利率提升原因与展望', '盈利结构变化'),
  ('社交娱乐（直播打赏）收入持续收缩，毛利率改善', '社交娱乐收缩', '盈利结构变化'),
  ('2026 年一季度加大获客投放', '一季度加大获客', '盈利结构变化'),
  ('2026 年指引：净利率小幅承压，经调整 EBITDA 小幅增长', '2026 年业绩指引', '盈利结构变化'),
  ('卖方预期 2026—2028 年经调整归母约 98/109/118 亿元', '卖方盈利预测', '卖方观点与估值参照'),
  ('倍数参照：同业约 10 倍，卖方 9—17 倍，市场隐含核心倍数约 6 倍', '估值倍数参照', '卖方观点与估值参照'),
  ('同业对比：付费率 24% 对 31%、39%；毛利率 44% 对 37%、30% 出头', '三家平台对比', '同业对比'),
  ('网易云音乐 2026 年上半年：收入 +3.4%、会员订阅 +5.3%、毛利率 37.2%', '网易云 2026 年上半年', '同业对比'),
  ('续费率 80% 以上；付费墙比例说法不一', '续费率与付费墙', NULL);

UPDATE vi_fact_base f SET title = x.title,
  event_id = (SELECT e.id FROM vi_event_base e WHERE e.company_id = f.company_id AND e.name = x.event)
FROM tme_facet x
WHERE f.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND f.title IN (x.old_title, x.title);

-- 修正：引用了已删除的事实卡“市值约 864 亿元”
UPDATE vi_fact_base SET statement = replace(statement, '按估值模型口径（见事实卡“市值约 864 亿元”）', '按估值模型口径（以估值模型结论为准）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND statement LIKE '%见事实卡“市值约 864 亿元”%';


INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, notes) SELECT (SELECT c.code || '.T' || lpad((coalesce((SELECT max(substring(x.code FROM '\.T(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.T%'), 0) + 1)::text, 3, '0') FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')), '同业毛利率：网易云音乐', '%', '经营', '手工整理', '半年累计', (SELECT id FROM vi_company_base WHERE code = '01698.HK'), '跟踪脚本 companies/01698_腾讯音乐/track.py：东方财富港股报表（akshare stock_financial_hk_report_em），毛利率＝毛利÷营业额，经营利润率＝经营溢利÷营业额', '半年', '国内第二大在线音乐平台；说明里写同期腾讯音乐官方报表的同口径毛利率。' WHERE NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '同业毛利率：网易云音乐' AND unit IS NOT DISTINCT FROM '%');

UPDATE vi_metric_base SET category = '经营', display_basis = '半年累计', source_name = '跟踪脚本 companies/01698_腾讯音乐/track.py：东方财富港股报表（akshare stock_financial_hk_report_em），毛利率＝毛利÷营业额，经营利润率＝经营溢利÷营业额', frequency = '半年', notes = '国内第二大在线音乐平台；说明里写同期腾讯音乐官方报表的同口径毛利率。' WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '同业毛利率：网易云音乐' AND unit IS NOT DISTINCT FROM '%';

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, notes) SELECT (SELECT c.code || '.T' || lpad((coalesce((SELECT max(substring(x.code FROM '\.T(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.T%'), 0) + 1)::text, 3, '0') FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')), '同业经营利润率：网易云音乐', '%', '经营', '手工整理', '半年累计', (SELECT id FROM vi_company_base WHERE code = '01698.HK'), '跟踪脚本 companies/01698_腾讯音乐/track.py：东方财富港股报表（akshare stock_financial_hk_report_em），毛利率＝毛利÷营业额，经营利润率＝经营溢利÷营业额', '半年', '说明里写同期腾讯音乐官方报表的同口径经营利润率。' WHERE NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '同业经营利润率：网易云音乐' AND unit IS NOT DISTINCT FROM '%');

UPDATE vi_metric_base SET category = '经营', display_basis = '半年累计', source_name = '跟踪脚本 companies/01698_腾讯音乐/track.py：东方财富港股报表（akshare stock_financial_hk_report_em），毛利率＝毛利÷营业额，经营利润率＝经营溢利÷营业额', frequency = '半年', notes = '说明里写同期腾讯音乐官方报表的同口径经营利润率。' WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '同业经营利润率：网易云音乐' AND unit IS NOT DISTINCT FROM '%';

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, notes) SELECT (SELECT c.code || '.T' || lpad((coalesce((SELECT max(substring(x.code FROM '\.T(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.T%'), 0) + 1)::text, 3, '0') FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')), '同业毛利率：Spotify', '%', '经营', '手工整理', '单季', (SELECT id FROM vi_company_base WHERE code = '01698.HK'), '跟踪脚本：东方财富美股报表（akshare stock_financial_us_report_em，单季），毛利率＝毛利÷营业收入，营业利润率＝营业利润÷营业收入', '季', '全球订阅音乐龙头；版权方分成比例与腾讯音乐不同，看趋势。' WHERE NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '同业毛利率：Spotify' AND unit IS NOT DISTINCT FROM '%');

UPDATE vi_metric_base SET category = '经营', display_basis = '单季', source_name = '跟踪脚本：东方财富美股报表（akshare stock_financial_us_report_em，单季），毛利率＝毛利÷营业收入，营业利润率＝营业利润÷营业收入', frequency = '季', notes = '全球订阅音乐龙头；版权方分成比例与腾讯音乐不同，看趋势。' WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '同业毛利率：Spotify' AND unit IS NOT DISTINCT FROM '%';

INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, notes) SELECT (SELECT c.code || '.T' || lpad((coalesce((SELECT max(substring(x.code FROM '\.T(\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.T%'), 0) + 1)::text, 3, '0') FROM vi_company_base c WHERE c.id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')), '同业营业利润率：Spotify', '%', '经营', '手工整理', '单季', (SELECT id FROM vi_company_base WHERE code = '01698.HK'), '跟踪脚本：东方财富美股报表（akshare stock_financial_us_report_em，单季），毛利率＝毛利÷营业收入，营业利润率＝营业利润÷营业收入', '季', NULL WHERE NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '同业营业利润率：Spotify' AND unit IS NOT DISTINCT FROM '%');

UPDATE vi_metric_base SET category = '经营', display_basis = '单季', source_name = '跟踪脚本：东方财富美股报表（akshare stock_financial_us_report_em，单季），毛利率＝毛利÷营业收入，营业利润率＝营业利润÷营业收入', frequency = '季', notes = NULL WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND name = '同业营业利润率：Spotify' AND unit IS NOT DISTINCT FROM '%';

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：网易云音乐', '单季', '%', '2021Q1', '2021-03-31', -3.62, NULL, '同期腾讯音乐 31.52%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：网易云音乐', '半年累计', '%', '2021H1', '2021-06-30', -0.4, NULL, '同期腾讯音乐 30.97%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：网易云音乐', '全年', '%', '2021', '2021-12-31', 2.04, NULL, '同期腾讯音乐 30.10%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：网易云音乐', '半年累计', '%', '2022H1', '2022-06-30', 12.61, NULL, '同期腾讯音乐 28.95%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：网易云音乐', '全年', '%', '2022', '2022-12-31', 14.38, NULL, '同期腾讯音乐 30.96%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：网易云音乐', '半年累计', '%', '2023H1', '2023-06-30', 24.69, NULL, '同期腾讯音乐 33.67%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：网易云音乐', '全年', '%', '2023', '2023-12-31', 26.73, NULL, '同期腾讯音乐 35.29%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：网易云音乐', '半年累计', '%', '2024H1', '2024-06-30', 35.03, NULL, '同期腾讯音乐 41.51%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：网易云音乐', '全年', '%', '2024', '2024-12-31', 33.73, NULL, '同期腾讯音乐 42.34%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：网易云音乐', '半年累计', '%', '2025H1', '2025-06-30', 36.38, NULL, '同期腾讯音乐 44.25%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：网易云音乐', '全年', '%', '2025', '2025-12-31', 35.69, NULL, '同期腾讯音乐 44.18%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：网易云音乐', '半年累计', '%', '2026H1', '2026-06-30', 37.24, NULL, '同期腾讯音乐 44.54%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业经营利润率：网易云音乐', '单季', '%', '2021Q1', '2021-03-31', -23.0, NULL, '同期腾讯音乐 14.88%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业经营利润率：网易云音乐', '半年累计', '%', '2021H1', '2021-06-30', -22.03, NULL, '同期腾讯音乐 13.89%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业经营利润率：网易云音乐', '全年', '%', '2021', '2021-12-31', -19.25, NULL, '同期腾讯音乐 12.16%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业经营利润率：网易云音乐', '半年累计', '%', '2022H1', '2022-06-30', -7.07, NULL, '同期腾讯音乐 13.24%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业经营利润率：网易云音乐', '全年', '%', '2022', '2022-12-31', -4.28, NULL, '同期腾讯音乐 15.68%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业经营利润率：网易云音乐', '半年累计', '%', '2023H1', '2023-06-30', 2.68, NULL, '同期腾讯音乐 20.43%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业经营利润率：网易云音乐', '全年', '%', '2023', '2023-12-31', 4.2, NULL, '同期腾讯音乐 21.83%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业经营利润率：网易云音乐', '半年累计', '%', '2024H1', '2024-06-30', 14.74, NULL, '同期腾讯音乐 29.85%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业经营利润率：网易云音乐', '全年', '%', '2024', '2024-12-31', 14.73, NULL, '同期腾讯音乐 30.67%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业经营利润率：网易云音乐', '半年累计', '%', '2025H1', '2025-06-30', 22.07, NULL, '同期腾讯音乐 49.46%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业经营利润率：网易云音乐', '全年', '%', '2025', '2025-12-31', 20.9, NULL, '同期腾讯音乐 40.62%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业经营利润率：网易云音乐', '半年累计', '%', '2026H1', '2026-06-30', 18.85, NULL, '同期腾讯音乐 33.77%（官方报表）', (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = '网易云音乐 09899 利润表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2023Q1', '2023-03-31', 25.18, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2023Q2', '2023-06-30', 24.11, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2023Q3', '2023-09-30', 26.36, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2023Q4', '2023-12-31', 26.7, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2024Q1', '2024-03-31', 27.61, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2024Q2', '2024-06-30', 29.21, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2024Q3', '2024-09-30', 31.09, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2024Q4', '2024-12-31', 32.25, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2025Q1', '2025-03-31', 31.65, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2025Q2', '2025-06-30', 31.48, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2025Q3', '2025-09-30', 31.62, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2025Q4', '2025-12-31', 33.08, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2026Q1', '2026-03-31', 32.98, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2026Q2', '2026-06-30', 33.41, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业毛利率：Spotify', '单季', '%', '2026Q3', '2026-09-30', 32.98, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2023Q1', '2023-03-31', -5.13, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2023Q2', '2023-06-30', -7.77, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2023Q3', '2023-09-30', 0.95, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2023Q4', '2023-12-31', -2.04, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2024Q1', '2024-03-31', 4.62, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2024Q2', '2024-06-30', 6.99, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2024Q3', '2024-09-30', 11.38, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2024Q4', '2024-12-31', 11.24, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2025Q1', '2025-03-31', 12.15, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2025Q2', '2025-06-30', 9.68, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2025Q3', '2025-09-30', 13.62, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2025Q4', '2025-12-31', 15.47, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2026Q1', '2026-03-31', 15.77, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2026Q2', '2026-06-30', 13.71, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '同业营业利润率：Spotify', '单季', '%', '2026Q3', '2026-09-30', 13.52, NULL, NULL, (SELECT id FROM vi_source_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND title = 'Spotify SPOT 单季损益表及利润率计算' ORDER BY id LIMIT 1));

-- 腾讯音乐研究增强（2026-11-05）：竞争对手利润率（网易云音乐、Spotify）接入；待办推进。
-- 数据来自跟踪脚本（track.py → data/track.json，种子在此之前已写入）；本文件只改研究正文、补关联与待办，按业务键定位，可重复执行。

WITH co AS (SELECT id FROM vi_company_base WHERE code = '01698.HK')
INSERT INTO vi_lnk_moat_quant_basis (moat_id, metric_id, "createdAt", "updatedAt")
SELECT x.id, m.id, now(), now() FROM vi_moat_base x JOIN vi_metric_base m ON m.company_id = x.company_id AND m.name = '同业毛利率：网易云音乐'
WHERE x.company_id = (SELECT id FROM co) AND x.code = 'M1' ON CONFLICT DO NOTHING;

UPDATE vi_issue_base SET status = '处理中', progress = '2026-11-05：竞争对手的利润率改用公告口径——网易云音乐（港股报表，半年与全年）、Spotify（美股报表，单季）由跟踪脚本每期更新（track.py）；第三方月活（汽水音乐）仍是三级来源，只看趋势。'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code = 'Q08';

-- 停止季度披露的三个用户指标：频率改为年（只在年报披露），不再按季度标“待更新”
UPDATE vi_metric_base SET frequency = '年' WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
  AND name IN ('在线音乐付费用户', '在线音乐月活跃用户', '单个付费用户月均收入（ARPPU）');

-- 汽水音乐月活：补第三方监测的历史点（QuestMobile，经媒体与券商转引；三级来源，只看趋势）
SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '竞品月活：汽水音乐', '时点', '百万人', '2025M09', '2025-09-30', 120.39, 0.907,
  'QuestMobile 2025 年 9 月（华金证券行业快报转引）：酷狗 210.2、QQ 音乐 189.8、网易云音乐 147.2、汽水音乐 120.4、酷我 112.5 百万；汽水同比 +90.7%。', NULL);
SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '竞品月活：汽水音乐', '时点', '百万人', '2026M04', '2026-04-30', 156, NULL,
  'QuestMobile 2026 年 4 月（钛媒体转引）：汽水音乐约 1.56 亿、网易云音乐约 1.47 亿。', NULL);
SELECT vi_put_disclosed((SELECT id FROM vi_company_base WHERE code = '01698.HK'), '竞品月活：汽水音乐', '时点', '百万人', '2026M06', '2026-06-30', 167, 0.687,
  'QuestMobile 2026 年 6 月（虎嗅转引）：汽水音乐约 1.67 亿（+68.7%），超过网易云音乐、接近 QQ 音乐 1.89 亿；QQ 音乐 −0.7%，酷狗 −10.7%、酷我 −18.5%、全民 K 歌 −29.7%。', NULL);

-- 安全边际只保留 10% 一档（你确认，2026-11-05）
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT '2026-11-05', '安全边际只保留 10% 一档', '估值模型：安全边际（低档 10%、高档取消）', '10% / 30% 两档并列', '10% 一档（关注价＝今天价值×90%）',
  '你确定交易纪律：安全边际用 10%', '用户决定', '关注价只显示一个；估值不变', c.id, now(), now()
FROM vi_company_base c WHERE c.code = '01698.HK' AND NOT EXISTS (SELECT 1 FROM vi_change_log_base x WHERE x.company_id = c.id AND x.title = '安全边际只保留 10% 一档');
UPDATE vi_issue_base SET status = '已解决', progress = '2026-11-05：你确定安全边际用 10%，估值模型只保留一档（关注价＝基准每股价值×90%）。'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK') AND code = 'Q01';


-- 可单独应用，也作为公司 seed.sql 的一部分执行。
INSERT INTO vi_metric_base
  (code, name, unit, category, source_kind, display_basis, source_name, frequency, formula, notes, company_id)
SELECT d.code, d.name, d.unit, '财务', d.source_kind, d.display_basis,
       d.source_name, d.frequency, d.formula, d.notes, c.id
FROM vi_company_base c
CROSS JOIN (VALUES
  ('01698.HK.CORE_OPERATING_MARGIN', '核心经营利润率', '%', '报表计算', '单季',
   '合并利润表', '季', '（毛利 + 销售及营销费用 + 一般及行政费用）÷ 营业收入',
   '费用科目在本公司报表以负数列示。保留股权激励和收购摊销；利息、投资损益和估值中的摊销加回均不计入。'),
  ('01698.HK.OPERATING_FLOAT', '经营浮存金', '亿元', '手工整理', '时点',
   '合并资产负债表及附注', '半年', NULL,
   '应付账款、流动及非流动递延收入、其他应付款项及其他负债和应交所得税，减去应收账款、流动预付款及其他资产和存货。采用报表组合科目估算；已单列的股息应付、借款、票据和租赁负债不纳入。其他应付含未单列的项目时需按附注复核。逐期说明列示过去12个月收入占比，附注明细不足时留空。')
) d(code, name, unit, source_kind, display_basis, source_name, frequency, formula, notes)
WHERE c.code = '01698.HK'
ON CONFLICT (code) DO NOTHING;

-- 仅回填已纳入口径复核的期末。2024年末合并表未单列非流动其他应付。
WITH periods(period, source_title, fallback_title, has_noncurrent_other_payables) AS (
  VALUES ('2021Q4', '财务报表数据来源', '腾讯音乐 2022 年 20-F（股东现金回报）', true),
         ('2022Q4', '财务报表数据来源', '腾讯音乐 2022 年 20-F（股东现金回报）', true),
         ('2023Q4', '财务报表数据来源', '腾讯音乐 2024 年 20-F（股东现金回报）', true),
         ('2024Q4', '财务报表数据来源', '腾讯音乐 2024 年 20-F（股东现金回报）', false),
         ('2025Q4', '财务报表数据来源', '腾讯音乐 2025 年 20-F（股东现金回报）', true),
         ('2026Q2', '2026 年中期报告', '2026 年第二季度未经审计财务业绩公告', true)
), components(item, sign) AS (
  VALUES ('应付账款', 1), ('递延收入（流动）', 1), ('递延收入（非流动）', 1),
         ('其他应付款项及其他负债（流动）', 1), ('其他应付款项及其他负债（非流动）', 1),
         ('应交所得税', 1), ('应收账款', -1), ('预付款、按金及其他资产（流动）', -1), ('存货', -1)
), balances AS (
  SELECT m.id AS metric_id, m.company_id, p.period, p.source_title, p.fallback_title,
         max(f.period_end) AS obs_date, sum(f.amount * k.sign) AS amount
  FROM vi_metric_base m
  JOIN vi_fin_stmt_base f ON f.company_id = m.company_id AND f.stmt = '资产负债表'
  JOIN periods p ON p.period = f.period
  JOIN components k ON k.item = f.item
  WHERE m.code = '01698.HK.OPERATING_FLOAT' AND f.currency = 'CNY' AND f.unit = '亿元' AND f.amount IS NOT NULL
  GROUP BY m.id, m.company_id, p.period, p.source_title, p.fallback_title, p.has_noncurrent_other_payables
  HAVING count(DISTINCT f.item) FILTER (WHERE f.item <> '其他应付款项及其他负债（非流动）') = 8
     AND (NOT p.has_noncurrent_other_payables OR bool_or(f.item = '其他应付款项及其他负债（非流动）'))
)
INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary, doc_id)
SELECT b.metric_id, b.obs_date, b.period, '时点', round(b.amount::numeric, 2),
       CASE WHEN r.value > 0 THEN '占过去12个月收入 ' || round((b.amount / r.value * 100)::numeric, 1) || '%。' END,
       (SELECT s.id FROM vi_source_base s WHERE s.company_id = b.company_id AND s.title IN (b.source_title, b.fallback_title)
               ORDER BY (s.title = b.source_title) DESC, s.id LIMIT 1)
FROM balances b
LEFT JOIN LATERAL vi_stmt_series(b.company_id, '利润表：营业收入') r
  ON r.period = b.period AND r.basis = '滚动四季度'
WHERE NOT EXISTS (
  SELECT 1 FROM vi_observation_base o WHERE o.metric_id = b.metric_id AND o.period = b.period AND o.basis = '时点'
);

-- 生产库已有该公告。全新建库时同时登记原始出处。
INSERT INTO vi_source_base
  (company_id, title, publisher, publish_date, url, verify_status, summary)
SELECT c.id, '2026 年第三季度未经审计财务业绩公告', '腾讯音乐', DATE '2026-11-17',
       'https://www.sec.gov/Archives/edgar/data/1744676/000095010326017589/dp256931_ex9901.htm',
       '数值已核对', '含第三季度非 IFRS 净利润调节表及调整后归母净利润。'
FROM vi_company_base c
WHERE c.code = '01698.HK' AND NOT EXISTS (
  SELECT 1 FROM vi_source_base s WHERE s.company_id = c.id AND s.title = '2026 年第三季度未经审计财务业绩公告'
);

-- 2026Q3 公司披露的归母调整后净利；调节表的调整项是集团税后利润桥的输入。
INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary, doc_id)
SELECT m.id, DATE '2026-09-30', '2026Q3', '单季', 24.50,
       '公司净利润调节表（合并口径）：加回收购摊销2.25亿元、股权激励2.13亿元，扣除投资收益0.61亿元和相关所得税影响0.68亿元；调整后归母净利润24.50亿元。',
       (SELECT s.id FROM vi_source_base s WHERE s.company_id = m.company_id
               AND s.title = '2026 年第三季度未经审计财务业绩公告' ORDER BY s.id LIMIT 1)
FROM vi_metric_base m
WHERE m.company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
  AND m.name = '非国际财务报告准则归母净利润' AND m.unit = '亿元'
  AND NOT EXISTS (SELECT 1 FROM vi_observation_base o WHERE o.metric_id = m.id AND o.period = '2026Q3' AND o.basis = '单季');


INSERT INTO vi_lnk_biz_model_quant_basis (biz_model_id,metric_id)
SELECT x.id,m.id FROM (VALUES ('B1', 'B3', '-D003', '.D003'), ('B1', 'B3', '-D004', '.D004'), ('B1', 'B3', '-D005', '.D005'), ('B1', 'B4', '-D006', '.D006'), ('B1', 'B4', '-D040', '.D040')) v(scope,slot,canonical,legacy)
JOIN vi_business_base b ON b.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND b.code=v.scope
JOIN vi_biz_model_base x ON x.business_id=b.id AND x.code=v.slot
JOIN vi_company_base c ON c.id=b.company_id
JOIN vi_metric_base m ON m.company_id=b.company_id AND m.code IN (c.code||v.canonical,c.code||v.legacy)
ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_biz_model_quant_basis (biz_model_id,metric_id)
SELECT x.id,m.id FROM vi_biz_model_base x JOIN vi_metric_base m ON m.company_id=x.company_id
WHERE x.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND x.code='B5' AND m.name IN ('经营活动现金流量净额','资本开支')
ON CONFLICT DO NOTHING;

COMMIT;
