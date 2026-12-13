-- Phase 4.3：管理激励补录最新年报原文事实、同业 key_metrics 命名与期次口径对齐、产业链「本环节」quant_basis 补挂
-- 口径：公开一手资料（公司年报／公告／官网、监管文件、公开媒体报道、公开业绩说明会）算出处；
--       卖方汇编（研报、卖方测算、券商纪要）与非公开纪要不算出处；研究推导不是事实；无出处即删除；
--       不一致时以最新可靠证据为准；数值一律加注期次与口径；
--       事实只有单个 source_id，多来源证据在 notes 中引用来源编号。
-- 范围：腾讯音乐（治理条目 14）、小米集团（治理条目 18）补 2025 年 Form 20-F／年度报告原文事实；
--       26 个同业实体 key_metrics 按「指标名（期次）：数值+单位（出处）」逐行重写；
--       产业链节点 748／749／751 补挂库内已有指标；不新建指标、不写入任何观测值。

BEGIN;

-- ============================================================
-- 一、新增来源（小米 01810.HK-S041—S046）
-- ============================================================

INSERT INTO vi_source_base (company_id, code, title, publisher, publish_date, url, classification, verify_status, summary, notes, created_at, updated_at)
SELECT 21, v.code, v.title, v.publisher, v.publish_date::date, v.url, v.classification, v.verify_status, v.summary, v.notes, now(), now()
FROM (VALUES
 ('01810.HK-S041', '比亚迪 2026 年 6 月产销快报（港交所自愿公告）', '比亚迪股份有限公司（香港联交所披露易）', '2026-07-01',
  'https://www1.hkexnews.hk/listedco/listconews/sehk/2026/0701/2026070100034_c.pdf', '公司公告', '已读原文',
  '2026 年 6 月新能源汽车销量 403,472 辆（去年同期 382,585 辆），本年累计 1,808,511 辆（去年累计 2,145,954 辆，累计同比 −15.72%）；乘用车 6 月 397,292 辆、累计 1,777,375 辆（−15.89%），其中纯电动 201,472／867,479 辆、插电式混合动力 195,820／909,896 辆；商用车 6 月 6,180 辆、累计 31,136 辆（客车 325／2,549 辆，其他 5,855／28,587 辆）；6 月出口新能源汽车 175,349 辆。数据未经审核。',
  '已读原文 2 页。比亚迪官网 2026-07-02「2026 年上半年累计销售 1808511 辆」：https://www.byd.com/cn/detail629'),
 ('01810.HK-S042', '赛力斯 2026 年 6 月产销快报（港交所自愿公告，股份代号 9927）', '赛力斯集团股份有限公司（香港联交所披露易、巨潮资讯网）', '2026-07-01',
  'https://static.cninfo.com.cn/finalpage/2026-07-01/1225404038.PDF', '公司公告', '已读原文',
  '2026 年 6 月新能源汽车销量 33,669 辆（本月同比 −26.94%），本年累计 178,777 辆（累计同比 +3.87%）；其中赛力斯汽车 6 月 30,331 辆（−30.19%）、累计 160,770 辆（+5.60%）；其他车型 6 月 2,525 辆、累计 17,803 辆（−32.81%）；全部车型合计 6 月 36,194 辆（−28.10%）、累计 196,580 辆（−1.02%）。',
  '已读原文；上交所直链无法直接下载，取巨潮资讯网同一公告 PDF（A 股公告编号 2026-049）。'),
 ('01810.HK-S043', '理想汽车 2026 年第一季度未经审计财务业绩（港交所公告）', '理想汽车（香港联交所披露易）', '2026-05-28',
  'https://www1.hkexnews.hk/listedco/listconews/sehk/2026/0528/2026052800510_c.pdf', '公司公告', '已读原文',
  '2026 年第一季度交付 95,142 辆（同比 +2.5%）；对照表列示 2025 年各季交付量：第一季度 92,864 辆、第二季度 111,074 辆、第三季度 93,211 辆、第四季度 109,194 辆；2026 年第一季度车辆毛利率 6.1%、毛利率 7.9%、收入 230 亿元。',
  '已读原文第 1—4 页。'),
 ('01810.HK-S044', '比亚迪 2026 年中期业绩公告（港交所）', '比亚迪股份有限公司（香港联交所披露易）', '2026-08-28',
  'https://www1.hkexnews.hk/listedco/listconews/sehk/2026/0828/2026082801633.pdf', '财报', '已读原文',
  '截至 2026-06-30 止六个月：营业额人民币 344,815 百万元（同比 −7.13%）、毛利 64,989 百万元（同比 −2.81%）、母公司拥有人应占溢利 12,325 百万元（同比 −20.54%）、每股盈利 1.35 元；新能源汽车销量 181 万辆；境外营业额 1,813 亿元；研发投入 289 亿元；经营现金流净额 373 亿元。',
  '已读原文印刷页码第 5—6 页（财务摘要、业绩概要）。'),
 ('01810.HK-S045', '赛力斯 2026 年半年度报告（A 股，东方财富网转载全文）', '赛力斯集团股份有限公司（东方财富网转载）', '2026-08-20',
  'https://pdf.dfcfw.com/pdf/H2_AN202608191828159534_1.pdf', '财报', '已读原文',
  '2026 年上半年营业收入 57,493,119,128.58 元（同比 −7.87%）、营业成本 44,096,577,474.20 元（同比 −0.56%）、利润总额 −2,353,232,396.74 元、归属于上市公司股东的净利润 −1,716,868,878.67 元、经营活动产生的现金流量净额 −12,376,127,135.34 元；研发费用 3,733,540,040.44 元（同比 +27.44%）；期末总资产 128,354,245,638.46 元。',
  '已读原文第 6、10 页（主要会计数据、财务报表相关科目变动分析表）。上交所直链无法直接下载，取东方财富网转载的公司半年度报告全文。'),
 ('01810.HK-S046', '赛力斯截至 2026 年 6 月 30 日止六个月的中期业绩公告（港交所）', '赛力斯集团股份有限公司（香港联交所披露易）', '2026-08-19',
  'https://www1.hkexnews.hk/listedco/listconews/sehk/2026/0819/2026081901212_c.pdf', '财报', '已读原文',
  '截至 2026-06-30 止六个月收入人民币 57,419 百万元（同比 −7.9%）；毛利率 21.8%（同比下降 4.7 个百分点）；除税前亏损 2,353 百万元；归属于本公司所有者的期内亏损 1,717 百万元；新能源汽车销量 17.88 万辆（同比 +3.87%），其中赛力斯汽车 16.08 万辆（同比 +5.6%）。',
  '已读原文印刷页码第 7、9 页（财务概要、管理层讨论与分析）。国际财务报告准则口径，与 A 股半年度报告（企业会计准则）口径不同。')
) AS v(code, title, publisher, publish_date, url, classification, verify_status, summary, notes)
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = v.code);

-- ============================================================
-- 二、来源行更新
-- ============================================================

