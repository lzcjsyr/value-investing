BEGIN;

WITH updates(title, url, limitations, status) AS (VALUES
 ('腾讯音乐 2025 年年报','https://www.sec.gov/Archives/edgar/data/1744676/000119312526160257/tme-20251231.htm','SEC 公开 Form 20-F，税务及资金跨境限制见年报风险因素与税务说明。','已读原文'),
 ('2025 年第四季度及全年未经审计财务业绩公告','https://ir.tencentmusic.com/2026-03-17-Tencent-Music-Entertainment-Group-Announces-Fourth-Quarter-and-Full-Year-2025-Unaudited-Financial-Results','公司投资者关系网站公告；涉及展望的表述须与同期公开业绩会材料区分。','已读原文'),
 ('2025 年第一至第三季度未经审计财务业绩公告','https://ir.tencentmusic.com/Financial-results','在公司季度业绩档案中选择 2025 年 Q1、Q2、Q3 的 Earnings Release。','仅定位入口'),
 ('2022、2023 年第四季度业绩公告与 2023 年年报（经营指标片段）','https://ir.tencentmusic.com/Financial-results','业绩公告在公司季度业绩档案对应年份的 Q4；年报入口为 SEC EDGAR：https://www.sec.gov/edgar/browse/?CIK=1744676 。','仅定位入口'),
 ('截至 2025 年 12 月 31 日止年度的股息公告','https://www.hkexnews.hk/listedco/listconews/sehk/2026/0317/2026031700848.pdf','公司在港交所公开披露的股息公告。','已读原文'),
 ('收购喜马拉雅：拟议收购（2025-06-10）与完成收购（2026-05-18）公告','https://www.sec.gov/Archives/edgar/data/1744676/000095010326007307/dp246808_6k.htm','上方链接为交割公告；拟议收购公告：https://www.sec.gov/Archives/edgar/data/1744676/000095010325007180/dp229933_6k.htm 。','已读原文'),
 ('10 亿美元票据发售的定价与完成公告（2026-09）','https://www.sec.gov/Archives/edgar/data/1744676/000119312526382909/d87523d424b2.htm','SEC 公开的最终招股补充说明书可核对定价、期限及拟议用途；实际发行结果与存量票据见本公司相应定期报告。','已读原文'),
 ('腾讯控股 2026 年中期报告（业务合并附注）','https://www.tencent.com/investors/financial-reports/','在腾讯控股财务报告目录选择 2026 Interim Report；为母公司口径。','仅定位入口'),
 ('2026 年第二季度业绩电话会（官方回放）','https://ir.tencentmusic.com/Events?item=45','另有公司公布的逐字稿：https://ir.tencentmusic.com/download/TME+Transcript+2Q26.pdf 。逐字稿正文可核对开场陈述，管理层展望属于当时预期。','仅定位入口')
)
UPDATE vi_source_base s
SET url=u.url, limitations=u.limitations, verify_status=u.status
FROM updates u JOIN vi_company_base c ON c.code='01698.HK'
WHERE s.company_id=c.id AND s.title=u.title;

UPDATE vi_source_base s
SET title='The Motley Fool｜腾讯音乐 2026 年第二季度业绩电话会公开逐字稿',
    publisher='The Motley Fool', material_type='会议纪要',
    url='https://www.fool.com/earnings/call-transcripts/2026/08/18/tencent-music-tme-q2-2026-earnings-call-transcript/',
    summary='公开转录的业绩会开场陈述和分析师问答。使用订阅与竞争、利润率与投放两段问答。',
    limitations='属第三方转录，部分口译和产品名称存在识别误差。公司回放与公司发布稿见独立来源。原岗底斯纪要 file-id 6376186 留作历史出处。',
    verify_status='已读原文', publish_date=DATE '2026-08-18'
FROM vi_company_base c
WHERE c.id=s.company_id AND c.code='01698.HK'
  AND s.title='2026 年第二季度业绩电话会纪要（2026-08-11）';

WITH sources(title,publisher,day,url,category,material,summary) AS (VALUES
 ('市场监管总局｜腾讯收购喜马拉雅附条件批准决定','国家市场监督管理总局',DATE '2026-05-11','https://www.samr.gov.cn/fldys/tzgg/ftj/art/2026/art_30fb31d419864948b9accee437c1b226.html','公共机构发布','公告','监管原文第六节载明免费内容、独家授权等限制。生效满五年可申请解除，获批前继续履行。'),
 ('市场监管总局｜腾讯音乐独家版权行政处罚决定','国家市场监督管理总局',DATE '2021-07-24','https://www.samr.gov.cn/cms_files/filemanager/1647978232/attach/20233/P020210724302729586098.pdf','公共机构发布','公告','监管原文载明腾讯及关联公司解除独家音乐版权等措施和例外范围。'),
 ('网易云音乐 2026 年中期报告','网易云音乐',DATE '2026-09-24','https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf','公司发布','财报','公司正式披露的中期业绩与股份回购。经营数据见管理层讨论与分析，回购见其他资料。')
)
INSERT INTO vi_source_base(company_id,title,publisher,publish_date,url,source_category,material_type,reliability_grade,verify_status,summary)
SELECT c.id,x.title,x.publisher,x.day,x.url,x.category,x.material,'一级·高可信','已读原文',x.summary
FROM sources x CROSS JOIN vi_company_base c
WHERE c.code='01698.HK' AND NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.company_id=c.id AND s.title=x.title);

