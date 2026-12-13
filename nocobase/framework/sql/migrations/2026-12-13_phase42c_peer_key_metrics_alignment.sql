-- Phase 4.2 C：同业 key_metrics 对齐（增速对象、毛利率口径、市占率期次）
-- 范围：30 个同业实体的 key_metrics 文本；不新增/删除实体，不改指标与观测。
-- 证据口径：增速与毛利率一律按公开一手资料（公司年报/半年报/季报、产销快报、公司业绩公告）
--           或库内已登记来源行（vi_fact_base 已核验）与库内同业指标观测复算；
--           卖方汇编、非公开纪要不作为出处。

BEGIN;

-- ===================== 长江电力（company_id 1）=====================
UPDATE vi_entity_base SET key_metrics = E'水电装机（2025 年）：2811.58 万千瓦\n价格（2025 年）：上游送深圳按落地倒推（3 年一核定）；下游送广东按年度协议；留云南参与省内市场化交易\n毛利率（2025 年，1-营业成本÷营业收入）：57%\n营业收入增速（2025 年）：6.9%'
 WHERE id = 308 AND strpos(key_metrics, '增速（2025 年）：6.9%') > 0;

UPDATE vi_entity_base SET key_metrics = E'雅砻江水电利用小时（2025 年）：4539 小时\n价格（2025 年）：外送江苏部分按落地倒推、与江苏电价联动；留四川执行丰枯电价\n毛利率（2025 年，1-营业成本÷营业收入）：41.1%\n营业收入增速（2025 年）：-8.3%'
 WHERE id = 309 AND strpos(key_metrics, '增速（2025 年）：-8.3%') > 0;

UPDATE vi_entity_base SET key_metrics = E'装机（2025 年）：847.3 万千瓦\n价格（2025 年）：省内标杆电价；外送部分与广东协商\n毛利率（2025 年，1-营业成本÷营业收入）：54%\n营业收入增速（2025 年）：8.3%'
 WHERE id = 310 AND strpos(key_metrics, '增速（2025 年）：8.3%') > 0;

UPDATE vi_entity_base SET key_metrics = E'雅砻江水电持股（2025 年）：48%\n毛利率（2025 年，1-营业成本÷营业收入）：50.7%\n营业收入增速（2025 年）：3.6%'
 WHERE id = 311 AND strpos(key_metrics, '增速（2025 年）：3.6%') > 0;

UPDATE vi_entity_base SET key_metrics = E'抽蓄在运装机（2025 年）：1268 万千瓦\n价格（2025 年）：两部制电价（容量电价按经营期定价法核定）\n毛利率（2025 年，1-营业成本÷营业收入）：50.8%\n营业收入增速（2025 年）：19.5%'
 WHERE id = 312 AND strpos(key_metrics, '增速（2025 年）：19.5%') > 0;

-- ===================== 太阳纸业（company_id 2）=====================
UPDATE vi_entity_base SET key_metrics = E'箱板纸市场份额（2025 年）：27.5%\n营业收入增速（2025 年 7—12 月）：11.2%'
 WHERE id = 262 AND strpos(key_metrics, '增速（2025 年）：11.2%') > 0;

UPDATE vi_entity_base SET key_metrics = E'箱板纸市场份额（2025 年）：14.1%\n毛利率（2025 年，1-营业成本÷营业收入）：6.1%\n营业收入增速（2025 年）：-1.5%'
 WHERE id = 263 AND strpos(key_metrics, '增速（2025 年）：-1.5%') > 0;

UPDATE vi_entity_base SET key_metrics = E'双胶纸市场份额（2025 年）：11.53%\n营业收入增速（2025 年）：-72.8%'
 WHERE id = 265 AND strpos(key_metrics, '增速（2025 年）：-72.8%') > 0;

UPDATE vi_entity_base SET key_metrics = E'铜版纸市场份额（2025 年）：43.35%\n毛利率（2025 年，1-营业成本÷营业收入，博汇纸业）：9.6%\n营业收入增速（2025 年，博汇纸业）：1.2%'
 WHERE id = 266 AND strpos(key_metrics, '增速（2025 年）：1.2%') > 0;

