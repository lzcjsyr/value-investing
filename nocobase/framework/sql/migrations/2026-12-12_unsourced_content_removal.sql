-- 2026-12-12 按用户决定「无出处就删除」清理五家公司待核验事实中的无出处内容
--
-- 执行边界：
--   删除：库内审计标记为「未取得出处／未找到／未核且无对应已登记来源」的陈述内容；
--   保留：可对应到已登记来源（含非公开纪要、卖方汇编、待核验摘录）的内容，维持待核验；
--   更正：仅限已有明确新证据且证据已记录在 notes 的口径项（决定①：以最新可靠证据为准）。
-- 每条被删除的原文完整保存在 vi_change_log_base.old_value，可回溯。

BEGIN;

-- =====================================================================
-- 一、新增来源（补出处，供下列更正引用）
-- =====================================================================

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '601668.SH-S050', '中国海外发展 2025 年年度报告', '中国海外发展有限公司（港交所披露易）', DATE '2026-04-24',
       'https://www.hkexnews.hk/listedco/listconews/sehk/2026/0424/2026042402431_c.pdf',
       '已读原文', '财报',
       '股东应占溢利 126.9 亿元（−18.9%）；平均融资成本 2.8%，年报称「处于行业最低区间」；香港及北上广深五城权益购地金额 682.9 亿元、占比约 73.9%；与物业销售有关的未履行合同交易金额 1,447.35 亿元（2024 年 1,641.60 亿元）。',
       '2026-12-12 登记，用于 F030 的年报侧出处。繁体全文，检索需用繁体关键词；「已售未结转约 1,805 亿元」在全文未检索到。', 7
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '601668.SH-S050');

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '600900.SH-S033', '长江电力 2025 年度 ESG 报告', '长江电力（新浪财经公告页）', NULL,
       'https://vip.stock.finance.sina.com.cn/corp/view/vCB_AllBulletinDetail.php?stockid=600900&id=12283241',
       '已抽样核对', '公司公告',
       '梯级电站节水增发电量 140.1 亿千瓦时，水能利用提高率 4.68%，水情预报精度 96.20%。',
       '2026-12-12 登记，用于 F016 中「水能利用提高率 4.68%」的出处。', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '600900.SH-S033');

INSERT INTO vi_source_base (code, title, publisher, publish_date, url, verify_status, classification, summary, notes, company_id)
SELECT '01810.HK-S033', 'MiniMax 2026-07-10 配售新 A 类股份及发行零息可转换债券公告', 'MiniMax Group（港交所披露易）', DATE '2026-07-10',
       'https://www1.hkexnews.hk/listedco/listconews/sehk/2026/0710/2026071000028_c.pdf',
       '已读原文', '公司公告',
       '根据一般授权配售 35,600,000 股新 A 类股份，配售价每股 268.00 港元，所得款项总额约 9,540.80 百万港元（净额约 9,491.41 百万港元）；同步发行本金总额 6,500 百万港元、2027 年到期的零息有担保可转换债券，初步转换价每股 A 类股份 335.00 港元，所得款项净额约 6,465.8 百万港元。',
       '2026-12-12 登记，用于更正 F051／F055 的募资拆分口径。', 21
WHERE NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.code = '01810.HK-S033');

-- =====================================================================
-- 二、中国建筑（company_id 7）
-- =====================================================================

-- F021：删除无出处的 11 家点评区间与「几乎全部下调」
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1796 AND statement LIKE '%11 家点评%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '截至 2026-12-11 一致预期 2026 年归母净利润 346.40 亿元（同花顺，14 家）；东方财富 13 家 343.1／353.2／368.7 亿元（2026—2028 年）；大智慧 2026-11-26 10 家 349.86 亿元。中泰证券 2026-08-29 中报点评将 2026 年归母净利润预测由 487.18 亿元下调至 365.65 亿元。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「中报后 11 家点评对 2026 年的预测 327.8—365.7 亿元，几乎全部下调」——区间下限 327.8 亿元与「几乎全部下调」在 S015 中无法定位，未取得出处；保留中泰 487.18→365.65 亿元（S044）。删除后陈述全部内容有 S045（数值已核对）、S044（已抽样核对）支撑，状态转已核验。原文见变更日志。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 F021 删除无出处的 11 家点评区间与下调判断',
       'vi_fact_base id 1796 / 601668.SH-F021 statement、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       'S015 中无法定位区间下限 327.8 亿元与「几乎全部下调」；中泰 487.18→365.65 亿元见 S044',
       '删除后剩余内容由 S045、S044 支撑，状态转已核验', 7
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 F021 删除无出处的 11 家点评区间与下调判断');

