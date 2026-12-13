-- 2026-12-13 事实出处对齐与研究推导清理（Phase 4.1 遗留）
-- 背景：审计「事实已核验但来源为 待核验／仅定位入口」共 7 条，逐条处理：
--   F008／F026（01698）：notes 中实际引用的一手资料是 S080／S054，source_id 却挂在通用数据行 S009；
--   F016（600900）：source_id 挂在卖方研究汇编 S019，按更严口径不算出处，实际支撑是 S033（ESG 报告）与 S001（年报）；
--   F026（601668）：事实已核验但来源 S022 记「仅定位入口」，本次补核验留痕并把来源状态上调为「已抽样核对」；
--   F017（01698）：陈述为研究推导（4 个分句中 3 个为推导或评价），无备注、来源为通用数据行，按口径删除。
-- 其余 2 条（01698.HK-F012／F013，来源 S007 业绩电话会官方回放）维持原状：
--   事实核验依据是公开英文口译转录（The Motley Fool），来源行备注已写明「转录有口译和识别误差，具体引述待与官方录音核对」，
--   不擅自上调 S007 状态。

BEGIN;

-- 1) 01698.HK-F008 交易对价与商誉 → 出处改挂中期财务报表 S080
UPDATE vi_fact_base SET
  source_id = (SELECT id FROM vi_source_base WHERE code = '01698.HK-S080'),
  notes = concat_ws(E'\n', nullif(notes, ''),
    '2026-12-13 出处对齐：原 source_id 为 01698.HK-S009（财务报表数据来源，仅定位入口的通用数据行）；本条数字出自 2026 年上半年简明合并中期财务报表（01698.HK-S080，已读原文），改挂 S080。')
WHERE code = '01698.HK-F008';

-- 2) 01698.HK-F026 授权期限与付费方式 → 出处改挂 2025 年 Form 20-F S054
UPDATE vi_fact_base SET
  source_id = (SELECT id FROM vi_source_base WHERE code = '01698.HK-S054'),
  notes = concat_ws(E'\n', nullif(notes, ''),
    '2026-12-13 出处对齐：原 source_id 为 01698.HK-S009（通用数据行）；本条口径出自 2025 年 Form 20-F 第 73–74 页（01698.HK-S054，已读原文），改挂 S054。')
WHERE code = '01698.HK-F026';

-- 3) 600900.SH-F016 六库联调增发 → 出处改挂 2025 年度 ESG 报告 S033
UPDATE vi_fact_base SET
  source_id = (SELECT id FROM vi_source_base WHERE code = '600900.SH-S033'),
  notes = concat_ws(E'\n', nullif(notes, ''),
    '2026-12-13 按更严口径改挂出处：原 source_id 为 600900.SH-S019（岗底斯转述卖方研究汇编，按口径不算出处）；节水增发电量 140.1 亿千瓦时与水能利用提高率 4.68% 出自 2025 年度 ESG 报告（S033），「70 万千瓦及以上级巨型水轮发电机组 86 台」与节水增发电量出自 2025 年年报（S001），改挂 S033。')
WHERE code = '600900.SH-F016';

-- 4) 601668.SH-F026 规模、信用与超高层 → 补核验留痕；S022 状态上调
UPDATE vi_fact_base SET
  notes = concat_ws(E'\n', nullif(notes, ''),
    '2026-12-13 核验：2024 年度业绩说明会（上证路演中心，2025-04-21）企业介绍逐项印证——「位居2024年《财富》世界500强榜单第14位…《工程新闻记录》（ENR）"全球最大250家工程承包商"榜单首位」「国际三大评级机构标普、穆迪、惠誉对中国建筑的评级分别为A/A2/A，展望维持"稳定"」「经营区域覆盖我国各省区市以及海外近百个国家和地区」「国内绝大多数的300米以上超高层建筑，众多技术含量高、结构形式复杂的建筑均由中国建筑承建」：https://roadshow.sseinfo.com/activityDetails/32130 ；2024 年年度报告（2025-04-16）董事长致辞「继续保持全球建筑行业最高信用评级」：http://static.sse.com.cn/disclosure/listedinfo/announcement/c/new/2025-04-16/601668_20250416_6RX2.pdf')
WHERE code = '601668.SH-F026';

UPDATE vi_source_base SET
  verify_status = '已抽样核对',
  notes = concat_ws(E'\n', nullif(notes, ''),
    '2026-12-13 状态上调：原「仅定位入口」低估了实际取证程度——年报 PDF 已在上交所披露平台读到（http://static.sse.com.cn/disclosure/listedinfo/announcement/c/new/2025-04-16/601668_20250416_6RX2.pdf），且 2024 年度业绩说明会公开页面逐项印证了挂靠事实 601668.SH-F026 的全部表述（https://roadshow.sseinfo.com/activityDetails/32130 ）。全文未逐页下载，故记「已抽样核对」而非「已读原文」。')
WHERE code = '601668.SH-S022';

-- 5) 01698.HK-F017 负营运资本释放现金 → 研究推导，按口径删除
DELETE FROM vi_fact_base WHERE code = '01698.HK-F017';

-- 变更日志
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id) VALUES
(DATE '2026-12-13',
 '事实出处对齐（3 条）',
 'vi_fact_base.source_id：01698.HK-F008／01698.HK-F026／600900.SH-F016',
 'F008→01698.HK-S009；F026→01698.HK-S009；F016→600900.SH-S019（卖方研究汇编）',
 'F008→01698.HK-S080；F026→01698.HK-S054；F016→600900.SH-S033',
 '出处与备注中实际引用的一手资料不一致；按更严口径，卖方汇编不算出处',
 '各条 notes 中登记的一手资料 URL 与页码',
 '2026-12-13 逐条比对 notes 与来源行',
 NULL),
(DATE '2026-12-13',
 '601668.SH-F026 核验留痕与来源状态上调',
 'vi_fact_base（601668.SH-F026）、vi_source_base（601668.SH-S022）',
 'F026 无备注；S022 verify_status=仅定位入口',
 'F026 补核验留痕；S022 verify_status=已抽样核对',
 '已核验事实的来源状态偏低，取证程度与状态不符',
 '2024 年度业绩说明会（上证路演中心）企业介绍、2024 年年度报告（上交所）董事长致辞',
 '2026-12-13 搜索取证，逐项印证',
 7),
(DATE '2026-12-13',
 '删除研究推导型事实',
 'vi_fact_base：01698.HK-F017（负营运资本释放现金）',
 '预收会员费和应付版权方构成负营运资本，随收入增长释放现金，所以经营现金流约等于经调整净利；资本开支（固定资产＋无形资产）很轻。',
 '（已删除，编号不复用）',
 '按口径「研究推导不是事实」清理；原条无备注、来源为通用数据行',
 '相关原始数字仍在库内：vi_fin_stmt_base（递延收入（流动／非流动）、应付账款）与指标 01698.HK-D028 经营活动现金流量净额、01698.HK-D029 资本开支；该洞察属判断层，由用户决定是否写入判断',
 '2026-12-13 逐句判定：4 个分句中 3 个为推导或评价',
 11);

COMMIT;
