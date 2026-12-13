-- 2026-12-12 Phase 4.1 补充（用户确认的三项）：
--   1) F001 标题改为按已核数字加总的口径（约 1,544 万吨）；
--   2) F021 中岳阳林纸、五洲特纸、仙鹤股份三项改为对照 2025 年年度报告原文核验，并新增 3 条来源（S033—S035）；
--   3) S014 出版方更正（已在前一迁移完成，本文件不再改动）。
-- 依据：三份年报 PDF 全文抽取（岳阳林纸 448,347 字符、五洲特纸 430,456 字符、仙鹤股份 496,405 字符），核对「主要会计数据和财务指标」表。
BEGIN;
LOCK TABLE vi_source_base IN SHARE ROW EXCLUSIVE MODE;
LOCK TABLE vi_fact_base IN SHARE ROW EXCLUSIVE MODE;

-- 1) F001 标题改为加总口径
UPDATE vi_fact_base
SET title='浆纸产能约 1,544 万吨',
    notes=concat_ws(E'\n', nullif(notes,''),
      '2026-12-12 口径修订：标题由「浆纸产能约 1,600 万吨」改为「浆纸产能约 1,544 万吨」＝2025 年末「超过 1,400 万吨」＋2026 年新增 14＋70＋60 万吨；基数口径为下限，实际产能不低于该值。')
WHERE id=1680 AND company_id=2 AND title='浆纸产能约 1,600 万吨';

-- 2) 新增三家同业 2025 年年度报告（显式 code：S033—S035）
INSERT INTO vi_source_base (company_id,code,title,publisher,publish_date,url,classification,verify_status,summary,notes)
SELECT c.id, v.code, v.title, v.publisher, v.publish_date::date, v.url, v.classification, v.verify_status, v.summary, v.notes
FROM vi_company_base c
CROSS JOIN (VALUES
 ('002078.SZ-S033','岳阳林纸股份有限公司 2025 年年度报告','岳阳林纸（巨潮资讯网）','2026-03-11',
  'https://static.cninfo.com.cn/finalpage/2026-03-11/1225003935.PDF',
  '财报','已读原文',
  '2025 年营业收入 8,665,099,230.20 元（86.65 亿元，+6.78%）、归母净利润 −234,966,477.66 元（−2.35 亿元，−236.66%）、扣非归母净利润 −281,364,909.32 元、利润总额 −249,893,479.26 元。',
  '巨潮资讯网 PDF，全文抽取 448,347 字符。主要会计数据表：营业收入 8,665,099,230.20 元（2024 年 8,114,806,200.67 元）；归属于上市公司股东的净利润 −234,966,477.66 元（2024 年 171,931,353.99 元）。'),
 ('002078.SZ-S034','五洲特种纸业集团股份有限公司 2025 年年度报告','五洲特纸（巨潮资讯网）','2026-04-18',
  'https://static.cninfo.com.cn/finalpage/2026-04-18/1225117869.PDF',
  '财报','已读原文',
  '2025 年营业收入 8,884,390,441.60 元（88.84 亿元，+16.05%）、归母净利润 244,748,890.80 元（2.45 亿元，−32.36%）、扣非归母净利润 227,435,028.35 元（−30.48%）、基本每股收益 0.51 元（−43.33%）、利润总额 265,121,302.92 元（−36.49%）。',
  '巨潮资讯网 PDF，全文抽取 430,456 字符。年度报告摘要：https://static.cninfo.com.cn/finalpage/2026-04-18/1225118323.PDF'),
 ('002078.SZ-S035','仙鹤股份有限公司 2025 年年度报告','仙鹤股份（巨潮资讯网）','2026-04-29',
  'https://static.cninfo.com.cn/finalpage/2026-04-29/1225230252.PDF',
  '财报','已读原文',
  '2025 年营业收入 12,342,882,151.72 元（123.43 亿元，+20.14%）、归母净利润 1,012,618,607.21 元（10.13 亿元，+0.88%）、扣非归母净利润 914,577,122.01 元（−1.99%）、基本每股收益 1.43 元（2024 年 1.42 元）、经营活动现金流量净额 789,205,084.52 元（+96.26%）。',
  '巨潮资讯网 PDF，全文抽取 496,405 字符。年度报告摘要：https://static.cninfo.com.cn/finalpage/2026-04-29/1225229922.PDF')
) AS v(code,title,publisher,publish_date,url,classification,verify_status,summary,notes)
WHERE c.code='002078.SZ'
  AND NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.company_id=c.id AND s.title=v.title);

-- 3) F021：把「未逐项打开年报原文」的说明替换为已核实的表述，并追加复核记录
UPDATE vi_fact_base
SET notes = concat_ws(E'\n',
      replace(notes, '其中岳阳林纸、五洲特纸、仙鹤股份为具名媒体或数据服务商转述，未逐项打开年报原文。',
                     '岳阳林纸、五洲特纸、仙鹤股份三项原为具名媒体或数据服务商转述，已于 2026-12-12 对照 2025 年年度报告原文核实（见下条复核记录）。'),
      '2026-12-12 复核（年报原文）：岳阳林纸营业收入 8,665,099,230.20 元、归母净利润 −234,966,477.66 元（S033）；五洲特纸营业收入 8,884,390,441.60 元、归母净利润 244,748,890.80 元、同比 −32.36%、基本每股收益 0.51 元（S034）；仙鹤股份归母净利润 1,012,618,607.21 元、同比 +0.88%、基本每股收益 1.43 元、营业收入 12,342,882,151.72 元（S035）。三项均与本条陈述一致。')
WHERE id=1703 AND company_id=2
  AND notes LIKE '%未逐项打开年报原文%'
  AND notes NOT LIKE '%2026-12-12 复核（年报原文）%';

-- 4) 变更日志
INSERT INTO vi_change_log_base (change_date,title,target,old_value,new_value,reason,basis,verification,company_id)
SELECT DATE '2026-12-12', v.title, v.target, v.old_value, v.new_value, v.reason, v.basis, v.verification, 2
FROM (VALUES
 ('太阳纸业 F001 标题改为加总口径约 1,544 万吨',
  'vi_fact_base 1680 title、notes',
  '标题「浆纸产能约 1,600 万吨」',
  '标题「浆纸产能约 1,544 万吨」；notes 追加口径修订说明',
  '用户确认：标题改为按已核数字加总的口径',
  '2025 年年度报告「年浆纸产能超过 1,400 万吨」＋2026 年新增 14＋70＋60 万吨',
  '2026-12-12 核验 notes 中三项新增产能的出处'),
 ('太阳纸业 F021 三家同业改用年报原文核验并新增 3 条来源',
  'vi_fact_base 1703 notes、vi_source_base（新增 S033—S035）',
  '岳阳林纸、五洲特纸、仙鹤股份三项为媒体或数据服务商转述',
  '三项均对照 2025 年年度报告原文核实，数字与陈述一致；新增 3 条来源记录（已读原文）',
  '用户确认：逐项打开年报原文',
  '岳阳林纸（https://static.cninfo.com.cn/finalpage/2026-03-11/1225003935.PDF）、五洲特纸（https://static.cninfo.com.cn/finalpage/2026-04-18/1225117869.PDF）、仙鹤股份（https://static.cninfo.com.cn/finalpage/2026-04-29/1225230252.PDF）2025 年年度报告',
  '三份 PDF 全文抽取后核对主要会计数据表')
) AS v(title,target,old_value,new_value,reason,basis,verification)
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id=2 AND l.title=v.title);

COMMIT;
