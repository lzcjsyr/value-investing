BEGIN;
LOCK TABLE vi_source_base IN SHARE ROW EXCLUSIVE MODE;

ALTER TABLE vi_source_base ADD COLUMN IF NOT EXISTS classification text;

DELETE FROM vi_source_base s
USING vi_company_base c
WHERE s.company_id = c.id AND c.code = '01698.HK'
  AND (s.classification = '研究推导' OR btrim(s.publisher) = '本研究');

ALTER TABLE vi_source_base DROP CONSTRAINT IF EXISTS vi_source_base_classification_check;
ALTER TABLE vi_source_base ADD CONSTRAINT vi_source_base_classification_check
  CHECK (classification IN ('财报', '行情', '公司公告', '业绩交流',
                            '监管文件', '行业资料', '外部研究'));

-- vi_source 视图已由 03_ui.sql 按 spec.py 生成（classification、notes、code），无需重建。

CREATE TEMP TABLE tme_sources (
    report_period date, title text PRIMARY KEY, published date, url text, classification text
) ON COMMIT DROP;

INSERT INTO tme_sources VALUES
('2024-03-31', '2024 年第一季度未经审计财务业绩及年度股息计划公告', '2024-05-13',
 'https://ir.tencentmusic.com/2024-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2024-Unaudited-Financial-Results-and-Annual-Dividend-Plan', '公司公告'),
('2024-06-30', '2024 年第二季度未经审计财务业绩公告', '2024-08-13',
 'https://ir.tencentmusic.com/2024-08-13-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2024-Unaudited-Financial-Results', '公司公告'),
('2024-09-30', '2024 年第三季度未经审计财务业绩公告', '2024-11-12',
 'https://ir.tencentmusic.com/2024-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2024-Unaudited-Financial-Results', '公司公告'),
('2025-03-31', '2025 年第一季度未经审计财务业绩公告', '2025-05-13',
 'https://ir.tencentmusic.com/2025-05-13-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2025-Unaudited-Financial-Results', '公司公告'),
('2025-06-30', '2025 年第二季度未经审计财务业绩公告', '2025-08-12',
 'https://ir.tencentmusic.com/2025-08-12-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2025-Unaudited-Financial-Results', '公司公告'),
('2025-09-30', '2025 年第三季度未经审计财务业绩公告', '2025-11-12',
 'https://ir.tencentmusic.com/2025-11-12-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2025-Unaudited-Financial-Results', '公司公告'),
('2021-12-31', '2021 年第四季度及全年未经审计财务业绩公告', '2022-03-21',
 'https://ir.tencentmusic.com/2022-03-21-Tencent-Music-Entertainment-Group-Announces-Fourth-Quarter-and-Full-Year-2021-Unaudited-Financial-Results', '公司公告'),
('2022-12-31', '2022 年第四季度及全年未经审计财务业绩公告', '2023-03-21',
 'https://ir.tencentmusic.com/2023-03-21-Tencent-Music-Entertainment-Group-Announces-Fourth-Quarter-and-Full-Year-2022-Unaudited-Financial-Results', '公司公告'),
('2023-12-31', '2023 年第四季度及全年未经审计财务业绩公告', '2024-03-19',
 'https://ir.tencentmusic.com/2024-03-19-Tencent-Music-Entertainment-Group-Announces-Fourth-Quarter-and-Full-Year-2023-Unaudited-Financial-Results', '公司公告'),
('2024-12-31', '2024 年第四季度及全年未经审计财务业绩公告', '2025-03-18',
 'https://ir.tencentmusic.com/2025-03-18-Tencent-Music-Entertainment-Group-Announces-Fourth-Quarter-and-Full-Year-2024-Unaudited-Financial-Results', '公司公告'),
('2026-03-31', '2026 年第一季度未经审计财务业绩公告', '2026-05-12',
 'https://ir.tencentmusic.com/2026-05-12-Tencent-Music-Entertainment-Group-Announces-First-Quarter-2026-Unaudited-Financial-Results', '公司公告'),
