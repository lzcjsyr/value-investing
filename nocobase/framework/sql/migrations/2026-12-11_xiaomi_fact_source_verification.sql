-- 2026-12-11 Phase 4.1：小米集团 24 条待核验事实与 8 条待核验来源的核验（只补出处与状态，不改任何判断）
-- 口径：整条陈述的每个事实性断言都能由公开出处（公司公告、交易所披露、机构新闻稿、具名媒体转述）确认 → 已核验；
--       其余维持待核验，并在 vi_fact_base.notes 写明已核对与未核对的部分。
-- 写法沿用 2026-12-01_tme_fact_source_verification.sql：新增公开来源记录 → 事实改挂并记「原引用」→ 未核验部分只追加复核记录。
BEGIN;
LOCK TABLE vi_source_base IN SHARE ROW EXCLUSIVE MODE;
LOCK TABLE vi_fact_base IN SHARE ROW EXCLUSIVE MODE;

-- 1) 公开出处（每条已核验事实一条主出处；配套出处写在事实的 notes 里）
INSERT INTO vi_source_base (company_id,title,publisher,publish_date,url,classification,verify_status,summary,notes)
SELECT c.id, v.title, v.publisher, v.publish_date::date, v.url, v.classification, v.verify_status, v.summary, v.notes
FROM vi_company_base c
CROSS JOIN (VALUES
 ('Omdia：2026 年第二季度全球智能手机出货量同比下降 6%（新闻稿）','Omdia（Business Wire）','2026-07-30',
  'https://www.businesswire.com/news/home/20260730105707/en/Omdia-Global-Smartphone-Shipments-Fell-6-in-2Q26-as-Supply-side-Pressures-Reshape-the-Market',
  '行业资料','已读原文',
  '2Q26 全球智能手机出货 272.0 百万部（同比 −6%）；三星 60.5（+5%）、苹果 55.1（+23%）、小米 31.2（−26%）、OPPO 28.4（−17%）、vivo 21.5（−18%）。小米受存储成本上涨影响最大（过半出货低于 200 美元）。',
  'Omdia 官方新闻稿原文（含厂商表）。小米 2026 年二季度业绩公告引用同一张表：https://xiaomi.gcs-web.com/static-files/bdeea0b9-246c-45be-8cb4-ab4faaddf80a'),
 ('Omdia：2026 年第二季度中国大陆智能手机出货量同比下降 2%（Omdia 智能手机分析统计数据表）','Omdia（电子工程专辑转载）','2026-07-14',
  'https://www.eet-china.com/mp/a509723.html',
  '行业资料','已读原文',
  '2Q26 中国大陆出货 66.1 百万台（−2%）；华为 15.2（+25%）、苹果 12.4（+24%）、OPPO 10.6、vivo 10.5、小米 8.2（−21%，份额 12%，第五）。',
  '转载含 Omdia 原始统计表（图注：Omdia 智能手机 Horizon 服务，出货量，2026 年 7 月）。另见新浪财经：https://finance.sina.com.cn/tech/roll/2026-07-15/doc-inihwmih1160638.shtml'),
 ('Omdia：2026 年第三季度全球智能手机市场下滑 20%（初步预估新闻稿）','Omdia（Business Wire／Nasdaq）','2026-10-15',
  'https://www.nasdaq.com/press-release/omdia-global-smartphone-market-shrinks-20-3q26-memory-crisis-reshapes-competition',
  '行业资料','已读原文',
  '3Q26 全球智能手机出货同比 −20%（初步预估）；三星 23%、苹果 22%、小米 12%（3Q25 为 14%）列第三、OPPO 9%、vivo 8%。',
  'Omdia 初步预估新闻稿原文。Omdia 中国大陆 3Q26 表（2026-10-14）：https://m.jiemian.com/article/15190803.html'),
 ('小米汽车 2026 年 9 月交付与澎程首销月锁单（公司官微／雷军微博，媒体转述）','证券时报','2026-10-08',
  'https://stcn.com/article/detail/4208742.html',
  '公司公告','已抽样核对',
  '小米汽车官微 2026-10-08：澎程 N70／N90 系列 9 月 7 日—10 月 7 日上市 30 天锁单超 70,000 台；雷军 10 月 1 日：澎程 9 月交付破万，小米汽车 9 月整体交付突破 4 万台。',
  '报道内含官微原帖截图。另见 IT之家／新浪财经：https://finance.sina.com.cn/tech/digi/2026-10-12/doc-iniuyhxi8484842.shtml'),
 ('理想汽车截至 2026 年 6 月 30 日止季度的未经审计财务业绩','理想汽车（港交所披露易）','2026-08-26',
  'https://www1.hkexnews.hk/listedco/listconews/sehk/2026/0826/2026082600317_c.pdf',
  '财报','已抽样核对',
  '2026Q2 收入总额 257 亿元、交付 98,330 辆（−11.5%）、车辆毛利率 9.4%（2025Q2 为 19.4%）、整体毛利率 11.0%（2025Q2 为 20.1%）、经营亏损 23 亿元。',
  '已核对公告首页与媒体转述的公告财务表（澎湃新闻 https://m.thepaper.cn/newsDetail_forward_33953688 ；证券之星 https://stock.stockstar.com/AN2026082600037765.shtml ）。'),
 ('浙江零跑科技股份有限公司截至 2026 年 6 月 30 日止六个月的中期业绩公告','零跑汽车（港交所披露易）','2026-08-24',
  'https://www1.hkexnews.hk/listedco/listconews/sehk/2026/0824/2026082400887_c.pdf',
  '财报','已读原文',
  '2026 年上半年交付 356,487 台（+60.8%）；上半年毛利率 11.7%（2025H1 为 14.1%），第二季度毛利率 12.6%；权益持有人应占净利润 2.1 亿元。',
  '公告原文。配套的三季度业绩公告（2026-11-20）：https://www1.hkexnews.hk/listedco/listconews/sehk/2026/1120/2026112000927_c.pdf'),
 ('23 家上市车企半年报透视：不足三成净利增长（2026 年上半年整车厂毛利率公开汇总）','财联社','2026-09-01',
  'https://m.cls.cn/detail/2471115',
  '行业资料','已抽样核对',
  '汇总 23 家 A／H 股整车公司 2026 年半年报；比亚迪上半年整体毛利率升至 18.85%。',
  '本条只作汇总入口，各家数字以定期报告为准：特斯拉 10-Q https://ir.tesla.com/_flysystem/s3/sec/000162828026049270/tsla-20260630-gen.pdf ；吉利中期业绩 https://www.geelyauto.com.hk/wp-content/uploads/2026/08/c00175_2026-interim-results.pdf ；蔚来二季度业绩 https://links.sgx.com/1.0.0/corporate-announcements/VSD4VGK6GV6KICPP/903211_NIO%20Inc.%20Reports%20Unaudited%20Second%20Quarter%202026%20Financial%20Results.pdf ；赛力斯见公开研报中报总结表 https://pdf.dfcfw.com/pdf/H3_AP202609021828909869_1.pdf'),
 ('DeepSeek 两轮融资与估值（媒体报道汇总）','36氪','2026-10-26',
  'https://m.36kr.com/p/4040957765227401',
  '行业资料','已抽样核对',
  '首轮外部融资 2026 年 4 月启动、6 月底交割，约 510 亿元，投后估值接近 4,000 亿元；第二轮超募至 1,000 亿元以上，投前估值维持约 5,000 亿元。',
  '配套：财新（投后 3,508.77 亿元、投前 3,000 亿元）http://www.caixin.com/2026-07-17/102465129.html ；新浪财经（投后约 520 亿美元、7 月中旬启动第二轮）https://finance.sina.com.cn/roll/2026-07-16/doc-inihyqhi8069635.shtml ；财联社（第二轮投后 6,000 亿元以上）https://www.cls.cn/detail/2559116')
) AS v(title,publisher,publish_date,url,classification,verify_status,summary,notes)
WHERE c.code='01810.HK'
  AND NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.company_id=c.id AND s.title=v.title);