UPDATE vi_source_base
SET publish_date = DATE '2026-04-17',
    notes = 'SEC 申报日 2026-04-17（Accepted 06:48:40），报告期 2025-12-31。已读原文：Item 6.B（第 127—128 页）、Item 6.E（第 132 页）、附注 8（第 F-34 页）、附注 32(c)（第 F-59 页）。',
    updated_at = now()
WHERE code = '01698.HK-S054' AND publish_date IS NULL;

UPDATE vi_source_base
SET url = 'https://www1.hkexnews.hk/listedco/listconews/sehk/2026/0428/2026042800526.pdf',
    notes = notes || E'\n2026-12-13 补记：已读 2025 年年度报告英文版原文，页码为印刷页码——第 32 页「Employee and Remuneration Policy」、第 36—40 页「Share Schemes」、第 47—48 页 2023 年股份计划、第 52—54 页 2024 年小米香港股份计划、第 65—66 页董事及最高行政人员的权益、第 99—100 页企业管治报告薪酬委员会与董事薪酬政策。',
    updated_at = now()
WHERE code = '01810.HK-S007';

-- ============================================================
-- 三、新增事实
-- ============================================================

-- 腾讯音乐（company_id 11，来源 01698.HK-S054：2025 年 Form 20-F）

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '2025 年董事及高级管理人员现金薪酬', '治理与监管',
'2025 年向董事及高级管理人员支付现金薪酬合计约人民币 4,800 万元（约 700 万美元）；公司未为其计提养老金、退休金或其他类似福利。',
'2025', '已核验', 'Phase 4.3 管理激励补录；来源为 2025 年 Form 20-F Item 6.B（第 127 页），已读原文。',
11, (SELECT s.id FROM vi_source_base s WHERE s.code = '01698.HK-S054'), '01698.HK-F035', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01698.HK-F035');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '2024 年股份激励计划', '治理与监管',
'2024 年股份激励计划于 2024 年 5 月采纳，可发行股份上限 228,775,377 股；截至 2026-03-31 尚未行使的股权奖励对应 54,767,874 股普通股；由薪酬委员会管理；奖励形式为购股权、限制性股票、限制性股票单位。',
'2024-05', '已核验', 'Phase 4.3 管理激励补录；来源为 2025 年 Form 20-F Item 6.B（第 127—128 页），已读原文。',
11, (SELECT s.id FROM vi_source_base s WHERE s.code = '01698.HK-S054'), '01698.HK-F036', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01698.HK-F036');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '董事及高级管理人员股权奖励与员工期权', '治理与监管',
'截至 2026-03-31，董事及高级管理人员持有的股权奖励合计对应 10,543,438 股 A 类普通股（行权价 0—7.605 美元）；除高级管理层外的员工合计持有可购买 9,542,078 股普通股的期权（行权价 0.2664—10.645 美元）。',
'2026-03-31', '已核验', 'Phase 4.3 管理激励补录；来源为 2025 年 Form 20-F Item 6.B（第 128 页），已读原文；董事及高级管理人员持股依据 2026-03-18 申报的 Form 3。个人明细：Cussion Kar Shun Pang 3,276,594 股（行权价 1.93—7.1411 美元）、Zhu Liang 3,939,734 股（1.93—7.605 美元）、Min Hu 2,896,898 股（1.93—7.1411 美元）、Tsai Chun Pan 408,942 股（1.93—5.255 美元）、Edith Manling Ngan 8,152 股、Adrian Yau Kee Mak 6,808 股、Jeanette Kim Yum Chan 6,310 股（行权价 0）；James Gordon Mitchell、Brent Richard Irvin、Wai Yip Tsang 为「-」。',
11, (SELECT s.id FROM vi_source_base s WHERE s.code = '01698.HK-S054'), '01698.HK-F037', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01698.HK-F037');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '股份支付费用与关键管理人员薪酬', '财务',
'2025 年股份支付费用 6.69 亿元（2023 年 6.70 亿元、2024 年 5.96 亿元）；关键管理人员薪酬合计 1.35 亿元（短期雇员福利 0.48 亿元、股份支付 0.87 亿元；2023 年 1.63 亿元、2024 年 1.29 亿元）。',
'2025', '已核验', 'Phase 4.3 管理激励补录；来源为 2025 年 Form 20-F 附注 8「Expenses by nature」（第 F-34 页）与附注 32(c)「关键管理人员薪酬」（第 F-59 页），已读原文。原始金额（人民币百万元）：股份支付费用 2023／2024／2025 年 670／596／669；关键管理人员短期雇员福利 68／51／48、股份支付 95／78／87、合计 163／129／135。',
11, (SELECT s.id FROM vi_source_base s WHERE s.code = '01698.HK-S054'), '01698.HK-F038', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01698.HK-F038');

