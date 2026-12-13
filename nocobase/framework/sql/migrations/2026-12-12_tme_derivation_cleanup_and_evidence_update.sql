-- =====================================================================
-- 2026-12-12 腾讯音乐批次：执行用户决定并补充最新证据
--   ① 研究推导不是事实，全部清掉：删除 F031 陈述中的估值模型推导子句及相应备注
--   ② 遇到不一致以最新可靠证据为准：F022 热歌来源比例的统计年度 2024 → 2025（Sensor Tower）
--   ③ F011 补充 2026-12-12 最新公开证据（只补出处，不改陈述）
--   另新增来源 S079（证券时报）
-- =====================================================================
BEGIN;

-- ---------------------------------------------------------------------
-- 1. 新增来源 S079
-- ---------------------------------------------------------------------
INSERT INTO vi_source_base (company_id,code,title,publisher,publish_date,url,classification,verify_status,summary,notes)
SELECT c.id, v.code, v.title, v.publisher, v.publish_date::date, v.url, v.classification, v.verify_status, v.summary, v.notes
FROM vi_company_base c
CROSS JOIN (VALUES
 ('01698.HK-S079','证券时报「e公司观察」：腾讯音乐 VS 汽水音乐——搜索与推荐的对决','证券时报','2026-03-18',
  'https://stcn.com/article/detail/3684308.html',
  '行业资料','已抽样核对',
  'Sensor Tower 数据显示，2025 年汽水音乐 TOP1000 热歌中 86% 由抖音推动；截至 2025 年末汽水音乐月活已达 1.4 亿，超过网易云音乐。',
  '用于核对汽水音乐热歌来源比例的统计年度与出处；Sensor Tower 原始样本表未取得')
) AS v(code,title,publisher,publish_date,url,classification,verify_status,summary,notes)
WHERE c.id = 11
  AND NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.company_id = 11 AND s.code = v.code);

-- ---------------------------------------------------------------------
-- 2. F022 统计年度更正（2024 → 2025，Sensor Tower）
-- ---------------------------------------------------------------------
UPDATE vi_fact_base
SET statement = replace(statement, '（2024 年）', '（2025 年，Sensor Tower）'),
    notes = concat_ws(E'\n', nullif(notes,''),
      '2026-12-12 更正：按「遇到不一致以最新可靠证据为准」，86%／54% 的统计年度由 2024 年改为 2025 年——证券时报 2026-03-18 引 Sensor Tower：2025 年汽水音乐 TOP1000 热歌中 86% 由抖音推动（S079）；腾讯网 2026-02-21、钛媒体 2025-12-16、36 氪 2026-04-01 引同一组 86%／54% 但未标年度，另有下载站转述称「2024 年数据」，来源不可靠。Sensor Tower 原始样本表仍未取得；采购条款、各平台曲库数与覆盖率维持待核验。')
WHERE id = 2583 AND company_id = 11
  AND statement LIKE '%（2024 年）%'
  AND coalesce(notes,'') NOT LIKE '%2026-12-12 更正：%';

-- ---------------------------------------------------------------------
-- 3. F011 补充最新公开证据（不改陈述）
-- ---------------------------------------------------------------------
UPDATE vi_fact_base
SET notes = concat_ws(E'\n', nullif(notes,''),
  '2026-12-12 复核：最新公开证据——QuestMobile 2026 年 6 月汽水音乐月活 1.67 亿、同比 +68.7%（华尔街见闻 2026-09-09 转述，http://www.shturl.cc/f981098d9202b97139c1af264d6cf771）；野村 2026 年 9 月报告引述专家称 7 月日活超 5,000 万、年底目标 6,000 万，普通会员 8 元/月（新浪财经／看点资讯 2026-12-09，https://cj.sina.com.cn/articles/view/7879776882/1d5abda7206801pu9t）。7 月月活 1.7 亿、日活 5,969 万、番茄音乐 4,553 万、iOS 榜位、SVIP 18 元与 EP 净增仍无同月原表；现有证据与陈述不冲突，未改陈述，维持待核验。')