(NULL, '拟议收购喜马拉雅公告', '2025-06-10',
 'https://www.hkexnews.hk/listedco/listconews/sehk/2025/0610/2025061000939.pdf', '公司公告'),
(NULL, '10 亿美元票据发售定价公告', '2026-09-04',
 'https://www1.hkexnews.hk/listedco/listconews/sehk/2026/0904/2026090400009.pdf', '公司公告');

INSERT INTO vi_source_base
(company_id, title, publisher, publish_date, url, classification, verify_status)
SELECT c.id, d.title, '腾讯音乐娱乐集团', d.published, d.url, d.classification, '已读原文'
FROM vi_company_base c CROSS JOIN tme_sources d
WHERE c.code = '01698.HK' AND NOT EXISTS (
    SELECT 1 FROM vi_source_base s WHERE s.company_id = c.id AND s.title = d.title
);

-- Keep the exact filings in the evidence notes while sharing the financial source.
UPDATE vi_fact_base f
SET source_id = dst.id,
    notes = concat_ws(E'\n', nullif(f.notes, ''), CASE
      WHEN old.title = '腾讯音乐 2025 年年报'
      THEN '原文：2025 年 Form 20-F（SEC 提交日期 2026-04-17），' || old.url
      ELSE '原文：2026 年上半年简明合并中期财务报表（SEC 提交日期 2026-09-01），' ||
           'https://www.sec.gov/Archives/edgar/data/1744676/000119312526378354/d18190dex991.htm'
    END)
FROM vi_source_base old, vi_source_base dst, vi_company_base c
WHERE c.code = '01698.HK' AND old.company_id = c.id AND dst.company_id = c.id
  AND dst.title = '财务报表数据来源' AND f.source_id = old.id
  AND (old.title = '腾讯音乐 2025 年年报'
    OR (old.title = '2026 年第二季度未经审计财务业绩公告'
      AND f.title IN ('交易对价与商誉', '持股构成')));

UPDATE vi_observation_base o
SET doc_id = dst.id,
    summary = concat_ws(' ', nullif(o.summary, ''), '原文：2025 年 Form 20-F（SEC 提交日期 2026-04-17），' || old.url)
FROM vi_source_base old, vi_source_base dst, vi_company_base c
WHERE c.code = '01698.HK' AND old.company_id = c.id AND dst.company_id = c.id
  AND old.title = '腾讯音乐 2025 年年报' AND dst.title = '财务报表数据来源' AND o.doc_id = old.id;

UPDATE vi_competitor_base p SET source_id = dst.id
FROM vi_source_base old, vi_source_base dst, vi_company_base c
WHERE c.code = '01698.HK' AND old.company_id = c.id AND dst.company_id = c.id
  AND old.title = '腾讯音乐 2025 年年报' AND dst.title = '财务报表数据来源' AND p.source_id = old.id;

UPDATE vi_observation_base o
SET doc_id = dst.id
FROM vi_company_base c, vi_source_base old, vi_source_base dst, tme_sources d
WHERE c.code = '01698.HK' AND old.company_id = c.id AND dst.company_id = c.id
  AND old.title IN ('2025 年第一至第三季度未经审计财务业绩公告',
                    '2022、2023 年第四季度业绩公告与 2023 年年报（经营指标片段）')
  AND o.doc_id = old.id AND o.obs_date = d.report_period AND dst.title = d.title
  AND NOT EXISTS (
      SELECT 1 FROM vi_metric_base m WHERE m.id = o.metric_id AND m.name = '会员（订阅）收入'
        AND old.title = '2022、2023 年第四季度业绩公告与 2023 年年报（经营指标片段）'
  );

