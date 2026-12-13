-- 2026-12-12 按用户决定「更严口径：卖方汇编／非公开纪要也不算出处」清理五家公司事实（v2）
--
-- 口径边界（本轮执行）：
--   不算出处：卖方研究产出（研报、点评、一致预期、目标价、市销率／PE 测算、卖方观点、
--             券商组织的专家与产业链纪要）与非公开纪要（券商策略会纪要、业绩交流会问答汇总、
--             专家交流纪要、闭门会纪要）。
--   算出处：公开一手资料（公司财报／公告／官网／官微、监管文件、政府与协会公开文件、
--           公开媒体报道、公开业绩说明会与业绩电话会问答、Wind／行情等可复算数据源）。
--   汇编类来源行若内容已按公开一手资料核对（数值已核对／已抽样核对）则保留。
--
-- 处理方式：
--   整行删除：陈述全部内容依赖上述「不算出处」的来源，或无任何可核公开出处，共 20 行。
--             vi_lnk_*_qual_basis 七张表对 vi_fact_base(id) 为 ON DELETE CASCADE，
--             整行删除连带删除依据链接合计 85 条，逐条链接数记录在变更日志 verification 列。
--   陈述改写：删除卖方／非公开成分，保留可溯源到公开来源的内容；必要时改挂已登记或本轮新增的公开来源行。
--   状态：剩余内容可追溯到已登记公开来源行 → 已核验；仅媒体转述或公开出处未登记 → 待核验。
-- 每条被删除的原文完整保存在 vi_change_log_base.old_value；整行删除与级联链接可由迁移前备份恢复。
--
-- v2 修正（相对 v1 草稿）：
--   1. 18 条改写与 2 条整行删除的守卫改按库内真实原文重写（v1 守卫取自上一轮拟改写稿，未命中）。
--   2. 2567（F010）「261.17 亿元」笔误更正为 262.17 亿元（SEC 6-K 原文 26,217 RMB million）。
--   3. 1698（F017）总股本由 28.54 亿股更正为 27.95 亿股（2025 年度分红预案基数 2,794,535,119 股，
--      与 2026 年半年度每股净资产 11.2829 元交叉验证），PE(TTM) 由 11.0 倍更正为 10.8 倍。
--   4. 1827（F019）删除未获公开报道印证的「较燃煤基准价下浮 17.8%」。
--   5. 2568（F011）、2584（F023）由「改写」改为「整行删除」：第三方监测与中金估算本轮均无法取得可核公开出处。
--   6. 1895（F052）改写：区分融资额与估值，并补入每经 2026-07-29 报道的 G 轮投前估值。

BEGIN;

-- =====================================================================
-- 一、新增公开来源行（10 条，供下列改写引用）
-- =====================================================================

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '01698.HK-S080', '腾讯音乐 2026 年上半年简明合并中期财务报表（SEC 6-K 附件）', '腾讯音乐娱乐集团（美国证监会 EDGAR）', DATE '2026-09-01',
       'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm',
       '已读原文', '财报',
       '上市股权投资账面价值 2025-12-31 为 262.17 亿元、2026-06-30 为 191.31 亿元，主要为 Spotify 与环球音乐 UMG；附注：截至 2024-12-31 公司持有腾讯牵头财团 10% 权益，该财团持有 UMG 20% 权益。',
       '2026-12-12 登记，用于 F010 的公开出处。原文为英文，摘录已逐项核对。', 11
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '01698.HK-S080');

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '01698.HK-S081', 'Deezer 官方披露：AI 生成音乐的上传占比、播放占比与版税结算', 'Deezer（官方新闻室）', DATE '2026-07-22',
       'https://newsroom-deezer.com/2026/07/ai-music-exceeds-50-percent-daily-uploads-deezer/',
       '已读原文', '行业资料',
       '2026 年 4 月约 44% 的日上传曲目为纯 AI 生成，7 月超过 50%；播放占比 1%—3%；被认定为欺诈的播放不计入版税。',
       '2026-12-12 登记，用于 F028。2026-04 新闻稿：https://newsroom-deezer.com/fr/2026/04/musique-generee-ia-nouveaux-titres-deezer/', 11
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '01698.HK-S081');

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '600900.SH-S034', '长江电力 2026 年半年度业绩说明会（2026-09-03）关于扩机增容的公司口径', '长江电力（每日经济新闻、湖北省人民政府门户网站转述）', DATE '2026-09-03',
       'http://www.nbd.com.cn/articles/2026-09-03/4571579.html',
       '已抽样核对', '业绩交流',
       '向家坝扩机 80 万千瓦、葛洲坝扩机 144 万千瓦，合计 224 万千瓦；公司称正按程序推进，一旦项目被正式纳入国家级水电专项规划并下发，将立即启动可研报告审批等后续程序。',
       '2026-12-12 登记，用于 F017。湖北省人民政府门户网站 2026-12-10 转述一致：https://www.hubei.gov.cn/zhuanti/2026zt/srjc/wdly/qjsn/sdbd/202612/t20261210_6144465.shtml', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '600900.SH-S034');

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '600900.SH-S035', '2026 年度电力长协成交结果公开报道（广东、江苏）', '中国能源新闻网、证券时报', DATE '2026-02-12',
       'https://www.cpnn.com.cn/news/baogao2023/202602/t20260212_1867116_wap.html',
       '已抽样核对', '行业资料',
       '广东 2026 年年度交易成交均价 372.14 厘/千瓦时，同比下降 19.72 厘/千瓦时，长协电价触及价格下限；江苏年度交易加权均价 344.19 元/兆瓦时，同比下降 68.26 元/兆瓦时。证券时报另载江苏 2026 年 1 月集中竞价均价 324.71 元/兆瓦时、较基准价下浮 17%，与年度长协口径不同。',
       '2026-12-12 登记，用于 F019。证券时报：https://stcn.com/article/detail/3563108.html', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '600900.SH-S035');

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '600900.SH-S036', '雅鲁藏布江下游水电工程开工（新华社稿）与装机规模媒体转述', '中国政府网（新华社）、36 氪、新浪财经', DATE '2025-07-19',
       'http://english.www.gov.cn/news/202507/19/content_WS687b6a8ac6d0868f4e8f4486.html',
       '已读原文', '行业资料',
       '建设 5 座梯级电站、总投资约 1.2 万亿元、电力以外送消纳为主，中国雅江集团有限公司成立；装机 6000 万千瓦以上、年发电约 3,000 亿千瓦时为媒体转述，未见于官方稿。',
       '2026-12-12 登记，用于 F021 改挂公开出处。媒体转述：https://36kr.com/p/3904840451703936 ；https://finance.sina.com.cn/jjxw/2025-07-25/doc-infhsfmv1918267.shtml', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '600900.SH-S036');

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '600900.SH-S037', '长江电力收盘价：腾讯 K 线收盘价（不复权）（2025—2026 年历史数据）', '腾讯证券行情接口', NULL,
       'https://web.ifzq.gtimg.cn/appstock/app/kline/kline?param=sh600900,day',
       '数值已核对', '行情',
       '2026-08-31 收盘 28.09 元（接口复核一致）。',
       '2026-12-12 登记，用于 F023 自算估值。口径与 002078.SZ-S025 一致。', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '600900.SH-S037');

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '002078.SZ-S036', '生态环境部《关于做好 2026 年全国碳排放权交易市场有关工作的通知》', '生态环境部', DATE '2026-02-09',
       'https://www.mee.gov.cn/xxgk2018/xxgk/xxgk06/202602/t20260209_1143900.html',
       '已抽样核对', '监管文件',
       '全国碳排放权交易市场重点排放单位范围为发电、钢铁、水泥、铝冶炼行业；石化、化工、建材（平板玻璃）、有色（铜冶炼）、造纸、民航行业中年度温室气体排放量达到 2.6 万吨二氧化碳当量（综合能源消费量约 1 万吨标准煤）的单位，纳入年度温室气体排放报告管理工作范围，各地组织对此类企业 2025 年度排放报告进行核实。',
       '2026-12-12 登记，用于 F020。《全国碳市场发展报告（2026）》：https://www.mee.gov.cn/ywgz/ydqhbh/wsqtkz/202609/W020260920730894576289.pdf ；全国碳市场信息网：https://www.cets.org.cn/zjsj/7414.jhtml', 2
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '002078.SZ-S036');

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '002078.SZ-S037', '包装纸行业迎新一轮集中提价（引卓创资讯）', '证券日报（证券时报网转载）', DATE '2026-06-16',
       'https://www.stcn.com/article/detail/3963050.html',
       '已抽样核对', '行业资料',
       '自 4 月中下旬以来包装纸行业迎来又一轮价格上涨；6 月 9—15 日多家纸企提价 30—50 元/吨；卓创资讯 6 月 12 日报价箱板纸 3,735.2 元/吨、瓦楞纸 3,028.75 元/吨，周环比分别上涨 35.4 元/吨和 48.12 元/吨。',
       '2026-12-12 登记，用于 F022。', 2
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '002078.SZ-S037');

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '01810.HK-S034', '月之暗面（Kimi）融资轮次与估值媒体报道', '每日经济新闻、澎湃新闻', DATE '2026-07-29',
       'https://m.nbd.com.cn/articles/2026-07-29/4525980.html',
       '已抽样核对', '行业资料',
       '2025 年 12 月 C 轮融资 5 亿美元、投后估值 43 亿美元；2026 年 2 月融资超 7 亿美元、估值 100 亿美元；5 月融资 20 亿美元、估值 200 亿美元；7 月 F 轮融资超 35 亿美元、投后估值 350 亿美元；原定 8 月开始的 G 轮（Pre-IPO 轮）已提前启动，投前估值升至 500 亿美元；公司已向投资人发送上市议案，预计最快 6 个月内完成港股上市。',
       '2026-12-12 登记，用于 F052 改挂公开出处。澎湃新闻融资表：https://m.thepaper.cn/newsDetail_forward_34216303 ；媒体对 2 月、5 月两轮的轮次名称与库内记法不一致（媒体称 D 轮、E 轮，库内记为 C+ 轮、D 轮）。', 21
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '01810.HK-S034');

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '01810.HK-S035', '阶跃星辰融资轮次媒体报道（2026-01 B+ 轮、2026-05 Pre-IPO 轮）', '证券时报、上海证券报、36 氪、新浪财经', DATE '2026-09-18',
       'https://stcn.com/article/detail/3899768.html',
       '已抽样核对', '行业资料',
       '2026 年 1 月 B+ 轮超 50 亿元；5 月 Pre-IPO 轮近 25 亿美元，中兴通讯、华勤技术、腾讯投资等参投，投后约 120 亿美元；2025 年收入近 5 亿元。',
       '2026-12-12 登记，用于 F053 改挂公开出处。上海证券报：http://www.cnstock.com/commonDetail/721276 ；36 氪：https://36kr.com/p/3899679726683785 ；新浪财经：https://cj.sina.com.cn/articles/view/5170894003/1343594b3019019ud7', 21
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '01810.HK-S035');