-- 小米集团（company_id 21）

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '比亚迪 2026 年上半年新能源汽车销量', '经营',
'2026 年上半年新能源汽车销量 1,808,511 辆，同比 −15.72%；6 月销量 403,472 辆（去年同期 382,585 辆）；6 月出口新能源汽车 175,349 辆。数据未经审核。',
'2026H1', '已核验', 'Phase 4.3 同业口径补录；来源为 2026 年 6 月产销快报（港交所自愿公告），已读原文。产销快报口径：乘用车上半年累计 1,777,375 辆（−15.89%），其中纯电动 867,479 辆、插电式混合动力 909,896 辆；商用车 31,136 辆。',
21, (SELECT s.id FROM vi_source_base s WHERE s.code = '01810.HK-S041'), '01810.HK-F058', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01810.HK-F058');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '赛力斯 2026 年上半年新能源汽车销量', '经营',
'2026 年上半年新能源汽车销量 178,777 辆，同比 +3.87%；其中赛力斯汽车 160,770 辆（同比 +5.60%）、其他车型 17,803 辆（同比 −32.81%）；全部车型合计 196,580 辆（同比 −1.02%）。6 月新能源汽车销量 33,669 辆（同比 −26.94%）。',
'2026H1', '已核验', 'Phase 4.3 同业口径补录；来源为 2026 年 6 月产销快报（港交所自愿公告），已读原文，数据未经审核。01810.HK-S046 管理层讨论与分析口径：新能源汽车销量 17.88 万辆（同比 +3.87%）、赛力斯汽车 16.08 万辆（同比 +5.6%）。',
21, (SELECT s.id FROM vi_source_base s WHERE s.code = '01810.HK-S042'), '01810.HK-F059', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01810.HK-F059');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '理想汽车 2026 年上半年交付量', '经营',
'2026 年上半年交付 193,472 辆，为 2026 年第一季度交付 95,142 辆与第二季度交付 98,330 辆相加；上半年合计为计算值，公司未披露上半年合计数。',
'2026H1', '已核验', 'Phase 4.3 同业口径补录；来源为 2026 年第一季度未经审计财务业绩（港交所 2026-05-28），已读原文：第一季度交付 95,142 辆（同比 +2.5%），对照表列示 2025 年各季交付 92,864／111,074／93,211／109,194 辆。第二季度交付 98,330 辆见 01810.HK-F043（01810.HK-S027）。',
21, (SELECT s.id FROM vi_source_base s WHERE s.code = '01810.HK-S043'), '01810.HK-F060', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01810.HK-F060');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '雇员及薪酬政策', '治理与监管',
'截至 2025-12-31 全职雇员 56,531 名（其中 53,901 名在中国大陆），研发人员 25,457 名；16,572 名雇员持有以股份为基础的奖励；2025 年薪酬费用总额（含以股份为基础的薪酬费用）人民币 305 亿元。',
'2025-12-31', '已核验', 'Phase 4.3 管理激励补录；来源为 2025 年年度报告第 32 页「Employee and Remuneration Policy」，已读原文。',
21, (SELECT s.id FROM vi_source_base s WHERE s.code = '01810.HK-S007'), '01810.HK-F061', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01810.HK-F061');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '四项股份计划与 2025 年授出', '治理与监管',
'公司现有四项股份计划：首次公开发售前雇员购股权计划、2018 年购股权计划、2018 年股份奖励计划、2023 年股份计划；小米香港另采纳 2024 年小米香港股份计划。2025 年就上述计划授出的购股权及奖励合计可发行 187,873,763 股新股，约占已发行 B 类股份加权平均数（不含库存股）的 0.9%。截至 2025-12-31 及最后实际可行日期公司无库存股。',
'2025', '已核验', 'Phase 4.3 管理激励补录；来源为 2025 年年度报告第 36 页「Share Schemes」，已读原文。',
21, (SELECT s.id FROM vi_source_base s WHERE s.code = '01810.HK-S007'), '01810.HK-F062', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01810.HK-F062');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '2023 年股份计划', '治理与监管',
'2023 年股份计划于 2023-06-08 股东周年大会批准，授权上限 2,503,959,565 股 B 类股份（服务供应商分项上限 125,197,978 股）；2025 年授出 187,873,763 股奖励股份（其中服务供应商 636,384 股）、失效 30,235,632 股（其中服务供应商 188,640 股）；截至 2025-12-31 可授出 1,945,233,204 股、服务供应商分项 123,624,385 股；2025 年按该计划发行新股 95,194,493 股；截至 2025-12-31 可发行新股 2,372,243,473 股（约 9.2%）；有效期至 2033-06-07；归属期不少于 12 个月（特定情形除外）；购股权行权价不低于授出日收市价与前五个营业日平均收市价之较高者。',
'2025-12-31', '已核验', 'Phase 4.3 管理激励补录；来源为 2025 年年度报告第 47—48 页，已读原文。2025-01-01 可授出 2,102,871,335 股。',
21, (SELECT s.id FROM vi_source_base s WHERE s.code = '01810.HK-S007'), '01810.HK-F063', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01810.HK-F063');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '2018 年购股权计划与首次公开发售前雇员购股权计划', '治理与监管',
'首次公开发售前雇员购股权计划截至 2025-12-31 尚未行使 150,238,927 份（雇员参与者 149,118,857 份、服务供应商 1,120,070 份；行权价 0—0.344 美元）。2018 年购股权计划（2018-06-17 采纳）自采纳以来累计授出 233,500,000 份，2023 年股份计划生效后不再授出；截至 2025-12-31 尚未行使 115,700,000 份（行权价 24.50／21.04／33.90 港元），计划上限 115,700,000 股 B 类股份（约 0.4%），剩余有效期约 2 年多。',
'2025-12-31', '已核验', 'Phase 4.3 管理激励补录；来源为 2025 年年度报告第 37—40 页，已读原文。',
21, (SELECT s.id FROM vi_source_base s WHERE s.code = '01810.HK-S007'), '01810.HK-F064', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01810.HK-F064');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '2024 年小米香港股份计划', '治理与监管',
'2024 年小米香港股份计划于 2024-06-06 股东周年大会批准，上限 10 亿股小米香港股份（服务供应商分项 5,000 万股）；2025 年授出 12,412,684 股、失效 24,415,575 股，截至 2025-12-31 可授出 528,967,597 股；2025 年未发行新股；归属按承授人（及部分情形下其部门）年度绩效排名确定；有效期至 2034-06-05。',
'2025-12-31', '已核验', 'Phase 4.3 管理激励补录；来源为 2025 年年度报告第 52—54 页，已读原文。2024-11-20 授出的购股权由 483,035,294 份降至 458,691,719 份（行权价 0.10 美元）；2025-03-19 授出 10,244,813 份、失效 72,000 份、尚未行使 10,172,813 份（行权价 0.10 美元，授出日公允价值 0.74—0.75 美元）；2025-05-28 授出 1,423,271 份。',
21, (SELECT s.id FROM vi_source_base s WHERE s.code = '01810.HK-S007'), '01810.HK-F065', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01810.HK-F065');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '董事及最高行政人员的权益', '治理与监管',
'截至 2025-12-31：雷军被视为于 4,063,148,182 股 A 类股份（占 A 类 90.06%）及 1,993,631,456 股 B 类股份中拥有权益；林斌直接持有 30,347,523 股 B 类股份（0.14%），另被视为于 Apex Star FT LLC 93,438,272 股 B 类（0.43%）、Apex Star LLC 448,404,962 股 A 类（9.94%）及 1,707,042,853 股 B 类（7.93%）、Bin Lin and Daisy Liu Family Foundation 50,686,600 股 B 类（0.24%）中拥有权益；刘芹被视为于 184,466,366 股 B 类股份（0.86%）中拥有权益；刘德直接持有 10,000,000 股 B 类股份（0.05%），另被视为于 Lofty Power International Limited 135,871,935 股 B 类股份中拥有权益。',
'2025-12-31', '已核验', 'Phase 4.3 管理激励补录；来源为 2025 年年度报告第 65—66 页「董事及最高行政人员的权益」，已读原文。雷军的权益包括 Smart Mobile Holdings 4,063,148,182 股 A 类及 1,839,564,784 股 B 类、Smart Player 59,221,630 股 B 类、Team Guide 94,845,042 股 B 类；雷军另有权根据小米金融购股权计划一取得最多 42,070,000 股小米金融股份（须符合归属条件）。',
21, (SELECT s.id FROM vi_source_base s WHERE s.code = '01810.HK-S007'), '01810.HK-F066', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01810.HK-F066');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '薪酬委员会、董事薪酬政策与高级管理人员薪酬区间', '治理与监管',
'薪酬委员会由一名执行董事及两名独立非执行董事组成（雷军、陈东升、王舜德），陈东升任主席，2025 年度召开 1 次会议；主要工作为检讨董事及高级管理人员薪酬政策与薪酬待遇、审阅并批准第 17 章项下激励计划（含股份计划）相关条款、就向若干高级管理人员及承授人授出股份奖励向董事会提出建议。董事薪酬政策参考董事会决议的公司政策或目标、可比公司薪酬水平、董事投入时间与职责、集团内雇佣条件；一般不向独立非执行董事授予与绩效挂钩的股权薪酬。2025 年高级管理人员年度薪酬（含以股份为基础的薪酬）区间：0—1,000 万港元 4 人、1,000 万—3,000 万港元 5 人、3,000 万—1 亿港元 2 人、1 亿—1.5 亿港元 0 人、1.5 亿—4 亿港元 1 人。',
'2025', '已核验', 'Phase 4.3 管理激励补录；来源为 2025 年年度报告第 99—100 页「企业管治报告」，已读原文；薪酬区间详见财务报表附注 9。',
21, (SELECT s.id FROM vi_source_base s WHERE s.code = '01810.HK-S007'), '01810.HK-F067', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '01810.HK-F067');