-- Some operating metrics had been linked to a later quarterly release.
UPDATE vi_observation_base o SET doc_id = dst.id
FROM vi_company_base c, vi_source_base old, vi_source_base dst, tme_sources d
WHERE c.code = '01698.HK' AND old.company_id = c.id AND dst.company_id = c.id
  AND o.doc_id = old.id AND o.obs_date = d.report_period AND dst.title = d.title
  AND ((old.title = '2025 年第四季度及全年未经审计财务业绩公告'
        AND d.report_period = DATE '2024-12-31')
    OR (old.title = '2026 年第二季度未经审计财务业绩公告'
        AND d.report_period = DATE '2026-03-31'));

UPDATE vi_fact_base f SET source_id = dst.id
FROM vi_company_base c, vi_source_base old, vi_source_base dst
WHERE c.code = '01698.HK' AND old.company_id = c.id AND dst.company_id = c.id
  AND f.source_id = old.id AND f.title = '一季度加大获客'
  AND old.title = '2026 年第二季度未经审计财务业绩公告'
  AND dst.title = '2026 年第一季度未经审计财务业绩公告';

UPDATE vi_observation_base o
SET doc_id = dst.id,
    summary = concat_ws(' ', nullif(o.summary, ''), '2023 年 Form 20-F（SEC 提交日期 2024-04-19），合并财务报表附注 Revenue。原文：https://www.sec.gov/Archives/edgar/data/1744676/000095017024045593/tme-20231231.htm')
FROM vi_company_base c, vi_source_base old, vi_source_base dst, vi_metric_base m
WHERE c.code = '01698.HK' AND old.company_id = c.id AND dst.company_id = c.id
  AND old.title = '2022、2023 年第四季度业绩公告与 2023 年年报（经营指标片段）'
  AND dst.title = '财务报表数据来源' AND o.doc_id = old.id
  AND o.obs_date IN ('2021-12-31', '2022-12-31', '2023-12-31')
  AND m.id = o.metric_id AND m.name = '会员（订阅）收入';

DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM vi_source_base s JOIN vi_company_base c ON c.id = s.company_id
        WHERE c.code = '01698.HK'
          AND s.title IN ('腾讯音乐 2025 年年报', '2025 年第一至第三季度未经审计财务业绩公告',
                          '2022、2023 年第四季度业绩公告与 2023 年年报（经营指标片段）')
          AND (EXISTS (SELECT 1 FROM vi_observation_base o WHERE o.doc_id = s.id)
            OR EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.source_id = s.id)
            OR EXISTS (SELECT 1 FROM vi_competitor_base p WHERE p.source_id = s.id))
    ) THEN
        RAISE EXCEPTION 'An aggregated Tencent Music release still has references';
    END IF;
END $$;

DELETE FROM vi_source_base s USING vi_company_base c
WHERE s.company_id = c.id AND c.code = '01698.HK'
  AND s.title IN ('腾讯音乐 2025 年年报', '2025 年第一至第三季度未经审计财务业绩公告',
                  '2022、2023 年第四季度业绩公告与 2023 年年报（经营指标片段）');