-- 2) 整条已核对的事实：改挂公开出处，状态改为「已核验」，notes 记核验结论与原引用
WITH verified(fact_id, src_title, finding) AS (VALUES
 (1861,'Omdia：2026 年第二季度全球智能手机出货量同比下降 6%（新闻稿）',
  'Omdia 2026-07-30 新闻稿原文表与本条逐项一致：2Q26 全球 272.0 百万部（−6%）；三星 60.5（+5%）、苹果 55.1（+23%）、小米 31.2（−26%）、OPPO 28.4（−17%）、vivo 21.5（−18%）。小米 2026 年二季度业绩公告引用同一张表：https://xiaomi.gcs-web.com/static-files/bdeea0b9-246c-45be-8cb4-ab4faaddf80a'),
 (1860,'Omdia：2026 年第二季度中国大陆智能手机出货量同比下降 2%（Omdia 智能手机分析统计数据表）',
  'Omdia「智能手机分析统计数据：2026 年第二季度」表与本条逐项一致：中国大陆 66.1 百万台（−2%）；华为 15.2（+25%）、苹果 12.4（+24%）、OPPO 10.6、vivo 10.5、小米 8.2（−21%，份额 12%，第五）。转载：https://www.eet-china.com/mp/a509723.html ；https://finance.sina.com.cn/tech/roll/2026-07-15/doc-inihwmih1160638.shtml'),
 (1862,'Omdia：2026 年第三季度全球智能手机市场下滑 20%（初步预估新闻稿）',
  'Omdia 2026-10-15 初步预估新闻稿：3Q26 全球出货同比 −20%，小米份额 12%（3Q25 为 14%）列第三：https://www.nasdaq.com/press-release/omdia-global-smartphone-market-shrinks-20-3q26-memory-crisis-reshapes-competition 。Omdia 2026-10-14 中国大陆表：59.3 百万台（−12%），小米 8.0 百万台（−20%）、份额 13%、第五：https://m.jiemian.com/article/15190803.html'),
 (1851,'小米汽车 2026 年 9 月交付与澎程首销月锁单（公司官微／雷军微博，媒体转述）',
  '小米汽车官微 2026-10-08 公布澎程 N70／N90 系列 9 月 7 日—10 月 7 日上市 30 天锁单超 70,000 台；雷军 10 月 1 日称澎程 9 月交付破万、带动小米汽车 9 月整体交付突破 4 万台：https://stcn.com/article/detail/4208742.html ；https://finance.sina.com.cn/tech/digi/2026-10-12/doc-iniuyhxi8484842.shtml 。1—9 月累计＝2026Q1 80,856＋Q2 104,199＋Q3 100,975＝286,030 台（库内汽车交付量观察），四季度完成 55 万台需月均约 87,990 台，与本条一致。'),
 (1883,'23 家上市车企半年报透视：不足三成净利增长（2026 年上半年整车厂毛利率公开汇总）',
  '逐家核对 2026 年上半年毛利率——比亚迪 18.85%（财联社 https://m.cls.cn/detail/2471115 ）；特斯拉 18.71%（10-Q：收入 50,623、毛利 9,471 百万美元，https://ir.tesla.com/_flysystem/s3/sec/000162828026049270/tsla-20260630-gen.pdf ）；吉利 17.9%（中期业绩 https://www.geelyauto.com.hk/wp-content/uploads/2026/08/c00175_2026-interim-results.pdf ）；赛力斯 23.3%（公开研报中报总结表 https://pdf.dfcfw.com/pdf/H3_AP202609021828909869_1.pdf ；央广网口径的整车毛利率为 22.16%）；蔚来 18.67%（上半年收入 57,669,516 千元、毛利 10,765,627 千元，https://links.sgx.com/1.0.0/corporate-announcements/VSD4VGK6GV6KICPP/903211_NIO%20Inc.%20Reports%20Unaudited%20Second%20Quarter%202026%20Financial%20Results.pdf ）；小米集团 20.87%＝434.19／2,080.63 亿元（库内 2026 年中期业绩公告，01810.HK-S001）。「国盛证券汇总」的出处未公开确认，各家数字以上述定期报告为准。'),
 (1884,'浙江零跑科技股份有限公司截至 2026 年 6 月 30 日止六个月的中期业绩公告',
  '零跑 2026 年中期业绩公告（港交所 2026-08-24）：上半年交付 356,487 台（+60.8%），上半年毛利率 11.7%、第二季度 12.6%，归母净利 2.1 亿元。三季度业绩公告（2026-11-20）：第三季度交付 310,052 台，环比 +25.9%，据此二季度交付约 24.63 万台：https://www1.hkexnews.hk/listedco/listconews/sehk/2026/1120/2026112000927_c.pdf 。二季度收入 272.9 亿元、二季度归母净利 6 亿元、前三季度累计交付 666,539 台、全年目标 100 万台：https://finance.sina.com.cn/tech/roll/2026-11-21/doc-iniznakk6810876.shtml ；http://m.toutiao.com/group/7710254647096771110/ 。全年净利指引由约 50 亿元下调至约 30 亿元（业绩电话会）：https://m.thepaper.cn/newsDetail_forward_33849795'),
 (1885,'理想汽车截至 2026 年 6 月 30 日止季度的未经审计财务业绩',
  '理想汽车 2026 年第二季度未经审计财务业绩（港交所 2026-08-26）：收入总额 257 亿元（256.67 亿元）、交付 98,330 辆（−11.5%）、车辆毛利率 9.4%（2025Q2 为 19.4%）、整体毛利率 11.0%（2025Q2 为 20.1%）、经营亏损 23 亿元（2025Q2 为经营利润 8.27 亿元）：https://m.thepaper.cn/newsDetail_forward_33953688 ；https://stock.stockstar.com/AN2026082600037765.shtml 。现金储备 875 亿元：http://m.toutiao.com/group/7679777784122491455/ 。原表述把 2025 年同期的整体毛利率 20.1% 误作车辆毛利率，已更正。'),
 (1897,'DeepSeek 两轮融资与估值（媒体报道汇总）',
  '首轮外部融资 2026 年 4 月启动、6 月底交割，规模约 510 亿元，投后估值 3,508.77 亿元（投前 3,000 亿元；财新 http://www.caixin.com/2026-07-17/102465129.html ），约合 520 亿美元（新浪财经 https://finance.sina.com.cn/roll/2026-07-16/doc-inihyqhi8069635.shtml ）；梁文锋、腾讯、宁德时代、网易、京东、IDG 等参投。第二轮 7 月中旬启动、初始目标 500 亿元，投前估值约 5,000 亿元：https://m.36kr.com/p/4040957765227401 。原表述的「8 月」已更正为「7 月中旬启动」。后续进展（截至 2026-12-11）：第二轮超募至 1,000 亿元以上，投后估值 6,000 亿元以上，并传出 IPO 目标估值约 1.67 万亿元（财联社 https://www.cls.cn/detail/2559116 ）。')
)
UPDATE vi_fact_base f
SET source_id = s.id,
    verify_status = '已核验',
    notes = concat_ws(E'\n', nullif(f.notes,''), '2026-12-11 核验：'||v.finding,
                      '原引用：'||(SELECT o.code||' '||o.title FROM vi_source_base o WHERE o.id=f.source_id)||'。')