-- =====================================================================
-- 二、长江电力（company_id 1）
-- =====================================================================

-- F013：成本结构改按库内三大报表重述，删除卖方占比与推断句
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1821 AND statement LIKE '%大坝与机组折旧约 38.6%%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2024 年营业总成本 502.69 亿元，其中营业成本 345.28 亿元、财务费用 111.31 亿元（22.1%）、税金及附加 19.68 亿元（3.9%）、管理费用 15.62 亿元、研发费用 8.91 亿元、销售费用 1.88 亿元；2024 年营业收入 844.92 亿元、同比 +8.1%（2023 年 781.44 亿元）。2024 年末带息负债 2,971.09 亿元（短期借款 696.92＋一年内到期非流动负债 468.60＋长期借款 1,588.16＋应付债券 217.41）。',
      title = '成本结构与带息负债（2024 年）',
      source_id = 1,
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除卖方占比（「大坝与机组折旧约 38.6%」「其他成本约 32%，大部分刚性」）与推断句「约八成成本不随收入变化，经营杠杆高」及 2022 年弹性举例（卖方口径，且 2022 年营收同比与库内报表不符）；改按库内三大报表（数值已核对，源头为 2025 年年度报告）重述，改挂 S001，状态转已核验。折旧摊销未在库内利润表单列，故不列其金额与占比。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F013 按严格口径改写为报表口径成本结构',
       'vi_fact_base id 1821 / 600900.SH-F013 statement、title、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处；研究推导不是事实',
       'S001 2025 年年度报告（已读原文）；库内三大报表（数值已核对）',
       '删除卖方占比与推断句后，剩余内容全部可追溯到库内报表，状态转已核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F013 按严格口径改写为报表口径成本结构');

-- F014：删除卖方税率测算，状态转已核验
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1822 AND statement LIKE '%卖方测算乌东德 2026 年%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2025 年年报：本公司及所属子公司 25%；三峡金沙江川云水电（溪洛渡、向家坝）按西部大开发 15%（执行至 2030 年）；三峡金沙江云川水电（乌东德、白鹤滩）属公共基础设施项目"三免三减半"，叠加西部大开发，报告期减半按 7.5%；秘鲁公司 29.5%。',
      title = '各公司所得税率',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「卖方测算乌东德 2026 年、白鹤滩 2027 年退出"三免三减半"，此后按 15%」（卖方测算，不算出处）；剩余内容全部为 2025 年年报税率，状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F014 删除卖方税率测算并转已核验',
       'vi_fact_base id 1822 / 600900.SH-F014 statement、title、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S001 2025 年年度报告（已读原文）',
       '删除卖方测算后剩余内容为年报税率，状态转已核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F014 删除卖方税率测算并转已核验');

-- F015：折旧到期时间表为推算＋卖方纪要，改写为累计折旧规模
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1823 AND statement LIKE '%左岸 1—14 号 2003—2005 年投产%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '固定资产累计折旧：2022 年末 1,515.63 亿元、2023 年末 1,708.40 亿元、2024 年末 1,906.43 亿元、2025 年末 2,098.02 亿元（2024 年增加 198.03 亿元、2025 年增加 191.59 亿元）。',
      title = '固定资产累计折旧规模',
      source_id = 1,
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除三峡 32 台机组折旧到期时间表（按 18 年折旧年限推算，属研究推导）与「卖方纪要：2026—2031 年三峡机组每年仍有约 15 亿元以上的折旧额度到期」（卖方纪要）；改按库内资产负债表累计折旧序列重述，改挂 S001，状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F015 按严格口径改写为累计折旧规模',
       'vi_fact_base id 1823 / 600900.SH-F015 statement、title、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处；研究推导不是事实',
       'S001 2025 年年度报告（已读原文）；库内资产负债表累计折旧序列（数值已核对）',
       '删除推算时间表与卖方纪要后，剩余内容为库内报表序列，状态转已核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F015 按严格口径改写为累计折旧规模');