UPDATE vi_source_base s SET
  title = CASE s.title
      WHEN '腾讯控股 2026 年中期报告（业务合并附注）' THEN '2026 年中期报告（业务合并附注）'
      WHEN '网易云音乐 2026 年中期报告' THEN '2026 年中期报告'
      WHEN '收购喜马拉雅：拟议收购（2025-06-10）与完成收购（2026-05-18）公告' THEN '完成收购喜马拉雅公告'
      WHEN '10 亿美元票据发售的定价与完成公告（2026-09）' THEN '10 亿美元票据发售最终招股补充说明书'
      WHEN '财务报表数据来源' THEN s.title
      ELSE regexp_replace(s.title, '^(腾讯音乐|市场监管总局)｜', '')
  END,
  publisher = CASE s.publisher WHEN '腾讯音乐' THEN '腾讯音乐娱乐集团' ELSE s.publisher END,
  publish_date = CASE
      WHEN s.title = '腾讯音乐行情数据来源' THEN NULL
      WHEN s.url = 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526382909/d87523d424b2.htm' THEN DATE '2026-09-04'
      ELSE s.publish_date END,
  notes = CASE
      WHEN s.title = '收购喜马拉雅：拟议收购（2025-06-10）与完成收购（2026-05-18）公告'
      THEN '交割对价以交割公告为准。'
      WHEN s.title = '2026 年第二季度未经审计财务业绩公告'
      THEN '2026 年第二季度业绩公告。上半年简明合并中期财务报表及附注按报告期在财务报表数据来源中定位。'
      ELSE s.notes END,
  url = CASE WHEN s.title = '2026 年第二季度未经审计财务业绩公告'
    THEN 'https://ir.tencentmusic.com/2026-08-11-Tencent-Music-Entertainment-Group-Announces-Second-Quarter-2026-Unaudited-Financial-Results'
    ELSE s.url END
FROM vi_company_base c
WHERE s.company_id = c.id AND c.code = '01698.HK';

INSERT INTO vi_source_base (company_id, title, publisher, publish_date, url, classification, verify_status)
SELECT c.id, '完成发售 10 亿美元票据公告', '腾讯音乐娱乐集团', DATE '2026-09-10',
       'https://ir.tencentmusic.com/2026-09-10-Tencent-Music-Entertainment-Group-Announces-Closing-of-US-1%2C000-Million-Notes-Offering',
       '公司公告', '已读原文'
FROM vi_company_base c WHERE c.code = '01698.HK'
  AND NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.company_id = c.id AND s.title = '完成发售 10 亿美元票据公告');

-- The register shows the publication date of its most recent statement period.
UPDATE vi_source_base s
SET publish_date = greatest(s.publish_date, DATE '2026-11-17'),
    summary = concat_ws(E'\n', nullif(s.summary, ''),
        '2025 年 Form 20-F 于 2026-04-17 向 SEC 提交。原文：https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm',
        '2026 年第三季度财报于 2026-11-17 发布。原文：https://ir.tencentmusic.com/2026-11-17-Tencent-Music-Entertainment-Group-Announces-Third-Quarter-2026-Unaudited-Financial-Results')
FROM vi_company_base c
WHERE s.company_id = c.id AND c.code = '01698.HK' AND s.title = '财务报表数据来源'
  AND coalesce(s.summary, '') NOT LIKE '%2025 年 Form 20-F 于 2026-04-17 向 SEC 提交。%';

-- Preserve direct filing and session links on the data that can be traced exactly.
UPDATE vi_observation_base o
SET summary = replace(o.summary, '2023 年 Form 20-F，合并财务报表附注 Revenue。',
    '2023 年 Form 20-F（SEC 提交日期 2024-04-19），合并财务报表附注 Revenue。')
FROM vi_source_base s, vi_company_base c
WHERE c.code = '01698.HK' AND s.company_id = c.id AND s.title = '财务报表数据来源'
  AND o.doc_id = s.id AND o.summary LIKE '%2023 年 Form 20-F，合并财务报表附注 Revenue。%';