FROM verified v
JOIN vi_company_base c ON c.code='01810.HK'
JOIN vi_source_base s ON s.company_id=c.id AND s.title=v.src_title
WHERE f.id=v.fact_id AND f.company_id=c.id;

-- 3) 部分核验、维持待核验的事实：只追加复核记录
WITH partial(fact_id, finding) AS (VALUES
 (1856,'卢伟冰在 2025 年全年业绩电话会（2026-03-24）表示未来三年 AI 领域投入超 600 亿元、2026 年超 160 亿元（新浪财经 https://finance.sina.com.cn/roll/2026-03-25/doc-inhseyvx9741008.shtml ；21 世纪经济报道 https://www.21jingji.com/article/20260325/herald/25f9b53253ae0a3d28665a039e0916f0.html ；华尔街见闻要点：2026 年约 160 亿元其中 70% 为本期研发费用 http://m.toutiao.com/group/7620834504899134015/ ）。媒体把该表述归于卢伟冰而非 CFO 林世伟；本条所引「汽车及创新业务分部涵盖造车业务本身的利润贡献，同时也承担了大量 AI 大模型及具身智能等前沿领域的先期投入」未在 2026 年三季度业绩公告原文中检索到，来源待确认。'),
 (1858,'Omdia 2026-07-30 新闻稿确认「小米超过一半出货量价格低于 200 美元，是前五大厂商中受存储成本上涨影响最大的」（https://www.businesswire.com/news/home/20260730105707/en/Omdia-Global-Smartphone-Shipments-Fell-6-in-2Q26-as-Supply-side-Pressures-Reshape-the-Market ）。「400 美元以下机型存储占物料成本 60% 以上、高端 30% 以上」出自高盛整理的 Omdia 数据，未找到公开出处；另可参照 Counterpoint 口径：DRAM 与 NAND 合计占手机物料成本比例由 2025Q1 的 13% 升至 2026Q2 的 49%（新浪财经 https://finance.sina.com.cn/roll/2026-09-05/doc-iniquccw0448241.shtml ），口径不同，不能直接替代。'),
 (1859,'卢伟冰在 2026 年二季度业绩电话会（2026-08-18）的表述已由媒体逐句转述：内存涨价幅度超出预期、对低端及入门机型冲击最明显、预计三季度中途放缓、四季度缓涨、整体趋于可控（36 氪 https://36kr.com/p/3945081752780161 ；21 财经 https://m.21jingji.com/article/20260821/herald/09673ab3616bc75cd67d85ec0b09086c.html ）。申万纪要引用的 TrendForce「三季度涨势放缓」可由 TrendForce 逐季数据佐证（DRAM 合约价三季度预计涨 13%—18%，新浪财经 https://finance.sina.com.cn/roll/2026-09-05/doc-iniquccw0448241.shtml ）；「明年 DRAM 仍偏紧」未核。'),
 (1880,'高盛 2026-05-27 研报摘要：维持买入，基于 SOTP 的 12 个月目标价由 41 港元下调至 40 港元，乐观／悲观情景 45／26 港元（慧博投研资讯 http://m.hibor.net/wap_detail.aspx?id=84b2c7c6f84072bd793539bcb612ca69 ）；2026-08-19 进一步下调至 39 港元（迈博汇金 http://m.microbell.com/wap_detail.aspx?id=92b764afac4fc330b5025aa554923608 ）。本条记录的 41 港元为 2026 年 5 月下调前的目标价。核心业务 EV/NOPAT 16 倍（悲观 6、乐观 20）与汽车 1.6 倍市销率出自闭门会纪要，未找到公开出处。'),
 (1886,'公开报道的表述为「新 SU7 上市后吸引到更多新用户、持续破圈」，未出现「绝大多数是全新客户」；女性锁单用户超过上一代、iPhone 用户占比由第一代约 50% 升至接近 60% 已由电话会实录与媒体转述确认（36 氪 https://eu.36kr.com/zh/p/3737672913420294 ；新浪财经 https://finance.sina.com.cn/tech/digi/2026-03-24/doc-inhsavwy0489929.shtml ）。'),
 (1893,'腾讯 K 线接口 2026-10-22 收盘 460.8 港元、行情接口总股本 487,588,090 股、52 周最高 2,980 港元，市值 2,246.8 亿港元；2026-06-30 收盘 2,104 港元×配售前股本 445,843,090 股＝9,380.5 亿港元，与「7 月初市值 9,381 亿港元」吻合。上市与配售：1 月 8 日以 116.2 港元上市、6 月 22 日盘中最高 2,980 港元（21 财经 https://m.21jingji.com/article/20260914/herald/a202fc5f8675f8a537051f3a7c86ace3.html ）；7 月按 1,588 港元配售 1,978 万股、总额约 314.1 亿港元（经济参考报 http://jjckb.xinhuanet.com/20260914/2d11cd3d04bf441eb8a0b49985f470f5/c.html ）；9 月按 714 港元配售 2,196.5 万股并发行约 30 亿美元零息可转债（智通财经 http://finance.stockstar.com/IG2026091800026202.shtml ）；7 月与 9 月两次净募资 268.37＋336≈604 亿元人民币，折合约 706 亿港元（证券时报 https://stcn.com/article/detail/4184977.html ）。研报测算的 2026、2027 年市销率 248、96 倍取决于其收入预测，未取得原件。'),
 (1894,'腾讯 K 线接口 2026-10-22 收盘 160.7 港元、总股本 352,480,183 股、52 周最高 1,330 港元，市值 566.4 亿港元。7 月 10 日公告：配售 3,560 万股新 A 类股份并发行 65 亿港元零息可转债（港交所 https://www1.hkexnews.hk/listedco/listconews/sehk/2026/0710/2026071000028_c.pdf ）；36 氪称配股＋可转债合计约 160 亿港元（https://36kr.com/p/3899679726683785 ），与本条「配售约 160 亿港元并发行 65 亿港元可转债」的拆分口径不一致（按 268 港元×3,560 万股，配售约 95 亿港元）；「对应约 116 亿美元」与上述金额不匹配。1 月 9 日以 165 港元上市未取得公开出处。'),
 (1895,'F 轮超 35 亿美元、投后 350 亿美元（每日经济新闻 https://m.nbd.com.cn/articles/2026-07-29/4525980.html ；上海证券报 http://paper.cnstock.com/html/2026-07/30/content_2250105.htm ）；2025 年 12 月 C 轮 5 亿美元、投后 43 亿美元，2026 年 2 月超 7 亿美元、估值 100 亿美元，5 月 20 亿美元、估值 200 亿美元（澎湃新闻融资表 https://m.thepaper.cn/newsDetail_forward_34216303 ）——媒体把后两轮称为 D 轮、E 轮，本条记为 C+ 轮、D 轮，轮次名称不一致。ARR 3 月突破 1 亿美元、7 月约 3 亿美元未找到公开出处。'),
 (1896,'2026 年 1 月 26 日 B+ 轮超 50 亿元、5 月 Pre-IPO 轮近 25 亿美元（中兴通讯、华勤技术、龙旗科技、豪威集团、港投公司等参投）已由证券时报与上海证券报报道（https://stcn.com/article/detail/3899768.html ；http://www.cnstock.com/commonDetail/721276 ）；投后约 120 亿美元为媒体预估（36 氪 https://36kr.com/p/3899679726683785 ）；2025 年收入近 5 亿元为媒体报道且公司未确认（新浪财经 https://cj.sina.com.cn/articles/view/5170894003/1343594b3019019ud7 ）。B+ 轮投后约 28 亿美元、终端智能合作未核；2026 年 12 月有报道称其暂缓赴港上市。'),
 (1898,'智谱两次净募资约 706 亿港元已核对（见 01810.HK-F050 的核验记录）；MiniMax「配股＋可转债合计约 160 亿港元」（36 氪 https://36kr.com/p/3899679726683785 ）与本条「募资约 160 亿港元另发 65 亿港元可转债」的拆分不一致。研报测算的各家市销率取决于其收入预测，未取得原件；百川智能 2024 年 7 月约 28 亿美元估值、摩根大通「研发费用约为收入 4—5 倍」未找到公开出处。'),
 (2761,'2025 年 3 月 25 日公告以每股 53.25 港元配售 8 亿股、筹资约 425 亿港元；2020 年 12 月 2 日公告以每股 23.7 港元配售约 10 亿股（新浪财经 https://finance.sina.cn/2025-03-25/detail-ineqwnhp9765786.d.html ）。2018 年上市、2020 年票据与可换股债券、2021 年票据与绿色债券、2024 年 4 月开始交付未逐项取得公告原件。本条现引用的来源（01810.HK-S022）是历史财务数据口径，与资本运作历程不直接对应。')
)
UPDATE vi_fact_base f
SET notes = concat_ws(E'\n', nullif(f.notes,''), '2026-12-11 核验：'||p.finding)
FROM partial p
WHERE f.id=p.fact_id AND f.company_id=21
  AND strpos(coalesce(f.notes,''), '2026-12-11 核验：')=0;

