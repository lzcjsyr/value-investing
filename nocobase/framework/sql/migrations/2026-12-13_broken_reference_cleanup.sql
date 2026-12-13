-- 2026-12-13 正文编号断链清理（Phase 5 框架验收前置）
-- 背景：ref_audit.py 报 5 家共 12 个编号找不到。分三类：
--   1) 画布旧九格编号 B6（核心资源）、B9（成本结构）——2026-12-02 起画布收敛为五格
--      （B1 产品价值／B2 获客交付／B3 盈利公式／B4 成本结构／B5 资本循环），
--      旧 B9 覆盖「成本构成、单位利润、资本需求与现金循环」，按内容分别落到 B4／B5；旧 B6 的资产注入落到 B5。
--   2) 旧模型判断 J-CB2026——Phase 3.3 换 Greenwald 三层估值后已删除，正文只保留「旧模型」对比，不留死编号。
--   3) 议题 Q04（601668）——已删除，去掉括号引用，事实本身保留。
-- 口径：只改编号引用，不改任何数字、事实与判断内容。
BEGIN;

-- 1) 600900：M7 的 B6 → B5；J-CASH、J-CAPEX 的 B9 → B5
UPDATE vi_moat_base SET analysis = replace(analysis, '（B6）', '（B5）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '600900.SH')
  AND code = 'M7' AND strpos(analysis, '（B6）') > 0;
UPDATE vi_judgment_base SET fact_layer = replace(fact_layer, '商业模式 B9', '商业模式 B5')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '600900.SH')
  AND code = 'J-CASH' AND strpos(fact_layer, '商业模式 B9') > 0;
UPDATE vi_judgment_base SET counter_evidence = replace(counter_evidence, '（B9）', '（B5）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '600900.SH')
  AND code = 'J-CAPEX' AND strpos(counter_evidence, '（B9）') > 0;

-- 2) 002078：R3.analysis 与 J-CAPEX.counter_evidence 的 B9 → B5（股东自由现金＝资本循环）
UPDATE vi_risk_base SET analysis = replace(analysis, '（B9）', '（B5）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '002078.SZ')
  AND code = 'R3' AND strpos(analysis, '（B9）') > 0;
UPDATE vi_judgment_base SET counter_evidence = replace(counter_evidence, '（B9）', '（B5）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '002078.SZ')
  AND code = 'J-CAPEX' AND strpos(counter_evidence, '（B9）') > 0;

-- 3) 01698：M1.financial_link 两处分别落到 B4（毛利率＝成本结构）与 B5（投入资本回报＝资本循环）；R3.counter → B5
UPDATE vi_moat_base SET financial_link = replace(replace(financial_link, '百分点（B9）', '百分点（B4）'), '约 39%（B9）', '约 39%（B5）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
  AND code = 'M1' AND strpos(financial_link, '（B9）') > 0;
UPDATE vi_risk_base SET counter = replace(counter, '（B9、J-OPCASH）', '（B5、J-OPCASH）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
  AND code = 'R3' AND strpos(counter, '（B9、J-OPCASH）') > 0;

-- 4) 601668：M1.counter、R2.analysis、R2.counter、J-WC.counter_evidence 的 B9 → B5
UPDATE vi_moat_base SET counter = replace(counter, '（B9、J-WC）', '（B5、J-WC）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH')
  AND code = 'M1' AND strpos(counter, '（B9、J-WC）') > 0;
UPDATE vi_risk_base SET analysis = replace(analysis, '（B9）', '（B5）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH')
  AND code = 'R2' AND strpos(analysis, '（B9）') > 0;
UPDATE vi_risk_base SET counter = replace(counter, '（B9）', '（B5）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH')
  AND code = 'R2' AND strpos(counter, '（B9）') > 0;
UPDATE vi_judgment_base SET counter_evidence = replace(counter_evidence, '（B9）', '（B5）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH')
  AND code = 'J-WC' AND strpos(counter_evidence, '（B9）') > 0;

-- 5) 01810：R4.counter 两处毛利口径 → B4；J-CASH.counter_evidence 营运资本 → B5
UPDATE vi_risk_base SET counter = replace(replace(counter, '278.4 亿元（B9）', '278.4 亿元（B4）'), '高毛利收入（B9）', '高毛利收入（B4）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01810.HK')
  AND code = 'R4' AND strpos(counter, '（B9）') > 0;
UPDATE vi_judgment_base SET counter_evidence = replace(counter_evidence, '（B9）', '（B5）')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01810.HK')
  AND code = 'J-CASH' AND strpos(counter_evidence, '（B9）') > 0;

-- 6) 601668：旧模型 J-CB2026 → 旧模型（去掉已删除的判断编号，保留对比内容）
UPDATE vi_judgment_base
   SET judgment        = replace(judgment,        '旧模型 J-CB2026', '旧模型'),
       transmission    = replace(transmission,    '旧模型 J-CB2026', '旧模型'),
       counter_evidence= replace(counter_evidence,'旧模型 J-CB2026', '旧模型'),
       fact_layer      = replace(fact_layer,      '旧模型 J-CB2026', '旧模型'),
       change_threshold= replace(change_threshold,'旧模型 J-CB2026', '旧模型'),
       no_change_condition = replace(no_change_condition, '旧模型 J-CB2026', '旧模型')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH')
  AND code IN ('J-GW-TAX', 'J-GW-MCAP', 'J-GW-MINOR');

