BEGIN;

WITH verified(title, statement, source_title, audit_note) AS (VALUES
  ('上市与资本运作历程',
   '2018 年 12 月 12 日在纽交所上市。基础发行总规模约 10.66 亿美元，包含原股东售股。公司 2018 年现金流量表列示 IPO 净募资 35.00 亿元人民币。2020 年发行本金合计 8 亿美元的票据，并在 2019 年宣布的计划下实际回购 ADS。2022 年 9 月 21 日以介绍方式在港交所开始交易。2024 年 5 月宣布 2023 年度现金股息，每普通股 0.0685 美元。2025 年到期偿还本金 3 亿美元的票据，现金流量表列示偿还 21.31 亿元人民币。',
   '腾讯音乐 2025 年 Form 20-F',
   '2026-12-01 核验：原记录的「募资约 77 亿元」未区分发行总规模与公司净募资，改用公司 IPO 定价公告及 2018 年年报现金流量表。IPO 定价公告：https://ir.tencentmusic.com/Press-Releases?item=18 。2018 年现金流量表：https://ir.tencentmusic.com/sec-filings?action=view&filer=Ticker%3ATME&item=419885&pagetemplate=basic 。2020 年回购见 Form 20-F：https://www.sec.gov/Archives/edgar/data/1744676/000119312521111096/d31001d20f.htm 。港股介绍上市公告：https://www1.hkexnews.hk/listedco/listconews/sehk/2022/0921/2022092100039.pdf 。2023 年度股息见 2024 年一季度业绩及股息计划（01698.HK-015）。发债本金及偿还见 2025 年 Form 20-F 的流动性与资本资源及现金流量表。'),
  ('卖方盈利预测',
   '2026 年二季度财报发布后，国信、光大、华泰分别给出 2026—2028 年经调整归母净利润预测。国信为 98.6／111.4／124.3 亿元，光大为 99／110／119 亿元，华泰为 98.0／108.3／115.5 亿元。这些数字是各券商当时的预测。',
   '国信证券：腾讯音乐 26Q2 财报点评／卖方预测对照',
   '2026-12-01 核验：三家预测均已在同期材料中对上。光大证券 2026-08-13 晨报刊载中报点评的同组预测：https://stock.finance.sina.com.cn/stock/go.php/vReport_Show/kind/search/rptid/839922795813/index.phtml 。华泰中报点评：https://gmg.9fzt.com/report/HKSE/01698/839869287605.html 。国信预测见关联来源。原正文另转述网络纪要的「公司全年预期约 100 亿元」及估算调整项，暂无同日公司原文和逐项对账，保存在核验备注中供回查。')
)
UPDATE vi_fact_base f
SET statement=v.statement, source_id=s.id, verify_status='已核验',
    notes=concat_ws(E'\n\n',nullif(f.notes,''),v.audit_note,'旧陈述（供追溯）：'||f.statement)
FROM verified v
JOIN vi_company_base c ON c.code='01698.HK'
JOIN vi_source_base s ON s.company_id=c.id AND s.title=v.source_title
WHERE f.company_id=c.id AND f.title=v.title AND f.verify_status='待核验';