UPDATE vi_entity_base SET key_metrics = E'纸产能（2025 年）：171 万吨\n毛利率（2025 年，1-营业成本÷营业收入）：13.7%\n营业收入增速（2025 年）：20.1%'
 WHERE id = 267 AND strpos(key_metrics, '增速（2025 年）：20.1%') > 0;

UPDATE vi_entity_base SET key_metrics = E'纸产能（2025 年）：276 万吨\n毛利率（2025 年，1-营业成本÷营业收入）：7.9%\n营业收入增速（2025 年）：16.1%'
 WHERE id = 268 AND strpos(key_metrics, '增速（2025 年）：16.1%') > 0;

-- ===================== 中国建筑（company_id 7）=====================
UPDATE vi_entity_base SET key_metrics = E'营业收入（2025 年）：10906 亿元\n毛利率（2025 年，1-营业成本÷营业收入）：9.3%\n营业收入增速（2025 年）：-5.8%'
 WHERE id = 291 AND strpos(key_metrics, '增速（2025 年）：-5.8%') > 0;

UPDATE vi_entity_base SET key_metrics = E'营业收入（2025 年）：10298 亿元\n毛利率（2025 年，1-营业成本÷营业收入）：9.7%'
 WHERE id = 292 AND strpos(key_metrics, '毛利率（2025 年）：9.7%') > 0;

UPDATE vi_entity_base SET key_metrics = E'营业收入（2025 年）：7311 亿元\n毛利率（2025 年，1-营业成本÷营业收入）：11.4%'
 WHERE id = 293 AND strpos(key_metrics, '毛利率（2025 年）：11.4%') > 0;

UPDATE vi_entity_base SET key_metrics = E'营业收入（2025 年）：6456 亿元\n毛利率（2025 年，1-营业成本÷营业收入）：12.4%'
 WHERE id = 294 AND strpos(key_metrics, '毛利率（2025 年）：12.4%') > 0;

UPDATE vi_entity_base SET key_metrics = E'营业收入（2025 年）：4554 亿元\n毛利率（2025 年，1-营业成本÷营业收入）：10.1%'
 WHERE id = 295 AND strpos(key_metrics, '毛利率（2025 年）：10.1%') > 0;

UPDATE vi_entity_base SET key_metrics = E'营业收入（2025 年）：2060 亿元\n毛利率（2025 年，1-营业成本÷营业收入）：10.3%'
 WHERE id = 296 AND strpos(key_metrics, '毛利率（2025 年）：10.3%') > 0;

UPDATE vi_entity_base SET key_metrics = E'权益销售额（2025 年）：2000 亿元\n毛利率（2025 年，1-营业成本÷营业收入）：12.8%\n全口径签约销售额增速（2025 年）：-21.7%'
 WHERE id = 297 AND strpos(key_metrics, '增速（2025 年）：-21.7%') > 0;

UPDATE vi_entity_base SET key_metrics = E'权益销售额（2025 年）：1593 亿元\n毛利率（2025 年，毛利÷营业额）：21.2%（开发结算毛利率 15.5%）\n全口径签约销售额增速（2025 年）：-10.5%'
 WHERE id = 298 AND strpos(key_metrics, '增速（2025 年）：-10.5%') > 0;

-- ===================== 腾讯音乐（company_id 11）=====================
UPDATE vi_entity_base SET key_metrics = E'月活（2026Q2）：2.21 亿人\n付费率（2026Q2）：31.2%\n价格（2026Q2）：黑胶 VIP 约 18 元/月；学生会员、88VIP 更低\n毛利率（2026H1，毛利÷营业额）：37.2%\n营业收入增速（2026H1）：3.4%'
 WHERE id = 402 AND strpos(key_metrics, '增速（2026H1）：3.4%') > 0;

UPDATE vi_entity_base SET key_metrics = E'月活（2026-06，QuestMobile）：1.67 亿人\n价格（2026-07）：VIP 8 元/月、SVIP 18 元/月；每天看约 80 秒广告换全天免费\n月活同比增速（2026-06）：68.7%'
 WHERE id = 403 AND strpos(key_metrics, '增速（2026-07）：68.7%') > 0;

-- ===================== 小米集团（company_id 21）=====================
UPDATE vi_entity_base SET key_metrics = E'中国大陆手机出货（2026Q2）：15.2 百万台\n中国大陆市占率（2026Q2）：23%\n中国大陆出货量增速（2026Q2）：25%'
 WHERE id = 315 AND strpos(key_metrics, '增速：25%') > 0;

