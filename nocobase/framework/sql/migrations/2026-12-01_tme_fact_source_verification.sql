BEGIN;
LOCK TABLE vi_source_base IN SHARE ROW EXCLUSIVE MODE;

INSERT INTO vi_source_base
  (company_id,title,publisher,publish_date,url,source_type,classification,material_type,
   source_category,reliability_grade,verify_status,summary,limitations)
SELECT c.id,'中金公司：在线音乐深度观察（公开摘录与图表）','中金公司',DATE '2026-09-07',
       'https://finance.sina.com.cn/stock/stockzmt/2026-09-09/doc-inirense5761690.shtml',
       '券商研报','外部研究','研究报告','第三方发布','二级·有条件采信','已读原文',
       '中金公司发布的公开摘录，含图 5 订阅 ARPPU 对比、图 8 Deezer AI 音乐、图 9 腾讯音乐 AI 新歌入库、图 10 付费墙估计。',
       '新浪转载的是研报公开摘录。除报告明确列为公司披露的项目外，图中部分数据是中金估算。公开摘录不包含历史底稿中逐项引用的原会议纪要和完整三家平台表。'
FROM vi_company_base c
WHERE c.code='01698.HK' AND NOT EXISTS (
  SELECT 1 FROM vi_source_base s WHERE s.company_id=c.id AND s.title='中金公司：在线音乐深度观察（公开摘录与图表）'
);

WITH reviewed(fact_title, former_source, finding) AS (VALUES
  ('三家平台对比','中金三家在线音乐平台对比（2026-09-07 历史摘录）',
   '2026-12-01 复核：中金 9 月 7 日研报公开摘录图 5 可核对 ARPPU 比较方向，并注明腾讯音乐自 2026Q1 起和网易云音乐的 ARPPU 为估计；该图到 2026Q1，未找到旧底稿列出的 2026Q2 三家完整表。Spotify 二季度官方 6-K 确认 7.77 亿月活及 3.00 亿订户：https://www.sec.gov/Archives/edgar/data/1639920/000162828026052543/spot-20260630x6xk.htm 。腾讯音乐及网易云 2026Q2 用户原值仍待核验。'),
  ('上传占比与版税结算','中金 AI 音乐上传、播放及版税资料（2026-07 历史摘录）',
   '2026-12-01 复核：中金图 8 的播放数据属于 Deezer。Deezer 2026-04-20 官方披露日上传约 44%，播放量 1%—3%；2026-07-22 上传超过 50%，播放占比仍 1%—3%。原件：https://newsroom-deezer.com/fr/2026/04/musique-generee-ia-nouveaux-titres-deezer/ 和 https://newsroom-deezer.com/2026/07/ai-music-exceeds-50-percent-daily-uploads-deezer/ 。中金图 9 的腾讯音乐数据属于新歌入库：2025 年 21.4%，2025 年 12 月 36.2%。腾讯音乐、网易云具体版税条款原件仍未取得。'),
  ('有效播放少','摩根大通交流纪要与腾讯音乐 AI 创作平台披露（历史摘录）',
   '2026-12-01 复核：中金公开摘录可核对真人版权核心地位的判断。腾讯音乐 2025Q4 业绩公告（01698.HK-001）披露 AI 创作平台覆盖超过 15 万音乐人、逾 1,000 万普通用户。摩根大通交流原件及关于成熟 IP 的具体表述仍待核验。'),
  ('续费率与付费墙','国信及中金线上音乐行业交流（2025 年历史摘录）',
   '2026-12-01 复核：中金图 10 给出两平台付费墙趋势，图注明确除腾讯音乐 2019 年数据外均为估算。图中 2025 年估计约为腾讯音乐七成、网易云四成多。国信 2025 年 5、6 月纪要原件和 80% 续费率未找到，仍不能解决两次交流的口径差异。')
)
UPDATE vi_fact_base f
SET source_id=report.id,
    notes=concat_ws(E'\n',nullif(f.notes,''),r.finding,
      '原引用：'||r.former_source||'（'||old_source.source_number||'）。')