-- F017：删除卖方容量调整分项与推断句，改挂业绩说明会公开转述
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1825 AND statement LIKE '%2024 年卖方口径%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '向家坝扩机 80 万千瓦、葛洲坝扩机 144 万千瓦，合计 224 万千瓦（公司 2026-09-03 半年度业绩说明会口径，2026-12-10 湖北省人民政府门户网站转述一致）；公司称正按程序推进，一旦项目被正式纳入国家级水电专项规划并下发，将立即启动可研报告审批等后续程序。2025 年年报：公司已正式向川滇两省报送溪洛渡、向家坝电站容量调整申请报告；2026 年"提质增效重回报"行动方案提出持续推进溪洛渡、向家坝电站容量调整核准。',
      source_id = (SELECT s.id FROM vi_source_base s WHERE s.code = '600900.SH-S034'),
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「向家坝 40 万千瓦、溪洛渡 126 万千瓦为 2024 年卖方口径」「葛洲坝 47.5 万千瓦已于 2022 年底完成」（无公开出处）与推断句「扩机只需新增水轮机与发电机，不用重建大坝、厂房与线路，边际成本低」；保留公司口径 224 万千瓦与年报印证，改挂 S034（业绩说明会公开转述），状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F017 按严格口径删除卖方容量分项与推断句',
       'vi_fact_base id 1825 / 600900.SH-F017 statement、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处；研究推导不是事实',
       'S034 2026 年半年度业绩说明会公开转述；S001 2025 年年度报告',
       '删除卖方分项与推断句后，剩余内容为公司口径与年报印证，状态转已核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F017 按严格口径删除卖方容量分项与推断句');

-- F018：删除卖方纪要表述，状态转已核验
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1826 AND statement LIKE '%卖方纪要称枯水年份%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '投资收益 2020 年以来在 40.5—54.3 亿元区间，相对稳定；2025 年 49.59 亿元，约占归母净利润的七分之一（14.4%）。以权益法为主（46.16 亿元），现金分红约一半（收到现金分红约 26 亿元）。参股对象主要是受电区域的综合能源平台与长江上游流域的水电企业（如国投电力、川投能源）。2025 年四季度有约 10 亿元非经常性收益（南网数字上市相关）。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「卖方纪要称枯水年份可选择性兑现以平滑利润」；剩余内容由 2025 年年报与库内三大报表（S016／S026）支撑，状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F018 删除卖方纪要表述并转已核验',
       'vi_fact_base id 1826 / 600900.SH-F018 statement、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S001 2025 年年度报告；S016／S026 库内三大报表',
       '删除卖方纪要表述后剩余内容由年报与库内报表支撑，状态转已核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F018 删除卖方纪要表述并转已核验');

-- F019：改写为有公开报道印证的长协电价
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1827 AND statement LIKE '%华泰（2026-08）%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2026 年年度长协：广东年度交易成交均价 372.14 厘/千瓦时，同比下降 19.72 厘/千瓦时，长协电价触及价格下限；江苏年度交易加权均价 344.19 元/兆瓦时，同比下降 68.26 元/兆瓦时（中国能源新闻网 2026-02-12）。证券时报另载江苏 2026 年 1 月集中竞价均价 324.71 元/兆瓦时、较基准价下浮 17%，与年度长协口径不同。',
      source_id = (SELECT s.id FROM vi_source_base s WHERE s.code = '600900.SH-S035'),
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「浙江 344.85 元/兆瓦时，同比 −67.54，较燃煤基准价下浮 17.0%」与「华泰（2026-08）：云川、川云公司 2026 年上半年平均电价同比基本平稳」——卖方口径，公开报道中无浙江数据；另删除「较燃煤基准价下浮 17.8%、12.0%」（卖方测算，公开报道未见该百分比）。保留有公开报道印证的广东与江苏，改挂 S035，状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F019 按严格口径改写为公开报道印证的长协电价',
       'vi_fact_base id 1827 / 600900.SH-F019 statement、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S035 中国能源新闻网 2026-02-12、证券时报',
       '删除无公开出处的浙江数据与卖方口径后，剩余内容有公开报道印证，状态转已核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F019 按严格口径改写为公开报道印证的长协电价');

-- F021：改挂公开来源（陈述不变）
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1829 AND statement LIKE '%装机 6000 万千瓦以上%'
), upd AS (
  UPDATE vi_fact_base f
  SET source_id = (SELECT s.id FROM vi_source_base s WHERE s.code = '600900.SH-S036'),
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径改挂公开出处：原挂 S019（卖方汇编，不算出处），现挂 S036（中国政府网新华社稿与 36 氪、新浪财经转述）；陈述内容未改，装机与年发电量仍为媒体转述、未见于官方稿，维持待核验。' END,
      verify_status = '待核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F021 改挂公开来源 S036',
       'vi_fact_base id 1829 / 600900.SH-F021 source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S036 中国政府网（新华社）2025-07-19 及媒体转述',
       '陈述内容未改，仅改挂公开出处；装机与年发电量维持待核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F021 改挂公开来源 S036');

-- F023：改写为自算静态估值
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1831 AND statement LIKE '%卖方 2026 年 4—8 月%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2026-08-31 收盘 28.09 元（腾讯 K 线复核一致）：按 2025 年归属于母公司所有者的净利润 345.03 亿元、总股本 244.68 亿股计，每股收益 1.4101 元，静态市盈率 19.9 倍；按 2025 年度每股股息 1.00 元计，股息率 3.56%。',
      title = '静态市盈率与股息率（自算）',
      source_id = (SELECT s.id FROM vi_source_base s WHERE s.code = '600900.SH-S037'),
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「卖方 2026 年 4—8 月：2026 年 PE 约 18—19 倍、股息率约 3.6%—3.7%」「华泰预计 2026 年股息率 3.71%」与「产业公众号引 Wind：PE 18.9 倍，近十年区间 14—29 倍；股价从 2025 年 7 月 29.5 元跌到约 26 元，同期跑输大盘约 30 个百分点」——卖方与公众号口径，不算出处；保留自算口径，改挂 S037（腾讯 K 线收盘价，2026-08-31 收盘 28.09 元已复核），归母净利润出自库内三大报表、每股股息出自库内 600900.SH-D022（2025 年 1.00 元），状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F023 按严格口径改写为自算静态估值',
       'vi_fact_base id 1831 / 600900.SH-F023 statement、title、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S037 腾讯 K 线收盘价（数值已核对）；库内三大报表与 600900.SH-D022 每股股息',
       '收盘价已按行情接口复核，归母净利润与每股股息出自库内报表与指标，状态转已核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F023 按严格口径改写为自算静态估值');

-- =====================================================================
-- 三、太阳纸业（company_id 2）
-- =====================================================================

-- F002：整行删除（业绩交流会纪要）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1681 AND statement LIKE '%双胶纸约 100 万吨%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 F002 整行删除（业绩交流会纪要）',
       'vi_fact_base id 1681 / 002078.SZ-F002 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '002078.SZ-S013 2026 年半年报业绩交流会纪要（非公开纪要）',
       '级联删除依据链接 4 条', 2
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 F002 整行删除（业绩交流会纪要）');