WITH replacements(fact_title,source_title,statement,remark,status) AS (VALUES
 ('2026 年业绩指引','The Motley Fool｜腾讯音乐 2026 年第二季度业绩电话会公开逐字稿','2026 年 8 月业绩会上，管理层预计下半年毛利率同比小幅下降，全年销售及运营费用略增，考虑借款影响后全年净利率略降，EBITDA 略增。','公开问答核对 8 月部分；此前 3 月量化指引未在本来源中核对。','待核验'),
 ('管理层应对','The Motley Fool｜腾讯音乐 2026 年第二季度业绩电话会公开逐字稿','管理层称竞争影响集中在轻度用户，超级会员业务受影响相对小。公司计划扩充超级会员的周边、演出及长音频权益，并按统一投入回报标准恢复喜马拉雅投放。','按公开问答保留可辨认内容；产品名称、历史会员绝对数及合作细节留在历史记录。','待核验'),
 ('反垄断附条件批准','市场监管总局｜腾讯收购喜马拉雅附条件批准决定','市场监管总局附条件批准腾讯控股收购喜马拉雅。条件包括不得无正当理由降低在线音频平台免费内容及免费热门内容的比例，以及限制平台达成独家授权。限制条件生效满五年后可申请解除，获批前须继续履行。',NULL,'已核验'),
 ('解除独家版权','市场监管总局｜腾讯音乐独家版权行政处罚决定','2021 年 7 月，市场监管总局责令腾讯及其关联公司在规定期限内解除相关独家音乐版权协议。处罚决定就独立音乐人和新歌首发设置了例外。',NULL,'已核验'),
 ('网易云 2026 年上半年','网易云音乐 2026 年中期报告','2026 年上半年收入约 39.59 亿元，同比增长 3.4%；其中在线音乐服务收入约 30.67 亿元。毛利率 37.2%；截至 6 月末注册独立音乐人超过 125 万。上半年回购金额约 9.67 亿港元。','保留中报可直接核对的指标；卖方估算、用户活跃比和非同口径数据留作历史线索。','已核验')
)
UPDATE vi_fact_base f
SET notes=concat_ws(E'\n', f.notes, r.remark, '替换前原文（留档）：' || f.statement),
    statement=r.statement, source_id=s.id, verify_status=r.status
FROM replacements r JOIN vi_source_base s ON r.source_title=s.title
JOIN vi_company_base c ON s.company_id=c.id AND c.code='01698.HK'
WHERE f.title=r.fact_title AND f.company_id=c.id AND f.statement IS DISTINCT FROM r.statement;

UPDATE vi_source_base s
SET limitations=concat_ws(E'\n',s.limitations,'公开中报可支撑营收增速、毛利率、音乐人数量和股份回购：https://www.hkexnews.hk/listedco/listconews/sehk/2026/0924/2026092400333.pdf 。竞品表中的月活、付费率与用户重合度仍待单独核验。')
FROM vi_company_base c
WHERE c.id=s.company_id AND c.code='01698.HK' AND s.title LIKE '网易云音乐 2026 年中期业绩点评%'
  AND coalesce(s.limitations,'') NOT LIKE '%2026092400333%';


UPDATE vi_fact_base f
SET notes=concat_ws(E'\n', f.notes, '公开年报第 73–74 页核对了腾讯音乐自己的合同口径；此前关于统一保底和监管要求的说法未沿用。', '替换前原文（留档）：' || f.statement),
    statement='腾讯音乐 2025 年 20-F 披露，境内外唱片公司授权主要为 1—3 年，采取非独家授权，支付授权费及与收入挂钩的激励版税。公司与中国音乐著作权协会的协议采用预付款加授权内容收入分成（扣除部分成本）；个人艺人通常按表现付费，部分另有预付款或固定内容费用。',
    source_id=s.id, verify_status='已核验'
FROM vi_source_base s JOIN vi_company_base c ON s.company_id=c.id AND c.code='01698.HK'
WHERE s.title='腾讯音乐 2025 年年报' AND f.company_id=c.id AND f.title='授权期限与付费方式'
  AND f.source_id IS DISTINCT FROM s.id;

UPDATE vi_source_base s
SET limitations=concat_ws(E'\n',s.limitations,'可用 QuestMobile 公开半年报告对照 2026 年 6 月移动音乐趋势：https://www.questmobile.com.cn/research/report/2084487578531254273/ 。原条目同时覆盖 7 月月活、日活和价格，公开半年报告口径不同。')
FROM vi_company_base c
WHERE c.id=s.company_id AND c.code='01698.HK' AND s.title='行业竞争资料：汽水音乐、番茄音乐用户规模与定价'
  AND coalesce(s.limitations,'') NOT LIKE '%2084487578531254273%';

COMMIT;