-- ============================================================
-- 四、事实链接（治理 qual_basis、实体 qual_basis）
-- ============================================================

INSERT INTO vi_lnk_governance_qual_basis (governance_id, fact_id, "createdAt", "updatedAt")
SELECT v.gid, f.id, now(), now()
FROM (VALUES
 (14, '01698.HK-F035'), (14, '01698.HK-F036'), (14, '01698.HK-F037'), (14, '01698.HK-F038'),
 (18, '01810.HK-F061'), (18, '01810.HK-F062'), (18, '01810.HK-F063'), (18, '01810.HK-F064'),
 (18, '01810.HK-F065'), (18, '01810.HK-F066'), (18, '01810.HK-F067')
) AS v(gid, code)
JOIN vi_fact_base f ON f.code = v.code
WHERE NOT EXISTS (SELECT 1 FROM vi_lnk_governance_qual_basis l WHERE l.governance_id = v.gid AND l.fact_id = f.id);

INSERT INTO vi_lnk_entity_qual_basis (entity_id, fact_id, "createdAt", "updatedAt")
SELECT v.eid, f.id, now(), now()
FROM (VALUES
 (320, '01810.HK-F058'), (321, '01810.HK-F060'), (323, '01810.HK-F059')
) AS v(eid, code)
JOIN vi_fact_base f ON f.code = v.code
WHERE NOT EXISTS (SELECT 1 FROM vi_lnk_entity_qual_basis l WHERE l.entity_id = v.eid AND l.fact_id = f.id);

-- ============================================================
-- 五、事实正文与备注更新（更严口径）
-- ============================================================

-- 600900.SH-F020：删除仅见券商研报的雅砻江水电利用小时数字（卖方汇编不算出处）
UPDATE vi_fact_base
SET statement = regexp_replace(statement, '雅砻江水电 2025 年利用小时 [0-9,]+。', ''),
    notes = regexp_replace(notes, '雅砻江水电 2025 年利用小时 [0-9,]+ 小时见券商研报[^。]+。', '')
           || E'\n2026-12-13 更严口径：原正文与备注中雅砻江水电 2025 年利用小时数字仅见券商研报、未与雅砻江公司原始披露核对，按「卖方汇编不算出处」删除，实体 309 的 key_metrics 同步清空；恢复须取得国投电力或雅砻江公司公开披露的原始数据。',
    updated_at = now()
WHERE code = '600900.SH-F020';

-- 01810.HK-F041：比亚迪、赛力斯毛利率改挂公司定期报告原文并加注口径
UPDATE vi_fact_base
SET statement = '2026 年上半年集团口径毛利率（各家按自己的定期报告）：比亚迪 18.85%（毛利 649.89 亿元÷营业额 3,448.15 亿元）、特斯拉 18.71%、吉利 17.9%、赛力斯 23.30%（A 股口径，1−营业成本 440.97 亿元÷营业收入 574.93 亿元；港股口径 21.8%）、蔚来 18.67%、小米集团 21.23%。理想、小鹏、零跑、蔚来的同口径毛利率由跟踪脚本按公告更新（同业指标）。',
    notes = notes || E'\n2026-12-13 复核（更严口径）：比亚迪 18.85%＝毛利 649.89 亿元÷营业额 3,448.15 亿元（01810.HK-S044 港交所 2026 年中期业绩公告第 5 页）；赛力斯 23.30%＝1−营业成本 440.97 亿元÷营业收入 574.93 亿元（01810.HK-S045 2026 年半年度报告第 10 页，A 股企业会计准则口径），港股国际财务报告准则口径为收入 574.19 亿元、毛利率 21.8%（01810.HK-S046 第 7、9 页），两者口径不同、不可混用。其余四家维持 2026-12-11 核验结论。',
    updated_at = now()
WHERE code = '01810.HK-F041';

-- ============================================================
-- 六、实体 key_metrics 重写
-- ============================================================