UPDATE vi_observation_base o
SET summary = o.summary || ' SEC 提交日期 ' || d.filed || '。原文：' || d.url
FROM vi_source_base s, vi_company_base c, (VALUES
    ('2022', '2023-04-25', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017023014459/tme-20221231.htm'),
    ('2024', '2025-04-23', 'https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm'),
    ('2025', '2026-04-17', 'https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm')
) d(report_year, filed, url)
WHERE c.code = '01698.HK' AND s.company_id = c.id AND s.title = '财务报表数据来源'
  AND o.doc_id = s.id AND o.summary LIKE '%取自腾讯音乐 ' || d.report_year || ' 年 Form 20-F 合并现金流量表。';

UPDATE vi_observation_base o
SET summary = concat_ws(' ', nullif(o.summary, ''), '已核对港交所当日行情。原文：https://www.hkex.com.hk/eng/stat/smstat/dayquot/d'
    || to_char(o.obs_date, 'YYMMDD') || 'e.htm')
FROM vi_source_base s, vi_company_base c, vi_metric_base m
WHERE c.code = '01698.HK' AND s.company_id = c.id AND s.title = '腾讯音乐行情数据来源'
  AND s.notes LIKE '%16 条收盘价逐日与港交所原表吻合%'
  AND o.doc_id = s.id AND m.id = o.metric_id AND m.code = '01698.HK.PRICE'
  AND o.obs_date BETWEEN DATE '2026-09-29' AND DATE '2026-10-22'
  AND coalesce(o.summary, '') NOT LIKE '%已核对港交所当日行情%';

-- Retire aggregator-only sources. The foreign keys clear obsolete citations
-- while keeping the underlying facts, observations, and competitor records.
DELETE FROM vi_source_base s
USING vi_company_base c
WHERE s.company_id = c.id AND c.code = '01698.HK'
  AND s.publisher LIKE '岗底斯%'
  AND nullif(btrim(s.url), '') IS NULL;

-- 来源精简（2026-12-03c/d）后 classification 只能按标题直接给定：原迁移依赖已删除的
-- material_type / source_category / source_type 推导，这里按线上口径逐条回填。
UPDATE vi_source_base s SET classification = v.c
FROM (VALUES
  ('2025 年第四季度及全年未经审计财务业绩公告','公司公告'),
  ('2026 年第二季度未经审计财务业绩公告','公司公告'),
  ('截至 2025 年 12 月 31 日止年度的股息公告','公司公告'),
  ('完成收购喜马拉雅公告','公司公告'),
  ('10 亿美元票据发售最终招股补充说明书','公司公告'),
  ('2026 年中期报告（业务合并附注）','财报'),
  ('2026 年第二季度业绩电话会问答（官方回放）','业绩交流'),
  ('2026 年第三季度未经审计财务业绩公告','公司公告'),
  ('财务报表数据来源','财报'),
  ('2026 年第二季度业绩电话会官方发言稿','业绩交流'),
  ('腾讯收购喜马拉雅附条件批准决定','监管文件'),
  ('腾讯音乐独家版权行政处罚决定','监管文件'),
  ('2026 年中期报告','财报'),
  ('腾讯音乐行情数据来源','行情'),
  ('2024 年第一季度未经审计财务业绩及年度股息计划公告','公司公告'),
  ('2024 年第二季度未经审计财务业绩公告','公司公告'),
  ('2024 年第三季度未经审计财务业绩公告','公司公告'),
  ('2025 年第一季度未经审计财务业绩公告','公司公告'),
  ('2025 年第二季度未经审计财务业绩公告','公司公告'),
  ('2025 年第三季度未经审计财务业绩公告','公司公告'),
  ('2021 年第四季度及全年未经审计财务业绩公告','公司公告'),
  ('2022 年第四季度及全年未经审计财务业绩公告','公司公告'),
  ('2023 年第四季度及全年未经审计财务业绩公告','公司公告'),
  ('拟议收购喜马拉雅公告','公司公告'),
  ('10 亿美元票据发售定价公告','公司公告'),
  ('完成发售 10 亿美元票据公告','公司公告'),
  ('2024 年第四季度及全年未经审计财务业绩公告','公司公告'),
  ('2026 年第一季度未经审计财务业绩公告','公司公告'),
  ('腾讯音乐 2018 年 Form 20-F','财报'),
  ('腾讯音乐 2018Q4 业绩公告','公司公告'),
  ('腾讯音乐 2019Q1 业绩公告','公司公告'),
  ('腾讯音乐 2019Q2 业绩公告','公司公告'),
  ('腾讯音乐 2019Q3 业绩公告','公司公告'),
  ('腾讯音乐 2019 年 Form 20-F','财报'),
  ('腾讯音乐 2019Q4 业绩公告','公司公告'),
  ('腾讯音乐 2020Q1 业绩公告','公司公告'),
  ('腾讯音乐 2020Q2 业绩公告','公司公告'),
  ('腾讯音乐 2020Q3 业绩公告','公司公告'),
  ('腾讯音乐 2020 年 Form 20-F','财报'),
  ('腾讯音乐 2020Q4 业绩公告','公司公告'),
  ('腾讯音乐 2021Q1 业绩公告','公司公告'),
  ('腾讯音乐 2021Q2 业绩公告','公司公告'),
  ('腾讯音乐 2021Q3 业绩公告','公司公告'),
  ('腾讯音乐 2021 年 Form 20-F','财报'),
  ('腾讯音乐 2022Q1 业绩公告','公司公告'),
  ('腾讯音乐 2022Q2 业绩公告','公司公告'),
  ('腾讯音乐 2022Q3 业绩公告','公司公告'),
  ('腾讯音乐 2022 年 Form 20-F','财报'),
  ('腾讯音乐 2023Q1 业绩公告','公司公告'),
  ('腾讯音乐 2023Q2 业绩公告','公司公告'),
  ('腾讯音乐 2023Q3 业绩公告','公司公告'),
  ('腾讯音乐 2023 年 Form 20-F','财报'),
  ('腾讯音乐 2024 年 Form 20-F','财报'),
  ('腾讯音乐 2025 年 Form 20-F','财报'),
  ('网易云音乐 09899 利润表及利润率计算','财报'),
  ('腾讯外汇 HKDCNY 历史日线','行情'),
  ('腾讯外汇 HKDCNY 即时报价','行情'),
  ('腾讯音乐历史年度数据底稿（东方财富／AKShare）','财报'),
  ('华金证券行业快报：汽水音乐 2025 年 9 月月活','外部研究'),
  ('QuestMobile 2026 年 3 月汽水音乐月活（199IT 转引）','行业资料'),
  ('QuestMobile 2026 年 6 月汽水音乐月活（虎嗅转引）','行业资料'),
  ('汽水音乐 2026 年 7 月月活（旧研究底稿）','行业资料'),
  ('腾讯音乐 01698 港元不复权历史日线','行情'),
  ('腾讯行情 01698 港股报价采集','行情'),
  ('Spotify SPOT 单季损益表及利润率计算','财报'),
  ('中债国债收益率曲线（10 年）','行情'),
  ('中金三家在线音乐平台对比（2026-09-07 历史摘录）','外部研究'),
  ('中金 AI 音乐上传、播放及版税资料（2026-07 历史摘录）','外部研究'),
  ('国信证券：在线音乐行业深度解析','外部研究'),
  ('华泰证券：腾讯音乐音乐主业增长仍承压','外部研究'),
  ('国信证券：腾讯音乐 26Q2 财报点评／卖方预测对照','外部研究'),
  ('摩根大通交流纪要与腾讯音乐 AI 创作平台披露（历史摘录）','外部研究'),
  ('汽水音乐热歌、曲库和版权合作（公开报道）','行业资料'),
  ('汽水音乐及番茄音乐规模与定价（历史行业资料摘录）','行业资料'),
  ('国信及中金线上音乐行业交流（2025 年历史摘录）','外部研究'),
  ('中金：腾讯音乐自制音乐播放份额（2025-09 历史摘录）','外部研究'),
  ('中金公司：在线音乐深度观察（公开摘录与图表）','外部研究'),
  ('The Motley Fool｜腾讯音乐 2026 年第二季度业绩电话会公开逐字稿','外部研究')
) v(title, c) JOIN vi_company_base co ON co.code = '01698.HK'
WHERE s.company_id = co.id AND s.title = v.title AND s.classification IS DISTINCT FROM v.c;

COMMIT;