FROM reviewed r
JOIN vi_company_base c ON c.code='01698.HK'
JOIN vi_source_base report ON report.company_id=c.id AND report.title='中金公司：在线音乐深度观察（公开摘录与图表）'
JOIN vi_source_base old_source ON old_source.company_id=c.id AND old_source.title=r.former_source
WHERE f.company_id=c.id AND f.title=r.fact_title AND f.source_id=old_source.id;

-- Correct the ambiguous platform attribution in the fact, keeping the older source in the note above.
UPDATE vi_fact_base f
SET statement='Deezer 官方披露：2026 年 4 月约 44% 的日上传曲目为纯 AI 生成，7 月超过 50%；播放占比为 1%—3%，被认定为欺诈的播放不计入版税。中金引用腾讯音乐研究院白皮书，腾讯音乐的 AI 新歌入库占比 2025 年为 21.4%，12 月为 36.2%。腾讯音乐与网易云音乐的具体结算安排，以及旧底稿所述三大唱片的上榜规则仍待原件核对。'
FROM vi_company_base c JOIN vi_source_base s ON s.company_id=c.id AND s.title='中金公司：在线音乐深度观察（公开摘录与图表）'
WHERE c.code='01698.HK' AND f.company_id=c.id AND f.source_id=s.id AND f.title='上传占比与版税结算'
  AND f.statement LIKE '中金（2026-07）：AI 音乐日上传量占比约 40%';

WITH reviewed(title, finding) AS (VALUES
  ('上游分散与版权分成','长江证券行业研报原文可核对全球三大唱片与 Merlin 合计约 75%、国内前五约 30%：https://pdf.dfcfw.com/pdf/H3_AP202412181641342282_1.pdf#page=4 。国信研报支持国内版权支付率较低及产业链结构解释。未取得能逐项确认 CR3／CR5／CR10 精确值和全部分成区间的原始表。'),
  ('卖方盈利预测','国信中报、华泰中报转载均与旧记录预测一致；光大三季度点评的公开摘要称维持 99／110／119 亿元预测，属于后续交叉核对：https://reportify.cn/tags/industry?tagValue=%E5%9C%A8%E7%BA%BF%E9%9F%B3%E4%B9%90%E5%A8%B1%E4%B9%90 。未取得光大中报原件及网络纪要。'),
  ('估值倍数参照','华泰中报转载明确为 17 倍 2026E 市盈率、61.29 港元。摩根大通 2026 年 11 月报告的公开转引亦给出 9 倍 2027E、36 港元，是不同日期的交叉核对：https://www.guandian.hk/article/20261120/10071385.html 。旧记录的其他券商倍数和折价仍待各原件。'),
  ('汽水音乐打法','公开报道可交叉核对 86%／54% 及约 5,000 万首曲库，但年度说法不同。抖音音乐及 WGSN 白皮书可核对抖音与汽水音乐联动：https://pdf.dfcfw.com/pdf/H3_AP202601311818760902_1.pdf#page=10 。旧底稿的具体采购条款和各平台曲库数仍待核验。'),
  ('汽水音乐规模与定价','现有公开转引支持 2026 年 6 月 QuestMobile 月活约 1.67 亿，编号 01698.HK-061。7 月 1.70 亿、日活 5,969 万、对手用户规模、当月价格和 EP 净增的同口径原表仍未找到。'),
  ('自制音乐份额','腾讯音乐 2025Q2 官方公告及管理层发言稿确认持续投入自制内容，并举出自制热门作品，见 01698.HK-019 和 https://ir.tencentmusic.com/download/TME%2BTranscript%2B2Q25.pdf 。未披露 20%—30% 或超过三大唱片的份额，中金估计原件仍缺。')
)
UPDATE vi_fact_base f
SET notes=concat_ws(E'\n',nullif(f.notes,''),'2026-12-01 复核：'||r.finding)
FROM reviewed r JOIN vi_company_base c ON c.code='01698.HK'
WHERE f.company_id=c.id AND f.title=r.title
  AND strpos(coalesce(f.notes,''),r.finding)=0;

COMMIT;
