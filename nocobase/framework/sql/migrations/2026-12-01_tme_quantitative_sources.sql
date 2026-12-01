-- 腾讯音乐定量数据来源。报表映射取自 data/fin_stmt.json 的逐科目 source_url。
BEGIN;
SET LOCAL ROLE vi_workbench;
LOCK TABLE vi_source_base IN SHARE ROW EXCLUSIVE MODE;
ALTER TABLE vi_fin_stmt_base ADD COLUMN IF NOT EXISTS doc_id bigint REFERENCES vi_source_base(id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS vi_fin_stmt_doc_idx ON vi_fin_stmt_base (doc_id) WHERE doc_id IS NOT NULL;

CREATE TEMP TABLE tme_dossier (
  source_key text PRIMARY KEY,
  title text,
  publisher text,
  url text,
  existing_title text,
  classification text,
  verify_status text,
  summary text,
  limitations text
) ON COMMIT DROP;

INSERT INTO tme_dossier VALUES
  ('2026Q3-release', '腾讯音乐 2026Q3 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/download/TME+3Q26+EN+ER_1117.pdf', '2026 年第三季度未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2026Q2-release', '腾讯音乐 2026Q2 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/download/TME+2Q26+EN+ER_0811.pdf', '2026 年第二季度未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2026Q1-release', '腾讯音乐 2026Q1 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/download/TME+1Q26+EN+ER_0512.pdf', '2026 年第一季度未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2025Q4-release', '腾讯音乐 2025Q4 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/download/TME+4Q25+EN+ER_0317.pdf', '2025 年第四季度及全年未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2025Q3-release', '腾讯音乐 2025Q3 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/download/TME+3Q25+EN+ER_1112.pdf', '2025 年第三季度未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2025Q2-release', '腾讯音乐 2025Q2 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/download/TME+2Q25+EN+ER_0812.pdf', '2025 年第二季度未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2025Q1-release', '腾讯音乐 2025Q1 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/download/TME+1Q25+EN+ER_0513.pdf', '2025 年第一季度未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2024Q4-release', '腾讯音乐 2024Q4 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/download/TME+4Q24+EN+ER_0318.pdf', '2024 年第四季度及全年未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2024Q3-release', '腾讯音乐 2024Q3 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', '2024 年第三季度未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2024Q2-release', '腾讯音乐 2024Q2 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', '2024 年第二季度未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2024Q1-release', '腾讯音乐 2024Q1 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', '2024 年第一季度未经审计财务业绩及年度股息计划公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2023Q4-release', '腾讯音乐 2023Q4 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2024-03-19-Tencent-Music-Entertainment-Group-Announces-Fourth-Quarter-and-Full-Year-2023-Unaudited-Financial-Results', '2023 年第四季度及全年未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2023Q3-release', '腾讯音乐 2023Q3 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2023-11-14-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2023-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2023Q2-release', '腾讯音乐 2023Q2 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2023-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2023-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2023Q1-release', '腾讯音乐 2023Q1 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2023-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2023-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2022Q4-release', '腾讯音乐 2022Q4 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2023-03-21-Tencent-Music-Entertainment-Group-Announces-Fourth-Quarter-and-Full-Year-2022-Unaudited-Financial-Results', '2022 年第四季度及全年未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2022Q3-release', '腾讯音乐 2022Q3 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2022-11-15-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2022-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2022Q2-release', '腾讯音乐 2022Q2 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2022-08-15-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2022-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2022Q1-release', '腾讯音乐 2022Q1 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2022-05-16-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2022-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2021Q4-release', '腾讯音乐 2021Q4 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2022-03-21-Tencent-Music-Entertainment-Group-Announces-Fourth-Quarter-and-Full-Year-2021-Unaudited-Financial-Results', '2021 年第四季度及全年未经审计财务业绩公告', '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2021Q3-release', '腾讯音乐 2021Q3 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2021-11-08-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2021-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2021Q2-release', '腾讯音乐 2021Q2 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2021-08-16-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2021-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2021Q1-release', '腾讯音乐 2021Q1 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2021-05-17-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2021-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2020Q4-release', '腾讯音乐 2020Q4 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2021-03-22-Tencent-Music-Entertainment-Group-Announces-Fourth-Quarter-and-Full-Year-2020-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2020Q3-release', '腾讯音乐 2020Q3 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2020-11-10-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2020-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2020Q2-release', '腾讯音乐 2020Q2 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2020-08-10-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2020-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2020Q1-release', '腾讯音乐 2020Q1 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2020-05-11-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2020-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2019Q4-release', '腾讯音乐 2019Q4 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2020-03-16-Tencent-Music-Entertainment-Group-Announces-Fourth-Quarter-and-Full-Year-2019-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2019Q3-release', '腾讯音乐 2019Q3 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2019-11-11-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2019-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2019Q2-release', '腾讯音乐 2019Q2 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2019-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2019-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2019Q1-release', '腾讯音乐 2019Q1 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2019-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2019-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2018Q4-release', '腾讯音乐 2018Q4 业绩公告', '腾讯音乐娱乐集团', 'https://ir.tencentmusic.com/2019-03-19-Tencent-Music-Entertainment-Group-Announces-Fourth-Quarter-and-Full-Year-2018-Unaudited-Financial-Results', NULL, '公司公告', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2025Q4-annual', '腾讯音乐 2025 年 Form 20-F', '腾讯音乐娱乐集团', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm', NULL, '财报', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2024Q4-annual', '腾讯音乐 2024 年 Form 20-F', '腾讯音乐娱乐集团', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm', NULL, '财报', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2023Q4-annual', '腾讯音乐 2023 年 Form 20-F', '腾讯音乐娱乐集团', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm', NULL, '财报', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2022Q4-annual', '腾讯音乐 2022 年 Form 20-F', '腾讯音乐娱乐集团', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm', NULL, '财报', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2021Q4-annual', '腾讯音乐 2021 年 Form 20-F', '腾讯音乐娱乐集团', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312522120210/d242038d20f.htm', NULL, '财报', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2020Q4-annual', '腾讯音乐 2020 年 Form 20-F', '腾讯音乐娱乐集团', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm', NULL, '财报', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2019Q4-annual', '腾讯音乐 2019 年 Form 20-F', '腾讯音乐娱乐集团', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459020012674/tme-20f_20191231.htm', NULL, '财报', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2018Q4-annual', '腾讯音乐 2018 年 Form 20-F', '腾讯音乐娱乐集团', 'https://www.sec.gov/Archives/edgar/data/1744676/000156459019012066/tme-20f_20181231.htm', NULL, '财报', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('2026Q2-interim', '腾讯音乐 2026Q2 业绩公告', '腾讯音乐娱乐集团', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm', '2026 年中期报告', '财报', '已读原文', '现行三大报表快照所用披露文件。', NULL),
  ('price-kline', '腾讯音乐 01698 港元不复权历史日线', '腾讯行情', 'https://web.ifzq.gtimg.cn/appstock/app/fqkline/get?param=hk01698,day', NULL, '行情', '数值已核对', '历史日线收盘价，原始取数为腾讯行情，按序列抽查。', '已有港交所逐日核对记录的交易日另引用港交所。'),
  ('price-quote', '腾讯行情 01698 港股报价采集', '腾讯行情', 'https://qt.gtimg.cn/q=hk01698', NULL, '行情', '数值已核对', '从原始采集记录复解析最新价及交易日期。', '接口返回采集时点的最新价，可能是盘中价。'),
  ('fx-quote', '腾讯外汇 HKDCNY 即时报价', '腾讯行情', 'https://qt.gtimg.cn/q=whHKDCNY', NULL, '行情', '数值已核对', '每港元折合人民币。由原始采集记录核对解析结果。', NULL),
  ('bond', '中债国债收益率曲线（10 年）', '中央国债登记结算有限责任公司', 'https://yield.chinabond.com.cn/cbweb-pbc-web/pbc/more?locale=cn_zh', NULL, '行情', '数值已核对', '腾讯音乐订阅的宏观数据；26 条 10 年期数据均与原始采集记录复解析结果一致。', NULL),
  ('fx-kline', '腾讯外汇 HKDCNY 历史日线', '腾讯行情', 'https://web.ifzq.gtimg.cn/appstock/app/fqkline/get?param=whHKDCNY,day', NULL, '行情', '数值已核对', '腾讯音乐估值引用的共用港元兑人民币日线。', NULL),
  ('legacy', '腾讯音乐历史年度数据底稿（东方财富／AKShare）', '东方财富及原研究底稿', 'https://emweb.eastmoney.com/PC_USF10/pages/index.html?code=TME&type=web&color=w#/cwfx', NULL, '财报', '待核验', '原始底稿 data/data_layer.json 的 history 和 year_notes 保留逐年数值、旧口径及取数渠道。', '含历史手录、折算、合计和零值。该编号用于追溯原记录，逐项与法定披露核对状态见数据说明。'),
  ('cloud', '网易云音乐 09899 利润表及利润率计算', '东方财富', 'https://emweb.securities.eastmoney.com/PC_HKF10/FinancialAnalysis/index?type=web&code=09899', NULL, '财报', '数值已核对', '24 个历史数值已用原 AKShare 接口逐期重算一致。', '毛利率＝毛利÷营业额，经营利润率＝经营溢利÷营业额。'),
  ('spotify', 'Spotify SPOT 单季损益表及利润率计算', '东方财富', 'https://emweb.eastmoney.com/PC_USF10/pages/index.html?code=SPOT&type=web&color=w#/cwfx', NULL, '财报', '数值已核对', '30 个历史数值已用原 AKShare 接口逐期重算一致。', '毛利率＝毛利÷营业收入，营业利润率＝营业利润÷营业收入。'),
  ('mau-2025M09', '华金证券行业快报：汽水音乐 2025 年 9 月月活', '华金证券', 'https://pdf.dfcfw.com/pdf/H3_AP202511301791399898_1.pdf', NULL, '外部研究', '数值已核对', '首页转引 QuestMobile 的 12039 万。', '经华金证券转引。'),
  ('mau-2026M03', 'QuestMobile 2026 年 3 月汽水音乐月活（199IT 转引）', '199IT／新浪科技', 'https://finance.sina.com.cn/tech/roll/2026-04-29/doc-inhweskv0812172.shtml', NULL, '行业资料', '数值已核对', '3 月约 1.56 亿（15605 万）；4 月 29 日是报道日期。', '经 199IT 转引。'),
  ('mau-2026M06', 'QuestMobile 2026 年 6 月汽水音乐月活（虎嗅转引）', '虎嗅', 'https://m.huxiu.com/article/4889941.html?type=text', NULL, '行业资料', '数值已核对', '6 月约 1.67 亿，同比增长 68.7%。', '经虎嗅转引。'),
  ('mau-2026M07', '汽水音乐 2026 年 7 月月活（旧研究底稿）', '原研究底稿', NULL, NULL, '行业资料', '待核验', '腾讯音乐原研究底稿记为约 1.70 亿，注明第三方监测。', '底稿未留下统计机构、原始报告或链接，公开信息不足以核实该月月活。');

INSERT INTO vi_source_base
  (company_id, title, publisher, url, source_type, classification, source_category,
   reliability_grade, material_type, verify_status, summary, limitations)
SELECT c.id, d.title, d.publisher, d.url,
       CASE WHEN classification='公司公告' THEN '临时公告' WHEN source_key LIKE '%-annual' THEN '定期报告' ELSE '数据库取数' END,
       classification,
       CASE WHEN publisher='腾讯音乐娱乐集团' THEN '公司发布'
            WHEN source_key='bond' THEN '公共机构发布' ELSE '第三方发布' END,
       CASE WHEN publisher='腾讯音乐娱乐集团' OR source_key='bond' THEN '一级·高可信'
            WHEN verify_status='待核验' THEN '三级·参考线索' ELSE '二级·有条件采信' END,
       CASE classification WHEN '财报' THEN '财报' WHEN '公司公告' THEN '公告'
            WHEN '行情' THEN '行情数据' WHEN '外部研究' THEN '研究报告' ELSE '统计数据' END,
       verify_status, summary, limitations
FROM tme_dossier d CROSS JOIN vi_company_base c
WHERE c.code='01698.HK' AND d.existing_title IS NULL
  AND NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.company_id=c.id AND s.title=d.title)
ORDER BY d.source_key;

CREATE TEMP VIEW tme_resolved_source AS
SELECT d.source_key, s.id
FROM tme_dossier d JOIN vi_company_base c ON c.code='01698.HK'
JOIN vi_source_base s ON s.company_id=c.id
  AND (CASE WHEN d.existing_title IS NULL THEN s.title=d.title ELSE s.title=d.existing_title END);

UPDATE vi_source_base s
SET verify_status=d.verify_status, summary=d.summary, limitations=d.limitations
FROM tme_dossier d JOIN tme_resolved_source r USING (source_key)
WHERE s.id=r.id AND d.source_key IN ('price-kline','price-quote','bond','fx-kline','fx-quote')
  AND s.verify_status IS DISTINCT FROM d.verify_status;

WITH common(period, stmt, source_key) AS (VALUES
  ('2018Q4', '利润表', '2018Q4-annual'),
  ('2018Q4', '现金流量表', '2018Q4-annual'),
  ('2018Q4', '资产负债表', '2018Q4-annual'),
  ('2019Q1', '利润表', '2019Q1-release'),
  ('2019Q1', '现金流量表', '2019Q1-release'),
  ('2019Q1', '资产负债表', '2019Q1-release'),
  ('2019Q2', '利润表', '2019Q2-release'),
  ('2019Q2', '现金流量表', '2019Q2-release'),
  ('2019Q2', '资产负债表', '2019Q2-release'),
  ('2019Q3', '利润表', '2019Q3-release'),
  ('2019Q3', '现金流量表', '2019Q3-release'),
  ('2019Q3', '资产负债表', '2019Q3-release'),
  ('2019Q4', '利润表', '2019Q4-annual'),
  ('2019Q4', '现金流量表', '2019Q4-annual'),
  ('2019Q4', '资产负债表', '2019Q4-annual'),
  ('2020Q1', '利润表', '2020Q1-release'),
  ('2020Q1', '现金流量表', '2020Q1-release'),
  ('2020Q1', '资产负债表', '2020Q1-release'),
  ('2020Q2', '利润表', '2020Q2-release'),
  ('2020Q2', '现金流量表', '2020Q2-release'),
  ('2020Q2', '资产负债表', '2020Q2-release'),
  ('2020Q3', '利润表', '2020Q3-release'),
  ('2020Q3', '现金流量表', '2020Q3-release'),
  ('2020Q3', '资产负债表', '2020Q3-release'),
  ('2020Q4', '利润表', '2020Q4-annual'),
  ('2020Q4', '现金流量表', '2020Q4-annual'),
  ('2020Q4', '资产负债表', '2020Q4-annual'),
  ('2021Q1', '利润表', '2021Q1-release'),
  ('2021Q1', '现金流量表', '2021Q1-release'),
  ('2021Q1', '资产负债表', '2021Q1-release'),
  ('2021Q2', '利润表', '2021Q2-release'),
  ('2021Q2', '现金流量表', '2021Q2-release'),
  ('2021Q2', '资产负债表', '2021Q2-release'),
  ('2021Q3', '利润表', '2021Q3-release'),
  ('2021Q3', '现金流量表', '2021Q3-release'),
  ('2021Q3', '资产负债表', '2021Q3-release'),
  ('2021Q4', '利润表', '2021Q4-annual'),
  ('2021Q4', '现金流量表', '2021Q4-annual'),
  ('2021Q4', '资产负债表', '2021Q4-annual'),
  ('2022Q1', '利润表', '2022Q1-release'),
  ('2022Q1', '现金流量表', '2022Q1-release'),
  ('2022Q1', '资产负债表', '2022Q1-release'),
  ('2022Q2', '利润表', '2022Q2-release'),
  ('2022Q2', '现金流量表', '2022Q2-release'),
  ('2022Q2', '资产负债表', '2022Q2-release'),
  ('2022Q3', '利润表', '2022Q3-release'),
  ('2022Q3', '现金流量表', '2022Q3-release'),
  ('2022Q3', '资产负债表', '2022Q3-release'),
  ('2022Q4', '利润表', '2022Q4-annual'),
  ('2022Q4', '现金流量表', '2022Q4-annual'),
  ('2022Q4', '资产负债表', '2022Q4-annual'),
  ('2023Q1', '利润表', '2023Q1-release'),
  ('2023Q1', '现金流量表', '2023Q1-release'),
  ('2023Q1', '资产负债表', '2023Q1-release'),
  ('2023Q2', '利润表', '2023Q2-release'),
  ('2023Q2', '现金流量表', '2023Q2-release'),
  ('2023Q2', '资产负债表', '2023Q2-release'),
  ('2023Q3', '利润表', '2023Q3-release'),
  ('2023Q3', '现金流量表', '2023Q3-release'),
  ('2023Q3', '资产负债表', '2023Q3-release'),
  ('2023Q4', '利润表', '2023Q4-annual'),
  ('2023Q4', '现金流量表', '2023Q4-annual'),
  ('2023Q4', '资产负债表', '2023Q4-annual'),
  ('2024Q1', '利润表', '2024Q1-release'),
  ('2024Q1', '现金流量表', '2024Q1-release'),
  ('2024Q1', '资产负债表', '2024Q1-release'),
  ('2024Q2', '利润表', '2024Q2-release'),
  ('2024Q2', '现金流量表', '2024Q2-release'),
  ('2024Q2', '资产负债表', '2024Q2-release'),
  ('2024Q3', '利润表', '2024Q3-release'),
  ('2024Q3', '现金流量表', '2024Q3-release'),
  ('2024Q3', '资产负债表', '2024Q3-release'),
  ('2024Q4', '利润表', '2024Q4-annual'),
  ('2024Q4', '现金流量表', '2024Q4-annual'),
  ('2024Q4', '资产负债表', '2024Q4-annual'),
  ('2025Q1', '利润表', '2025Q1-release'),
  ('2025Q1', '现金流量表', '2025Q1-release'),
  ('2025Q1', '资产负债表', '2025Q1-release'),
  ('2025Q2', '利润表', '2025Q2-release'),
  ('2025Q2', '现金流量表', '2026Q2-interim'),
  ('2025Q2', '资产负债表', '2025Q2-release'),
  ('2025Q3', '利润表', '2025Q3-release'),
  ('2025Q3', '现金流量表', '2025Q3-release'),
  ('2025Q3', '资产负债表', '2025Q3-release'),
  ('2025Q4', '利润表', '2025Q4-annual'),
  ('2025Q4', '现金流量表', '2025Q4-annual'),
  ('2025Q4', '资产负债表', '2025Q4-annual'),
  ('2026Q1', '利润表', '2026Q1-release'),
  ('2026Q1', '现金流量表', '2026Q1-release'),
  ('2026Q1', '资产负债表', '2026Q1-release'),
  ('2026Q2', '利润表', '2026Q2-release'),
  ('2026Q2', '现金流量表', '2026Q2-interim'),
  ('2026Q2', '资产负债表', '2026Q2-release'),
  ('2026Q3', '利润表', '2026Q3-release'),
  ('2026Q3', '现金流量表', '2026Q3-release'),
  ('2026Q3', '资产负债表', '2026Q3-release')
), exceptions(period, stmt, item, source_key) AS (VALUES
  ('2025Q2', '利润表', '其他综合收益：Fair value changes on financial assets at fair value through other comprehensive income', '2026Q2-interim'),
  ('2025Q2', '利润表', '其他综合收益：Currency translation differences', '2026Q2-interim'),
  ('2025Q2', '利润表', '其他综合收益：货币折算差额（可重分类）', '2026Q2-interim'),
  ('2025Q2', '利润表', '其他综合收益：Share of other comprehensive (loss)/income of associates', '2026Q2-interim'),
  ('2025Q2', '利润表', '综合收益总额', '2026Q2-interim'),
  ('2025Q2', '利润表', '归属于母公司股东的综合收益', '2026Q2-interim'),
  ('2025Q2', '利润表', '归属于非控股股东的综合收益', '2026Q2-interim'),
  ('2026Q2', '利润表', '其他综合收益：Fair value changes on financial assets at fair value through other comprehensive income', '2026Q2-interim'),
  ('2026Q2', '利润表', '其他综合收益：Currency translation differences', '2026Q2-interim'),
  ('2026Q2', '利润表', '其他综合收益：货币折算差额（可重分类）', '2026Q2-interim'),
  ('2026Q2', '利润表', '其他综合收益：Share of other comprehensive (loss)/income of associates', '2026Q2-interim'),
  ('2026Q2', '利润表', '综合收益总额', '2026Q2-interim'),
  ('2026Q2', '利润表', '归属于母公司股东的综合收益', '2026Q2-interim'),
  ('2026Q2', '利润表', '归属于非控股股东的综合收益', '2026Q2-interim'),
  ('2023Q4', '利润表', '广告服务收入（附注）', '2025Q4-annual'),
  ('2023Q4', '利润表', '服务成本（附注）', '2025Q4-annual'),
  ('2023Q4', '利润表', '广告代理费（附注）', '2025Q4-annual'),
  ('2023Q4', '利润表', '员工福利费用（附注）', '2025Q4-annual'),
  ('2023Q4', '利润表', '推广及广告开支（附注）', '2025Q4-annual'),
  ('2024Q4', '利润表', '广告服务收入（附注）', '2025Q4-annual'),
  ('2024Q4', '利润表', '服务成本（附注）', '2025Q4-annual'),
  ('2024Q4', '利润表', '广告代理费（附注）', '2025Q4-annual'),
  ('2024Q4', '利润表', '员工福利费用（附注）', '2025Q4-annual'),
  ('2024Q4', '利润表', '推广及广告开支（附注）', '2025Q4-annual'),
  ('2025Q2', '利润表', '广告服务收入（附注）', '2026Q2-interim'),
  ('2025Q2', '利润表', '服务成本（附注）', '2026Q2-interim'),
  ('2025Q2', '利润表', '广告代理费（附注）', '2026Q2-interim'),
  ('2025Q2', '利润表', '员工福利费用（附注）', '2026Q2-interim'),
  ('2025Q2', '利润表', '推广及广告开支（附注）', '2026Q2-interim'),
  ('2026Q2', '利润表', '广告服务收入（附注）', '2026Q2-interim'),
  ('2026Q2', '利润表', '服务成本（附注）', '2026Q2-interim'),
  ('2026Q2', '利润表', '广告代理费（附注）', '2026Q2-interim'),
  ('2026Q2', '利润表', '员工福利费用（附注）', '2026Q2-interim'),
  ('2026Q2', '利润表', '推广及广告开支（附注）', '2026Q2-interim'),
  ('2023Q4', '利润表', '其他经营成本费用（测算差额）', '2025Q4-annual'),
  ('2024Q4', '利润表', '其他经营成本费用（测算差额）', '2025Q4-annual'),
  ('2025Q2', '利润表', '其他经营成本费用（测算差额）', '2026Q2-interim'),
  ('2026Q2', '利润表', '其他经营成本费用（测算差额）', '2026Q2-interim'),
  ('2018Q4', '利润表', '会员及订阅收入（附注）', '2020Q4-annual'),
  ('2018Q4', '利润表', '营销及消费服务收入', '2020Q4-annual'),
  ('2019Q4', '利润表', '会员及订阅收入（附注）', '2020Q4-annual'),
  ('2019Q4', '利润表', '营销及消费服务收入', '2020Q4-annual'),
  ('2020Q4', '利润表', '会员及订阅收入（附注）', '2022Q4-annual'),
  ('2020Q4', '利润表', '营销及消费服务收入', '2022Q4-annual'),
  ('2021Q4', '利润表', '会员及订阅收入（附注）', '2022Q4-annual'),
  ('2021Q4', '利润表', '营销及消费服务收入', '2022Q4-annual'),
  ('2023Q4', '利润表', '会员及订阅收入（附注）', '2025Q4-annual'),
  ('2023Q4', '利润表', '营销及消费服务收入', '2025Q4-annual'),
  ('2024Q4', '利润表', '会员及订阅收入（附注）', '2025Q4-annual'),
  ('2024Q4', '利润表', '营销及消费服务收入', '2025Q4-annual'),
  ('2025Q1', '利润表', '会员及订阅收入（附注）', '2026Q2-release'),
  ('2025Q1', '利润表', '营销及消费服务收入', '2026Q2-release'),
  ('2025Q2', '利润表', '会员及订阅收入（附注）', '2026Q2-release'),
  ('2025Q2', '利润表', '营销及消费服务收入', '2026Q2-release'),
  ('2025Q3', '利润表', '会员及订阅收入（附注）', '2026Q3-release'),
  ('2025Q3', '利润表', '营销及消费服务收入', '2026Q3-release'),
  ('2025Q4', '利润表', '会员及订阅收入（附注）', '2026Q1-release'),
  ('2025Q4', '利润表', '营销及消费服务收入', '2026Q1-release'),
  ('2026Q1', '利润表', '会员及订阅收入（附注）', '2026Q2-release'),
  ('2026Q1', '利润表', '营销及消费服务收入', '2026Q2-release')
)
UPDATE vi_fin_stmt_base f SET doc_id=d.id
FROM common a, tme_resolved_source d
WHERE f.company_id=(SELECT id FROM vi_company_base WHERE code='01698.HK')
  AND f.period=a.period AND f.stmt=a.stmt
  AND (f.doc_id IS NULL OR (f.period='2025Q4' AND f.stmt='利润表'
    AND f.item IN ('会员及订阅收入（附注）','营销及消费服务收入')
    AND f.doc_id=(SELECT id FROM tme_resolved_source WHERE source_key='2025Q4-release')))
  AND d.source_key=coalesce((SELECT e.source_key FROM exceptions e
      WHERE (e.period,e.stmt,e.item)=(f.period,f.stmt,f.item)),a.source_key);

-- 快照已留有精确链接的观测，升级为正式关联。
UPDATE vi_observation_base o SET doc_id=s.id
FROM vi_metric_base m, vi_company_base c, vi_source_base s
WHERE o.metric_id=m.id AND m.company_id=c.id AND c.code='01698.HK'
  AND s.company_id=c.id AND s.title LIKE '腾讯音乐 % 年 Form 20-F'
  AND o.summary LIKE '%' || s.url || '%'
  AND o.doc_id IS DISTINCT FROM s.id;

-- 旧稿把报告发布月当成观察月；实际是 3 月统计，原数值按底稿精度保留。
UPDATE vi_observation_base o
SET period='2026M03', obs_date=DATE '2026-03-31',
    summary='QuestMobile 2026 年 3 月约 1.56 亿；公开转引原数为 15,605 万，2026-04-29 发布。'
FROM vi_metric_base m
WHERE o.metric_id=m.id AND m.code='01698.HK.D016' AND o.period='2026M04' AND o.value=156;

WITH assignment AS (
  SELECT o.id, CASE
    WHEN m.code='01698.HK.PRICE' AND o.raw_capture_id IS NOT NULL THEN 'price-quote'
    WHEN m.code='01698.HK.PRICE' AND o.summary NOT LIKE '已核对港交所当日行情%' THEN 'price-kline'
    WHEN m.code='01698.HK.PRICE' AND o.summary IS NULL THEN 'price-kline'
    WHEN m.code='01698.HK.D016' THEN 'mau-' || o.period
    WHEN m.name IN ('同业毛利率：网易云音乐','同业经营利润率：网易云音乐') THEN 'cloud'
    WHEN m.name IN ('同业毛利率：Spotify','同业营业利润率：Spotify') THEN 'spotify'
    WHEN m.code='01698.HK.D009' AND o.period IN ('2021Q4','2022Q4','2023Q4') THEN o.period || '-release'
    WHEN m.code='01698.HK.OPERATING_FLOAT' AND o.period='2026Q2' THEN '2026Q2-release'
    WHEN m.code='01698.HK.OPERATING_FLOAT' THEN o.period || '-annual'
    WHEN m.code IN ('01698.HK.D001','01698.HK.D007','01698.HK.D020','01698.HK.D021','01698.HK.D022',
                    '01698.HK.D023','01698.HK.D027','01698.HK.D028','01698.HK.D033')
         AND left(o.period,4) IN ('2017','2018') THEN '2018Q4-annual'
    WHEN m.code='01698.HK.D024' AND o.period IN ('2017','2018') THEN '2018Q4-annual'
    WHEN m.code='01698.HK.D026' AND o.period='2017' THEN '2018Q4-annual'
    WHEN m.code='01698.HK.D026' AND o.period BETWEEN '2019' AND '2025' THEN o.period || 'Q4-annual'
    WHEN m.code='01698.HK.D031' AND o.period IN ('2020','2025') THEN o.period || 'Q4-annual'
    WHEN m.code='01698.HK.D034' AND o.period='2019' THEN '2019Q4-annual'
    WHEN m.name IN ('非订阅音乐收入（广告、演出、周边）','社交娱乐及其他收入') AND o.period='2023'
      THEN '2023Q4-annual'
    WHEN m.code='01698.HK.D035' AND o.period BETWEEN '2017' AND '2022' AND o.value=0
      THEN '2023Q4-annual'
    WHEN m.code='01698.HK.D035' AND o.period='2023' THEN '2024Q1-release'
    WHEN m.code='01698.HK.D035' AND o.period IN ('2024','2025') THEN o.period || 'Q4-release'
    WHEN o.doc_id IS NULL AND o.summary LIKE '历史年度原值%' THEN 'legacy'
  END AS source_key
  FROM vi_observation_base o JOIN vi_metric_base m ON m.id=o.metric_id
  JOIN vi_company_base c ON c.id=m.company_id AND c.code='01698.HK'
)
UPDATE vi_observation_base o
SET doc_id=s.id
FROM assignment a JOIN tme_resolved_source s USING (source_key)
WHERE o.id=a.id AND o.doc_id IS DISTINCT FROM s.id;

-- 原数值涉及历史口径，保留原值并明确复核结论。
WITH notes(code, period, note) AS (VALUES
  ('D026','2017','已核对 20-F：利息收入 0.93 亿元＋其他利得净额 1.24 亿元。'),
  ('D026','2018','待核：按历史底稿的利息收入＋其他利得净额口径，2018 年 20-F 为 2.82−0.29＝2.53 亿元，和旧值 −12.66 亿元不一致。'),
  ('D025','2018','待核：20-F 中 0.35 亿元列为可回售股份公允价值变动，旧稿归类为财务费用。'),
  ('D029','2017','待核：按现行资本开支公式，20-F 购置物业厂房设备和无形资产合计 0.77 亿元，旧值为 1.38 亿元。'),
  ('D029','2018','待核：按现行资本开支公式，20-F 购置物业厂房设备和无形资产合计 1.44 亿元，旧值为 4.83 亿元。'),
  ('D031','2020','历史“净借款”为当期融资现金流；此值匹配发行票据所得款项净额 54.00 亿元。'),
  ('D031','2025','历史“净借款”为当期融资现金流；此值匹配偿还票据 21.31 亿元。'),
  ('D034','2019','年报披露年内未执行该回购计划；统计为本公司股东实付现金回报。'),
  ('D035','2023','公司于 2024 年宣布 2023 年度每普通股派息 0.0685 美元。旧底稿为人民币折算值，未保留转换汇率。'),
  ('D035','2024','公司披露每普通股派息 0.09 美元。旧底稿为人民币折算值，未保留转换汇率。'),
  ('D035','2025','公司披露每普通股派息 0.12 美元。旧底稿为人民币折算值，未保留转换汇率。')
)
UPDATE vi_observation_base o SET summary=concat_ws(' ',nullif(o.summary,''),n.note)
FROM vi_metric_base m, notes n
WHERE o.metric_id=m.id AND m.code='01698.HK.'||n.code AND o.period=n.period
  AND strpos(coalesce(o.summary,''),n.note)=0;

UPDATE vi_observation_base o SET summary=concat_ws(' ',nullif(o.summary,''),
  '2023 年 20-F 的股息政策披露支持历史现金股息为零；2017 年曾有股份股息。')
FROM vi_metric_base m
WHERE o.metric_id=m.id AND m.code='01698.HK.D035' AND o.period BETWEEN '2017' AND '2022'
  AND o.value=0 AND coalesce(o.summary,'') NOT LIKE '%股份股息%';

-- 共用指标仍关联共用来源。腾讯音乐另有本公司编号供引用。
INSERT INTO vi_source_base (title,publisher,url,source_type,classification,material_type,source_category,
                            reliability_grade,verify_status,summary)
SELECT d.title,d.publisher,d.url,'数据库取数','行情','行情数据',
       CASE WHEN d.source_key='bond' THEN '公共机构发布' ELSE '第三方发布' END,
       CASE WHEN d.source_key='bond' THEN '一级·高可信' ELSE '二级·有条件采信' END,
       d.verify_status,d.summary
FROM tme_dossier d WHERE d.source_key IN ('bond','fx-quote')
  AND NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.company_id IS NULL AND s.url=d.url);