WITH pending(title, checked, gap, criteria) AS (VALUES
  ('三家平台对比',
   'Spotify 2026Q2 股东材料可复核 7.77 亿月活、3 亿付费订阅和 38.6% 的计算： https://www.sec.gov/Archives/edgar/data/1639920/000114036126031044/ef20078867_ex99-1.htm 。中金公开图 5 的 ARPPU 对比截至 2026Q1。',
   '缺 2026Q2 中金三家完整表。腾讯音乐已停止按季发布相关用户指标，网易云是否使用相同口径仍待核对。',
   '取得中金原表及指标定义，逐项核对三家平台 2026Q2 的月活、付费用户、ARPPU、币种和时间口径，注明披露值与估计值，再用公司报告复算毛利率及付费率。'),
  ('上传占比与版税结算',
   '腾讯音乐 2024 ESG 报告第 19 页确认有 AIGC 合规手册，网易音乐人公开页面说明通用播放收益计划，两个页面均未列出本条所需的纯 AI 版税规则。 https://filecache.investorroom.com/mr5irasia_tencent_sc/210/2024%20ESG%20%E5%A0%B1%E5%91%8A.pdf#page=19 https://musicupload.netease.com/st/musician',
   'Deezer 的上传、播放和欺诈版税已核对。腾讯音乐及网易云音乐的结算边界和三大唱片榜单规则缺原件。',
   '取得当时有效的平台创作者条款、结算规则或平台书面说明，核对纯 AI、AI 辅助及欺诈播放的收费／分成区别。同时取得所指榜单的正式规则和生效日期。'),
  ('上游分散与版权分成',
   '浦银国际原研报第 18 页转引灼识咨询 2022 年版权销售收入，确认中国前五大音乐唱片公司合计 29.1%。 https://pdf.dfcfw.com/pdf/H3_AP202412181641342282_1.pdf#page=18',
   '缺能够逐项复算 CR3、CR10 的 2022 年原表。国内外版权支付率区间还需核对样本和收入基数。',
   '取得风华秋实对应版本招股书的灼识咨询逐家份额表，按版权销售收入复算 CR3／CR5／CR10。版权支付率需有原研报模型、合同披露或支付额与收入基数，核对录音和词曲口径。'),
  ('估值倍数参照',
   '华泰原点评转载支持 17 倍 2026E 及 61.29 港元。国泰海通 26Q2 点评可以定位，旧记 44.90 港元还可按评级数据库交叉查找。 https://m.hibor.com.cn/wap_detail.aspx?id=169b2e481a2f868383d56fc43a80d5c6 https://money.finance.sina.com.cn/hk/view/rating.php?symbol=01698',
   '部分目标价只有发行后报道或数据库。摩根士丹利的 30% 折价／14% WACC 和历史隐含倍数缺同日底稿。',
   '逐家取得同日估值页，核对目标价、预测年度、币种和倍数。隐含约 6 倍需按当时股价、股本、估值净资产调整与核心利润重算，并标为模型推导。'),
  ('有效播放少',
   '腾讯音乐 2025Q4 公告确认 AI 工具覆盖超过 15 万音乐人、逾 1,000 万普通用户。2026Q3 电话会的媒体转述也指向纯 AI 音乐播放占比较小。 https://filecache.investorroom.com/mr5irasia_tencent_sc/220/download/TME%204Q25%20CN%20ER_0317.pdf#page=3 https://www.nbd.com.cn/articles/2026-11-19/4652523.html',
   '未找到事实原引摩根大通交流全文，也缺支持「无成熟 IP」和播放集中在头部艺人的同口径播放样本。',
   '找到该次投资者交流原纪要或对应官方问答音频并定位原话。若保留对 IP 与播放分布的判断，还需带统计范围、期间和有效播放定义的平台数据。'),
  ('汽水音乐打法',
   '已定位中信建投 2025-12-31 同题报告公开摘录，确认其讨论抖音导流和用户分层。行业报道对热门曲目比例的年份表述不同。 https://www.10100.com/article/71161632',
   '缺 86% 与 54% 原始样本及术语说明，三大唱片、太合的采购条款、各平台曲库数和覆盖率未找到同日材料。',
   '取得 Sensor Tower 或研报原始样本表，写明取样日期、Top 1000 排名依据和冷启动定义。采购方式须有权利方／平台披露或具日期的原始访谈，曲库和覆盖率须可按同口径核对。'),
  ('汽水音乐规模与定价',
   '公开转引只能核对 2026 年 6 月月活约 1.67 亿与 7 月日活同比方向。 https://m.huxiu.com/article/4889941.html?type=text',
   '7 月绝对月活、日活和番茄音乐绝对人数，连同当期会员价格、广告规则及付费净增，缺同月原表。',
   '取得 2026 年 7 月 QuestMobile 或同机构监测原表，核对 MAU、DAU、覆盖设备及期间。价格和广告规则用当时的应用订阅页或官方规则；付费净增用 EP 原始表核对口径。'),
  ('续费率与付费墙',
   '中金公开摘录图 10 可提供有明确估计标注的对照。另有中金 2020 年研报使用「付费墙内容占总播放量」口径，证明该术语需要附分母。 https://qccdata.qichacha.com/ReportData/PDF/e517038cacbf6c4a5d273f70340da5b5.pdf#page=6',
   '国信 2025-05 和 2025-06 的原始纪要、80% 续费率的样本与观察窗口仍缺。',
   '取得两场交流原件，并核对续费用户分母、月份、观察窗口，以及付费墙按曲库、热歌还是播放量计算。只有口径确认后才比较两次数字。'),
  ('自制音乐份额',
   '2025Q2 公告及管理层发言稿确认推出自制内容。2025Q4 公告称自制内容带动播放份额提升，未给出 2025Q2 的全平台比例。 https://ir.tencentmusic.com/download/TME%2BTranscript%2B2Q25.pdf https://filecache.investorroom.com/mr5irasia_tencent_sc/220/download/TME%204Q25%20CN%20ER_0317.pdf#page=3',
   '缺中金 2025 年 9 月估算原件，无法确认 20%—30% 和超过三大唱片是否同口径。',
   '取得中金估算原表或公司播放统计，明确 2025Q2 样本、平台范围、自制定义、总播放分母，以及三大唱片是否同样按播放量计。')
)
UPDATE vi_fact_base f
SET notes=concat_ws(E'\n\n',nullif(replace(f.notes,'长江证券行业研报原文','浦银国际行业研报原文'),''),
    '本轮查到：'||p.checked, '待核验原因：'||p.gap, '核验标准：'||p.criteria)
FROM pending p JOIN vi_company_base c ON c.code='01698.HK'
WHERE f.company_id=c.id AND f.title=p.title AND f.verify_status='待核验'
  AND strpos(coalesce(f.notes,''),p.criteria)=0;

COMMIT;