-- 4) 无公开出处、维持待核验的事实
WITH nopub(fact_id, finding) AS (VALUES
 (1852,'券商组织的产业链与专家交流纪要属非公开材料，未检索到可公开核对的出处；维持待核验，仅作区间参考。'),
 (1853,'券商组织的产业链与专家交流纪要属非公开材料，未检索到可公开核对的出处；维持待核验，仅作区间参考。'),
 (1888,'券商组织的产业链与专家交流纪要属非公开材料，未检索到可公开核对的出处；维持待核验，仅作区间参考。'),
 (1881,'申万宏源分部估值纪要（2026-08-20）属非公开材料，未检索到公开出处；维持待核验。'),
 (1882,'未检索到与 278.4／373.0／434.5 亿元一致的公开研报。银河证券 2026-03-26 年报点评的公开摘要给出 2026—2028 年净利润 377.35／501.41／598.43 亿元（慧博投研资讯 http://m.hibor.com.cn/wap_detail.aspx?id=2777636932b99b7fe704af5943a3dc3f ），与本条不同，说明本条对应其后的更新，未取得原件；另一家券商的 291.3／367.2／446.9 亿元同样未取得原件。')
)
UPDATE vi_fact_base f
SET notes = concat_ws(E'\n', nullif(f.notes,''), '2026-12-11 核验：'||n.finding)
FROM nopub n
WHERE f.id=n.fact_id AND f.company_id=21
  AND strpos(coalesce(f.notes,''), '2026-12-11 核验：')=0;