-- F004：整行删除（业绩交流会纪要）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1684 AND statement LIKE '%兖州 29 号机%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 F004 整行删除（业绩交流会纪要）',
       'vi_fact_base id 1684 / 002078.SZ-F004 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '002078.SZ-S013 2026 年半年报业绩交流会纪要（非公开纪要）',
       '级联删除依据链接 3 条', 2
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 F004 整行删除（业绩交流会纪要）');

-- F016：整行删除（卖方一致预期）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1697 AND statement LIKE '%13 家中报点评%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 F016 整行删除（卖方一致预期）',
       'vi_fact_base id 1697 / 002078.SZ-F016 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '002078.SZ-S018 卖方一致预期汇编',
       '级联删除依据链接 3 条', 2
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 F016 整行删除（卖方一致预期）');

-- F018：整行删除（业绩交流会纪要）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1699 AND statement LIKE '%PM47 车速快%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 F018 整行删除（业绩交流会纪要）',
       'vi_fact_base id 1699 / 002078.SZ-F018 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '002078.SZ-S013 2026 年半年报业绩交流会纪要（非公开纪要）',
       '级联删除依据链接 10 条', 2
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 F018 整行删除（业绩交流会纪要）');

-- F006：改写为半年报资本开支实际发生额
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1686 AND statement LIKE '%首席观点（2026-07）%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2026 年上半年购建固定资产、无形资产和其他长期资产支付的现金 39.89 亿元，上年同期 47.26 亿元（同比 −15.6%）。',
      title = '资本开支实际发生额（2026 年上半年）',
      source_id = 802,
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除各场电话会与首席观点的资本开支指引（长江「今明两年约 50—60 亿元」、申万「2026、2027 年投资强度与 2025 年相当」、浙商「明年与今年差不多」、首席观点「未来 2—3 年维持 50—60 亿元」）——均为业绩交流会纪要（非公开），且口径互相不一致；保留半年报实际发生额，改挂 S008（2026 年半年度报告，已读原文），状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 F006 按严格口径改写为半年报资本开支',
       'vi_fact_base id 1686 / 002078.SZ-F006 statement、title、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S008 2026 年半年度报告（已读原文）',
       '删除非公开指引后剩余内容为半年报实际发生额，状态转已核验', 2
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 F006 按严格口径改写为半年报资本开支');

-- F007：改写为年报分配方案
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1687 AND statement LIKE '%2027 年下半年或更晚%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2024 年度每 10 股派 3 元；2025 年前三季度每 10 股派 1 元；2025 年度利润分配预案每 10 股派 2 元（2026-04-09 董事会审议通过，现金分红总额 558,907,023.80 元，以 2,794,535,119 股为基数）。',
      title = '分红方案与节奏',
      source_id = 795,
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除管理层对分红政策的展望（「今明两年分红比例与每年两次的节奏不变」「到 2027 年下半年或更晚再评估是否调整」「长期看若无大的投资，盈利将主要用于降低资产负债率、回购或分红」）——出自业绩交流会纪要（非公开）；保留年报可查的分配方案，改挂 S001（2025 年年度报告，已读原文），状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 F007 按严格口径改写为年报分配方案',
       'vi_fact_base id 1687 / 002078.SZ-F007 statement、title、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S001 2025 年年度报告（已读原文）',
       '删除非公开展望后剩余内容为年报分配方案，状态转已核验', 2
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 F007 按严格口径改写为年报分配方案');

-- F012：改写为官网老挝基地口径
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1693 AND statement LIKE '%年采伐 6—7 千公顷%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '公司官网"老挝基地"介绍：每年新增种植 1—1.2 万公顷；老挝基地林地种植面积已达 6 万公顷、轮伐面积约 5 万公顷。',
      title = '老挝基地林地规模',
      source_id = 1387,
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「年采伐 6—7 千公顷」「自有木片约 35 万吨/年，满足老挝溶解浆线约 30% 木片需求」「新项目最早 2027 年下半年开始规划，林地届时接近或超过 10 万公顷」——均为业绩交流会纪要（非公开）；保留官网口径，改挂 S027（公司官网老挝基地介绍，已抽样核对），状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 F012 按严格口径改写为官网老挝基地口径',
       'vi_fact_base id 1693 / 002078.SZ-F012 statement、title、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S027 公司官网老挝基地介绍（已抽样核对）',
       '删除纪要口径后剩余内容为官网口径，状态转已核验', 2
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 F012 按严格口径改写为官网老挝基地口径');

-- F017：改写为自算 PE(TTM) 与 PB
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1698 AND statement LIKE '%低估值是周期底部的定价%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2026-10-21 收盘 13.18 元；TTM 归母净利润 34.22 亿元（2025 年 32.51 − 2025H1 17.80 + 2026H1 19.51）、总股本 27.95 亿股，TTM 每股收益 1.224 元，PE(TTM) 10.8 倍；按 2026 年半年度每股净资产 11.2829 元，PB 1.17 倍。',
      title = 'PE(TTM) 与 PB（自算）',
      source_id = 929,
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「长江证券：2026-08-27 PB 1.3 倍处于近 10 年 13% 分位」（卖方口径）与判断句「低估值是周期底部的定价，不等于便宜」；保留自算口径，改挂 S025（腾讯 K 线收盘价，数值已核对），状态转已核验。同时更正上一轮自算的总股本：28.54 亿股有误，按 2025 年度分红预案基数 2,794,535,119 股与 2026 年半年度每股净资产 11.2829 元交叉验证为 27.95 亿股，PE(TTM) 由 11.0 倍更正为 10.8 倍。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 F017 按严格口径改写为自算 PE(TTM) 与 PB',
       'vi_fact_base id 1698 / 002078.SZ-F017 statement、title、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处；研究推导不是事实',
       'S025 腾讯 K 线收盘价（数值已核对）；库内三大报表与定期报告',
       '删除卖方分位与判断句后剩余内容为自算口径，状态转已核验；总股本与 PE(TTM) 已更正', 2
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 F017 按严格口径改写为自算 PE(TTM) 与 PB');

-- F020：改写为生态环境部文件口径
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1701 AND statement LIKE '%碳价可能过百%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '生态环境部《关于做好 2026 年全国碳排放权交易市场有关工作的通知》（2026-02-09）：全国碳排放权交易市场重点排放单位范围为发电、钢铁、水泥、铝冶炼行业；造纸行业企业中年度温室气体排放量达到 2.6 万吨二氧化碳当量（综合能源消费量约 1 万吨标准煤）的单位，纳入 2026 年度温室气体排放报告管理工作范围，各地组织对此类企业 2025 年度排放报告进行核实。',
      title = '造纸行业碳排放报告管理范围',
      source_id = (SELECT s.id FROM vi_source_base s WHERE s.code = '002078.SZ-S036'),
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「管理层：造纸今年纳入碳考核、明年首次履约，碳价可能过百，落后产能出清；各地新项目审批趋严」与「卖方：文化纸 2027 年起暂无明确新增产能」——前者为业绩交流会纪要（非公开），后者为卖方口径；改按生态环境部通知原文重述，改挂 S036（监管文件，已抽样核对），状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 F020 按严格口径改写为生态环境部文件口径',
       'vi_fact_base id 1701 / 002078.SZ-F020 statement、title、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S036 生态环境部《关于做好 2026 年全国碳排放权交易市场有关工作的通知》（已抽样核对）',
       '删除纪要与卖方口径后剩余内容为监管文件原文，状态转已核验', 2
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 F020 按严格口径改写为生态环境部文件口径');