-- F030：删除无出处的已售未结转数据
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1806 AND statement LIKE '%已售未结转约 1,805 亿元%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '中国海外发展（中海地产）2025 年业绩公告：收入 1,680.9 亿元（−9.2%）、毛利率 15.5%（2024 年 17.7%）、股东应占溢利 126.9 亿元（−18.9%）、平均融资成本 2.8%（管理层称处于行业最低区间）、净借贷比率 34.2%；香港及北上广深五城权益购地金额 682.9 亿元、占比约 73.9%；分销与行政费用约占收入 4%。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「已售未结转约 1,805 亿元（毛利率约 18.4%，60%—70% 预计 2026 年结转）」——在 2025 年度业绩公告（S033）与 2025 年年报（S050）全文均未检索到；年报仅有与物业销售有关的未履行合同交易金额 1,447.35 亿元（2024 年 1,641.60 亿元），口径不同、不作印证。删除后陈述全部内容有 S033（已读原文）、S050（已读原文）支撑，状态转已核验。原文见变更日志。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 F030 删除无出处的已售未结转数据',
       'vi_fact_base id 1806 / 601668.SH-F030 statement、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       'S033 业绩公告、S050 年报全文均未检索到 1,805 亿元／18.4%／60%—70%',
       '删除后剩余内容由 S033、S050 支撑，状态转已核验；新增来源 S050', 7
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 F030 删除无出处的已售未结转数据');

-- F025：删除无出处的市占率表述，「近十年首次下降」按协会原文更正
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1801 AND statement LIKE '%+2.2pt%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2025 年全国建筑业企业新签合同额 315,327 亿元（−5.51%，连续三年下降），建筑业总产值 303,818 亿元（−5.43%，首次出现下降），房屋施工面积 −15.03%，从业人数 −12.97%。中国建筑建筑业务新签 41,510 亿元，约占全国 13.2%（2024 年约 12.2%，按建筑新签 +1.7% 反推）。八大建筑央企新签占全国比重 2013 年 24.38% → 2024 年 48.68%（东方金诚，数据来源同花顺）。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「管理层：2026 年上半年建筑市场占有率 +2.2pt」（未取得出处）；「近十年首次下降」按协会原文更正为「首次出现下降」（协会原文：2025 年建筑业总产值首次出现下降；本年新签合同额 315,327.49 亿元、比上年减少 5.51%、连续 3 年减少，「连续三年下降」已核对保留）。剩余待核验项：2024 年份额 12.2% 的基数口径（按协会 2025 年发布数反推 2024 年基数 333,724 亿元为 12.23%，按 2024 年当年公布数 337,500.52 亿元为 12.09%）。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 F025 删除无出处的市占率表述并按协会原文更正',
       'vi_fact_base id 1801 / 601668.SH-F025 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除；决定①：以最新可靠证据为准',
       'S020 中国建筑业协会《2025 年建筑业发展统计分析》转载页原文',
       '协会原文为「首次出现下降」与「新签合同额连续 3 年减少」；+2.2pt 未取得出处已删除；2024 年份额基数口径未定，维持待核验', 7
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 F025 删除无出处的市占率表述并按协会原文更正');

-- F032：删除无出处的特许经营利润数据与增长归因
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 2765 AND statement LIKE '%59.35 亿欧元%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '万喜 2025 财年营收 745.99 亿欧元，其中建筑 332.41 亿欧元（占 45%）、能源解决方案 296.12 亿欧元（占 40%）、特许经营 122.19 亿欧元（仅占 16%）。但利润率结构相反：特许经营 EBITDA 利润率 66.9%（EBITDA 超 80 亿欧元），建筑营业利润率 4.1%（EBIT 13.6 亿欧元）。归母净利 49.03 亿欧元，其中 56% 来自国际（2024 年 53%）。特许经营主体为万喜高速公路（4,443 公里法国收费高速公路，2025 年营收 67.33 亿欧元）与万喜机场（14 国 70 余座机场，2025 年旅客 3.34 亿人次、营收 47.96 亿欧元）。2025 年法国高速公路车流量仅增长 0.9%，万喜高速公路收入增长 2.3%。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「特许经营以 16% 的营收贡献 59.35 亿欧元经常性营业利润（利润率 48.6%）」中的 59.35 亿欧元与 48.6%（无直接出处；按新闻稿 EBIT 96 亿欧元减能源 22.5 亿、建筑 13.6 亿推算约 59.9 亿欧元，属推算）、删除「特许经营贡献净利 29.51 亿欧元（60%）」（无出处）、删除「特许经营营收增长来自费率机制与并表，而非通行量」（无出处），改记可溯源的「万喜高速公路收入增长 2.3%」（S046）。保留 EBITDA 利润率 66.9% 与建筑营业利润率 4.1%（S046／S048）。剩余待核验项：分部收入两位小数口径（67.33／47.96／122.19／296.12／332.41 亿欧元，出自 S029 万喜官网核心业务关键数据页）与新闻稿整数口径存在精度差异，待 S029 原页复核。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 F032 删除无出处的特许经营利润与增长归因',
       'vi_fact_base id 2765 / 601668.SH-F032 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       'S046 VINCI 2025 年全年业绩新闻稿、S048 演示材料解读',
       '59.35 亿欧元／48.6%、29.51 亿欧元／60% 无直接出处；费率机制与并表的归因无出处；小数精度口径待 S029 原页复核，维持待核验', 7
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 F032 删除无出处的特许经营利润与增长归因');