-- 5) 依据公开出处更正两处事实表述（不改判断）
UPDATE vi_fact_base
SET statement='理想 2026 年二季度收入 256.7 亿元、交付 98,330 辆、车辆毛利率 9.4%（2025 年同期 19.4%）、整体毛利率 11.0%（2025 年同期 20.1%）、经营亏损 23.0 亿元、现金储备 875 亿元。'
WHERE id=1885 AND company_id=21
  AND statement='理想 2026 年二季度收入 256.7 亿元、交付 98,330 辆、车辆毛利率 9.4%（同期 20.1%）、经营亏损 23.0 亿元、现金储备 875 亿元。';

UPDATE vi_fact_base
SET statement='2026 年 4 月启动首轮外部融资，约 500 亿元（6 月底交割，投后超 500 亿美元），腾讯、宁德时代、京东、网易、IDG 等参投；7 月中旬启动第二轮，初始计划募资 500 亿元，投前估值约 5,000 亿元（研报折约 775 亿美元）。未披露收入。'
WHERE id=1897 AND company_id=21
  AND statement='2026 年 4 月首轮外部融资 500 亿元（投后超 500 亿美元），腾讯、宁德时代、京东、网易、IDG 等参投；8 月第二轮计划募资 500 亿元，投前估值约 5,000 亿元（研报折约 775 亿美元）。未披露收入。';