UPDATE vi_entity_base SET key_metrics = E'全球手机出货（2026Q2）：55.1 百万台\n全球市占率（2026Q2）：20%\n全球出货量增速（2026Q2）：23%'
 WHERE id = 316 AND strpos(key_metrics, '增速：23%') > 0;

UPDATE vi_entity_base SET key_metrics = E'全球手机出货（2026Q2）：49.9 百万台（OPPO 28.4＋vivo 21.5）\n全球出货量增速（2026Q2）：OPPO -17%、vivo -18%，合计 -18%'
 WHERE id = 317 AND strpos(key_metrics, '增速：-17%') > 0;

UPDATE vi_entity_base SET key_metrics = E'全球智能机份额（2026H1，IDC）：7.1%\n营业收入增速（2026H1）：21.85%'
 WHERE id = 318 AND strpos(key_metrics, '增速：20%') > 0;

UPDATE vi_entity_base SET key_metrics = E'全球手机出货（2026Q2）：60.5 百万台\n全球市占率（2026Q2）：22%\n全球出货量增速（2026Q2）：5%'
 WHERE id = 319 AND strpos(key_metrics, '增速：5%') > 0;

UPDATE vi_entity_base SET key_metrics = E'二季度营收（2026 年）：1946 亿元\n毛利率（2026H1，1-营业成本÷营业收入）：18.8%\n营业收入增速（2026Q2）：-3%'
 WHERE id = 320 AND strpos(key_metrics, '增速（2026H1）：-3%') > 0;

UPDATE vi_entity_base SET key_metrics = E'二季度交付（2026 年）：9.833 万辆\n整体毛利率（2026H1，毛利÷营业额）：9.55%；车辆毛利率（2026Q2）：9.4%\n营业收入增速（2026Q2）：-15.1%'
 WHERE id = 321 AND strpos(key_metrics, '增速（2026H1）：-15.1%') > 0;

UPDATE vi_entity_base SET key_metrics = E'上半年交付（2026 年）：35.65 万辆\n整体毛利率（2026H1，毛利÷营业额）：11.67%；单季毛利率（2026Q2）：12.6%\n交付量增速（2026H1）：60.8%'
 WHERE id = 322 AND strpos(key_metrics, '增速（2026H1）：60.8%') > 0;

UPDATE vi_entity_base SET key_metrics = E'8 月交付（2026 年）：4.2 万辆\n毛利率（2026H1，赛力斯，1-营业成本÷营业收入）：23.3%'
 WHERE id = 323 AND strpos(key_metrics, '毛利率（2026-08）：23.3%') > 0;