UPDATE vi_observation_base o SET doc_id=s.id
FROM vi_metric_base m, vi_raw_capture_base r JOIN vi_collector_base k ON k.id=r.collector_id
JOIN vi_source_base s ON s.company_id IS NULL AND s.url=k.url
WHERE m.id=o.metric_id AND m.company_id IS NULL AND m.code IN ('HKDCNY','CGB10Y.CCDC')
  AND r.id=o.raw_capture_id AND o.doc_id IS NULL;

UPDATE vi_source_base s SET verify_status='数值已核对',
    summary='已保存港交所逐日核对证据的腾讯音乐 01698 收盘价，港元，不复权。',
    limitations='引用此编号的观测附当日港交所原表。其他历史日线和即时采集另记来源。'
WHERE s.company_id=(SELECT id FROM vi_company_base WHERE code='01698.HK')
  AND s.title='腾讯音乐行情数据来源' AND s.verify_status='待核验';

-- 跟随 vi_stmt_series 的公式科目解析，只匹配实际计算所用的报表科目和期间。
-- 单季取本期、上期累计；滚动取本期、上年全年、上年同期。
CREATE OR REPLACE FUNCTION vi_tme_stmt_source_refs(
  p_company bigint, p_formula text, p_basis text, p_period_end date, p_include_yoy boolean
) RETURNS jsonb LANGUAGE sql STABLE SET search_path=public AS $fn$
  WITH terms AS (
    SELECT btrim(regexp_replace(btrim(m[2]), '^(利润表|资产负债表|现金流量表)[:：]', '')) AS item,
           substring(btrim(m[2]) FROM '^(利润表|资产负债表|现金流量表)[:：]') AS stmt
    FROM unnest(string_to_array(p_formula, '÷')) u(x),
         regexp_matches(regexp_replace(btrim(x), '^（(.*)）$', '\1'), '([+＋−－-]?)\s*([^+＋−－-]+)', 'g') m
  ), quarters AS (
    SELECT extract(year FROM p_period_end)::int - lag AS y, extract(quarter FROM p_period_end)::int AS q
    FROM generate_series(0, CASE WHEN p_include_yoy THEN 1 ELSE 0 END) AS lag
  ), periods AS (
    SELECT (y || 'Q' || q) AS period FROM quarters
    UNION SELECT (y || 'Q' || (q-1)) FROM quarters WHERE p_basis='单季' AND q>1
    UNION SELECT ((y-1) || 'Q4') FROM quarters WHERE p_basis='滚动四季度'
    UNION SELECT ((y-1) || 'Q' || q) FROM quarters WHERE p_basis='滚动四季度'
  ), docs AS (
    SELECT DISTINCT f.doc_id
    FROM terms t
    JOIN vi_fin_stmt_base f ON f.company_id=p_company AND f.item=t.item
      AND f.stmt=coalesce(t.stmt, (SELECT min(x.stmt) FROM vi_fin_stmt_base x
                                   WHERE x.company_id=p_company AND x.item=t.item))
    JOIN periods p ON p.period=f.period
    WHERE f.amount IS NOT NULL
  )
  SELECT CASE WHEN count(*)=count(s.source_number) THEN
    jsonb_agg(jsonb_build_object('number',s.source_number,'title',s.title,'publisher',s.publisher,'url',s.url)
              ORDER BY s.source_number) END
  FROM docs LEFT JOIN vi_source_base s ON s.id=docs.doc_id
