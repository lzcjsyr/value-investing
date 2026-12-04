BEGIN;
LOCK TABLE vi_source_base IN SHARE ROW EXCLUSIVE MODE;

CREATE TEMP TABLE tme_fact_citations (
  fact_title text PRIMARY KEY,
  source_title text NOT NULL,
  publisher text NOT NULL,
  published date,
  url text,
  classification text NOT NULL,
  material_type text NOT NULL,
  summary text NOT NULL,
  limitations text NOT NULL
) ON COMMIT DROP;

-- The seed preserves the original references. Public links below cover only the portions described.
INSERT INTO tme_fact_citations VALUES
 ('汽水音乐规模与定价','汽水音乐及番茄音乐规模与定价（历史行业资料摘录）','岗底斯转述行业研报及产业公众号',NULL,NULL,'行业资料','统计数据',
  '原研究底稿 F_COMP / S_COMP 记载月活、日活、会员价格及 EP 平台转述。',
  '公开 QuestMobile 的 2026 年 6 月数据见 01698.HK-061。7 月月活旧底稿见 01698.HK-062。未取得 7 月原始监测表、定价原始记录或 EP 平台原表。'),
 ('卖方盈利预测','国信证券：腾讯音乐 26Q2 财报点评／卖方预测对照','国信证券',DATE '2026-08-12','https://fxbaogao.com/detail/5608328','外部研究','研究报告',
  '公开转载可回查国信对 2026—2028 年经调整归母净利润的 98.6／111.4／124.3 亿元预测。',
  '华泰的 98.0／108.3／115.5 亿元见 https://gmg.9fzt.com/report/HKSE/01698/839869287605.html 。光大、网络纪要及其余估算见原底稿 F_SELL / S_SELL，仍待原件核对。'),
 ('有效播放少','摩根大通交流纪要与腾讯音乐 AI 创作平台披露（历史摘录）','岗底斯转述摩根大通及中金',NULL,NULL,'外部研究','会议纪要',
  '原底稿 F_AI / S_JPM，对应资料 ID 479558633291124736、424730925432705024。腾讯音乐 AI 创作平台使用规模另见 2025 全年业绩披露 01698.HK-001。',
  '摩根大通原纪要与中金论据未取得。公开披露的使用规模不直接证明纯 AI 歌曲的播放表现。'),
 ('上游分散与版权分成','国信证券：在线音乐行业深度解析','国信证券',DATE '2025-06-18','https://pdf.dfcfw.com/pdf/H3_AP202506191693601276_1.pdf','外部研究','研究报告',
  '报告讨论国内版权支付率低于海外、上游版权方较分散和下游平台集中。',
  'CR3、CR5、CR10 及精确分成比例还需核对风华秋实对应版本招股书与原始测算。原底稿 F_UP / S_IND。'),
 ('三家平台对比','中金三家在线音乐平台对比（2026-09-07 历史摘录）','岗底斯转述中金',DATE '2026-09-07',NULL,'外部研究','研究报告',
  '原底稿 F_PEER / S_IND 保留跨平台估计表。Spotify 公开披露 777 百万月活与 300 百万订户见 https://www.sec.gov/Archives/edgar/data/1639920/000162828026052543/spot-20260630x6xk.htm 。',
  '腾讯音乐 2026 年季度用户数是估算；网易云财务利润率可参考 01698.HK-055。未取得中金原表，腾讯音乐及网易云用户、ARPPU 和跨期口径待核验。'),
 ('汽水音乐打法','汽水音乐热歌、曲库和版权合作（公开报道）','新浪财经转载',DATE '2026-02-21','https://finance.sina.com.cn/roll/2026-02-21/doc-inhnqzxa1639982.shtml','行业资料','其他资料',
  '公开报道载有热歌 86%／54%、约 5000 万首曲库与三大唱片合作。',
  '已有报道对统计年份的表述不完全一致；授权策略、对手曲库和覆盖率仍待原始研报或授权文件核对。原底稿 F_QS / S_IND。'),
 ('自制音乐份额','中金：腾讯音乐自制音乐播放份额（2025-09 历史摘录）','岗底斯转述中金',NULL,NULL,'外部研究','研究报告',
  '原底稿 F_SELF / S_IND 保留 2025 年二季度自制音乐播放份额 20%—30% 的估计。',
  '未取得中金原研报或平台播放数据，估计及其统计口径仍待核验。'),
 ('续费率与付费墙','国信及中金线上音乐行业交流（2025 年历史摘录）','岗底斯转述国信证券、中金',NULL,NULL,'外部研究','会议纪要',
  '原底稿 F_RETAIN / S_EXP 记有国信 2025 年 5、6 月两场交流和中金 4 月交流。',
  '原始纪要未取得，两场国信交流的付费墙比例不同，统计对象尚不能核实。'),
 ('上传占比与版税结算','中金 AI 音乐上传、播放及版税资料（2026-07 历史摘录）','岗底斯转述中金及产业公众号',NULL,NULL,'外部研究','研究报告',
  '原底稿 F_AIDATA / S_IND 记有 40% 上传与 1%—3% 播放，以及行业版税口径。',
  '未取得中金原文或平台版税条款。厂方人员另一场公开交流谈的是不同时间和口径的入库比例，见 https://epaper.nfnews.com/nfdaily/html/202608/26/content_10179695.html 。'),
 ('估值倍数参照','华泰证券：腾讯音乐音乐主业增长仍承压','华泰证券',DATE '2026-08-12','https://gmg.9fzt.com/report/HKSE/01698/839869287605.html','外部研究','研究报告',
  '公开转载可核对华泰 17 倍 2026E 市盈率与 61.29 港元目标价。',
  '同业倍数、其他券商目标价与假设见原底稿 F_PE / S_SELL，仍待各原件。隐含约 6 倍是研究模型自身推算。');

INSERT INTO vi_source_base
  (company_id,title,publisher,publish_date,url,source_type,classification,material_type,
   source_category,reliability_grade,verify_status,summary,limitations)
SELECT c.id,p.source_title,p.publisher,p.published,p.url,
       CASE p.material_type WHEN '研究报告' THEN '券商研报' WHEN '会议纪要' THEN '第三方纪要' ELSE '数据库取数' END,
       p.classification,p.material_type,'第三方发布',
       CASE WHEN p.url IS NULL THEN '三级·参考线索' ELSE '二级·有条件采信' END,
       '待核验',p.summary,p.limitations
FROM tme_fact_citations p JOIN vi_company_base c ON c.code='01698.HK'
WHERE EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.company_id=c.id AND f.title=p.fact_title AND f.source_id IS NULL)
  AND NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.company_id=c.id AND s.title=p.source_title)
ORDER BY p.fact_title;

UPDATE vi_fact_base f SET source_id=s.id
FROM tme_fact_citations p
JOIN vi_company_base c ON c.code='01698.HK'
JOIN vi_source_base s ON s.company_id=c.id AND s.title=p.source_title
WHERE f.company_id=c.id AND f.title=p.fact_title AND f.source_id IS NULL;

COMMIT;