CREATE TEMP TABLE tmp_km (entity_id bigint, company_id bigint, new_km text, basis text) ON COMMIT DROP;
INSERT INTO tmp_km (entity_id, company_id, new_km, basis) VALUES
-- 长江电力（company_id 1）
(308, 1, E'水电装机（2025 年末）：2,811.58 万千瓦（600900.SH-F020）', '600900.SH-F020'),
(309, 1, NULL, '原数值仅见券商研报（卖方汇编），按更严口径删除；库内无该实体其他可核验数值'),
(310, 1, E'在役装机（2025 年末）：1,503.04 万千瓦（600900.SH-F020）\n水电装机（2025 年末）：1,024.04 万千瓦（600900.SH-F020）', '600900.SH-F020（1,503.04 万千瓦见该事实备注引用的 600900.SH-S032 桂冠电力 2025 年年度报告）'),
(312, 1, E'在运机组总装机（2025 年末）：1,536.42 万千瓦（600900.SH-F026）\n抽水蓄能装机（2025 年末）：1,268 万千瓦（600900.SH-F026）\n新型储能装机（2025 年末）：65.42 万千瓦（600900.SH-F026）\n调峰水电装机（2025 年末）：203 万千瓦（600900.SH-F026）\n在建抽水蓄能（2025 年末）：8 座、960 万千瓦（600900.SH-F026）\n抽水蓄能容量电价（发改价格〔2021〕633 号）：按经营期定价法核定，经营期 40 年、资本金内部收益率 6.5%（600900.SH-F007）\n营业收入（2025 年）：73.77 亿元（600900.SH-F026）\n营业成本（2025 年）：36.28 亿元（600900.SH-F026）\n毛利率（2025 年，1−营业成本÷营业收入）：50.82%（600900.SH-F026）\n营业收入增速（2025 年）：19.49%（600900.SH-F026）\n归母净利润（2025 年）：16.89 亿元（同比 +49.89%）（600900.SH-F026）\n加权平均净资产收益率（2025 年）：7.66%（600900.SH-F026）\n资产负债率（2025 年末）：54.61%（600900.SH-F026）', '600900.SH-F026、600900.SH-F007'),
(313, 1, E'规划总装机（2025 年 7 月开工时公布）：6,000 万千瓦（媒体转述，600900.SH-F021）\n规划年发电量（2025 年 7 月开工时公布）：约 3,000 亿千瓦时（媒体转述，600900.SH-F021）', '600900.SH-F021'),
(314, 1, E'江苏年度交易加权均价（2026 年）：344.19 元/兆瓦时（同比 −68.26 元/兆瓦时）（600900.SH-F019）\n广东年度交易成交均价（2026 年）：372.14 厘/千瓦时（同比 −19.72 厘/千瓦时）（600900.SH-F019）', '600900.SH-F019'),
-- 中国建筑（company_id 7）
(291, 7, E'营业收入（2025 年）：10,906 亿元（601668.SH-F024）\n毛利率（2025 年，1−营业成本÷营业收入）：9.3%（601668.SH-F024）', '601668.SH-F024'),
(292, 7, E'营业收入（2025 年）：10,298 亿元（601668.SH-F024）\n毛利率（2025 年，1−营业成本÷营业收入）：9.7%（601668.SH-F024）', '601668.SH-F024'),
(293, 7, E'营业收入（2025 年）：7,311 亿元（601668.SH-F024）\n毛利率（2025 年，1−营业成本÷营业收入）：11.4%（601668.SH-F024）', '601668.SH-F024'),
(294, 7, E'营业收入（2025 年）：6,456 亿元（601668.SH-F024）\n毛利率（2025 年，1−营业成本÷营业收入）：12.4%（601668.SH-F024）', '601668.SH-F024'),
(295, 7, E'营业收入（2025 年）：4,554 亿元（601668.SH-F024）\n毛利率（2025 年，1−营业成本÷营业收入）：10.1%（601668.SH-F024）', '601668.SH-F024'),
(296, 7, E'营业收入（2025 年）：2,060 亿元（601668.SH-F024）\n毛利率（2025 年，1−营业成本÷营业收入）：10.3%（601668.SH-F024）', '601668.SH-F024'),
(297, 7, E'权益销售额（2025 年）：2,000 亿元（601668.SH-F029）\n毛利率（2025 年）：12.8%（601668.SH-F029）', '601668.SH-F029'),
(298, 7, E'权益销售额（2025 年）：1,593 亿元（601668.SH-F029）\n开发结算毛利率（2025 年）：15.5%（601668.SH-F029）\n全口径签约销售额（2025 年）：2,336 亿元（同比 −10.5%）（601668.SH-F029）', '601668.SH-F029'),
(300, 7, E'营业收入（2025 财年）：745.99 亿欧元（601668.SH-F032）\n归母净利润（2025 财年）：49.03 亿欧元（601668.SH-F032）\n建筑分部收入（2025 财年）：332.41 亿欧元（占 45%）（601668.SH-F032）\n能源解决方案分部收入（2025 财年）：296.12 亿欧元（占 40%）（601668.SH-F032）\n特许经营分部收入（2025 财年）：122.19 亿欧元（占 16%）（601668.SH-F032）\n特许经营 EBITDA 利润率（2025 财年）：66.9%（601668.SH-F032）\n建筑营业利润率（2025 财年）：4.1%（601668.SH-F032）', '601668.SH-F032'),
-- 腾讯音乐（company_id 11）
(402, 11, E'毛利率（2026 年上半年，毛利÷营业额）：37.2%（01698.HK-F021）\n营业收入增速（2026 年上半年）：3.4%（01698.HK-F021）', '01698.HK-F021'),
(406, 11, E'毛利率（2026Q3，单季）：32.98%（同业指标 01698.HK-T003，来源 01698.HK-S065）\n营业利润率（2026Q3，单季）：13.52%（同业指标 01698.HK-T004，来源 01698.HK-S065）', '同业指标 01698.HK-T003、T004 的 2026Q3 观测（来源 01698.HK-S065，数值已核对）'),
-- 小米集团（company_id 21）
(315, 21, E'中国大陆手机出货量（2026Q2）：15.2 百万台（同比 +25%）（01810.HK-F019）\n中国大陆市占率（2026Q2）：约 23%（15.2÷66.1，按 Omdia 出货量计算）（01810.HK-F019）', '01810.HK-F019'),
(316, 21, E'全球手机出货量（2026Q2）：55.1 百万台（同比 +23%）（01810.HK-F020）\n全球市占率（2026Q2）：约 20%（55.1÷272.0，按 Omdia 出货量计算）（01810.HK-F020）', '01810.HK-F020'),
(317, 21, E'全球手机出货量（2026Q2）：OPPO 28.4 百万台（同比 −17%）（01810.HK-F020）\n全球手机出货量（2026Q2）：vivo 21.5 百万台（同比 −18%）（01810.HK-F020）', '01810.HK-F020'),
(318, 21, E'毛利率（2026Q3，单季）：22.66%（同业指标 01810.HK-T005，来源 GLOBAL-S011 待核验）', '同业指标 01810.HK-T005 的 2026Q3 观测（来源 GLOBAL-S011，状态待核验）'),
(319, 21, E'全球手机出货量（2026Q2）：60.5 百万台（同比 +5%）（01810.HK-F020）\n全球市占率（2026Q2）：约 22%（60.5÷272.0，按 Omdia 出货量计算）（01810.HK-F020）', '01810.HK-F020'),
(320, 21, E'交付量（2026 年上半年，新能源汽车销量口径）：1,808,511 辆（同比 −15.72%）（01810.HK-F058）\n毛利率（2026 年上半年，集团口径，毛利÷营业额）：18.85%（01810.HK-F041）', '01810.HK-F058、01810.HK-F041'),
(321, 21, E'交付量（2026 年上半年）：193,472 辆（2026Q1 95,142 辆与 2026Q2 98,330 辆相加）（01810.HK-F060）\n毛利率（2026 年上半年，集团口径，毛利÷营业额）：9.55%（同业指标 01810.HK-T001，来源 01810.HK-S015）\n交付量（2026Q2）：98,330 辆（01810.HK-F043）\n车辆毛利率（2026Q2）：9.4%（01810.HK-F043）\n整体毛利率（2026Q2）：11.0%（01810.HK-F043）', '01810.HK-F060、01810.HK-F043；同业指标 01810.HK-T001 的 2026H1 观测（来源 01810.HK-S015，数值已核对）'),
(322, 21, E'交付量（2026 年上半年）：35.65 万辆（同比 +60.8%）（01810.HK-F042）\n毛利率（2026 年上半年，集团口径，毛利÷营业额）：11.67%（同业指标 01810.HK-T003，来源 01810.HK-S015）\n交付量（2026Q2）：24.6 万辆（01810.HK-F042）\n毛利率（2026Q2，单季）：12.6%（01810.HK-F042）', '01810.HK-F042；同业指标 01810.HK-T003 的 2026H1 观测（来源 01810.HK-S015，数值已核对）'),
(323, 21, E'交付量（2026 年上半年，新能源汽车销量口径）：178,777 辆（同比 +3.87%）（01810.HK-F059）\n其中赛力斯汽车销量（2026 年上半年）：160,770 辆（同比 +5.60%）（01810.HK-F059）\n毛利率（2026 年上半年，集团口径，A 股口径 1−营业成本÷营业收入）：23.30%（01810.HK-F041）\n毛利率（2026 年上半年，集团口径，港股口径毛利÷收入）：21.8%（01810.HK-F041）', '01810.HK-F059、01810.HK-F041');