WHERE id = 2568 AND company_id = 11
  AND coalesce(notes,'') NOT LIKE '%2026-12-12 复核：%';

-- ---------------------------------------------------------------------
-- 4. F031 删除估值模型推导子句及相应备注
-- ---------------------------------------------------------------------
UPDATE vi_fact_base
SET statement = regexp_replace(statement, '按估值模型口径[^。]*。', ''),
    notes = concat_ws(E'\n', regexp_replace(notes, '隐含约 6 倍需[^。]*。', ''),
      '2026-12-12 复核：按用户决定「研究推导不是事实，这类全部清掉」，已删除陈述末尾「按估值模型口径（以估值模型结论为准），市场给主营三块的隐含倍数约 6 倍（零增长下约 17% 的要求回报）」及相应核验标准；其余卖方倍数与目标价仍待逐家原件核对，维持待核验。')
WHERE id = 2594 AND company_id = 11
  AND statement LIKE '%按估值模型口径%';

-- ---------------------------------------------------------------------
-- 5. S070 备注同步清理
-- ---------------------------------------------------------------------
UPDATE vi_source_base
SET notes = regexp_replace(notes, '隐含约 6 倍是研究模型自身推算。', '')
WHERE id = 1359 AND notes LIKE '%隐含约 6 倍是研究模型自身推算。%';

-- ---------------------------------------------------------------------
-- 6. 变更日志
-- ---------------------------------------------------------------------
INSERT INTO vi_change_log_base (change_date,title,target,old_value,new_value,reason,basis,verification,company_id)
SELECT DATE '2026-12-12', v.title, v.target, v.old_value, v.new_value, v.reason, v.basis, v.verification, v.company_id
FROM (VALUES
 (11,'腾讯音乐 F031 删除估值模型推导子句',
  'vi_fact_base id 2594 statement、notes',
  '……按估值模型口径（以估值模型结论为准），市场给主营三块的隐含倍数约 6 倍（零增长下约 17% 的要求回报）。',
  '（该句已删除）',
  '用户决定：研究推导不是事实，这类全部清掉',
  '用户 2026-12-12 指示',
  '该子句为估值模型自身推算，非可核事实；其余卖方倍数与目标价维持待核验'),
 (11,'腾讯音乐 F022 热歌来源统计年度更正为 2025 年',
  'vi_fact_base id 2583 statement、notes',
  '汽水前 1,000 首热歌 86% 来自抖音、54% 从抖音冷启动走红（2024 年）',
  '汽水前 1,000 首热歌 86% 来自抖音、54% 从抖音冷启动走红（2025 年，Sensor Tower）',
  '用户决定：遇到不一致以最新可靠证据为准',
  'S079 证券时报 2026-03-18 引 Sensor Tower',
  '2024 年仅见于下载站转述；腾讯网、钛媒体、36 氪引同一组数字但未标年度；Sensor Tower 原始样本表未取得，维持待核验'),
 (11,'腾讯音乐 F011 补充 2026-12-12 最新公开证据',
  'vi_fact_base id 2568 notes',
  '（notes 无 2026-12-12 记录）',
  'notes 追加 QuestMobile 2026 年 6 月月活 1.67 亿（同比 +68.7%）与野村引述专家 7 月日活超 5,000 万两条最新证据',
  'Phase 4.1：只补出处与状态',
  '华尔街见闻 2026-09-09、新浪财经／看点资讯 2026-12-09',
  '与陈述不冲突，未改陈述；7 月月活 1.7 亿、日活 5,969 万等仍无同月原表，维持待核验'),
 (11,'腾讯音乐 新增来源 S079（证券时报：腾讯音乐 VS 汽水音乐）',
  'vi_source_base company_id=11',
  '（无）',
  '01698.HK-S079',
  'F022 统计年度更正需要可核出处',
  '证券时报 2026-03-18',
  '已核对文中 Sensor Tower 2025 年 TOP1000 热歌 86% 由抖音推动')
) AS v(company_id,title,target,old_value,new_value,reason,basis,verification)
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = v.company_id AND l.title = v.title);

COMMIT;