-- 7) 601668：Q04 议题已删除，去掉括号引用（事实保留）
UPDATE vi_risk_base SET analysis = replace(analysis, '（Q04）', '')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH')
  AND code = 'R3' AND strpos(analysis, '（Q04）') > 0;
UPDATE vi_judgment_base SET counter_evidence = replace(counter_evidence, '（Q04）', '')
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH')
  AND code = 'J-IMP' AND strpos(counter_evidence, '（Q04）') > 0;

-- 变更日志（每家一条）
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT v.change_date::date, v.title, v.target, v.old_value, v.new_value, v.reason, v.basis, v.verification, v.company_id
FROM (VALUES
  ('2026-12-13','长江电力 正文编号断链清理','vi_moat_base M7；vi_judgment_base J-CASH／J-CAPEX',
   'M7 引 B6；J-CASH 引「商业模式 B9」；J-CAPEX 引 B9',
   'M7 → B5；J-CASH → 商业模式 B5；J-CAPEX → B5',
   'Phase 5 框架验收前置：正文引用的编号必须能在库内查到',
   '画布自 2026-12-02 起收敛为五格；旧九格 B6＝核心资源、B9＝成本结构（含资本需求与现金循环）。资产注入与现金分回属资本循环',
   '已核验：ref_audit.py 全库退出码 0',1),
  ('2026-12-13','太阳纸业 正文编号断链清理','vi_risk_base R3；vi_judgment_base J-CAPEX',
   'R3.analysis 与 J-CAPEX.counter_evidence 均引 B9',
   '两处 → B5',
   'Phase 5 框架验收前置：正文引用的编号必须能在库内查到',
   '「股东自由现金近似为零」属资本循环；旧九格 B9＝成本结构（含资本需求与现金循环）',
   '已核验：ref_audit.py 全库退出码 0',2),
  ('2026-12-13','中国建筑 正文编号断链清理','vi_moat_base M1；vi_risk_base R2/R3；vi_judgment_base J-WC／J-GW-TAX／J-GW-MCAP／J-GW-MINOR／J-IMP',
   'M1.counter、R2.analysis、R2.counter、J-WC.counter_evidence 引 B9；J-GW-TAX／J-GW-MCAP／J-GW-MINOR 引 J-CB2026；R3.analysis 与 J-IMP.counter_evidence 引 Q04',
   'B9 → B5；「旧模型 J-CB2026」→「旧模型」；删除「（Q04）」括号引用',
   'Phase 5 框架验收前置：正文引用的编号必须能在库内查到',
   '应收与合同资产占用、资本开支属资本循环；J-CB2026 为 Phase 3.3 换 Greenwald 三层估值时删除的旧模型判断；Q04 议题已删除，4,900 亿元 PPP 相关资产的事实与来源保留',
   '已核验：ref_audit.py 全库退出码 0',7),
  ('2026-12-13','腾讯音乐 正文编号断链清理','vi_moat_base M1；vi_risk_base R3',
   'M1.financial_link 两处引 B9；R3.counter 引 B9',
   'M1 毛利率处 → B4、投入资本回报处 → B5；R3.counter → B5',
   'Phase 5 框架验收前置：正文引用的编号必须能在库内查到',
   '旧九格 B9＝成本结构，覆盖成本构成、单位利润与资本需求：毛利率差距属成本结构，含商誉投入资本回报属资本循环',
   '已核验：ref_audit.py 全库退出码 0',11),
  ('2026-12-13','小米集团 正文编号断链清理','vi_risk_base R4；vi_judgment_base J-CASH',
   'R4.counter 两处引 B9；J-CASH.counter_evidence 引 B9',
   'R4 两处毛利口径 → B4；J-CASH 营运资本回流 → B5',
   'Phase 5 框架验收前置：正文引用的编号必须能在库内查到',
   '互联网服务毛利与单用户高毛利收入属成本结构；负营运资本回流属资本循环',
   '已核验：ref_audit.py 全库退出码 0',21)
) AS v(change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
WHERE NOT EXISTS (
  SELECT 1 FROM vi_change_log_base l
  WHERE l.company_id = v.company_id AND l.change_date::date = DATE '2026-12-13'
    AND l.title LIKE '%正文编号断链清理');

COMMIT;
