-- One Tencent Music source record across all financial statement periods.
BEGIN;
LOCK TABLE vi_source_base IN SHARE ROW EXCLUSIVE MODE;

INSERT INTO vi_source_base (company_id, title, publisher, source_type, reliability, url, verify_status, summary, limitations)
SELECT id, '财务报表数据来源', '腾讯音乐娱乐集团', '定期报告', '一级·法定披露',
       'https://www.sec.gov/edgar/browse/?CIK=1744676', '仅定位入口',
       '腾讯音乐全部报告期的资产负债表、利润表、现金流量表来自公司正式披露。年度采用 SEC Form 20-F，季度采用公司业绩公告或披露更完整的正式中期报表。',
       '关键信息可按期回到披露原文核对。部分季度只披露简明现金流，未披露的明细留空。'
FROM vi_company_base c
WHERE c.code = '01698.HK'
  AND NOT EXISTS (
      SELECT 1 FROM vi_source_base s WHERE s.company_id = c.id AND s.title = '财务报表数据来源'
  );

COMMIT;
