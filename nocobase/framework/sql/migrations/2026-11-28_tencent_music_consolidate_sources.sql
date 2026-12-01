BEGIN;
LOCK TABLE vi_source_base IN SHARE ROW EXCLUSIVE MODE;

-- Reuse the existing statement source and prefer the verified HKEX record.
CREATE TEMP TABLE tme_source_merge ON COMMIT DROP AS
WITH sources AS (
    SELECT s.id, s.title,
           CASE
               WHEN s.title IN ('腾讯音乐行情数据来源',
                                '香港交易所｜腾讯音乐港股收盘价（已核对交易日）',
                                '香港交易所｜腾讯音乐港股收盘价（2025—2026 年历史补数，港元、不复权）',
                                '腾讯音乐股价及港元兑人民币历史行情（港股、汇率分列出处）',
                                '腾讯音乐港股收盘价：腾讯 K 线收盘价（港元，不复权）（2025—2026 年历史数据）',
                                '腾讯行情 K 线：腾讯音乐港股日线与港元兑人民币（2025-10—2026-10）')
                   THEN 'market'
               WHEN s.title IN ('财务报表数据来源',
                                '腾讯音乐历年公司披露｜三大财务报表（港股及美股口径）',
                                '腾讯音乐历年公司披露｜历史年度财务模型的原始资料',
                                '东方财富港股/美股格式三大报表（akshare 取数）',
                                '腾讯音乐历史年度数据口径（2017—2025）',
                                '腾讯音乐 2022 年 20-F（股东现金回报）',
                                '腾讯音乐 2024 年 20-F（股东现金回报）',
                                '腾讯音乐 2025 年 20-F（股东现金回报）')
                   THEN 'financial'
           END AS category
    FROM vi_source_base s
    JOIN vi_company_base c ON c.id = s.company_id
    WHERE c.code = '01698.HK'
)
SELECT id, category,
       first_value(id) OVER (
           PARTITION BY category
           ORDER BY CASE title
               WHEN '腾讯音乐行情数据来源' THEN 0
               WHEN '财务报表数据来源' THEN 0
               WHEN '香港交易所｜腾讯音乐港股收盘价（已核对交易日）' THEN 1
               ELSE 2
           END, id
       ) AS keep_id,
       bool_or(title = '香港交易所｜腾讯音乐港股收盘价（已核对交易日）')
           OVER (PARTITION BY category) AS has_verified_batch
FROM sources
WHERE category IS NOT NULL;

UPDATE vi_source_base s
SET title = '腾讯音乐行情数据来源',
    publisher = '香港交易所',
    url = 'https://www.hkex.com.hk/eng/stat/smstat/dayquot/qtn.asp',
    summary = '港股收盘价采用港交所主板每日行情 01698 的 CLOSING 栏，港元、不复权。',
    limitations = concat_ws(E'\n',
        '历史港股日线经腾讯行情补录，旧港元兑人民币报价取自腾讯行情。研究记录中引用的美股价格对应纽交所 TME。',
        CASE WHEN m.has_verified_batch
             THEN '2026-09-29 至 2026-10-22 已保存的 16 条收盘价逐日与港交所原表吻合。其余历史补数待逐日核对。'
             ELSE '历史补数待逐日与港交所原表核对。'
        END),
    verify_status = '待核验'
FROM tme_source_merge m
WHERE s.id = m.id AND m.id = m.keep_id AND m.category = 'market'
  AND s.title <> '腾讯音乐行情数据来源';

UPDATE vi_source_base s
SET publisher = '腾讯音乐娱乐集团',
    url = 'https://www.sec.gov/edgar/browse/?CIK=1744676',
    summary = '腾讯音乐各期资产负债表、利润表及现金流量表源于公司正式披露。年度以 Form 20-F 的经审计合并报表为准。季度采用公司业绩公告或披露更完整的中期报表。',
    limitations = concat_ws(E'\n',
        '历史数据曾经东方财富及 AKShare 汇编，以港股格式为主，2017—2018 年使用美股格式。旧记录中 2024、2025 年数据已与业绩公告核对。部分季度仅披露简明现金流，未披露明细留空。',
        '历史模型口径：股东现金回报为实付现金股息加现金回购。货币资金含现金、现金等价物及定期存款。带息负债含应付票据、租赁负债及借款。投资收益为利息收入与其他收益净额之和。2017—2020 年第四季度付费用户缺数。2025 年归母净利含 UMG 实物分派视同处置收益 23.7 亿元。')
FROM tme_source_merge m
WHERE s.id = m.id AND m.id = m.keep_id AND m.category = 'financial'
  AND s.summary IS DISTINCT FROM '腾讯音乐各期资产负债表、利润表及现金流量表源于公司正式披露。年度以 Form 20-F 的经审计合并报表为准。季度采用公司业绩公告或披露更完整的中期报表。';

UPDATE vi_observation_base o
SET doc_id = m.keep_id,
    summary = CASE
        WHEN m.category = 'financial' AND s.title LIKE '腾讯音乐 % 年 20-F（股东现金回报）'
        THEN concat_ws(' ', o.summary, '取自腾讯音乐 ' || substring(s.title FROM '[0-9]{4}') || ' 年 Form 20-F 合并现金流量表。')
        ELSE o.summary
    END
FROM tme_source_merge m
JOIN vi_source_base s ON s.id = m.id
WHERE o.doc_id = m.id AND m.id <> m.keep_id;

UPDATE vi_fact_base f SET source_id = m.keep_id
FROM tme_source_merge m WHERE f.source_id = m.id AND m.id <> m.keep_id;

UPDATE vi_competitor_base c SET source_id = m.keep_id
FROM tme_source_merge m WHERE c.source_id = m.id AND m.id <> m.keep_id;

DELETE FROM vi_source_base s
USING tme_source_merge m WHERE s.id = m.id AND m.id <> m.keep_id;

COMMIT;