-- F009：删除无出处的管理层定性表述
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1784 AND statement LIKE '%最难的时候已过去%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2025 年政府债权纳入化债台账比例 78.8%，纳入台账的回收超 500 亿元、全口径政府债权回收超 1,500 亿元，年末政府逾期债权较年初减少约 1,500 亿元；2026H1 清收政府逾期债权超 800 亿元，盘活存量资产 1,132 亿元（现金比例超 80%）。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「管理层：化债力度较去年减弱，但最难的时候已过去」（未取得公开出处）。删除后陈述数字全部有公开出处（S008 2025 年度业绩说明会、S009 2026 年半年度业绩说明会及其备注记录的澎湃新闻／中国证券网／证券之星报道），状态转已核验。原文见变更日志。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 F009 删除无出处的管理层定性表述',
       'vi_fact_base id 1784 / 601668.SH-F009 statement、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       'S008、S009 及其备注记录的公开报道',
       '删除后剩余数字全部有公开出处，状态转已核验', 7
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 F009 删除无出处的管理层定性表述');

-- F020：删除无出处的收入目标判断
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1795 AND statement LIKE '%大概率完不成%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '年报目标：新签合同额 4.6 万亿元、营业收入 2.1 万亿元（各约 +1%）。公司董办（2026-07）："仍在艰难摸底……子企业经营未出现显著好转，订单景气值未高涨，全年利润预期承压，业绩可能前低后高。"上半年营收已 −12%。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「2.1 万亿元的收入目标大概率完不成」——该句为据董办表述得出的判断，无出处。保留董办表述（出自 S010 券商策略会交流纪要，非公开），维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 F020 删除无出处的收入目标判断',
       'vi_fact_base id 1795 / 601668.SH-F020 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       'S010 券商策略会交流纪要（非公开）；「大概率完不成」为据此得出的判断',
       '判断句无出处已删除；董办表述出自非公开纪要，维持待核验', 7
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 F020 删除无出处的收入目标判断');

-- =====================================================================
-- 三、长江电力（company_id 1）
-- =====================================================================

-- F014：删除无出处的外资研报税率表述
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1822 AND statement LIKE '%外资研报指出%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2025 年年报：本公司及所属子公司 25%；三峡金沙江川云水电（溪洛渡、向家坝）按西部大开发 15%（执行至 2030 年）；三峡金沙江云川水电（乌东德、白鹤滩）属公共基础设施项目"三免三减半"，叠加西部大开发，报告期减半按 7.5%；秘鲁公司 29.5%。卖方测算乌东德 2026 年、白鹤滩 2027 年退出"三免三减半"，此后按 15%。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「外资研报指出 2025 年与 2026 年一季度有效税率已上升」——未取得原件，且无对应已登记来源；自算方向一致（2025 年所得税费用 67.91 亿元／利润总额 417.40 亿元＝16.3%，2024 年约 14%）仅留在本备注。卖方测算的退出减半期年份出自 S019，维持待核验（需公司公告印证）。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F014 删除无出处的外资研报税率表述',
       'vi_fact_base id 1822 / 600900.SH-F014 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       '外资研报未取得原件，且不在 S019 已登记卖方名单内',
       '删除后剩余内容为年报税率与 S019 卖方测算，维持待核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F014 删除无出处的外资研报税率表述');