-- 6) 来源记录：补状态与核验记录
UPDATE vi_source_base SET verify_status='已抽样核对',
  notes=concat_ws(E'\n', nullif(notes,''), '2026-12-11 核验：三次业绩会的关键表述已由媒体转述交叉核对（2026-03-24 全年业绩会：未来三年 AI 投入超 600 亿元、2026 年超 160 亿元、新一代 SU7 首批车主 iPhone 用户占比接近 60%；2026-08-18 二季度业绩会：内存涨价超预期、三季度中途放缓、四季度缓涨）。未取得业绩会文字实录原件，ir.mi.com 为入口。')
WHERE id=908 AND verify_status='待核验';

UPDATE vi_source_base SET
  notes=concat_ws(E'\n', nullif(notes,''), '2026-12-11 核验：非公开券商专家交流纪要，未检索到可公开核对的出处；维持待核验。')
WHERE id=909 AND verify_status='待核验' AND strpos(coalesce(notes,''), '2026-12-11 核验：')=0;

UPDATE vi_source_base SET verify_status='已抽样核对',
  notes=concat_ws(E'\n', nullif(notes,''), '2026-12-11 核验：高盛部分可由公开研报摘要核对——2026-05-27 目标价由 41 港元下调至 40 港元、乐观／悲观 45／26 港元（http://m.hibor.net/wap_detail.aspx?id=84b2c7c6f84072bd793539bcb612ca69 ），2026-08-19 下调至 39 港元（http://m.microbell.com/wap_detail.aspx?id=92b764afac4fc330b5025aa554923608 ）。申万宏源分部估值、银河证券等盈利预测未取得原件。')
