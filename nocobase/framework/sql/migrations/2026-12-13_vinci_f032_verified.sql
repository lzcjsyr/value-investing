-- 2026-12-13 Phase 4.2 遗留：601668.SH-F032「万喜利润来源结构」核验收口 + 万喜实体 key_metrics
-- 背景：F032 备注里最后一项待核验是「分部收入两位小数口径（67.33／47.96／122.19／296.12／332.41 亿欧元）
--       与新闻稿整数口径存在精度差异，待 S029 原页复核」；S029 原页本次仍取不到正文。
-- 本次证据：VINCI 2025 年通用注册文件（URD，年报）"Simplified organisation chart and 2025 revenue" 页
--   VINCI 74,599；CONCESSIONS 12,219；ENERGY SOLUTIONS 29,612；CONSTRUCTION 33,241；
--   VINCI AIRPORTS 4,796；VINCI AUTOROUTES 6,733；VINCI ENERGIES 21,608；COBRA IS 8,004；
--   VINCI CONSTRUCTION 32,137；VINCI IMMOBILIER 1,105；VINCI HIGHWAYS 543；其他特许经营 148（单位：百万欧元）
--   → 五个两位小数分部收入全部对上（332.41／296.12／122.19／47.96／67.33 亿欧元），与 S046 新闻稿整数口径一致，无冲突。
-- 处理：新增来源行（自动编号，应为 601668.SH-S051）、F032 置为已核验并留痕、补万喜实体 key_metrics。
BEGIN;

INSERT INTO vi_source_base (title, publisher, url, classification, verify_status, summary, notes, company_id)
VALUES (
  '万喜（VINCI）2025 年通用注册文件（URD）：组织架构与 2025 年分部收入',
  'VINCI SA',
  'https://db.srnav.com/storage/v1/object/public/document-pdfs/8b263522-3a07-4ec9-bc2f-adcab6e1e95b.pdf',
  '财报',
  '已抽样核对',
  '2025 年分部收入（百万欧元）：集团 74,599；特许经营 12,219（机场 4,796、高速公路 6,733、其他 148＋543）；能源解决方案 29,612（VINCI Energies 21,608、Cobra IS 8,004）；建筑 33,241（VINCI Construction 32,137、VINCI Immobilier 1,105）。',
  '2026-12-13：本次读到的是 URD 镜像件（db.srnav.com），另一镜像 https://www.companiesmarketcap.com/universal-registration-documents/575.urd.fr.2025.pdf 同源；官网 vinci.com 入口仍不可达。分部数字与 S046（2026-02-05 全年业绩新闻稿，已读原文）的整数口径一致（332／296／122／67／48 亿欧元）。发布日未在镜像件首页确认，publish_date 留空。',
  7);

UPDATE vi_fact_base SET
  verify_status = '已核验',
  notes = concat_ws(E'\n', nullif(notes, ''),
    '2026-12-13 核验收口：分部收入两位小数口径已由 VINCI 2025 年通用注册文件（URD，年报）核实——'
    '建筑 33,241、能源解决方案 29,612、特许经营 12,219、机场 4,796、高速公路 6,733（百万欧元），'
    '与陈述的 332.41／296.12／122.19／47.96／67.33 亿欧元逐项一致，与 S046 新闻稿整数口径亦一致，无冲突。'
    '占比复核：33,241／74,599＝44.6%（陈述 45%）、29,612／74,599＝39.7%（陈述 40%）、12,219／74,599＝16.4%（陈述 16%）。'
    '至此本条全部数字均有公开一手出处，置为已核验。')
WHERE code = '601668.SH-F032' AND verify_status = '待核验';

UPDATE vi_entity_base SET
  key_metrics = E'营业收入（2025 年）：745.99 亿欧元\n归母净利润（2025 年）：49.03 亿欧元\n分部收入（2025 年）：建筑 332.41 亿欧元（45%）、能源解决方案 296.12 亿欧元（40%）、特许经营 122.19 亿欧元（16%）\n特许经营 EBITDA 利润率（2025 年）：66.9%；建筑营业利润率（2025 年）：4.1%'
WHERE id = 300 AND key_metrics IS NULL;

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
VALUES (DATE '2026-12-13',
  '万喜利润来源结构核验收口',
  'vi_fact_base 601668.SH-F032',
  'verify_status=待核验；分部收入两位小数口径待 S029 原页复核',
  'verify_status=已核验；新增来源 601668.SH-S051（VINCI 2025 年 URD）',
  '最后一项待核验已由年报核实，分部收入与新闻稿整数口径一致',
  'VINCI 2025 URD：集团 74,599；特许经营 12,219；能源解决方案 29,612；建筑 33,241；机场 4,796；高速公路 6,733（百万欧元）',
  '2026-12-13 逐项比对 URD 与 S046 新闻稿；占比复算 44.6%／39.7%／16.4%',
  7),
(DATE '2026-12-13',
  '补万喜实体关键指标',
  'vi_entity_base 300 万喜（VINCI）',
  'key_metrics 为空',
  '营收、归母净利、分部收入与两条利润率',
  '标杆对标实体需要可直接比较的关键指标',
  '全部取自已核验的 601668.SH-F032 及其来源 S046／S051',
  '2026-12-13 与 F032 陈述逐项一致',
  7);

COMMIT;