-- F007：删除无出处的抽蓄规模与年均投资推算，工期按公司官网口径更正
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 8 AND statement LIKE '%锁定资源近 4000 万千瓦%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '抽水蓄能：在建及推进约 800—900 万千瓦（甘肃张掖、湖南攸县、河南巩义、江西寻乌等），2028 年起陆续投产；两部制电价，容量电价按经营期定价法核定（资本金内部收益率 6.5%）；受托运维长龙山抽蓄。2025 年完成河南巩义、江西寻乌 2 个项目投资决策和河北青龙等 4 个项目公司股权收购。葛洲坝航运扩能约 266 亿元（工期 95 个月，含 12 个月筹建期）。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」与决定①：删除「锁定资源近 4000 万千瓦」「长龙山 210 万千瓦」（未核、无对应来源）与「年均约 35 亿元」（266 亿元÷91 个月×12 的推算）；葛洲坝航运扩能工期由 91 个月更正为 95 个月（含 12 个月筹建期），依据公司官网 2026-06-09 口径 https://www.cypc.com.cn/sxjt/xwzx55/zhxw23/2026060917124686768/index.html 。保留的「在建及推进约 800—900 万千瓦、2028 年起陆续投产、容量电价按资本金内部收益率 6.5%」出自开源证券 2026 年中报点评（S019），维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F007 删除无出处的抽蓄规模与年均投资推算并按公司官网更正工期',
       'vi_fact_base id 8 / 600900.SH-F007 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除；决定①：以最新可靠证据为准',
       '公司官网 2026-06-09（工期 95 个月）；开源证券 2026 年中报点评（S019）',
       '近 4000 万千瓦、210 万千瓦未核；年均约 35 亿元为推算；工期按公司最新口径更正；卖方转述部分维持待核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F007 删除无出处的抽蓄规模与年均投资推算并按公司官网更正工期');

-- F016：删除无出处的机组与波动表述，机组数按年报更正
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1824 AND statement LIKE '%110 台机组%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '六座梯级水库由公司统一优化调度（70 万千瓦及以上级巨型水轮发电机组 86 台），2025 年节水增发电量 140.1 亿千瓦时，水能利用提高率 4.68%。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」与决定①：删除「跨长江干流 1,800 多公里、落差 900 多米」（未核）与「乌东德、白鹤滩投运后，发电量的年际波动较『十二五』时期明显降低」（未核、无出处）；「110 台机组」与 2025 年年报「70 万千瓦及以上级巨型水轮发电机组 86 台」不符，按年报更正。水能利用提高率 4.68% 出自 2025 年度 ESG 报告（S033）。删除后陈述全部内容有 S001／S033 支撑，状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F016 删除无出处的机组与波动表述并按年报更正',
       'vi_fact_base id 1824 / 600900.SH-F016 statement、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除；决定①：以最新可靠证据为准',
       'S001 长江电力 2025 年年度报告（86 台）、S033 2025 年度 ESG 报告（4.68%）',
       '1,800 多公里、落差 900 多米与年际波动未核；机组数按年报更正；删除后状态转已核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F016 删除无出处的机组与波动表述并按年报更正');

-- F018：投资收益区间与占比口径按库内报表更正（不删除，仅补核）
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1826 AND statement LIKE '%2020 年以来投资收益相对稳定%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2020 年以来投资收益在 40.5—54.3 亿元区间，相对稳定；2025 年 49.59 亿元，约占归母净利润的七分之一，以权益法收益为主、实际收到的分红约一半；卖方纪要称枯水年份可选择性兑现以平滑利润。参股对象主要是受电区域的综合能源平台与长江上游流域的水电企业（如国投电力、川投能源）。2025 年四季度有约 10 亿元非经常性收益（南网数字上市相关）。金额见依据指标。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按决定①补核%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按决定①补核并更正口径：库内三大报表（S016／S026）投资收益 2020—2025 年为 40.53／54.26／46.00／47.50／52.58／49.59 亿元，占归母净利润 15.4%／20.7%／19.4%／17.4%／16.2%／14.4%——「相对稳定」成立，但「约占利润的七分之一」仅对 2025 年成立（2020—2024 年为 15%—21%），故陈述改为「2020 年以来投资收益在 40.5—54.3 亿元区间，相对稳定；2025 年 49.59 亿元，约占归母净利润的七分之一」。卖方纪要「枯水年份可选择性兑现以平滑利润」出自 S019，维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F018 投资收益区间与占比口径按库内报表更正',
       'vi_fact_base id 1826 / 600900.SH-F018 statement、notes',
       old.old_stmt, upd.new_stmt, '决定①：以最新可靠证据为准；补出处而非删除',
       'vi_fin_stmt_base 库内三大报表（S016／S026）2020—2025 年投资收益与归母净利润',
       '「相对稳定」成立；「约占利润的七分之一」仅对 2025 年成立，已按年度口径更正；卖方纪要出自 S019，维持待核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F018 投资收益区间与占比口径按库内报表更正');

-- =====================================================================
-- 四、太阳纸业（company_id 2）
-- =====================================================================