WHERE id=910 AND verify_status='待核验';

UPDATE vi_source_base SET verify_status='已抽样核对',
  notes=concat_ws(E'\n', nullif(notes,''), '2026-12-11 核验：Omdia 2Q26／3Q26 全球与中国大陆出货数据已逐项核对（01810.HK-F019／F020／F021 已改挂 Omdia 公开出处）；9 月交付与澎程锁单（01810.HK-F010）、车企上半年毛利率（01810.HK-F041／F042／F043）已改挂公司公告或公开汇总。本条保留为原始汇编口径。')
WHERE id=911 AND verify_status='待核验';

UPDATE vi_source_base SET
  notes=concat_ws(E'\n', nullif(notes,''), '2026-12-11 核验：内部推导（旧模型的分部估值与逐年假设），无外部出处可核；Phase 3 已按 Greenwald 三层估值重建，判断改用 J-GW-*，本条仅作历史记录。')
WHERE id=914 AND verify_status='待核验' AND strpos(coalesce(notes,''), '2026-12-11 核验：')=0;

UPDATE vi_source_base SET
  notes=concat_ws(E'\n', nullif(notes,''), '2026-12-11 核验：内部研究结论（商业模式画布、产业链、壁垒、多空辩论、适配度评分），无外部出处可核；维持待核验，待人工审定。')