CREATE TEMP TABLE tmp_km_old ON COMMIT DROP AS
SELECT e.id AS entity_id, e.company_id, e.name, e.key_metrics AS old_km
FROM vi_entity_base e JOIN tmp_km t ON t.entity_id = e.id;

UPDATE vi_entity_base e
SET key_metrics = t.new_km, updated_at = now()
FROM tmp_km t
WHERE e.id = t.entity_id;

-- ============================================================
-- 七、治理记录正文更新（依据新增年报原文事实）
-- ============================================================

UPDATE vi_governance_base
SET title = '股份激励由薪酬委员会管理，可发行上限与尚未行使规模已披露；并购对价含创始人保证股份',
    analysis = '2025 年 Form 20-F：2025 年向董事及高级管理人员支付现金薪酬合计约人民币 4,800 万元（约 700 万美元），未为其计提养老金、退休金或其他类似福利。2024 年股份激励计划（2024 年 5 月采纳）可发行股份上限 228,775,377 股，截至 2026-03-31 尚未行使的股权奖励对应 54,767,874 股普通股；董事及高级管理人员持有的股权奖励合计对应 10,543,438 股 A 类普通股（行权价 0—7.605 美元），除高级管理层外的员工持有可购买 9,542,078 股普通股的期权（行权价 0.2664—10.645 美元）；截至 2026-03-31 已发行普通股 3,147,809,000 股。2025 年股份支付费用 6.69 亿元（2024 年 5.96 亿元、2023 年 6.70 亿元），关键管理人员薪酬合计 1.35 亿元，其中股份支付 0.87 亿元。收购喜马拉雅的对价里包含以股份结算的创始人保证股份负债 3.24 亿元，另有少数股东卖出期权负债 4.48 亿元、投资应付款 4.10 亿元；国际财务报告准则利润与经调整利润的差异主要来自股权激励、收购摊销与一次性收益。',
    counter = '2024 年股份激励计划由薪酬委员会管理，20-F 未披露具体考核门槛与归属条件；可发行上限 228,775,377 股、截至 2026-03-31 尚未行使奖励对应 54,767,874 股普通股，摊薄上限已可按披露股数测算；股份对价与期权负债会稀释中小股东。',
    updated_at = now()
WHERE id = 14 AND company_id = 11;

UPDATE vi_governance_base
SET title = '四项股份计划并行，2025 年授出可发行 1.88 亿股新股；经调整净利润将激励费用加回',
    analysis = '2025 年年度报告：截至 2025-12-31 全职雇员 56,531 名（其中 53,901 名在中国大陆），研发人员 25,457 名，16,572 名雇员持有以股份为基础的奖励，2025 年薪酬费用总额（含以股份为基础的薪酬费用）人民币 305 亿元。公司现有四项股份计划（首次公开发售前雇员购股权计划、2018 年购股权计划、2018 年股份奖励计划、2023 年股份计划），小米香港另采纳 2024 年小米香港股份计划；2025 年就上述计划授出的购股权及奖励合计可发行 187,873,763 股新股，约占已发行 B 类股份加权平均数（不含库存股）的 0.9%。2023 年股份计划授权上限 2,503,959,565 股 B 类股份，2025 年按该计划发行新股 95,194,493 股，截至 2025-12-31 可发行新股 2,372,243,473 股（约 9.2%）。截至 2025-12-31，首次公开发售前雇员购股权计划尚未行使 150,238,927 份，2018 年购股权计划尚未行使 115,700,000 份。薪酬委员会由一名执行董事及两名独立非执行董事组成，2025 年度召开 1 次会议。以股份为基础的薪酬 2026 年上半年 23.21 亿元、二季度 9.10 亿元，2025 年汽车及 AI 分部股权激励 16 亿元；上半年摊薄性受限制股份及购股权调整 7.03 亿股，经调整净利润加回了这部分费用。',
    counter = '2023 年股份计划归属期不少于 12 个月（特定情形除外）、2024 年小米香港股份计划按承授人年度绩效排名归属，但年报未披露具体考核指标；2025 年授出的购股权及奖励可发行新股 187,873,763 股（约占 B 类股份加权平均数 0.9%），持续发股会抵消回购对股本的缩减；加回激励费用后经调整净利高于国际财务报告准则口径利润。',
    updated_at = now()
WHERE id = 18 AND company_id = 21;

-- ============================================================
-- 八、产业链「本环节」quant_basis 补挂（只挂库内已有指标）
-- ============================================================

INSERT INTO vi_lnk_value_chain_quant_basis (value_chain_id, metric_id, "createdAt", "updatedAt")
SELECT v.vc_id, m.id, now(), now()
FROM (VALUES
 (748, '01698.HK-D003'), (748, '01698.HK-D009'), (748, '01698.HK-D010'),
 (749, '01810.HK-D009'), (749, '01810.HK-D015'), (749, '01810.HK-D023'),
 (751, '01810.HK-D032'), (751, '01810.HK-D018'), (751, '01810.HK-D060')
) AS v(vc_id, code)
JOIN vi_metric_base m ON m.code = v.code
WHERE NOT EXISTS (SELECT 1 FROM vi_lnk_value_chain_quant_basis l WHERE l.value_chain_id = v.vc_id AND l.metric_id = m.id);

-- ============================================================
-- 九、变更日志
-- ============================================================

-- 9.1 来源
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT DATE '2026-12-13', '小米 新增来源 S041—S046（比亚迪与赛力斯产销快报、理想一季度业绩、比亚迪中期业绩、赛力斯半年报与中期业绩）',
       'vi_source_base 01810.HK-S041—S046', '（无）', '新增 6 条来源行',
       'Phase 4.3：同业交付量与毛利率改挂公司公告与定期报告原文', '港交所公告、巨潮资讯网公告、公司半年度报告', '已读原文', 21, now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 新增来源 S041—S046（比亚迪与赛力斯产销快报、理想一季度业绩、比亚迪中期业绩、赛力斯半年报与中期业绩）');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT DATE '2026-12-13', '腾讯音乐 来源 S054 补记 SEC 申报日与已读页码',
       'vi_source_base 01698.HK-S054', 'publish_date 为空、notes 为空', 'publish_date 2026-04-17；notes 记申报时间与已读页码',
       'Phase 4.3：管理激励补录需可核验的申报日期', 'SEC EDGAR 申报索引页（Filing Date 2026-04-17、Accepted 06:48:40、Period of Report 2025-12-31）', '已读原文', 11, now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 来源 S054 补记 SEC 申报日与已读页码');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT DATE '2026-12-13', '小米 来源 S007 改为年报 PDF 直链并补记已读页码',
       'vi_source_base 01810.HK-S007', 'url 为港交所首页；notes 仅记附注片段来源', 'url 为 2025 年年度报告英文版 PDF；notes 补记已读印刷页码',
       'Phase 4.3：管理激励补录需可核验的原文页码', '港交所披露易 2025 年年度报告英文版', '已读原文', 21, now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 来源 S007 改为年报 PDF 直链并补记已读页码');