-- F022：删除无出处的累计提价幅度与玖龙提价
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1704 AND statement LIKE '%约 400 元/吨%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '岗底斯同业对比：箱板纸 2025 年份额玖龙 27.5%、山鹰 14.1%、理文 13.9%（CR5 约 42%）；双胶纸太阳 16.47%、玖龙 16.19%、晨鸣 11.53%、亚太森博 10.15%、岳阳 7.14%、华泰 6.97%、博汇 5.49%；铜版纸 APP 43.35%、晨鸣 18.79%、太阳约 18%、华泰 6.50%（CR4 约 89%）；溶解浆进口依赖约 90%，国内只有太阳纸业与骏泰稳定供应，巴西 Bracell 2026 年将 60 万吨化学浆转产溶解浆；特种纸 CR5 2019 年 40.84% → 2024 年 88.69%。2026 年 4—7 月箱板纸淡季逆势提价，APP、亚太森博相继发文化纸涨价函。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「约 400 元/吨」（多轮公告累计幅度的推算，未见单一公开口径）与「玖龙 5 月十大基地同步提价 50 元/吨」（未核；公开口径为 6 月初玖龙十大基地全线提涨 50—100 元/吨）。份额与溶解浆、特种纸 CR5 出自 S023（非公开、第三方数据来源未标注），维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 F022 删除无出处的累计提价幅度与玖龙提价',
       'vi_fact_base id 1704 / 002078.SZ-F022 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       '证券时报 2026-06-16、中国银河证券 2026-07-02、华安证券 2026-07-05 的公开提价报道',
       '400 元/吨为累计推算、玖龙 5 月 50 元/吨未核，均已删除；份额数据出自 S023，维持待核验', 2
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 F022 删除无出处的累计提价幅度与玖龙提价');

-- F024：删除无出处的基地投产时点
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 2760 AND statement LIKE '%老挝基地 2019 年前后%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2025 年下半年南宁园区 PM11、PM12 两条高档包装纸生产线投产；2026 年颜店 14 万吨特种纸二期（1 月）、70 万吨高档包装纸 PM47（8 月）、60 万吨漂白化学浆（9 月）投产。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「老挝基地 2019 年前后陆续投产（再生纤维浆板、包装纸、溶解浆）」「广西北海基地 2021 年投产（当年营收 +48%）」「南宁项目 2023 年下半年起分期投产」「100 万吨包装纸」——均未在 2025 年年报该节列明、未核。剩余待核验项：60 万吨漂白化学浆的投产口径（2026 年半年报为「8 月下旬进入试产阶段」，公司互动平台 2026-10-15 回复为 9 月投产）。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '太阳纸业 F024 删除无出处的基地投产时点',
       'vi_fact_base id 2760 / 002078.SZ-F024 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       'S001 2025 年年度报告「公司子公司重大事项」、2026 年半年度报告',
       '老挝 2019、北海 2021、南宁 2023 下半年与 100 万吨产能未核，已删除；60 万吨漂白化学浆投产口径差异维持待核验', 2
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 2 AND l.title = '太阳纸业 F024 删除无出处的基地投产时点');

-- =====================================================================
-- 五、小米集团（company_id 21）
-- =====================================================================

-- F015：更正发言人，删除来源待确认的分部表述
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1856 AND statement LIKE '%CFO 林世伟%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '卢伟冰（2025 年四季度业绩会）：未来三年在 AI 领域投入超 600 亿元；以 2026 年规划的 160 亿元为例，当期研发费用占七成以上，其余主要是基础设施资本开支及其摊销。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」与决定①：删除「汽车及创新业务分部『涵盖造车业务本身的利润贡献，同时也承担了大量 AI 大模型及具身智能等前沿领域的先期投入』」（未在 2026 年三季度业绩公告原文检索到，来源待确认）；发言人由「CFO 林世伟」更正为「卢伟冰」（新浪财经、21 世纪经济报道、华尔街见闻均归于卢伟冰 2026-03-24 业绩电话会）。600／160 亿元与七成口径已由公开报道核对，但公开报道尚未登记为来源行，维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F015 更正发言人并删除来源待确认的分部表述',
       'vi_fact_base id 1856 / 01810.HK-F015 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除；决定①：以最新可靠证据为准',
       '新浪财经 2026-03-25、21 世纪经济报道 2026-03-25、华尔街见闻要点',
       '分部表述来源待确认已删除；发言人按公开报道更正；600／160 亿元与七成口径已核对，维持待核验', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F015 更正发言人并删除来源待确认的分部表述');