-- F022：改写为公开报道的包装纸提价
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1704 AND statement LIKE '%岗底斯同业对比%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2026 年 4 月中下旬以来包装纸行业新一轮价格上涨：6 月 9—15 日多家纸企提价 30—50 元/吨；卓创资讯 6 月 12 日报价箱板纸 3,735.2 元/吨、瓦楞纸 3,028.75 元/吨，周环比分别上涨 35.4 元/吨和 48.12 元/吨（证券日报，证券时报网 2026-06-16 转载）。',
      title = '包装纸提价',
      source_id = (SELECT s.id FROM vi_source_base s WHERE s.code = '002078.SZ-S037'),
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除全部份额数据（箱板纸、双胶纸、铜版纸、溶解浆、特种纸 CR 与龙头份额）、巴西 Bracell 转产与「APP、亚太森博相继发文化纸涨价函」——均出自岗底斯同业对比汇编（S023，非公开，第三方数据来源未标注）；保留公开报道口径，改挂 S037，状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 F022 按严格口径改写为公开报道的包装纸提价',
       'vi_fact_base id 1704 / 002078.SZ-F022 statement、title、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S037 证券日报（证券时报网 2026-06-16 转载，引卓创资讯，已抽样核对）',
       '删除非公开份额数据后剩余内容为公开报道口径，状态转已核验', 2
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 F022 按严格口径改写为公开报道的包装纸提价');

-- =====================================================================
-- 四、中国建筑（company_id 7）
-- =====================================================================

-- F006：改写为年报减值损失构成，删除董办纪要表述
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1781 AND statement LIKE '%专项里风险房企%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2025 年信用减值损失 186.55 亿元、资产减值损失 72.10 亿元（存货跌价 45.01、合同资产 21.45、无形资产 1.15、其他 4.49），合计 258.65 亿元，与公司 2025 年度计提资产减值准备公告的 258.7 亿元一致。',
      source_id = 865,
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除公司董办（2026-07）关于正常账龄与专项计提拆分、风险房企占比、地产存货与 PPP/BT 存货减值苗头的全部表述——出自券商策略会纪要（非公开）；改按 2025 年年报附注的信用减值损失与资产减值损失构成重述，改挂 S001（已读原文），状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 F006 按严格口径改写为年报减值损失构成',
       'vi_fact_base id 1781 / 601668.SH-F006 statement、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S001 2025 年年度报告附注（已读原文）；S031 2025 年度计提资产减值准备公告（已抽样核对）',
       '删除非公开纪要表述后剩余内容为年报附注数据，状态转已核验', 7
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 F006 按严格口径改写为年报减值损失构成');

-- F020：删除董办体感表述，保留年报目标与半年报经营数据
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1795 AND statement LIKE '%仍在艰难摸底%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2025 年年报：力争 2026 年实现新签合同额 4.6 万亿元、营业收入 2.1 万亿元（2025 年新签合同额 4.55 万亿元、营业收入 2.08 万亿元）。2026 年上半年新签合同额 24,647 亿元、同比 −1.5%；营业收入 9,758.37 亿元、同比 −12.0%（2025 年上半年经重述 11,083.07 亿元）；归属于上市公司股东的净利润 230.0 亿元、同比 −24.3%。',
      title = '2026 年目标与上半年经营',
      source_id = 865,
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除公司董办（2026-07）「仍在艰难摸底……子企业经营未出现显著好转，订单景气值未高涨，全年利润预期承压，业绩可能前低后高」——出自券商策略会纪要（非公开）；保留年报目标与半年报经营数据，改挂 S001（2025 年年度报告，已读原文），状态转已核验。半年报营业收入比较数采用调整后 11,083.07 亿元（调整前 11,084.22 亿元），同比 −12.0% 为半年报披露值。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 F020 按严格口径改写为年报目标与上半年经营',
       'vi_fact_base id 1795 / 601668.SH-F020 statement、title、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S001 2025 年年度报告（已读原文）；2026 年半年度报告',
       '删除非公开体感表述后剩余内容为年报目标与半年报数据，状态转已核验', 7
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 F020 按严格口径改写为年报目标与上半年经营');

-- F021：整行删除（卖方一致预期与预测）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1796 AND statement LIKE '%同花顺，14 家%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 F021 整行删除（卖方一致预期与预测）',
       'vi_fact_base id 1796 / 601668.SH-F021 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '601668.SH-S045 一致预期数据；S044 中泰证券中报点评（卖方研究产出）',
       '级联删除依据链接 1 条', 7
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 F021 整行删除（卖方一致预期与预测）');

-- F028：整行删除（券商策略会纪要）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1804 AND statement LIKE '%政府背景业主占房建%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 F028 整行删除（券商策略会纪要）',
       'vi_fact_base id 1804 / 601668.SH-F028 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '601668.SH-S010 券商策略会纪要（非公开纪要）；仅余一句中诚信评级报告表述且来源未登记',
       '级联删除依据链接 5 条', 7
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 F028 整行删除（券商策略会纪要）');

-- =====================================================================
-- 五、腾讯音乐（company_id 11）
-- =====================================================================

-- F002：删除摩根大通估算
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 2557 AND statement LIKE '%摩根大通估算剔除喜马拉雅后%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2026 年起公司把"订阅收入"改称"会员服务"，口径并入喜马拉雅长音频会员，与 2025 年及以前不完全可比。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「摩根大通估算剔除喜马拉雅后，2026 年二季度会员内生增长约持平」（卖方估算）；剩余内容为 2026 年二季度业绩公告口径，状态维持已核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 F002 删除摩根大通估算',
       'vi_fact_base id 2557 / 01698.HK-F002 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S002 2026 年第二季度未经审计财务业绩公告（已读原文）',
       '删除卖方估算后剩余内容为业绩公告口径，状态维持已核验', 11
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 F002 删除摩根大通估算');

-- F003：删除广发估算
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 2559 AND statement LIKE '%广发据此估算其年化收入约 34 亿元%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '喜马拉雅自 2026 年 5 月 18 日起并表，二季度贡献收入 4.07 亿元。同季营销及消费类服务里演出、周边增长，广告承压。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「广发据此估算其年化收入约 34 亿元、经营利润约 5.4 亿元」（卖方估算）；剩余内容为 2026 年二季度业绩公告口径，状态维持已核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 F003 删除广发估算',
       'vi_fact_base id 2559 / 01698.HK-F003 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S002 2026 年第二季度未经审计财务业绩公告（已读原文）',
       '删除卖方估算后剩余内容为业绩公告口径，状态维持已核验', 11
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 F003 删除广发估算');