-- 9.2 新增事实（逐条）
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT DATE '2026-12-13', '新增事实 ' || v.code || ' ' || v.title, 'vi_fact_base code ' || v.code, '（无）', '新增事实行',
       v.reason, v.basis, '已读原文', v.company_id, now(), now()
FROM (VALUES
 ('01698.HK-F035', '2025 年董事及高级管理人员现金薪酬', 11, 'Phase 4.3：管理激励条目补年报原文事实', '腾讯音乐 2025 年 Form 20-F Item 6.B（第 127 页）'),
 ('01698.HK-F036', '2024 年股份激励计划', 11, 'Phase 4.3：管理激励条目补年报原文事实', '腾讯音乐 2025 年 Form 20-F Item 6.B（第 127—128 页）'),
 ('01698.HK-F037', '董事及高级管理人员股权奖励与员工期权', 11, 'Phase 4.3：管理激励条目补年报原文事实', '腾讯音乐 2025 年 Form 20-F Item 6.B（第 128 页）'),
 ('01698.HK-F038', '股份支付费用与关键管理人员薪酬', 11, 'Phase 4.3：管理激励条目补年报原文事实', '腾讯音乐 2025 年 Form 20-F 附注 8（第 F-34 页）、附注 32(c)（第 F-59 页）'),
 ('01810.HK-F058', '比亚迪 2026 年上半年新能源汽车销量', 21, 'Phase 4.3：同业交付量补公司公告原文', '比亚迪 2026 年 6 月产销快报（港交所自愿公告）'),
 ('01810.HK-F059', '赛力斯 2026 年上半年新能源汽车销量', 21, 'Phase 4.3：同业交付量补公司公告原文', '赛力斯 2026 年 6 月产销快报（港交所自愿公告）'),
 ('01810.HK-F060', '理想汽车 2026 年上半年交付量', 21, 'Phase 4.3：同业交付量补公司公告原文', '理想汽车 2026 年第一季度未经审计财务业绩（港交所 2026-05-28）；第二季度见 01810.HK-F043'),
 ('01810.HK-F061', '雇员及薪酬政策', 21, 'Phase 4.3：管理激励条目补年报原文事实', '小米集团 2025 年年度报告第 32 页'),
 ('01810.HK-F062', '四项股份计划与 2025 年授出', 21, 'Phase 4.3：管理激励条目补年报原文事实', '小米集团 2025 年年度报告第 36 页'),
 ('01810.HK-F063', '2023 年股份计划', 21, 'Phase 4.3：管理激励条目补年报原文事实', '小米集团 2025 年年度报告第 47—48 页'),
 ('01810.HK-F064', '2018 年购股权计划与首次公开发售前雇员购股权计划', 21, 'Phase 4.3：管理激励条目补年报原文事实', '小米集团 2025 年年度报告第 37—40 页'),
 ('01810.HK-F065', '2024 年小米香港股份计划', 21, 'Phase 4.3：管理激励条目补年报原文事实', '小米集团 2025 年年度报告第 52—54 页'),
 ('01810.HK-F066', '董事及最高行政人员的权益', 21, 'Phase 4.3：管理激励条目补年报原文事实', '小米集团 2025 年年度报告第 65—66 页'),
 ('01810.HK-F067', '薪酬委员会、董事薪酬政策与高级管理人员薪酬区间', 21, 'Phase 4.3：管理激励条目补年报原文事实', '小米集团 2025 年年度报告第 99—100 页')
) AS v(code, title, company_id, reason, basis)
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = v.company_id AND l.title = '新增事实 ' || v.code || ' ' || v.title);

-- 9.3 事实更新
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT DATE '2026-12-13', '长江电力 F020 删除雅砻江水电利用小时数字',
       'vi_fact_base code 600900.SH-F020 statement、notes',
       '正文含「雅砻江水电 2025 年利用小时 4,539」；备注记该数字见券商研报、未与原始披露核对',
       '正文与备注删除该数字；备注追加删除原因',
       '用户决定：卖方汇编不算出处；无出处即删除',
       '该数字唯一出处为券商研报，未取得国投电力或雅砻江公司公开披露的原始数据',
       '已按更严口径处理', 1, now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F020 删除雅砻江水电利用小时数字');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT DATE '2026-12-13', '小米 F041 比亚迪与赛力斯毛利率改挂定期报告原文并加注口径',
       'vi_fact_base code 01810.HK-F041 statement、notes',
       '正文「集团口径毛利率（毛利÷营业收入）」；备注中赛力斯 23.3% 出处为公开研报中报总结表',
       '正文加注比亚迪计算式与赛力斯 A 股／港股两种口径；备注追加定期报告复核结论',
       '用户决定：卖方汇编不算出处；数值加注口径',
       '01810.HK-S044（比亚迪中期业绩公告第 5 页）、01810.HK-S045（赛力斯半年度报告第 10 页）、01810.HK-S046（赛力斯中期业绩公告第 7、9 页）',
       '已读原文并复算一致', 21, now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F041 比亚迪与赛力斯毛利率改挂定期报告原文并加注口径');

-- 9.4 实体 key_metrics（逐个）
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT DATE '2026-12-13', '同业 key_metrics 重写：' || o.name,
       'vi_entity_base id ' || o.entity_id,
       o.old_km, t.new_km,
       'Phase 4.3：按「指标名（期次）：数值+单位（出处）」逐行重写，统一同一业务内公共指标命名与可比期次，删除无出处或卖方汇编数字',
       t.basis,
       CASE WHEN t.new_km IS NULL THEN '已按更严口径删除' ELSE '已核验事实／已核对观测' END,
       o.company_id, now(), now()
FROM tmp_km_old o JOIN tmp_km t ON t.entity_id = o.entity_id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = o.company_id AND l.title = '同业 key_metrics 重写：' || o.name);