-- F051：删除无出处的上市与募资表述，募资按公告更正
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1894 AND statement LIKE '%1 月 9 日以 165 港元上市%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2026-10-22 收盘 160.7 港元×总股本 3.525 亿股＝约 566 亿港元（约 482 亿元、73 亿美元）。近一年最高 1,330 港元；7 月按 268.00 港元配售 3,560 万股新 A 类股份（所得款项总额约 95.41 亿港元），并发行 65 亿港元 2027 年到期零息可转换债券（初步转换价 335.00 港元）。研报按 7 月初市值 1,308 亿港元测算的 2026、2027 年市销率为 56、19 倍。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」与决定①：删除「1 月 9 日以 165 港元上市」（未取得公开出处）与「对应约 116 亿美元」（与公告金额不匹配）；配售与债券由「按 268 港元配售约 160 亿港元并发行 65 亿港元可转债」按 MiniMax 2026-07-10 公告（S033）更正为「268.00 港元配售 3,560 万股、所得款项总额约 9,540.80 百万港元；发行 6,500 百万港元 2027 年到期零息有担保可转换债券，初步转换价 335.00 港元」。行情与股本部分有 S019 支撑，配售与债券有 S033 支撑；市销率 56／19 倍出自 S020 研报汇编、原件未取得，维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F051 删除无出处的上市与募资表述并按公告更正',
       'vi_fact_base id 1894 / 01810.HK-F051 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除；决定①：以最新可靠证据为准',
       'S033 MiniMax 2026-07-10 配售及发行可转换债券公告；S019 港股行情',
       '上市日期与价格未取得出处、116 亿美元与公告金额不匹配，已删除；募资拆分按公告更正；市销率待研报原件，维持待核验', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F051 删除无出处的上市与募资表述并按公告更正');

-- F052：删除无出处的 ARR 数据
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1895 AND statement LIKE '%ARR 3 月突破 1 亿美元%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2025 年 12 月 C 轮 5 亿美元、投后 43 亿美元；2026 年 2 月 C+ 轮约 100 亿美元、5 月 D 轮超 200 亿美元、7 月 F 轮 35 亿美元、投后 350 亿美元（约 2,300 亿元）。已启动港股上市准备。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「ARR 3 月突破 1 亿美元，7 月报道约 3 亿美元」（未找到公开出处）。轮次名称与媒体口径不一致（澎湃融资表称 2 月为 D 轮、5 月为 E 轮），保留原记法并在此说明。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F052 删除无出处的 ARR 数据',
       'vi_fact_base id 1895 / 01810.HK-F052 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       '每日经济新闻 2026-07-29、上海证券报 2026-07-30、澎湃新闻融资表',
       'ARR 两项未找到公开出处，已删除；轮次名称口径差异保留在备注', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F052 删除无出处的 ARR 数据');

-- F053：删除无出处的投后估值与市销率推算
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1896 AND statement LIKE '%投后约 28 亿美元%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2026 年 1 月 B+ 轮超 50 亿元；5 月 Pre-IPO 轮近 25 亿美元，中兴通讯、华勤技术、腾讯投资等参投，投后约 120 亿美元（约 800 亿元）。2025 年收入近 5 亿元；计划港股上市。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「（投后约 28 亿美元）」「与手机、汽车厂商合作做终端智能」（未核）与「按约 100 亿美元估值的市销率约 136 倍」（100 亿美元估值无出处，且与同句「投后约 120 亿美元」不一致）。注：2026 年 12 月有报道称其暂缓赴港上市，「计划港股上市」需按最新进展复核。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F053 删除无出处的投后估值与市销率推算',
       'vi_fact_base id 1896 / 01810.HK-F053 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       '证券时报、上海证券报、36 氪、新浪财经报道',
       'B+ 轮投后 28 亿美元与终端智能合作未核；136 倍市销率基于无出处的 100 亿美元估值，均已删除；港股上市进展需复核', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F053 删除无出处的投后估值与市销率推算');

-- F055：删除无出处的百川估值与研发费用倍数，MiniMax 募资按公告更正
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1898 AND statement LIKE '%百川智能最近一次公开估值%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '研报 2026 年 7 月初测算：智谱 2026、2027 年市销率 248、96 倍，MiniMax 56、19 倍；月之暗面按 4 月 ARR 2 亿美元、投前 300 亿美元约 150 倍；阶跃星辰约 136 倍。这些公司刚完成大额融资（智谱两次净募资约 706 亿港元，MiniMax 配售所得款项总额约 95.41 亿港元另发行 65 亿港元可转换债券），市值里有相当部分是账上现金。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」与决定①：删除「百川智能最近一次公开估值约 28 亿美元（2024 年 7 月，小米是投资方之一）」与「摩根大通估计研发费用约为收入的 4—5 倍」（均未找到公开出处）；MiniMax 募资由「募资约 160 亿港元另发 65 亿港元可转债」按 S033 公告更正为「配售所得款项总额约 95.41 亿港元另发行 65 亿港元可转换债券」。各家市销率出自 S020 研报汇编，原件未取得，维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F055 删除无出处的百川估值与研发费用倍数',
       'vi_fact_base id 1898 / 01810.HK-F055 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除；决定①：以最新可靠证据为准',
       'S033 MiniMax 2026-07-10 公告；S020 国内大模型公司融资与估值汇总',
       '百川 28 亿美元与摩根大通 4—5 倍未找到公开出处，已删除；MiniMax 募资按公告更正；市销率待研报原件，维持待核验', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F055 删除无出处的百川估值与研发费用倍数');