-- ===================== 变更日志 =====================
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT v.change_date::date, v.title, v.target, v.old_value, v.new_value, v.reason, v.basis, v.verification, v.company_id
FROM (VALUES
  ('2026-12-13','长江电力 同业 key_metrics 口径补注','vi_entity_base 308/309/310/311/312',
   '增速（2025 年）：6.9% 等 5 行未注明对象；毛利率行未注明口径',
   '营业收入增速（2025 年）：6.9% 等 5 行；毛利率（2025 年，1-营业成本÷营业收入）',
   'Phase 4.2 C：同业 key_metrics 对齐，增速行未注明对象易与相邻行指标混淆',
   '五家 2025 年年报营业收入同比复算（华能 265.95/248.82、国投 530.14/578.19、桂冠 103.93/95.98、川投 16.68/16.09、南网储能 73.77/61.74）；毛利率口径同 600900.SH-T001',
   '已复算核对',1),
  ('2026-12-13','太阳纸业 同业 key_metrics 口径补注','vi_entity_base 262/263/265/266/267/268',
   '增速（2025 年）：11.2% 等 6 行未注明对象；毛利率行未注明口径',
   '营业收入增速（2025 年）：-1.5% 等；毛利率（2025 年，1-营业成本÷营业收入）',
   'Phase 4.2 C：同业 key_metrics 对齐',
   '各公司 2025 年年报营业收入同比复算；毛利率与 002078.SZ-T001/T002/T006/T007 的 2025 全年观测（6.13/9.57/13.71/7.89）一致',
   '已复算核对',2),
  ('2026-12-13','中国建筑 同业 key_metrics 口径补注','vi_entity_base 291/292/293/294/295/296/297/298',
   '增速（2025 年）：-5.8% 等 3 行未注明对象；8 行毛利率未注明口径',
   '营业收入增速（2025 年）：-5.8%；全口径签约销售额增速（2025 年）：-21.7%、-10.5%；毛利率补口径',
   'Phase 4.2 C：同业 key_metrics 对齐；保利、华润增速为全口径销售额口径，与相邻权益销售额行不同',
   '中国中铁 2025 年年报营业收入复算（10,906.26/11,574.39）；601668.SH-F029（全口径销售额同比）；毛利率口径同 601668.SH-T001',
   '已复算核对',7),
  ('2026-12-13','腾讯音乐 同业 key_metrics 口径补注','vi_entity_base 402/403',
   '增速（2026H1）：3.4%、增速（2026-07）：68.7% 未注明对象',
   '营业收入增速（2026H1）：3.4%；月活同比增速（2026-06）：68.7%',
   'Phase 4.2 C：同业 key_metrics 对齐',
   '01698.HK-F021（网易云 2026H1 收入 39.59 亿元、同比 3.4%）；QuestMobile 2026 年 6 月汽水音乐月活 1.67 亿、同比 68.7%（中国经济网 2026-08-12、南方财经网 2026-08-13 公开转载）',
   '已核验',11),
  ('2026-12-13','小米集团 同业 key_metrics 口径补注','vi_entity_base 315/316/317/318/319/320/321/322/323',
   '增速行未注明对象；市占率行缺期次；毛利率行未注明口径',
   '出货量／交付量／营业收入增速均注明对象与期次；市占率补 2026Q2；毛利率补口径',
   'Phase 4.2 C：同业 key_metrics 对齐',
   '01810.HK-F019/F020（Omdia 2026Q2）；01810.HK-F042（零跑交付）；比亚迪、赛力斯 2026 年半年度报告；01810.HK-T001/T003 的 2026H1 观测',
   '已核验',21),
  ('2026-12-13','玖龙纸业 增速期次更正','vi_entity_base 262',
   '增速（2025 年）：11.2%',
   '营业收入增速（2025 年 7—12 月）：11.2%',
   '11.2% 与 FY2025（+6.30%）、FY2026（+18.59%）全年营业收入同比均不符，仅与 FY2026 上半年（2025 年 7—12 月）营业收入同比 +11.22% 吻合',
   '玖龙纸业 FY2026 中期报告营业收入 372.21 亿元，对比 FY2025 中期 334.65 亿元',
   '已复算核对',2),
  ('2026-12-13','OPPO / vivo 增速口径更正','vi_entity_base 317',
   '增速：-17%',
   '全球出货量增速（2026Q2）：OPPO -17%、vivo -18%，合计 -18%',
   '-17% 为 OPPO 单家同比；实体为 OPPO＋vivo 合计，合计同比为 -17.9%',
   '01810.HK-F020／Omdia 2026Q2：OPPO 28.4（去年同期 34.4）、vivo 21.5（去年同期 26.4）百万台',
   '已核验',21),
  ('2026-12-13','传音控股 份额与增速口径更正','vi_entity_base 318',
   '全球份额（2026Q2）：7.2%；增速：20%',
   '全球智能机份额（2026H1，IDC）：7.1%；营业收入增速（2026H1）：21.85%',
   '7.2%（2026Q2）与 20% 均无已登记出处；按公司 2026 年半年度报告披露口径改写',
   '传音控股 2026 年半年度报告：2026H1 营业收入 354.31 亿元（同比 +21.85%）；IDC 2026H1 全球智能机占有率 7.1%',
   '已核验',21),
  ('2026-12-13','比亚迪 增速期次更正','vi_entity_base 320',
   '增速（2026H1）：-3%',
   '营业收入增速（2026Q2）：-3%',
   '-3% 与 2026H1 营业收入同比 -7.13%、新能源汽车销量同比 -15.72% 均不符，仅与 2026Q2 单季营业收入同比 -3.15% 吻合',
   '比亚迪 2026 年半年度报告与一季报：2026Q2 营业收入 1,945.90 亿元，2025Q2 为 2,009.21 亿元',
   '已复算核对',21),
  ('2026-12-13','理想汽车 毛利率与增速期次更正','vi_entity_base 321',
   '毛利率（2026H1）：9.4%；增速（2026H1）：-15.1%',
   '整体毛利率（2026H1，毛利÷营业额）：9.55%；车辆毛利率（2026Q2）：9.4%；营业收入增速（2026Q2）：-15.1%',
   '9.4% 为 2026Q2 车辆毛利率；-15.1% 为 2026Q2 单季收入同比（2026H1 收入同比 -13.4%、交付同比 -5.1%）',
   '01810.HK-F043；理想汽车 2026 年二季度业绩公告（收入 257 亿元、同比 -15.1%）；01810.HK-T001 的 2026H1 观测 9.55%',
   '已核验',21),
  ('2026-12-13','零跑汽车 毛利率口径更正','vi_entity_base 322',
   '毛利率（2026H1）：12.6%',
   '整体毛利率（2026H1，毛利÷营业额）：11.67%；单季毛利率（2026Q2）：12.6%',
   '12.6% 为 2026Q2 单季毛利率，2026H1 半年累计为 11.67%',
   '01810.HK-F042（二季度毛利率 12.6%）；01810.HK-T003 的 2026H1 观测 11.67%',
   '已核验',21),
  ('2026-12-13','鸿蒙智行 毛利率期次更正','vi_entity_base 323',
   '毛利率（2026-08）：23.3%',
   '毛利率（2026H1，赛力斯，1-营业成本÷营业收入）：23.3%',
   '23.3% 为赛力斯 2026 年上半年毛利率，不是 2026-08 时点值',
   '赛力斯 2026 年半年度报告：营业收入 574.93 亿元、营业成本 440.97 亿元，毛利率 23.30%',
   '已复算核对',21),
  ('2026-12-13','汽水音乐 月活与增速期次更正','vi_entity_base 403',
   '月活（2026-07）：1.7 亿人；增速（2026-07）：68.7%',
   '月活（2026-06，QuestMobile）：1.67 亿人；月活同比增速（2026-06）：68.7%',
   '68.7% 为 QuestMobile 2026 年 6 月月活同比口径，期次由 2026-07 更正为 2026-06，月活按同一口径取 1.67 亿',
   'QuestMobile 2026 年 6 月移动音乐 App 数据（中国经济网 2026-08-12、南方财经网 2026-08-13 公开转载）',
   '已核验',11)
) AS v(change_date,title,target,old_value,new_value,reason,basis,verification,company_id)
WHERE NOT EXISTS (
  SELECT 1 FROM vi_change_log_base l
   WHERE l.company_id = v.company_id AND l.title = v.title
);