-- F010：改写为中期报表口径
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 2567 AND statement LIKE '%持股比例为摩根士丹利口径%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2026 年上半年简明合并中期财务报表：以公允价值计量的上市股权投资主要为 Spotify 与环球音乐 UMG；截至 2024 年末公司持有腾讯牵头财团 10% 权益，该财团持有 UMG 20% 权益。上市股权投资账面价值 2025 年末 262.17 亿元、2026 年 6 月末 191.31 亿元。',
      title = '对外股权投资构成与账面价值',
      source_id = (SELECT s.id FROM vi_source_base s WHERE s.code = '01698.HK-S080'),
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除全部持股比例（Spotify 约 2.5%、UMG 约 2%、WMG 约 0.8%、SM 娱乐约 9.7%）与「持股比例为摩根士丹利口径」「不持有索尼音乐」「这些股权不分红或分红很少」——持股比例为卖方口径，且 WMG、SM 娱乐未见于该中期报表；改按 SEC 6-K 附件重述，改挂 S080（已读原文），状态维持已核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 F010 按严格口径改写为中期报表口径',
       'vi_fact_base id 2567 / 01698.HK-F010 statement、title、source_id、notes',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S080 2026 年上半年简明合并中期财务报表（SEC 6-K 附件，已读原文）',
       '改写后内容全部出自中期报表，状态维持已核验', 11
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 F010 按严格口径改写为中期报表口径');

-- F011：整行删除（第三方监测与定价均无可核公开出处）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 2568 AND statement LIKE '%汽水音乐 2026 年 7 月月活 1.7 亿%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 F011 整行删除（第三方监测无公开出处）',
       'vi_fact_base id 2568 / 01698.HK-F011 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：无出处就删除；卖方汇编／非公开纪要不算出处',
       '01698.HK-S074 汽水音乐及番茄音乐规模与定价（历史行业资料摘录，无 URL）；EP 平台与定价数据出自卖方纪要',
       '级联删除依据链接 10 条；上一轮登记的 QuestMobile 短链本轮多次抓取均失败，无法复核', 11
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 F011 整行删除（第三方监测无公开出处）');

-- F014：整行删除（卖方盈利预测）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 2571 AND statement LIKE '%国信为 98.6%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 F014 整行删除（卖方盈利预测）',
       'vi_fact_base id 2571 / 01698.HK-F014 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '01698.HK-S071 国信证券 26Q2 点评：三家券商 2026—2028 年归母净利润预测',
       '级联删除依据链接 1 条', 11
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 F014 整行删除（卖方盈利预测）');

-- F018：改挂业绩公告，删除卖方转述与中金判断
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 2579 AND statement LIKE '%AI 作歌工具已赋能%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '腾讯音乐一站式 AI 音乐制作平台已赋能超过 15 万名音乐人及逾 1,000 万普通用户进行音乐创作（2025 年第四季度及全年业绩公告，2026-03-17）。',
      title = 'AI 创作平台覆盖',
      source_id = 1187,
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「管理层与摩根大通转述：AI 音乐在供给端占比高，但没有成熟 IP 的纯 AI 歌曲只吸引很少的有效播放」「中金认为真人版权的核心地位中长期难以撼动」——来源 S077 为卖方公开摘录；保留 2025 年四季度业绩公告口径，改挂 S001（已读原文），状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 F018 按严格口径改挂业绩公告并转已核验',
       'vi_fact_base id 2579 / 01698.HK-F018 statement、title、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S001 2025 年第四季度及全年未经审计财务业绩公告（已读原文）',
       '删除卖方转述与判断后剩余内容为业绩公告口径，状态转已核验', 11
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 F018 按严格口径改挂业绩公告并转已核验');

-- F019：整行删除（卖方转引招股书）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 2580 AND statement LIKE '%风华秋实招股书，卖方转引%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 F019 整行删除（卖方转引招股书）',
       'vi_fact_base id 2580 / 01698.HK-F019 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '01698.HK-S069 国信证券研报转引风华秋实 2022 年招股书（原表未取得）',
       '级联删除依据链接 5 条', 11
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 F019 整行删除（卖方转引招股书）');

-- F020：整行删除（中金三家对比表）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 2581 AND statement LIKE '%2026 年起为估算%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 F020 整行删除（中金三家对比表）',
       'vi_fact_base id 2581 / 01698.HK-F020 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '01698.HK-S077 中金公司 2026-09-07 三家平台对比表（卖方研究产出，2026 年起为估算）',
       '级联删除依据链接 6 条', 11
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 F020 整行删除（中金三家对比表）');

-- F023：整行删除（中金估算份额，无可核公开出处）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 2584 AND statement LIKE '%中金估计 2025 年二季度腾讯音乐自制音乐播放份额%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 F023 整行删除（中金估算份额）',
       'vi_fact_base id 2584 / 01698.HK-F023 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处；无出处就删除',
       '01698.HK-S076 中金估算（卖方研究产出）；拟替换的业绩公告口径本轮未能取得原文复核',
       '级联删除依据链接 5 条', 11
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 F023 整行删除（中金估算份额）');

-- F027：整行删除（国信交流续费率与付费墙）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 2588 AND statement LIKE '%国信行业交流%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 F027 整行删除（国信交流续费率与付费墙）',
       'vi_fact_base id 2588 / 01698.HK-F027 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '01698.HK-S069 国信证券行业交流纪要（非公开纪要）与中金估算',
       '级联删除依据链接 4 条', 11
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 F027 整行删除（国信交流续费率与付费墙）');

-- F028：改挂 Deezer 官方披露
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 2589 AND statement LIKE '%被认定为欺诈的播放不计入版税%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = 'Deezer 官方披露：2026 年 4 月约 44% 的日上传曲目为纯 AI 生成，7 月超过 50%；播放占比为 1%—3%；被认定为欺诈的播放不计入版税。',
      source_id = (SELECT s.id FROM vi_source_base s WHERE s.code = '01698.HK-S081'),
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「Spotify 2026 年 6 月 6-K 文件称识别并下架了数百万首"垃圾"曲目，但称这与 AI 无关」——原挂来源 S077 为卖方摘录；保留 Deezer 官方新闻室披露，改挂 S081（已读原文），状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 F028 按严格口径改挂 Deezer 官方披露',
       'vi_fact_base id 2589 / 01698.HK-F028 statement、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S081 Deezer 官方新闻室披露（已读原文）',
       '删除卖方摘录内容后剩余内容为 Deezer 官方披露，状态转已核验', 11
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 F028 按严格口径改挂 Deezer 官方披露');

-- F031：整行删除（卖方倍数与目标价）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 2594 AND statement LIKE '%摩根大通 9 倍 2027E%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 F031 整行删除（卖方倍数与目标价）',
       'vi_fact_base id 2594 / 01698.HK-F031 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '01698.HK-S071 国信证券 26Q2 点评：卖方目标价与估值倍数',
       '级联删除依据链接 1 条', 11
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 F031 整行删除（卖方倍数与目标价）');

-- =====================================================================
-- 六、小米集团（company_id 21）
-- =====================================================================

-- F010：删除未指名第三方测算
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1851 AND statement LIKE '%第三方测算%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '公司公布：9 月交付超 40,000 台，其中澎程首月超 10,000 台；澎程 9 月 7 日—10 月 7 日锁单超 7 万台。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「第三方测算 1—9 月累计约 28.6—28.7 万台，完成 55 万目标需四季度月均约 8.8 万台」——未指明测算方，按决定③（研究推导不是事实）一并清理；剩余内容为公司公布口径（官微、雷军微博，媒体转述），状态维持已核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F010 删除未指名第三方测算',
       'vi_fact_base id 1851 / 01810.HK-F010 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：研究推导不是事实；无出处就删除',
       'S031 小米汽车官微与雷军微博（媒体转述，已抽样核对）',
       '删除未指名测算后剩余内容为公司公布口径，状态维持已核验', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F010 删除未指名第三方测算');