-- =====================================================================
-- 五之二、补充：核验中追加发现的无出处内容
-- =====================================================================

-- 长江电力 F015：删除无出处且与年报不符的折旧减少额
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1823 AND statement LIKE '%3.09 亿元%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '三峡电站 32 台 70 万千瓦机组：左岸 1—14 号 2003—2005 年投产、2021—2023 年折旧到期；右岸 15—26 号 2007—2008 年投产、2025—2026 年到期；地下 27—32 号 2011—2012 年投产、2029—2030 年到期（按 18 年机器设备折旧年限推算）。卖方纪要：2026—2031 年三峡机组每年仍有约 15 亿元以上的折旧额度到期，之后溪洛渡、向家坝机组接续到期。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「2025 年机组折旧减少约 3.09 亿元」——无出处且与 2025 年年报不符（年报：固定资产折旧 190.89 亿元、2024 年 194.22 亿元，减少 3.33 亿元；含使用权资产折旧、无形资产摊销与长期待摊费用摊销的折旧摊销合计 195.29 亿元、2024 年 197.80 亿元，减少 2.51 亿元）。模型若需折旧减少额，按年报口径取 3.33 亿元（固定资产折旧）或 2.51 亿元（折旧摊销合计）。机组投产与到期年份表出自 S019 卖方推算，维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F015 删除无出处且与年报不符的折旧减少额',
       'vi_fact_base id 1823 / 600900.SH-F015 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       'S001 长江电力 2025 年年度报告（固定资产折旧 190.89／194.22 亿元）',
       '3.09 亿元无出处且与年报两个口径（3.33／2.51 亿元）均不符，已删除；到期年份表出自 S019，维持待核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F015 删除无出处且与年报不符的折旧减少额');

-- 长江电力 F017：扩机口径按公司最新口径更正，删除已被公司口径否定的「已纳入实施方案」
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1825 AND statement LIKE '%扩机 80 万千瓦%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '向家坝扩机 80 万千瓦、葛洲坝扩机 144 万千瓦，合计 224 万千瓦（公司 2026 年半年度业绩说明会口径，2026-12-10 湖北省人民政府门户网站转述一致）。容量调整：葛洲坝 47.5 万千瓦已于 2022 年底完成；向家坝 40 万千瓦、溪洛渡 126 万千瓦为 2024 年卖方口径，2025 年年报印证公司已向川滇两省报送溪洛渡、向家坝电站容量调整申请报告。扩机只需新增水轮机与发电机，不用重建大坝、厂房与线路，边际成本低。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按决定①与「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按决定①与「无出处即删除」：扩机口径由「葛洲坝扩机 80 万千瓦、向家坝扩机 144 万千瓦，合计 437.5 万千瓦」更正为公司最新口径「向家坝扩机 80 万千瓦、葛洲坝扩机 144 万千瓦，合计 224 万千瓦」（2026 年半年度业绩说明会 2026-09-03 http://www.nbd.com.cn/articles/2026-09-03/4571579.html ；湖北省人民政府门户网站 2026-12-10 https://www.hubei.gov.cn/zhuanti/2026zt/srjc/wdly/qjsn/sdbd/202612/t20261210_6144465.shtml ）；删除「向家坝、葛洲坝扩机已纳入长江流域水电高质量发展实施方案（2025 年上半年）」——该表述为 2024 年卖方口径，公司 2026-09-03 口径为「正按程序推进……一旦项目被正式纳入国家级水电专项规划并下发，公司将立即启动可研报告审批等后续程序」，即尚未纳入。容量调整分项仍为 2024 年卖方口径，维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F017 扩机口径按公司最新口径更正并删除已纳入实施方案表述',
       'vi_fact_base id 1825 / 600900.SH-F017 statement、notes',
       old.old_stmt, upd.new_stmt, '决定①：以最新可靠证据为准；用户决定：无出处就删除',
       '公司 2026 年半年度业绩说明会（2026-09-03）、湖北省人民政府门户网站（2026-12-10）',
       '公司口径为向家坝 80、葛洲坝 144、合计 224 万千瓦，与原陈述的葛洲坝 80、向家坝 144、合计 437.5 万千瓦不一致，已按最新口径更正；「已纳入实施方案」被公司口径否定，已删除', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F017 扩机口径按公司最新口径更正并删除已纳入实施方案表述');