-- 9.5 治理记录
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT DATE '2026-12-13', '腾讯音乐 管理激励条目改写',
       'vi_governance_base id 14',
       '激励以股份结算为主，并购对价中含创始人保证股份',
       '股份激励由薪酬委员会管理，可发行上限与尚未行使规模已披露；并购对价含创始人保证股份',
       'Phase 4.3：依据 F035—F038 的 20-F 原文改写标题、analysis 与 counter',
       '腾讯音乐 2025 年 Form 20-F（01698.HK-S054）', '已读原文', 11, now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 管理激励条目改写');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT DATE '2026-12-13', '小米集团 管理激励条目改写',
       'vi_governance_base id 18',
       '股权激励规模可观，经调整净利润将其加回',
       '四项股份计划并行，2025 年授出可发行 1.88 亿股新股；经调整净利润将激励费用加回',
       'Phase 4.3：依据 F061—F067 的年度报告原文改写标题、analysis 与 counter',
       '小米集团 2025 年年度报告（01810.HK-S007）', '已读原文', 21, now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米集团 管理激励条目改写');

-- 9.6 产业链挂接
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT DATE '2026-12-13', '产业链节点 ' || v.vc_id || ' 补挂本环节量化依据',
       'vi_lnk_value_chain_quant_basis value_chain_id ' || v.vc_id,
       v.old_links, v.new_links,
       'Phase 4.3：本环节经营规模已有指标但未挂接量化依据',
       v.basis, '指标均为库内已有 vi_metric_base；未新建指标、未写入数值', v.company_id, now(), now()
FROM (VALUES
 (748, 11, '已挂 01698.HK-D001、D006、D011、D016、D038、T001、T003',
        '增挂 01698.HK-D003 会员（订阅）收入、01698.HK-D009 在线音乐付费用户、01698.HK-D010 单个付费用户月均收入（ARPPU）',
        '在线音乐订阅业务的规模与单用户价值指标'),
 (749, 21, '已挂 01810.HK-D002、D004、D005、D008、D012、T005',
        '增挂 01810.HK-D009 智能手机毛利率、01810.HK-D015 智能手机 ASP、01810.HK-D023 全球月活跃用户',
        '手机×AIoT 环节的量、价、毛利率指标'),
 (751, 21, '已挂 01810.HK-D013 研发开支',
        '增挂 01810.HK-D032 其他相关业务收入、01810.HK-D018 汽车及 AI 分部经营损益、01810.HK-D060 其他相关业务毛利率',
        '大模型／自研芯片／具身智能归入其他相关业务与汽车及 AI 分部')
) AS v(vc_id, company_id, old_links, new_links, basis)
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = v.company_id AND l.title = '产业链节点 ' || v.vc_id || ' 补挂本环节量化依据');

-- ============================================================
-- 十、验收
-- ============================================================

\echo '=== V1 新增来源（应为 6 行）==='
SELECT code, title, publish_date, verify_status FROM vi_source_base WHERE code IN ('01810.HK-S041','01810.HK-S042','01810.HK-S043','01810.HK-S044','01810.HK-S045','01810.HK-S046') ORDER BY code;

\echo '=== V2 来源更新 ==='
SELECT code, publish_date, url FROM vi_source_base WHERE code IN ('01698.HK-S054','01810.HK-S007');

\echo '=== V3 新增事实（应为 14 行）==='
SELECT code, title, occurred_at, verify_status, source_id IS NOT NULL AS has_source FROM vi_fact_base WHERE code IN ('01698.HK-F035','01698.HK-F036','01698.HK-F037','01698.HK-F038','01810.HK-F058','01810.HK-F059','01810.HK-F060','01810.HK-F061','01810.HK-F062','01810.HK-F063','01810.HK-F064','01810.HK-F065','01810.HK-F066','01810.HK-F067') ORDER BY code;

\echo '=== V4 治理 qual_basis（14 应为 4 条、18 应为 9 条）==='
SELECT l.governance_id, count(*) FROM vi_lnk_governance_qual_basis l JOIN vi_fact_base f ON f.id = l.fact_id WHERE l.governance_id IN (14,18) GROUP BY l.governance_id ORDER BY l.governance_id;

\echo '=== V5 实体 qual_basis（320/321/323 各 2 条）==='
SELECT l.entity_id, count(*) FROM vi_lnk_entity_qual_basis l WHERE l.entity_id IN (320,321,323) GROUP BY l.entity_id ORDER BY l.entity_id;

\echo '=== V6 F020 不应再含 4,539（应为 0 行）==='
SELECT code FROM vi_fact_base WHERE code = '600900.SH-F020' AND (statement LIKE '%4,539%' OR notes LIKE '%4,539%');

\echo '=== V7 key_metrics 行格式不符合「指标名（期次）：数值+单位」的残留（应为 0 行）==='
SELECT e.id, e.name, l.line
FROM vi_entity_base e
CROSS JOIN LATERAL unnest(string_to_array(coalesce(e.key_metrics,''), E'\n')) AS l(line)
WHERE e.id IN (308,309,310,312,313,314,291,292,293,294,295,296,297,298,300,402,406,315,316,317,318,319,320,321,322,323)
  AND btrim(l.line) <> ''
  AND l.line !~ '^[^：]+（[^）]+）：';

\echo '=== V8 key_metrics 引用的事实或来源编号不存在（应为 0 行）==='
WITH cited AS (
  SELECT e.id, (regexp_matches(coalesce(e.key_metrics,''), '[0-9]{6}\.[A-Z]{2}-[FSTD][0-9]{3}|[0-9]{5}\.HK-[FSTD][0-9]{3}|GLOBAL-[FSTD][0-9]{3}', 'g'))[1] AS code
  FROM vi_entity_base e
  WHERE e.id IN (308,309,310,312,313,314,291,292,293,294,295,296,297,298,300,402,406,315,316,317,318,319,320,321,322,323)
)
SELECT c.id, c.code FROM cited c
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = c.code)
  AND NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = c.code)
  AND NOT EXISTS (SELECT 1 FROM vi_metric_base m WHERE m.code = c.code);

\echo '=== V9 产业链 quant_basis（748 应 10 条、749 应 9 条、751 应 4 条）==='
SELECT value_chain_id, count(*) FROM vi_lnk_value_chain_quant_basis WHERE value_chain_id IN (748,749,751) GROUP BY value_chain_id ORDER BY value_chain_id;

\echo '=== V10 本次变更日志条数（应为 50）==='
SELECT count(*) FROM vi_change_log_base
WHERE change_date = DATE '2026-12-13'
  AND (title LIKE '新增事实 %' OR title LIKE '同业 key_metrics 重写：%' OR title IN (
    '小米 新增来源 S041—S046（比亚迪与赛力斯产销快报、理想一季度业绩、比亚迪中期业绩、赛力斯半年报与中期业绩）',
    '腾讯音乐 来源 S054 补记 SEC 申报日与已读页码',
    '小米 来源 S007 改为年报 PDF 直链并补记已读页码',
    '长江电力 F020 删除雅砻江水电利用小时数字',
    '小米 F041 比亚迪与赛力斯毛利率改挂定期报告原文并加注口径',
    '腾讯音乐 管理激励条目改写',
    '小米集团 管理激励条目改写',
    '产业链节点 748 补挂本环节量化依据',
    '产业链节点 749 补挂本环节量化依据',
    '产业链节点 751 补挂本环节量化依据'));

COMMIT;
