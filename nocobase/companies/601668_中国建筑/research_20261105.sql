

-- 2. 依据指标与跟踪指标

WITH co AS (SELECT id FROM vi_company_base WHERE code = '601668.SH')
INSERT INTO vi_lnk_judgment_metrics (judgment_id, metric_id, "createdAt", "updatedAt")
SELECT j.id, m.id, now(), now() FROM vi_judgment_base j JOIN vi_metric_base m ON
  (j.code = 'J-P' AND m.company_id IS NULL AND m.code IN ('NBS.CONSTRUCTION.OUTPUT', 'NBS.RE.NEWSTART'))
  OR (j.code = 'J-Q' AND m.company_id IS NULL AND m.code = 'NBS.PMI.CONSTRUCTION')
WHERE j.company_id = (SELECT id FROM co) ON CONFLICT DO NOTHING;

-- 3. 待办
UPDATE vi_issue_base SET status = '处理中', progress = '三季报核对（2026-11-05）：前三季度营收 13,357 亿元（−14.3%）、归母 287.1 亿元（−24.8%）、减值 101.6 亿元（+27.4%）；三季度单季营收 3,599 亿元（−20.0%）、归母 57.1 亿元。'
  || '没有达到“收入降幅收窄到 −10% 左右、减值少于去年同期”。按四季度收入同比 −10% 到 −15% 推算，2026 年收入约 17,800—18,100 亿元（−13% 到 −15%），比基准 18,796 亿元低 4%—5%；四季度减值按全年约 235 亿元（前三季度已 101.6）需比去年四季度（178.9）少 46 亿元，归母全年约 300—320 亿元，低于基准 357 亿元。'
  || '建议（需你确认）：J-P 2026 年收入转化率 0.414 → 约 0.395（收入约 17,950 亿元），2027 年 0.405 是否同步下调待年报；J-IMP 2026 年减值维持约 235 亿元。'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH') AND code = 'Q02';
UPDATE vi_issue_base SET status = '已解决', progress = '2026-11-05：跟踪脚本（companies/601668_中国建筑/track.py，国家统计局）接入建筑业商务活动指数（月）、全国房地产开发投资与新开工面积（月，累计）、全国建筑业总产值（季，累计），历史从 2021 年起；另接入六家建筑央企同口径的毛利率、ROE、垫资强度。专项债发行暂无稳定公开接口。'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH') AND code = 'Q08';
UPDATE vi_issue_base SET progress = progress || '　2026-11-05：网上公开报道只找到 2016 年一季度（建筑新签 3,483 亿元，+26.9%）等分期数，仍未取得 2014—2016 年全年数。'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH') AND code = 'Q05' AND progress NOT LIKE '%2026-11-05%';

-- 4. 三季报后修正 2026 年假设（你确认，2026-11-05）
UPDATE vi_judgment_base SET judgment = '2026 年 0.395（全年收入约 17,930 亿元，−14%：前三季度 −14.3%、三季度单季约 −20%，2026-11-05 由 0.414 下调）；2027 年起 0.405（收入约 18,390 亿元，比 2026 年回升约 2.6%），之后不变。即收入在 2026 年见底。'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH') AND code = 'J-P';
UPDATE vi_judgment_base SET judgment = '2026 年 34.54%（每股 0.2718 元不变：三季报后归母下调到约 325 亿元，派息率随之由 31.44% 升到 34.54%，2026-11-05），2027 年起回到 32%、每年 +1pt，2035 年 40%（2027 年派息率低于 2026 年，但每股股息仍上升到约 0.277 元）。理由：经营现金流在改善、扩张资本下降，2029 年起 FCFE 高于计划股息；终值按永续增长 1% 计，可持续派息率远高于 40%，40% 偏保守。'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH') AND code = 'J-PAYOUT';
UPDATE vi_issue_base SET status = '处理中', progress = '2026-11-05 已按三季报修正（你确认）：J-P 2026 年收入转化率 0.414 → 0.395（收入约 17,933 亿元，−13.9%），付现成本按核心利润率 6.6% 同步重算；J-PAYOUT 2026 年派息率 31.44% → 34.54%（每股股息 0.2718 元持平）。基准 2026 年归母 357.2 → 325.2 亿元；股息贴现每股价值不变（5.42 元，股息路径未变），现金支持价值降到 5.34 元。'
  || '依据：前三季度营收 13,357 亿元（−14.3%）、三季度单季 −20.0%，归母 287.1 亿元（−24.8%），减值 101.6 亿元（+27.4%）。年报出来后核验全年，2027 年 0.405 一并复核后标“已核验”。'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH') AND code = 'Q02';
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT '2026-11-05', '三季报后下调 2026 年收入并保持每股股息', '逐年假设 2026 年：收入转化率（J-P）、派息率（J-PAYOUT）',
  '收入转化率 0.414（收入约 18,796 亿元）；派息率 31.44%', '收入转化率 0.395（收入约 17,933 亿元）；派息率 34.54%（每股 0.2718 元持平）',
  '三季报前三季度收入 −14.3%、三季度单季约 −20%，没有收窄到“下半年约 −8%”（待办 Q02）', '2026 年三季度报告（营业收入、归母净利、减值）',
  '基准 2026 年归母 357.2 → 325.2 亿元；股息贴现每股价值不变 5.42 元；现金支持价值 5.34 元', c.id, now(), now()
FROM vi_company_base c WHERE c.code = '601668.SH' AND NOT EXISTS (SELECT 1 FROM vi_change_log_base x WHERE x.company_id = c.id AND x.title = '三季报后下调 2026 年收入并保持每股股息');

-- 安全边际只保留 10% 一档（你确认，2026-11-05）
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id, created_at, updated_at)
SELECT '2026-11-05', '安全边际只保留 10% 一档', '估值模型：安全边际（低档 10%、高档取消）', '10% / 30% 两档并列', '10% 一档（关注价＝今天价值×90%）',
  '你确定交易纪律：安全边际用 10%', '用户决定', '关注价只显示一个；估值不变', c.id, now(), now()
FROM vi_company_base c WHERE c.code = '601668.SH' AND NOT EXISTS (SELECT 1 FROM vi_change_log_base x WHERE x.company_id = c.id AND x.title = '安全边际只保留 10% 一档');