-- ===================== 验收 =====================
\echo '=== V1 增速行未注明对象的残留（应为 0 行） ==='
SELECT id, name, key_metrics FROM vi_entity_base
 WHERE key_metrics LIKE '%增速%'
   AND key_metrics NOT LIKE '%营业收入增速%'
   AND key_metrics NOT LIKE '%出货量增速%'
   AND key_metrics NOT LIKE '%交付量增速%'
   AND key_metrics NOT LIKE '%销售额增速%'
   AND key_metrics NOT LIKE '%月活同比增速%';

\echo '=== V2 市占率行缺期次的残留（应为 0 行） ==='
SELECT id, name, key_metrics FROM vi_entity_base WHERE key_metrics LIKE '%市占率：%';

\echo '=== V3 毛利率行缺口径的残留（应为 0 行） ==='
SELECT id, name, key_metrics FROM vi_entity_base
 WHERE key_metrics LIKE '%毛利率（%' AND key_metrics NOT LIKE '%÷%';

\echo '=== V4 本次 30 个实体的 key_metrics 现状 ==='
SELECT id, name, key_metrics FROM vi_entity_base
 WHERE id IN (308,309,310,311,312,262,263,265,266,267,268,291,292,293,294,295,296,297,298,402,403,315,316,317,318,319,320,321,322,323)
 ORDER BY company_id, id;

\echo '=== V5 变更日志条数（应为 13） ==='
SELECT count(*) FROM vi_change_log_base WHERE change_date = '2026-12-13';

COMMIT;