-- F011：整行删除（专家交流纪要）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1852 AND statement LIKE '%光大家电纪要%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F011 整行删除（专家交流纪要）',
       'vi_fact_base id 1852 / 01810.HK-F011 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '01810.HK-S012 光大家电纪要（券商组织的专家交流，非公开纪要）',
       '级联删除依据链接 8 条', 21
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F011 整行删除（专家交流纪要）');

-- F012：整行删除（专家交流纪要）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1853 AND statement LIKE '%财通纪要%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F012 整行删除（专家交流纪要）',
       'vi_fact_base id 1853 / 01810.HK-F012 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '01810.HK-S013 财通纪要（券商组织的专家交流，非公开纪要）',
       '级联删除依据链接 4 条', 21
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F012 整行删除（专家交流纪要）');

-- F017：删除卖方转引前缀与推断句
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1858 AND statement LIKE '%高盛整理的 Omdia 数据%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = 'Omdia（2026-07-30 新闻稿）：小米超过一半出货量价格低于 200 美元，是前五大厂商中受存储成本上涨影响最大的。Counterpoint 测算：DRAM 与 NAND 合计占手机物料成本的比例由 2025 年一季度 13% 升至 2026 年二季度 49%（21 世纪经济报道，新浪财经 2026-09-05 转载）。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「高盛整理的 Omdia 数据：400 美元以下机型存储占物料成本 60% 以上、高端机型 30% 以上」（卖方转引，无公开出处）与推断句「厂商被迫提价、缩减低端产品线」；保留 Omdia 新闻稿口径与 Counterpoint 媒体转述，维持待核验（Counterpoint 一侧为媒体转述，未登记为来源行）。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F017 按严格口径删除卖方转引与推断句',
       'vi_fact_base id 1858 / 01810.HK-F017 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处；研究推导不是事实',
       'S014 Omdia 与 Counterpoint 行业数据（已抽样核对）；新浪财经 2026-09-05 转述',
       'Counterpoint 一侧为媒体转述，维持待核验', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F017 按严格口径删除卖方转引与推断句');

-- F018：删除申万纪要表述
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1859 AND statement LIKE '%申万纪要：TrendForce 预计%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '卢伟冰（2026-08-18 业绩电话会）：内存涨价幅度超出预期，对低端及入门机型冲击最明显；预计三季度中途放缓、四季度缓涨，整体趋于可控。TrendForce：DRAM 合约价 2026 年三季度预计上涨 13%—18%（21 世纪经济报道，新浪财经 2026-09-05 转载）。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「申万纪要：TrendForce 预计消费级 DRAM、NAND 合约价三季度涨势放缓，明年 DRAM 仍偏紧」（卖方纪要）；保留业绩电话会公开转述与 TrendForce 媒体转述，维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F018 按严格口径删除申万纪要表述',
       'vi_fact_base id 1859 / 01810.HK-F018 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S011 2026 年二季度业绩电话会纪要（公开转述）；新浪财经 2026-09-05 转述',
       'TrendForce 一侧为媒体转述，维持待核验', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F018 按严格口径删除申万纪要表述');

-- F038：整行删除（高盛闭门会估值框架）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1880 AND statement LIKE '%高盛闭门会%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F038 整行删除（高盛闭门会估值框架）',
       'vi_fact_base id 1880 / 01810.HK-F038 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '01810.HK-S012 高盛闭门会纪要（非公开纪要）与卖方估值框架',
       '级联删除依据链接 2 条', 21
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F038 整行删除（高盛闭门会估值框架）');

-- F039：整行删除（申万宏源分部估值）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1881 AND statement LIKE '%申万宏源纪要%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F039 整行删除（申万宏源分部估值）',
       'vi_fact_base id 1881 / 01810.HK-F039 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '01810.HK-S013 申万宏源纪要（非公开纪要）与卖方分部估值',
       '级联删除依据链接 2 条', 21
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F039 整行删除（申万宏源分部估值）');

-- F040：整行删除（卖方盈利预测）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1882 AND statement LIKE '%银河证券：2026%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F040 整行删除（卖方盈利预测）',
       'vi_fact_base id 1882 / 01810.HK-F040 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '01810.HK-S020 卖方盈利预测汇编（银河证券等）',
       '级联删除依据链接 1 条', 21
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F040 整行删除（卖方盈利预测）');

-- F046：整行删除（专家交流纪要）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1888 AND statement LIKE '%mi 造车系列纪要%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F046 整行删除（专家交流纪要）',
       'vi_fact_base id 1888 / 01810.HK-F046 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '01810.HK-S013 mi 造车系列纪要（券商组织的专家交流，非公开纪要）',
       '级联删除依据链接 2 条', 21
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F046 整行删除（专家交流纪要）');

-- F050：删除研报市销率测算
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1893 AND statement LIKE '%研报按 7 月初市值 9,381 亿港元测算%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2026-10-22 收盘 460.8 港元×总股本 4.876 亿股＝约 2,247 亿港元（约 1,912 亿元、289 亿美元）。1 月 8 日以 116.2 港元上市，6 月盘中最高 2,980 港元；7 月按 1,588 港元、9 月按 714 港元配售并发可转债，两次净募资约 706 亿港元。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「研报按 7 月初市值 9,381 亿港元测算的 2026、2027 年市销率为 248、96 倍」（卖方测算）；剩余内容为行情与公开媒体报道，维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F050 删除研报市销率测算',
       'vi_fact_base id 1893 / 01810.HK-F050 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S019 行情数据；公开媒体报道（证券时报等）',
       '删除卖方测算后剩余内容为行情与公开报道，维持待核验', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F050 删除研报市销率测算');

-- F051：删除研报市销率测算，状态转已核验
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1894 AND statement LIKE '%研报按 7 月初市值 1,308 亿港元测算%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2026-10-22 收盘 160.7 港元×总股本 3.525 亿股＝约 566 亿港元（约 482 亿元、73 亿美元）。近一年最高 1,330 港元；7 月按 268.00 港元配售 3,560 万股新 A 类股份（所得款项总额约 95.41 亿港元），并发行 65 亿港元 2027 年到期零息可转换债券（初步转换价 335.00 港元）。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「研报按 7 月初市值 1,308 亿港元测算的 2026、2027 年市销率为 56、19 倍」（卖方测算）；剩余内容为行情（S019）与公司公告（S033），状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F051 删除研报市销率测算并转已核验',
       'vi_fact_base id 1894 / 01810.HK-F051 statement、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S019 行情数据；S033 MiniMax 2026-07-10 配售及可转换债券公告（已读原文）',
       '删除卖方测算后剩余内容为行情与公司公告，状态转已核验', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F051 删除研报市销率测算并转已核验');