$fn$;

-- 已录入值读取关联来源。未来的腾讯行情采集可直接沿用采集器所对应的来源。
CREATE OR REPLACE VIEW vi_metric_value AS
SELECT CASE WHEN x.observation_id IS NOT NULL THEN x.observation_id
            ELSE -(x.metric_id * 1000000 + abs(hashtext(x.basis || '|' || x.period)) % 1000000) END AS id,
       x.metric_id, m.company_id, x.period, x.basis, x.obs_date, x.value, x.yoy, m.unit,
       CASE WHEN x.observation_id IS NULL THEN '报表计算' ELSE '录入' END AS origin,
       o.summary, coalesce(d.id, live_quote.id) AS doc_id,
       coalesce(d.title,live_quote.title) AS doc_title,
       coalesce(d.source_number,live_quote.source_number) AS source_number,
       coalesce(d.url,live_quote.url) AS source_url,
       coalesce(d.publisher,live_quote.publisher) AS source_publisher,
       CASE WHEN x.observation_id IS NULL AND c.code='01698.HK'
         THEN vi_tme_stmt_source_refs(m.company_id,m.formula,x.basis,x.obs_date,x.yoy IS NOT NULL) END AS source_refs
FROM vi_series x JOIN vi_metric_base m ON m.id=x.metric_id
LEFT JOIN vi_company_base c ON c.id=m.company_id
LEFT JOIN vi_observation_base o ON o.id=x.observation_id
LEFT JOIN vi_source_base d ON d.id=o.doc_id
LEFT JOIN LATERAL (
  SELECT s.id,s.title,s.source_number,s.url,s.publisher
  FROM vi_raw_capture_base r JOIN vi_collector_base k ON k.id=r.collector_id
  JOIN vi_source_base s ON s.company_id=m.company_id AND s.url=k.url
  WHERE o.doc_id IS NULL AND m.code='01698.HK.PRICE' AND r.id=o.raw_capture_id
  ORDER BY s.id LIMIT 1
) live_quote ON true;

DROP FUNCTION IF EXISTS vi_tme_stmt_source_refs(bigint,text,text,date);
COMMIT;