WHERE id=915 AND verify_status='待核验' AND strpos(coalesce(notes,''), '2026-12-11 核验：')=0;

UPDATE vi_source_base SET
  notes=concat_ws(E'\n', nullif(notes,''), '2026-12-11 核验：腾讯 K 线接口 2026-10-22 收盘智谱 460.8、MiniMax 160.7 港元；行情接口总股本 487,588,090／352,480,183 股，52 周最高 2,980／1,330 港元。')
WHERE id=916 AND strpos(coalesce(notes,''), '2026-12-11 核验：')=0;

UPDATE vi_source_base SET verify_status='已抽样核对',
  notes=concat_ws(E'\n', nullif(notes,''), '2026-12-11 核验：月之暗面 F 轮（每日经济新闻 https://m.nbd.com.cn/articles/2026-07-29/4525980.html ）、阶跃星辰 B+ 轮与 Pre-IPO 轮（证券时报 https://stcn.com/article/detail/3899768.html ）、DeepSeek 两轮融资（36 氪 https://m.36kr.com/p/4040957765227401 ；财新 http://www.caixin.com/2026-07-17/102465129.html ）、智谱两次配售（经济参考报 http://jjckb.xinhuanet.com/20260914/2d11cd3d04bf441eb8a0b49985f470f5/c.html ）已由具名媒体或公司公告核对；市销率测算与部分轮次名称未取得原件。')
WHERE id=917 AND verify_status='待核验';

UPDATE vi_source_base SET verify_status='数值已核对',
  notes=concat_ws(E'\n', nullif(notes,''), '2026-12-11 核验：重新调用腾讯 K 线接口，2026-10-20／21／22 收盘 27.06／26.80／25.80 港元与库内历史观察一致；2026-12-11 收盘 24.10 港元与最新观察一致。')
WHERE id=932 AND verify_status='待核验';

-- 7) 变更日志
INSERT INTO vi_change_log_base (change_date,title,target,old_value,new_value,reason,basis,verification,company_id)
SELECT DATE '2026-12-11', v.title, v.target, v.old_value, v.new_value, v.reason, v.basis, v.verification, 21
FROM (VALUES
 ('核验小米集团 24 条待核验事实与 8 条待核验来源',
  'vi_fact_base（小米集团 24 条）、vi_source_base（8 条）',
  '24 条事实待核验；8 条来源待核验且多数无 URL',
  '8 条事实已核验并改挂公开出处（新增 8 条来源记录）；11 条部分核验、5 条无公开出处，均维持待核验并在 notes 写明已核对与未核对的部分；来源 908／910／911／917 改为已抽样核对，932 改为数值已核对',
  'Phase 4.1：只补出处与状态，不改任何判断',
  '公司公告与交易所披露、Omdia 新闻稿、具名媒体转述、腾讯行情接口（核验日期 2026-12-11）',
  '重查 vi_fact_base 与 vi_source_base；判断表与链接表未改动'),
 ('更正事实 01810.HK-F043（理想转亏）的同期毛利率口径',
  'vi_fact_base 01810.HK-F043 statement',
  '车辆毛利率 9.4%（同期 20.1%）',
  '车辆毛利率 9.4%（2025 年同期 19.4%）、整体毛利率 11.0%（2025 年同期 20.1%）',
  '20.1% 是 2025 年二季度的整体毛利率，车辆毛利率为 19.4%',
  '理想汽车 2026 年第二季度未经审计财务业绩（港交所 2026-08-26）及澎湃新闻转述',
  'https://m.thepaper.cn/newsDetail_forward_33953688'),
 ('更正事实 01810.HK-F054（DeepSeek 融资估值）的第二轮启动时间',
  'vi_fact_base 01810.HK-F054 statement',
  '8 月第二轮计划募资 500 亿元',
  '7 月中旬启动第二轮，初始计划募资 500 亿元',
  '公开报道显示第二轮于 7 月中旬启动',
  '36 氪 2026-10-26、财联社 2026-12-11',
  'https://m.36kr.com/p/4040957765227401')
) AS v(title,target,old_value,new_value,reason,basis,verification)
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id=21 AND l.title=v.title);

COMMIT;