-- 长江电力 F021：删除无出处且与公开决算不符的三峡单位造价
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1829 AND statement LIKE '%三峡约 0.93 万元/千瓦%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = '2025 年 7 月 19 日开工并组建中国雅江集团：5 座梯级电站、截弯取直隧洞引水，装机 6000 万千瓦以上、年发电约 3,000 亿千瓦时（约等于长江电力全部发电量），总投资约 1.2 万亿元（单位造价约 2 万元/千瓦），电力以外送消纳为主。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「三峡约 0.93 万元/千瓦」——无出处，且与公开决算口径（2,485.37 亿元／2,250 万千瓦≈1.10 万元/千瓦，腾讯网 2025-10-27 https://view.inews.qq.com/a/20251027A01K7J00 ）不一致。1.2 万亿元／6,000 万千瓦≈2 万元/千瓦 已复算成立；装机与年发电量为媒体与卖方转述，未见于官方稿原文，维持待核验。' END,
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 F021 删除无出处且与公开决算不符的三峡单位造价',
       'vi_fact_base id 1829 / 600900.SH-F021 statement、notes',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       '中国政府网（新华社）2025-07-19；公开决算口径 2,485.37 亿元／2,250 万千瓦',
       '0.93 万元/千瓦无出处且与公开决算 1.10 万元/千瓦不一致，已删除；装机与年发电量维持待核验', 1
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 F021 删除无出处且与公开决算不符的三峡单位造价');

-- 小米 F044：删除公开报道中不存在的「绝大多数是全新客户」
WITH old AS (
  SELECT id, statement AS old_stmt FROM vi_fact_base
  WHERE id = 1886 AND statement LIKE '%绝大多数是全新客户%'
), upd AS (
  UPDATE vi_fact_base f
  SET statement = 'CFO 林世伟（2025 年四季度业绩会）：新一代 SU7 锁单用户中女性占比提升，苹果手机用户渗透率从初代约 50% 升到近 60%。',
      notes = CASE WHEN coalesce(f.notes,'') LIKE '%2026-12-12 按「无出处即删除」%' THEN f.notes
                   ELSE coalesce(f.notes,'') || E'\n' || '2026-12-12 按「无出处即删除」：删除「绝大多数是全新客户」——公开报道的表述为「新 SU7 上市后吸引到更多新用户、持续破圈」，未出现该表述；女性占比与 iPhone 渗透率已由电话会实录（S011）与媒体转述确认（36 氪、新浪财经），状态转已核验。' END,
      verify_status = '已核验',
      updated_at = now()
  FROM old WHERE f.id = old.id
  RETURNING f.id, f.statement AS new_stmt
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 F044 删除公开报道中不存在的全新客户表述',
       'vi_fact_base id 1886 / 01810.HK-F044 statement、notes、verify_status',
       old.old_stmt, upd.new_stmt, '用户决定：无出处就删除',
       'S011 业绩会纪要（2025 年四季度）；36 氪、新浪财经 2026-03-24 转述',
       '「绝大多数是全新客户」在公开报道中不存在，已删除；剩余两项已由电话会实录确认，状态转已核验', 21
FROM old JOIN upd ON upd.id = old.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 F044 删除公开报道中不存在的全新客户表述');

-- =====================================================================
-- 六、新增来源的变更日志
-- =====================================================================

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 新增来源 S050 中国海外发展 2025 年年度报告',
       'vi_source_base code 601668.SH-S050', '（无）', '新增来源行',
       'Phase 4.1：补出处', '港交所披露易 2026-04-24',
       '用于 F030 的年报侧出处；已读原文', 7
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 新增来源 S050 中国海外发展 2025 年年度报告');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 新增来源 S033 2025 年度 ESG 报告',
       'vi_source_base code 600900.SH-S033', '（无）', '新增来源行',
       'Phase 4.1：补出处', '新浪财经公告页',
       '用于 F016 中「水能利用提高率 4.68%」的出处；已抽样核对', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 新增来源 S033 2025 年度 ESG 报告');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '小米 新增来源 S033 MiniMax 配售及可转换债券公告',
       'vi_source_base code 01810.HK-S033', '（无）', '新增来源行',
       'Phase 4.1：补出处', '港交所披露易 2026-07-10',
       '用于更正 F051／F055 的募资拆分口径；已读原文', 21
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 21 AND l.title = '小米 新增来源 S033 MiniMax 配售及可转换债券公告');

COMMIT;