-- F052：改写为公开报道的融资轮次与估值，区分融资额与估值
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1895 AND statement LIKE '%2025 年 12 月 C 轮 5 亿美元%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '月之暗面（Kimi）：2025 年 12 月 C 轮融资 5 亿美元、投后估值 43 亿美元；2026 年 2 月融资超 7 亿美元、估值 100 亿美元；5 月融资 20 亿美元、估值 200 亿美元；7 月 F 轮融资超 35 亿美元、投后估值 350 亿美元；原定 8 月开始的 G 轮（Pre-IPO 轮）已提前启动，投前估值升至 500 亿美元。公司已向投资人发送上市议案，预计最快 6 个月内完成港股上市（每日经济新闻 2026-07-29，向公司求证未获回应）。',
      source_id = (SELECT s.id FROM vi_source_base s WHERE s.code = '01810.HK-S034'),
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径改挂公开出处：原挂 S020（汇编，不算出处），现挂 S034（每日经济新闻 2026-07-29、澎湃新闻融资表）。原陈述把 2 月、5 月的估值（100 亿、200 亿美元）写在融资额位置，已按融资额与估值分列重写；轮次名称与媒体口径不一致（媒体称 D 轮、E 轮，库内记为 C+ 轮、D 轮），维持待核验。' END,
      verify_status = '待核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F052 按严格口径改写为公开报道的融资轮次与估值',
       'vi_fact_base id 1895 / 01810.HK-F052 statement、source_id、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S034 月之暗面融资轮次媒体报道（已抽样核对）',
       '改挂公开出处并区分融资额与估值；轮次名称差异维持待核验', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F052 按严格口径改写为公开报道的融资轮次与估值');

-- F053：删除无出处的上市计划，改挂公开来源
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1896 AND statement LIKE '%计划港股上市%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '阶跃星辰：2026 年 1 月 B+ 轮超 50 亿元；5 月 Pre-IPO 轮近 25 亿美元，中兴通讯、华勤技术、腾讯投资等参投，投后约 120 亿美元（约 800 亿元）。2025 年收入近 5 亿元。',
      source_id = (SELECT s.id FROM vi_source_base s WHERE s.code = '01810.HK-S035'),
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「计划港股上市」（无公开出处，且 2026 年 12 月有报道称暂缓）；改挂 S035（证券时报、上海证券报、36 氪、新浪财经），维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F053 删除无出处的上市计划并改挂公开来源',
       'vi_fact_base id 1896 / 01810.HK-F053 statement、source_id、notes',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处；无出处就删除',
       'S035 阶跃星辰融资轮次媒体报道（已抽样核对）',
       '删除无出处的上市计划后改挂公开出处，维持待核验', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F053 删除无出处的上市计划并改挂公开来源');

-- F054：删除研报折算金额
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1897 AND statement LIKE '%研报折约 775 亿美元%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2026 年 4 月启动首轮外部融资，约 500 亿元（6 月底交割，投后超 500 亿美元），腾讯、宁德时代、京东、网易、IDG 等参投；7 月中旬启动第二轮，初始计划募资 500 亿元，投前估值约 5,000 亿元。未披露收入。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按严格口径%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按严格口径：删除「（研报折约 775 亿美元）」（卖方折算）；剩余内容为公开媒体报道，状态维持已核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F054 删除研报折算金额',
       'vi_fact_base id 1897 / 01810.HK-F054 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：卖方汇编／非公开纪要不算出处',
       'S030 行业资料（已抽样核对）',
       '删除卖方折算金额后剩余内容为公开媒体报道，状态维持已核验', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F054 删除研报折算金额');

-- F055：整行删除（研报市销率，公开残余与 F050／F051 重复）
WITH del AS (
  DELETE FROM vi_fact_base
  WHERE id = 1898 AND statement LIKE '%智谱 2026、2027 年市销率 248%'
  RETURNING id, statement
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F055 整行删除（研报市销率，公开残余重复）',
       'vi_fact_base id 1898 / 01810.HK-F055 整行（含依据链接级联删除）',
       del.statement, '（整行删除）', '用户决定：卖方汇编／非公开纪要不算出处',
       '01810.HK-S020 卖方研报市销率测算；公开残余（智谱、MiniMax 上市与配售）已由 F050／F051 覆盖',
       '级联删除依据链接 8 条', 21
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F055 整行删除（研报市销率，公开残余重复）');

-- =====================================================================
-- 七、新增来源行的变更日志
-- =====================================================================

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 新增来源 S080 2026 年上半年简明合并中期财务报表',
       'vi_source_base code 01698.HK-S080', '（无）', '新增来源行',
       'Phase 4.1：按严格口径补公开出处', '美国证监会 EDGAR 2026-09-01',
       '用于 F010 改写；已读原文', 11
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 新增来源 S080 2026 年上半年简明合并中期财务报表');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '腾讯音乐 新增来源 S081 Deezer 官方披露',
       'vi_source_base code 01698.HK-S081', '（无）', '新增来源行',
       'Phase 4.1：按严格口径补公开出处', 'Deezer 官方新闻室 2026-07-22',
       '用于 F028 改挂；已读原文', 11
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 新增来源 S081 Deezer 官方披露');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 新增来源 S034 2026 年半年度业绩说明会公开转述',
       'vi_source_base code 600900.SH-S034', '（无）', '新增来源行',
       'Phase 4.1：按严格口径补公开出处', '每日经济新闻 2026-09-03；湖北省人民政府门户网站 2026-12-10',
       '用于 F017 改挂；已抽样核对', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 新增来源 S034 2026 年半年度业绩说明会公开转述');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 新增来源 S035 2026 年度电力长协公开报道',
       'vi_source_base code 600900.SH-S035', '（无）', '新增来源行',
       'Phase 4.1：按严格口径补公开出处', '中国能源新闻网 2026-02-12；证券时报',
       '用于 F019 改挂；已抽样核对', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 新增来源 S035 2026 年度电力长协公开报道');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 新增来源 S036 雅江工程官方稿与媒体转述',
       'vi_source_base code 600900.SH-S036', '（无）', '新增来源行',
       'Phase 4.1：按严格口径补公开出处', '中国政府网（新华社）2025-07-19；36 氪；新浪财经',
       '用于 F021 改挂；已读原文', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 新增来源 S036 雅江工程官方稿与媒体转述');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 新增来源 S037 腾讯 K 线收盘价',
       'vi_source_base code 600900.SH-S037', '（无）', '新增来源行',
       'Phase 4.1：按严格口径补公开出处', '腾讯证券行情接口',
       '用于 F023 自算估值；2026-08-31 收盘 28.09 元已复核', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 新增来源 S037 腾讯 K 线收盘价');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 新增来源 S036 生态环境部碳市场工作通知',
       'vi_source_base code 002078.SZ-S036', '（无）', '新增来源行',
       'Phase 4.1：按严格口径补公开出处', '生态环境部 2026-02-09 通知',
       '用于 F020 改挂；已抽样核对', 2
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 新增来源 S036 生态环境部碳市场工作通知');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 新增来源 S037 包装纸提价公开报道',
       'vi_source_base code 002078.SZ-S037', '（无）', '新增来源行',
       'Phase 4.1：按严格口径补公开出处', '证券日报（证券时报网 2026-06-16 转载，引卓创资讯）',
       '用于 F022 改挂；已抽样核对', 2
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 新增来源 S037 包装纸提价公开报道');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 新增来源 S034 月之暗面融资轮次媒体报道',
       'vi_source_base code 01810.HK-S034', '（无）', '新增来源行',
       'Phase 4.1：按严格口径补公开出处', '每日经济新闻 2026-07-29；澎湃新闻融资表',
       '用于 F052 改挂；已抽样核对', 21
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 新增来源 S034 月之暗面融资轮次媒体报道');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 新增来源 S035 阶跃星辰融资轮次媒体报道',
       'vi_source_base code 01810.HK-S035', '（无）', '新增来源行',
       'Phase 4.1：按严格口径补公开出处', '证券时报；上海证券报；36 氪；新浪财经',
       '用于 F053 改挂；已抽样核对', 21
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 新增来源 S035 阶跃星辰融资轮次媒体报道');

COMMIT;
