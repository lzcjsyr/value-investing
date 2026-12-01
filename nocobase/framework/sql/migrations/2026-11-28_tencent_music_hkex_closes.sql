BEGIN;
INSERT INTO vi_source_base(company_id,title,publisher,url,source_category,material_type,reliability_grade,verify_status,summary,limitations)
SELECT c.id,'香港交易所｜腾讯音乐港股收盘价（已核对交易日）','香港交易所',
 'https://www.hkex.com.hk/eng/stat/smstat/dayquot/qtn.asp','公共机构发布','行情数据','一级·高可信','数值已核对',
 '港交所主板每日行情，01698 / TME-SW，CLOSING 栏，港元、不复权。',
 '2026-09-29 至 2026-10-22 已保存的 16 条记录逐日吻合。核对示例：https://www.hkex.com.hk/eng/stat/smstat/dayquot/d261022e.htm 。每日行情入口滚动更新。'
FROM vi_company_base c WHERE c.code='01698.HK'
 AND NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.company_id=c.id AND s.title='香港交易所｜腾讯音乐港股收盘价（已核对交易日）');

WITH checked(obs_date, close) AS (VALUES
 (DATE '2026-10-22', 32.14),
 (DATE '2026-10-21', 32.94),
 (DATE '2026-10-20', 33.44),
 (DATE '2026-10-16', 34.04),
 (DATE '2026-10-15', 32.80),
 (DATE '2026-10-14', 33.58),
 (DATE '2026-10-13', 33.26),
 (DATE '2026-10-12', 32.84),
 (DATE '2026-10-09', 31.84),
 (DATE '2026-10-08', 30.88),
 (DATE '2026-10-07', 31.10),
 (DATE '2026-10-06', 30.94),
 (DATE '2026-10-05', 30.52),
 (DATE '2026-10-02', 30.94),
 (DATE '2026-09-30', 31.50),
 (DATE '2026-09-29', 32.36)
)
UPDATE vi_observation_base o SET doc_id=new_source.id
FROM checked k, vi_source_base old_source
JOIN vi_company_base c ON c.id=old_source.company_id AND c.code='01698.HK'
JOIN vi_source_base new_source ON new_source.company_id=c.id AND new_source.title='香港交易所｜腾讯音乐港股收盘价（已核对交易日）'
WHERE old_source.title LIKE '腾讯音乐港股收盘价：腾讯 K 线收盘价%'
 AND o.doc_id=old_source.id AND o.obs_date=k.obs_date AND abs(o.value-k.close)<0.000001;

UPDATE vi_source_base s SET publisher=coalesce(nullif(s.publisher,''),'腾讯行情'),
 limitations='历史补数来自腾讯 K 线（港元、不复权）。已与港交所正式收盘价逐日吻合的 16 条记录另关联至港交所来源。此条保留待独立核对的旧数据。'
FROM vi_company_base c WHERE c.id=s.company_id AND c.code='01698.HK'
 AND s.title LIKE '腾讯音乐港股收盘价：腾讯 K 线收盘价%';
COMMIT;
