-- 退役「价投适配度」（vi_fit_score_base），原地替换为公司级「治理与资本配置」（vi_governance_base）。
-- 幂等、事务包裹：可重复执行。执行前先在 nocobase/ 运行 ./backup.sh。
-- 表结构与 framework/sql/01_schema.sql、03_ui.sql 一致；内容与 framework/analysis_seed.py 的
-- GOVERNANCE_CONTENT、LAYER_REASON_BASE、LAYER_REASON_NOTES 同源；vi_check 与 framework/sql/02_calc.sql 一致。
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;

-- 1) 新表与两张多对多关联表
CREATE TABLE IF NOT EXISTS vi_governance_base (
  id bigserial PRIMARY KEY,
  element text NOT NULL CHECK (element IN ('股权治理', '管理激励', '资本配置', '披露财务')),
  title text,
  analysis text,
  counter text,
  company_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE vi_governance_base IS '治理与资本配置：评估公司治理结构、管理激励、资本配置与披露纪律，回答生意赚的钱能否落到中小股东手里；引用【定性事实】【指标】；被【质量自检】引用。按公司维护固定四项（股权治理、管理激励、资本配置、披露财务），不按业务拆分。客观记录制度安排、历史兑现与隐患反证；已构成具体下行事件的另在风险分析立项，此处不重复展开。';
COMMENT ON COLUMN vi_governance_base.element IS '要素：选择公司治理与资本配置的四项固定维度之一';
COMMENT ON COLUMN vi_governance_base.title IS '要点：提炼成概览卡片可快速扫读的一句话结论';
COMMENT ON COLUMN vi_governance_base.analysis IS '现状与机制：客观写明制度安排、历史行为与正反证据，说明对股东回报的影响';
COMMENT ON COLUMN vi_governance_base.counter IS '隐患与反证：记录治理折价点、利益冲突、执行短板或待验证缺口';
COMMENT ON COLUMN vi_governance_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';
DROP TRIGGER IF EXISTS vi_governance_base_touch ON vi_governance_base;
CREATE TRIGGER vi_governance_base_touch BEFORE UPDATE ON vi_governance_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'vi_governance_base_company_id_fkey') THEN
    ALTER TABLE vi_governance_base ADD CONSTRAINT vi_governance_base_company_id_fkey
      FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;
  END IF;
END $$;
CREATE INDEX IF NOT EXISTS vi_governance_base_company_id_idx ON vi_governance_base (company_id);
ALTER TABLE vi_governance_base DROP CONSTRAINT IF EXISTS vi_governance_uniq;
ALTER TABLE vi_governance_base ADD CONSTRAINT vi_governance_uniq UNIQUE (company_id, element);
ALTER TABLE vi_governance_base ALTER COLUMN company_id SET NOT NULL;
ALTER TABLE vi_governance_base DROP CONSTRAINT IF EXISTS vi_governance_element_check;
ALTER TABLE vi_governance_base ADD CONSTRAINT vi_governance_element_check
  CHECK (element IS NOT NULL AND element IN ('股权治理','管理激励','资本配置','披露财务'));

CREATE TABLE IF NOT EXISTS vi_lnk_governance_qual_basis (
  governance_id bigint NOT NULL REFERENCES vi_governance_base(id) ON DELETE CASCADE,
  fact_id bigint NOT NULL REFERENCES vi_fact_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (governance_id, fact_id)
);
COMMENT ON TABLE vi_lnk_governance_qual_basis IS '治理与资本配置 ↔ 定性依据（多对多）';

CREATE TABLE IF NOT EXISTS vi_lnk_governance_quant_basis (
  governance_id bigint NOT NULL REFERENCES vi_governance_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (governance_id, metric_id)
);
COMMENT ON TABLE vi_lnk_governance_quant_basis IS '治理与资本配置 ↔ 定量依据（多对多）';

-- 2) 可写视图与写入触发器
DROP VIEW IF EXISTS vi_governance CASCADE;
CREATE VIEW vi_governance AS
SELECT b.id,
       b.element,
       b.title,
       b.analysis,
       b.counter,
       b.company_id,
       b.updated_at
FROM vi_governance_base b;
COMMENT ON VIEW vi_governance IS '治理与资本配置（界面视图：输入列＋自动计算列）';
COMMENT ON COLUMN vi_governance.element IS '要素：选择公司治理与资本配置的四项固定维度之一';
COMMENT ON COLUMN vi_governance.title IS '要点：提炼成概览卡片可快速扫读的一句话结论';
COMMENT ON COLUMN vi_governance.analysis IS '现状与机制：客观写明制度安排、历史行为与正反证据，说明对股东回报的影响';
COMMENT ON COLUMN vi_governance.counter IS '隐患与反证：记录治理折价点、利益冲突、执行短板或待验证缺口';
COMMENT ON COLUMN vi_governance.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE OR REPLACE FUNCTION vi_governance_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_governance_base (element, title, analysis, counter, company_id) VALUES (NEW.element, NEW.title, NEW.analysis, NEW.counter, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_governance_base SET element = NEW.element, title = NEW.title, analysis = NEW.analysis, counter = NEW.counter, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_governance_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;
DROP TRIGGER IF EXISTS vi_governance_dml ON vi_governance;
CREATE TRIGGER vi_governance_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_governance
  FOR EACH ROW EXECUTE FUNCTION vi_governance_dml();

-- 3) 归档旧「价投适配度」（旧表已删除时跳过，保证重复执行不报错）
DO $$
BEGIN
  IF to_regclass('public.vi_fit_score_base') IS NOT NULL THEN
    INSERT INTO vi_analysis_legacy_archive (collection, record_id, snapshot)
    SELECT 'vi_fit_score_base', f.id, to_jsonb(f) FROM vi_fit_score_base f
    ON CONFLICT (collection, record_id) DO NOTHING;
  END IF;
END $$;

-- 4) 五家公司的治理与资本配置四项，并挂接定性依据与定量依据
-- 600900.SH
INSERT INTO vi_governance_base (company_id,element,title,analysis,counter)
SELECT (SELECT id FROM vi_company_base WHERE code = '600900.SH'),v.* FROM (VALUES
('股权治理', '三峡集团控股并增持，目标函数含政策与社会任务', '控股股东三峡集团 2026 年 8 月累计增持 1.62 亿股、金额 44.99 亿元，超过计划下限。公司同时承担航运、防洪等社会功能，属公共基础设施定位；少数股东损益与带息负债规模见依据指标。', '集团主导的资产注入、航运扩能等项目由关联方定价，中小股东缺少议价权；政策任务可能让公司承担额外开支。关联交易或资产注入定价不利于中小股东的下行风险在风险分析 R7 立项。'),
('管理激励', '未见与股东回报挂钩的激励安排，管理层利益绑定待补录', '现有底稿未记录管理层股权激励、持股或与股东回报挂钩的考核安排；控股股东以增持表达态度（事实：控股股东增持）。', '缺少可核验的激励与考核证据，无法判断管理层与中小股东利益是否对齐，这是本项的主要缺口。'),
('资本配置', '章程锁定七成派息，新增投资回报贴近管制上限', '2026—2030 年每年现金分红不低于当年归母净利润的 70% 已写入公司章程，2021—2025 年实际派息率 70.6%、94.3%、73.7%、71.0%、70.9%。经营现金流显著高于归母净利（2025 年折旧摊销 195.29 亿元、营运资本释放 12.11 亿元），资本开支主要投向扩机增容、抽蓄与航运扩能；2026 年 7 月新发中期票据票面 2.05%/2.06%、超短期融资券 1.32%/1.34%，置换持续降费。', '抽蓄按两部制电价核定、资本金内部收益率 6.5%，葛洲坝航运扩能约 266 亿元、工期 91 个月，都是受管制的合理回报而非市场化超额回报；对外投资以权益法为主，实际收到的分红约一半；折旧到期释放的利润不等于现金，仍需更新改造。新增投资回报低于资本成本的下行风险在风险分析 R3 立项。'),
('披露财务', '披露完整、口径可拆，但投资收益与非经常性收益影响利润可比性', '财务报表与分电站经营数据披露完整，成本结构可拆（2024 年折旧约 38.6%、财务费用约 22.1%、规费约 7.2%），各公司税率与减半期逐项披露；经营现金流与归母净利的差额可由折旧摊销、营运资本与减值解释。', '投资收益约占利润七分之一且以权益法为主，2025 年四季度有约 10 亿元非经常性收益；三峡机组折旧到期时间表按 18 年机器设备折旧年限推算，属估计值；有效税率随减半期退出而上升。更新改造吞掉折旧释放现金的下行风险在风险分析 R6 立项。')) AS v(element,title,analysis,counter)
ON CONFLICT (company_id,element) DO NOTHING;
INSERT INTO vi_lnk_governance_qual_basis (governance_id,fact_id)
SELECT g.id,f.id FROM (VALUES
('披露财务', '2025 年现金流补充项'),
('披露财务', '三峡机组折旧到期时间表'),
('披露财务', '各公司税率与减半期'),
('披露财务', '成本结构与经营杠杆'),
('披露财务', '投资收益的作用'),
('披露财务', '折旧政策'),
('管理激励', '控股股东增持'),
('股权治理', '控股股东增持'),
('资本配置', '2025 年现金流补充项'),
('资本配置', '2026—2030 年分红承诺'),
('资本配置', '所有者收益方法'),
('资本配置', '扩机增容空间'),
('资本配置', '投资收益的作用'),
('资本配置', '折旧政策'),
('资本配置', '抽蓄与葛洲坝扩能'),
('资本配置', '新发债务成本')) AS v(element,title)
JOIN vi_governance_base g ON g.company_id=(SELECT id FROM vi_company_base WHERE code = '600900.SH') AND g.element=v.element
JOIN vi_fact_base f ON f.company_id=(SELECT id FROM vi_company_base WHERE code = '600900.SH') AND f.title=v.title ON CONFLICT DO NOTHING;
INSERT INTO vi_lnk_governance_quant_basis (governance_id,metric_id)
SELECT g.id,m.id FROM (VALUES
('披露财务', '600900.SH-D007'),
('披露财务', '600900.SH-D008'),
('披露财务', '600900.SH-D010'),
('披露财务', '600900.SH-D012'),
('披露财务', '600900.SH-D013'),
('披露财务', '600900.SH-D014'),
('股权治理', '600900.SH-D009'),
('股权治理', '600900.SH-D018'),
('资本配置', '600900.SH-D014'),
('资本配置', '600900.SH-D015'),
('资本配置', '600900.SH-D016'),
('资本配置', '600900.SH-D017'),
('资本配置', '600900.SH-D018'),
('资本配置', '600900.SH-D021'),
('资本配置', '600900.SH-D022')) AS v(element,code)
JOIN vi_governance_base g ON g.company_id=(SELECT id FROM vi_company_base WHERE code = '600900.SH') AND g.element=v.element
JOIN vi_metric_base m ON m.company_id=(SELECT id FROM vi_company_base WHERE code = '600900.SH') AND m.code=v.code ON CONFLICT DO NOTHING;
-- 002078.SZ
INSERT INTO vi_governance_base (company_id,element,title,analysis,counter)
SELECT (SELECT id FROM vi_company_base WHERE code = '002078.SZ'),v.* FROM (VALUES
('股权治理', '民营控股、项目按期投产，但第一大客户为关联方', '民营控股，项目建设与投产执行稳定：2026 年颜店 14 万吨特种纸二期、70 万吨高档包装纸、60 万吨漂白化学浆先后投产。2025 年前五大客户合计 21.87%，第一大客户 11.06% 为关联方，化学浆、化机浆主要卖给集团白卡纸业务。', '关联销售的定价与集团白卡纸业务的景气度直接相关，中小股东无法影响关联交易条款；现有底稿缺少对关联交易定价机制的独立核验。'),
('管理激励', '2026 年限制性股票激励把管理层与扣非利润增长绑定', '2026 年限制性股票激励计划以 2025 年扣非归母 31.92 亿元为基数，2026/2027/2028 年增长不低于 10%/20%/30%；激励费用计入经常性损益，每月约 2000 多万元。', '考核门槛是"年化最低目标"，未与股东回报率或资本回报挂钩；扩张期可以靠新增产能做出扣非利润增长，而股东自由现金流仍近似为零；激励费用计入经常性损益会压低可比利润。'),
('资本配置', '扩张期把经营现金流全部投进产能，派息率约四分之一', '2019—2025 年累计经营现金流与累计资本开支基本相等，股东自由现金流近似为零。2024—2026 年股东回报规划承诺每年现金分红不低于母公司可分配利润的 20%，实际派息率约四分之一，管理层称今明两年比例与每年两次的节奏不变。资本开支指引约 50—60 亿元/年，南宁技改总投资不超过 50 亿元。', '带息负债一半以上是短期借款和一年内到期的长期借款（2025 年末约 55%），净负债与 EBITDA 之比在 2.5 倍上下，再融资依赖银行授信，分红实际靠借款支付。扩张结束后是否提高派息率是本模型最大判断（J-PAYOUT），派息率未提高的下行风险在风险分析 R4 立项。'),
('披露财务', '利润现金含量高、口径清楚，但税收优惠到期与销量披露口径影响可比性', '经营现金流÷净利约 1.5—1.9 倍，会计口径清楚；分产品毛利率与销量按半年报披露；有效税率随各基地税收优惠到期而上升（广西北海 2026 年起 15%、南宁 2029 年起 15%、老挝免利润税延至 2032 年）。', '多个税收优惠在 2026—2033 年陆续到期，有效税率上升会压低可比利润；半年报不披露产销量，销量口径依赖管理层交流；造纸纳入碳考核后新增履约成本。')) AS v(element,title,analysis,counter)
ON CONFLICT (company_id,element) DO NOTHING;
INSERT INTO vi_lnk_governance_qual_basis (governance_id,fact_id)
SELECT g.id,f.id FROM (VALUES
('披露财务', '分产品毛利率（2026 年上半年）'),
('披露财务', '分产品销量（2026 年上半年）'),
('披露财务', '碳市场与产能审批'),
('披露财务', '税收优惠到期时间表'),
('管理激励', '经营现金流全部投入扩张'),
('管理激励', '股权激励考核'),
('股权治理', '基地投产历程'),
('股权治理', '第一大客户为关联方'),
('资本配置', '分红规划'),
('资本配置', '南宁技改项目'),
('资本配置', '扩张结束后的现金用途'),
('资本配置', '短期债务占比高'),
('资本配置', '经营现金流全部投入扩张'),
('资本配置', '资本开支指引')) AS v(element,title)
JOIN vi_governance_base g ON g.company_id=(SELECT id FROM vi_company_base WHERE code = '002078.SZ') AND g.element=v.element
JOIN vi_fact_base f ON f.company_id=(SELECT id FROM vi_company_base WHERE code = '002078.SZ') AND f.title=v.title ON CONFLICT DO NOTHING;
INSERT INTO vi_lnk_governance_quant_basis (governance_id,metric_id)
SELECT g.id,m.id FROM (VALUES
('披露财务', '002078.SZ-D002'),
('披露财务', '002078.SZ-D007'),
('披露财务', '002078.SZ-D008'),
('披露财务', '002078.SZ-D014'),
('管理激励', '002078.SZ-D002'),
('管理激励', '002078.SZ-D015'),
('股权治理', '002078.SZ-D001'),
('股权治理', '002078.SZ-D009'),
('资本配置', '002078.SZ-D014'),
('资本配置', '002078.SZ-D015'),
('资本配置', '002078.SZ-D017'),
('资本配置', '002078.SZ-D018'),
('资本配置', '002078.SZ-D021'),
('资本配置', '002078.SZ-D022')) AS v(element,code)
JOIN vi_governance_base g ON g.company_id=(SELECT id FROM vi_company_base WHERE code = '002078.SZ') AND g.element=v.element
JOIN vi_metric_base m ON m.company_id=(SELECT id FROM vi_company_base WHERE code = '002078.SZ') AND m.code=v.code ON CONFLICT DO NOTHING;
-- 601668.SH
INSERT INTO vi_governance_base (company_id,element,title,analysis,counter)
SELECT (SELECT id FROM vi_company_base WHERE code = '601668.SH'),v.* FROM (VALUES
('股权治理', '中建集团控股，上市以来第 8 次增持且无减持', '中建集团 2026-07-20 公告 12 个月内增持 5—10 亿元并获增持专项贷款支持，截至 2026-09-02 持股 57.73%，上市以来第 8 次增持、无减持。', '央企目标函数兼顾稳增长与政策任务，与中小股东的回报诉求不完全一致；子公司层面的少数股东与永续债分走大量利润：2025 年少数股东损益 144.9 亿元、占净利润 27.1%，少数股东权益 3,310 亿元，其中子公司永续债与可续期贷款约 608 亿元。利润和回款未转为持续股东回报的下行风险在风险分析 R4 立项。'),
('管理激励', '未见与每股回报挂钩的激励安排，约束来自控股股东与市值管理', '现有底稿未记录管理层股权激励或与每股回报挂钩的考核安排；控股股东增持与国资委推动市值管理是当前可核验的外部约束，管理层对 2026 年度每股派息保持平稳的表述见分红政策事实。', '缺少可核验的激励与考核证据，无法判断管理层与中小股东利益是否对齐，这是本项的主要缺口。'),
('资本配置', '每股股息不降、派息率升至约 29%，可分配现金取决于回款与减值', '每股现金分红 2021 年度以来缓慢上升，派息率从 2018 年约 18% 提高到 2025 年约 29%，上市以来累计分红约 1,040 亿元，管理层称 2026 年度每股派息保持平稳。2025 年 PPP 投资回款 3,848 亿元、投资 3,386 亿元，收支比 113.6%；化债台账内回收超 500 亿元，2026 年上半年清收政府逾期债权超 800 亿元。', '经营现金流只有归母净利的一到五成；投资活动净现金流出每年数百亿元，无形资产（主要是特许经营权）2020 年以来翻倍；带息负债自 2018 年翻倍、资产负债率约 77%，接近国资委考核线；减值以风险房企与地产存货为主。存量 PPP 回收周期拉长的下行风险在风险分析 R5 立项。'),
('披露财务', '口径清楚、分层披露完整，但应收、PPP 与地产存货的真实价值不透明', '分业务毛利率、新签、减值构成与 PPP 存量按年报与公告披露，核心利润率可逐年核对；少数股东与永续债的分层构成披露清楚（含母公司永续债 90 亿元）。', '应收账款＋合同资产 2023—2025 年增长约 70%，同期营业收入在下降；应收、PPP 与地产存货的真实价值不透明，减值是最大的估计误差；少数股东与永续债多层分配使归母口径与合并口径差异大。')) AS v(element,title,analysis,counter)
ON CONFLICT (company_id,element) DO NOTHING;
INSERT INTO vi_lnk_governance_qual_basis (governance_id,fact_id)
SELECT g.id,f.id FROM (VALUES
('披露财务', '减值构成'),
('披露财务', '少数股东与永续债构成'),
('披露财务', '应收与合同资产增长'),
('披露财务', '核心利润率'),
('披露财务', '经营现金流低于利润'),
('管理激励', '分红政策'),
('管理激励', '控股股东增持'),
('股权治理', '少数股东与永续债构成'),
('股权治理', '控股股东增持'),
('资本配置', '2026 年减值指引'),
('资本配置', 'PPP 存量'),
('资本配置', '减值构成'),
('资本配置', '分红政策'),
('资本配置', '化债回款'),
('资本配置', '投资性现金流出'),
('资本配置', '经营现金流低于利润'),
('资本配置', '融资成本与资产负债率')) AS v(element,title)
JOIN vi_governance_base g ON g.company_id=(SELECT id FROM vi_company_base WHERE code = '601668.SH') AND g.element=v.element
JOIN vi_fact_base f ON f.company_id=(SELECT id FROM vi_company_base WHERE code = '601668.SH') AND f.title=v.title ON CONFLICT DO NOTHING;
INSERT INTO vi_lnk_governance_quant_basis (governance_id,metric_id)
SELECT g.id,m.id FROM (VALUES
('披露财务', '601668.SH-D016'),
('披露财务', '601668.SH-D017'),
('披露财务', '601668.SH-D018'),
('披露财务', '601668.SH-D019'),
('披露财务', '601668.SH-D032'),
('管理激励', '601668.SH-D027'),
('股权治理', '601668.SH-D002'),
('股权治理', '601668.SH-D032'),
('股权治理', '601668.SH-D041'),
('资本配置', '601668.SH-D016'),
('资本配置', '601668.SH-D017'),
('资本配置', '601668.SH-D020'),
('资本配置', '601668.SH-D027'),
('资本配置', '601668.SH-D028'),
('资本配置', '601668.SH-D037'),
('资本配置', '601668.SH-D042')) AS v(element,code)
JOIN vi_governance_base g ON g.company_id=(SELECT id FROM vi_company_base WHERE code = '601668.SH') AND g.element=v.element
JOIN vi_metric_base m ON m.company_id=(SELECT id FROM vi_company_base WHERE code = '601668.SH') AND m.code=v.code ON CONFLICT DO NOTHING;
-- 01698.HK
INSERT INTO vi_governance_base (company_id,element,title,analysis,counter)
SELECT (SELECT id FROM vi_company_base WHERE code = '01698.HK'),v.* FROM (VALUES
('股权治理', '腾讯控股、不同投票权、开曼注册加协议控制', '公司 2018 年 12 月在纽交所上市、2022 年 9 月以介绍方式在港交所交易，控股股东为腾讯控股，采用不同投票权架构并以协议控制境内运营实体。监管层面：2021 年 7 月被责令解除独家音乐版权，2026 年 5 月收购喜马拉雅获附条件批准。', '不同投票权与协议控制结构下，中小股东对资本运作与关联交易缺少制衡；境内资金汇出受外汇管理与法定储备金限制，截至 2025 年末未计入预扣税的未分派利润 172.47 亿元、未确认所得税负债 17.25 亿元；少数股东权益与损益见依据指标。'),
('管理激励', '激励以股份结算为主，并购对价中含创始人保证股份', '收购喜马拉雅的对价里包含以股份结算的创始人保证股份负债 3.24 亿元，另有少数股东卖出期权负债 4.48 亿元、投资应付款 4.10 亿元；国际财务报告准则利润与经调整利润的差异主要来自股权激励、收购摊销与一次性收益。', '现有底稿未记录管理层股权激励的考核门槛与摊薄上限，无法判断激励是否与股东回报对齐；股份对价与期权负债会稀释中小股东。'),
('资本配置', '2026 年回购与分红加码，但靠境外发债衔接，回报政策尚未制度化', '2025 年 3 月宣布 10 亿美元回购计划（2027 年 3 月到期），截至 2026-08-27 剩余约 5.44 亿美元；2026 年 9 月发行 5 亿美元 5.050%（2031 年到期）与 5 亿美元 5.650%（2036 年到期）优先无抵押票据，净额约 9.92 亿美元，用于境外债务再融资和股份回购。收购喜马拉雅总对价约 140 亿元，其中现金约 86 亿元；对外持有 Spotify、环球音乐、华纳音乐与 SM 娱乐等股权，2025 年取得环球音乐约 2% 股权并确认视同处置收益 23.7 亿元。', '现金大部分在境内，而回购与分红在境外支付，需要境外融资衔接；没有正式的股东回报政策，历史股东回报率偏低；喜马拉雅商誉约 92 亿元且不可税前扣除，回报尚未证明。利润和超额现金未按预期回到股东的下行风险在风险分析 R3 立项。'),
('披露财务', '轻资产、负营运资本，现金转化清晰，但 2026 年起停披季度经营指标', '预收会员费与应付版权方构成负营运资本，经营现金流约等于经调整净利，资本开支很轻；剔除商誉后经营性投入资本为负；授权期限与付费方式在 20-F 中披露（主要为 1—3 年非独家授权）。', '自 2026 年起停止披露季度在线音乐月活、付费用户和 ARPPU，只在年报披露年末付费用户总数；2026 年起"订阅收入"改称"会员服务"并并入喜马拉雅长音频会员，与 2025 年及以前不完全可比。停披之后内生增长难以按季跟踪，是估值跟踪上的实质缺口。')) AS v(element,title,analysis,counter)
ON CONFLICT (company_id,element) DO NOTHING;
INSERT INTO vi_lnk_governance_qual_basis (governance_id,fact_id)
SELECT g.id,f.id FROM (VALUES
('披露财务', '会员收入口径改变'),
('披露财务', '停披决定'),
('披露财务', '剔除商誉后投入资本为负'),
('披露财务', '授权期限与付费方式'),
('披露财务', '负营运资本释放现金'),
('管理激励', '交易对价与商誉'),
('股权治理', '上市与资本运作历程'),
('股权治理', '利润汇出的预提税与外汇限制'),
('股权治理', '反垄断附条件批准'),
('股权治理', '解除独家版权'),
('资本配置', '交易对价与商誉'),
('资本配置', '借款与对价、回购同期发生'),
('资本配置', '发行美元票据'),
('资本配置', '回购计划进展'),
('资本配置', '持股构成'),
('资本配置', '环球音乐股份实物分派')) AS v(element,title)
JOIN vi_governance_base g ON g.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND g.element=v.element
JOIN vi_fact_base f ON f.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND f.title=v.title ON CONFLICT DO NOTHING;
INSERT INTO vi_lnk_governance_quant_basis (governance_id,metric_id)
SELECT g.id,m.id FROM (VALUES
('披露财务', '01698.HK-D008'),
('披露财务', '01698.HK-D009'),
('披露财务', '01698.HK-D010'),
('披露财务', '01698.HK-D011'),
('披露财务', '01698.HK-D028'),
('披露财务', '01698.HK-D029'),
('管理激励', '01698.HK-D007'),
('管理激励', '01698.HK-D008'),
('股权治理', '01698.HK-D018'),
('股权治理', '01698.HK-D023'),
('资本配置', '01698.HK-D013'),
('资本配置', '01698.HK-D014'),
('资本配置', '01698.HK-D015'),
('资本配置', '01698.HK-D031'),
('资本配置', '01698.HK-D034'),
('资本配置', '01698.HK-D035'),
('资本配置', '01698.HK-D036'),
('资本配置', '01698.HK-D037')) AS v(element,code)
JOIN vi_governance_base g ON g.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND g.element=v.element
JOIN vi_metric_base m ON m.company_id=(SELECT id FROM vi_company_base WHERE code = '01698.HK') AND m.code=v.code ON CONFLICT DO NOTHING;
-- 01810.HK
INSERT INTO vi_governance_base (company_id,element,title,analysis,counter)
SELECT (SELECT id FROM vi_company_base WHERE code = '01810.HK'),v.* FROM (VALUES
('股权治理', '同股不同权、创始人主导，不派现金股息', '2018 年 7 月在港交所上市并采用同股不同权架构，2025 年 3 月按每股 53.25 港元配售 8 亿股；公司不派现金股息，股东回报靠回购。2026 年 6 月底在外约 257.09 亿股（A 类 44.44 亿股、B 类 213.42 亿股），9 月底在外约 257.53 亿股。', '同股不同权下资本配置高度依赖创始人个人判断，汽车、AI 与机器人同时投入；9 月 B 类股因股权激励发股增加约 3,550 万股，抵消了部分回购。账面现金、投资和回购价值无法充分兑现的下行风险在风险分析 R5 立项。'),
('管理激励', '股权激励规模可观，经调整净利润将其加回', '以股份为基础的薪酬 2026 年上半年 23.21 亿元、二季度 9.10 亿元，2025 年汽车及 AI 分部股权激励 16 亿元；上半年摊薄性受限制股份及购股权调整 7.03 亿股，经调整净利润加回了这部分费用。', '加回激励费用后经调整净利高于国际财务报告准则口径利润；现有底稿未记录激励的考核门槛与归属条件，无法判断是否与股东回报对齐；持续发股会抵消回购对股本的缩减。'),
('资本配置', '持续大额回购并注销，同时以配售和可换股债券融资', '2025 年 3 月配售 8 亿股募资约 425 亿港元，同年回购约 1.5 亿股；2026 年 1 月首次公告不超过 25 亿港元的自动回购计划，5 月 26 日采纳总额不超过 200 亿港元的新计划，2026 年 1 月 1 日至 8 月 13 日回购约 3.77 亿股 B 类股、约 116.66 亿港元，截至 10 月 12 日约 4.10 亿股、125 亿港元。对外投资账面价值约 920 亿元，2026 年上半年按公允价值计入损益的变动 73.1 亿元。', '现金储备口径与资产负债表明细存在 81.7 亿元未说明差额；借款里有 2027 年到期的可换股债券（初始换股价 36.74 港元）；合并产业基金中外部出资人份额形成投资者负债，2026 年 6 月末非流动部分 142.32 亿元；印度税务与外汇调查导致约 35.36 亿元资金受限，案件仍在听证阶段。'),
('披露财务', '分部与季度披露完整，但利润含大额投资公允价值收益与补贴', '分业务毛利率、分部营业费用率与分部资本开支按季度披露；实际所得税率 2024—2025 年约 16%，研发费用加计扣除使研发支出的实际抵税率高于法定税率。', '按公允价值计入损益之金融工具公允价值变动 2024 年 10.5、2025 年 133.1、2026 年上半年 73.1 亿元，经调整净利润剔除该部分；其他收入以政府补贴为主，2026 年上半年 32.5 亿元；现金储备口径与报表明细的差额未说明；2026 年上半年经营现金流明显低于利润（数值见依据指标）。')) AS v(element,title,analysis,counter)
ON CONFLICT (company_id,element) DO NOTHING;
INSERT INTO vi_lnk_governance_qual_basis (governance_id,fact_id)
SELECT g.id,f.id FROM (VALUES
('披露财务', '其他收入（补贴）'),
('披露财务', '分部营业费用率（公司披露）'),
('披露财务', '实际税率'),
('披露财务', '投资公允价值收益'),
('披露财务', '现金类资产明细与口径差'),
('披露财务', '资本开支分部'),
('管理激励', '9 月末在外股份'),
('管理激励', '股权激励费用与摊薄'),
('股权治理', '6 月末在外股份'),
('股权治理', '9 月末在外股份'),
('股权治理', '上市与资本运作历程'),
('资本配置', '2025 年配售与回购'),
('资本配置', '2026 年回购进展'),
('资本配置', '对外投资构成'),
('资本配置', '投资公允价值收益'),
('资本配置', '投资者负债'),
('资本配置', '现金储备口径与可换股债券'),
('资本配置', '现金类资产明细与口径差'),
('资本配置', '资本开支分部'),
('资本配置', '资金冻结与案件进展')) AS v(element,title)
JOIN vi_governance_base g ON g.company_id=(SELECT id FROM vi_company_base WHERE code = '01810.HK') AND g.element=v.element
JOIN vi_fact_base f ON f.company_id=(SELECT id FROM vi_company_base WHERE code = '01810.HK') AND f.title=v.title ON CONFLICT DO NOTHING;
INSERT INTO vi_lnk_governance_quant_basis (governance_id,metric_id)
SELECT g.id,m.id FROM (VALUES
('披露财务', '01810.HK-D021'),
('披露财务', '01810.HK-D024'),
('披露财务', '01810.HK-D045'),
('披露财务', '01810.HK-D046'),
('披露财务', '01810.HK-D052'),
('管理激励', '01810.HK-D021'),
('管理激励', '01810.HK-D022'),
('管理激励', '01810.HK-D046'),
('股权治理', '01810.HK-D041'),
('股权治理', '01810.HK-D047'),
('股权治理', '01810.HK-D057'),
('资本配置', '01810.HK-D024'),
('资本配置', '01810.HK-D025'),
('资本配置', '01810.HK-D026'),
('资本配置', '01810.HK-D050'),
('资本配置', '01810.HK-D052'),
('资本配置', '01810.HK-D053'),
('资本配置', '01810.HK-D055')) AS v(element,code)
JOIN vi_governance_base g ON g.company_id=(SELECT id FROM vi_company_base WHERE code = '01810.HK') AND g.element=v.element
JOIN vi_metric_base m ON m.company_id=(SELECT id FROM vi_company_base WHERE code = '01810.HK') AND m.code=v.code ON CONFLICT DO NOTHING;

-- 5) 主估值层依据：统一写成现行 Greenwald 三层口径（原有结论在前，估计误差与跟踪难点在后），重复执行得到同一结果
-- 600900.SH
UPDATE vi_company_base SET layer_reason = '估计误差与跟踪难点：价值集中在盈利能力层：正常化盈利取决于长期电价（J-P）、来水与发电量（J-Q）与折旧退坡（J-DA），门槛回报率（J-R）直接决定盈利能力价值的折算；增长层要看抽水蓄能（M8）能否形成高于门槛的回报，目前仍待验证；年度利润随来水波动，单年数字参考价值有限。'
WHERE code = '600900.SH';
-- 002078.SZ
UPDATE vi_company_base SET layer_reason = '估计误差与跟踪难点：价值主要来自盈利能力层与增长层：纸价周期让单年利润波动大，正常化经营利润率（J-NORM）取哪一段周期最关键；增长层取决于新增产能的 RONIC 能否高于门槛、优势期能维持多久，扩张期资本开支（J-CAPEX）结束后能否兑现；销量（J-Q）与综合吨收入（J-P）是主要跟踪变量。'
WHERE code = '002078.SZ';
-- 601668.SH
UPDATE vi_company_base SET layer_reason = '估计误差与跟踪难点：应收、PPP、地产存货的真实价值不透明（PB 0.37 倍的原因），减值是最大的估计误差（J-IMP）。'
WHERE code = '601668.SH';
-- 01698.HK
UPDATE vi_company_base SET layer_reason = '轻资产平台，资产价值说明不了价值；增长取决于超额回报能维持多久（J-GROW-N）与新增投入能赚多少（J-GROW-R），两者尚未定论，先以不增长的盈利能力价值作结论，增长只作参照。见 J-LAYER。
估计误差与跟踪难点：停止披露季度经营指标；增长路径区间很宽；价值对股东回报率极其敏感。'
WHERE code = '01698.HK';
-- 01810.HK
UPDATE vi_company_base SET layer_reason = '估计误差与跟踪难点：AI 与自研芯片仍属待验证壁垒（M8），公司不披露汽车与 AI 的成本拆分（J-EV-SPLIT），缺少可验证的正常化盈利，这部分只能计入增长层或独立资产，估值区间因此很宽；分部估值把不确定性拆开，手机、AIoT 与互联网各自的正常化盈利与增长层假设是主要跟踪变量。'
WHERE code = '01810.HK';

-- 6) 重建质量自检：C15 由「价值投资适配度」改为「治理与资本配置」
CREATE OR REPLACE VIEW vi_check AS
WITH m AS (
  SELECT co.id AS company_id, co.name AS company_name, vi_hurdle() AS h, co.as_of, co.value_layer, cc.latest_price_date
  FROM vi_company_base co LEFT JOIN vi_company_calc cc ON cc.id = co.id
), c AS (
  SELECT m.*,
    (SELECT count(*) FROM vi_collector_base k JOIN vi_collector_calc kc USING (id) WHERE kc.needs_alert) AS n_alert,
    (SELECT count(*) FROM vi_observation_base o JOIN vi_observation_calc oc USING (id)
       JOIN vi_metric_base mt ON mt.id = o.metric_id WHERE NOT oc.is_valid AND (mt.company_id = m.company_id OR mt.company_id IS NULL)) AS n_invalid,
    (SELECT count(*) FROM vi_moat_base mo WHERE mo.company_id = m.company_id) AS n_moat,
    (SELECT format('强壁垒 %s、窄壁垒 %s、伪壁垒 %s、待验证 %s',
                   count(*) FILTER (WHERE mo.verdict = '强壁垒'), count(*) FILTER (WHERE mo.verdict = '窄壁垒'),
                   count(*) FILTER (WHERE mo.verdict = '伪壁垒'), count(*) FILTER (WHERE mo.verdict IS NULL OR mo.verdict = '待验证'))
       FROM vi_moat_base mo WHERE mo.company_id = m.company_id) AS moat_mix,
    (SELECT count(*) FROM vi_moat_base mo WHERE mo.company_id = m.company_id AND mo.verdict IS DISTINCT FROM '伪壁垒'
       AND NOT EXISTS (SELECT 1 FROM vi_lnk_moat_qual_basis l WHERE l.moat_id = mo.id)
       AND NOT EXISTS (SELECT 1 FROM vi_lnk_moat_quant_basis l WHERE l.moat_id = mo.id)) AS n_moat_without_evidence,
    (SELECT count(*) FROM vi_governance_base g WHERE g.company_id = m.company_id) AS n_gov,
    (SELECT count(*) FROM vi_governance_base g WHERE g.company_id = m.company_id
       AND NOT EXISTS (SELECT 1 FROM vi_lnk_governance_qual_basis l WHERE l.governance_id = g.id)
       AND NOT EXISTS (SELECT 1 FROM vi_lnk_governance_quant_basis l WHERE l.governance_id = g.id)) AS n_gov_without_evidence,
    (SELECT count(*) FROM vi_risk_base r WHERE r.company_id = m.company_id) AS n_risk,
    (SELECT format('重大 %s、重要 %s、一般 %s', count(*) FILTER (WHERE rc.level = '重大'), count(*) FILTER (WHERE rc.level = '重要'),
                   count(*) FILTER (WHERE rc.level = '一般'))
       FROM vi_risk_base r JOIN vi_risk_calc rc USING (id) WHERE r.company_id = m.company_id) AS risk_mix,
    (SELECT string_agg(r.code, '、' ORDER BY r.code) FROM vi_risk_base r JOIN vi_risk_calc rc USING (id)
      WHERE r.company_id = m.company_id AND rc.level = '重大' AND coalesce(r.treatment, '未计入估值') = '未计入估值') AS risk_unpriced,
    (SELECT string_agg(r.code, '、' ORDER BY r.code) FROM vi_risk_base r JOIN vi_risk_calc rc USING (id)
      WHERE r.company_id = m.company_id AND rc.level IN ('重大', '重要') AND nullif(trim(r.monitoring), '') IS NULL
        AND NOT EXISTS (SELECT 1 FROM vi_lnk_risk_metrics l WHERE l.risk_id = r.id)) AS risk_no_signal,
    (SELECT string_agg(r.code, '、' ORDER BY r.code) FROM vi_risk_base r
      WHERE r.company_id = m.company_id AND (r.probability IS NULL OR r.impact IS NULL OR r.treatment IS NULL)) AS risk_incomplete,
    -- 三层估值
    (SELECT count(*) FROM vi_epv_base e WHERE e.company_id = m.company_id) AS n_epv,
    (SELECT count(*) FROM vi_bs_item_base b WHERE b.company_id = m.company_id AND nullif(btrim(b.line_item), '') IS NOT NULL) AS n_stmt_rows,
    (SELECT sum(c.book_signed) FROM vi_bs_item_base b JOIN vi_bs_item_calc c ON c.id = b.id WHERE b.company_id = m.company_id) AS book_sum,
    (SELECT string_agg(b.line_item, '、') FROM vi_bs_item_base b JOIN vi_bs_item_calc c ON c.id = b.id
      WHERE b.company_id = m.company_id AND c.book IS NULL) AS items_missing,
    (SELECT string_agg(f.line_item || '（' || f.n || ' 行）', '、') FROM (SELECT b.line_item, count(*) AS n FROM vi_bs_item_base b
      WHERE b.company_id = m.company_id AND nullif(btrim(b.line_item), '') IS NOT NULL GROUP BY b.line_item HAVING count(*) > 1) f) AS items_dup,
    (SELECT max(f.amount) FROM vi_fin_stmt_base f WHERE f.company_id = m.company_id AND f.stmt = '资产负债表' AND f.period_end = m.as_of
        AND f.item IN ('归属于母公司股东权益合计', '股东权益')) AS equity_parent,
    (SELECT string_agg(u.business_name || '（' || u.note || '）', '；') FROM vi_gw_unit u
      WHERE u.company_id = m.company_id AND NOT u.complete) AS incomplete,
    (SELECT string_agg(DISTINCT bz.name, '、') FROM vi_growth_base g JOIN vi_business_base bz ON bz.id = g.business_id
      WHERE g.company_id = m.company_id AND NOT EXISTS (SELECT 1 FROM vi_epv_base e WHERE e.business_id = g.business_id)) AS rows_missing,
    (SELECT string_agg(DISTINCT u.business_name || ' ' || vi_pct(u.g, 1), '、') FROM vi_gw_unit u
      WHERE u.company_id = m.company_id AND u.adv_years IS NULL AND u.g >= u.h) AS bad_g,
    (SELECT count(*) FROM vi_growth_base g WHERE g.company_id = m.company_id AND (g.revenue_plan IS NOT NULL OR coalesce(g.growth, 0) > 0) AND g.ronic > m.h) AS n_ronic_high,
    (SELECT string_agg(DISTINCT bz.name || ' ' || vi_pct(g.ronic, 0), '、')
       FROM vi_growth_base g JOIN vi_business_base bz ON bz.id = g.business_id
      WHERE g.company_id = m.company_id AND (g.revenue_plan IS NOT NULL OR coalesce(g.growth, 0) > 0) AND g.ronic > m.h
        AND NOT EXISTS (SELECT 1 FROM vi_lnk_growth_judgments gj
                          JOIN vi_lnk_judgment_moats jm ON jm.judgment_id = gj.judgment_id
                          JOIN vi_moat_base mo ON mo.id = jm.moat_id AND mo.company_id = g.company_id
                            AND (mo.business_id IS NULL OR mo.business_id = g.business_id) AND mo.verdict = '强壁垒'
                         WHERE gj.growth_id = g.id)) AS ronic_unbacked,
    (SELECT count(*) FROM vi_epv_base e WHERE e.company_id = m.company_id AND e.section <> '不计入'
        AND NOT EXISTS (SELECT 1 FROM vi_lnk_epv_judgments x WHERE x.epv_id = e.id))
     + (SELECT count(*) FROM vi_growth_base g WHERE g.company_id = m.company_id
        AND NOT EXISTS (SELECT 1 FROM vi_lnk_growth_judgments x WHERE x.growth_id = g.id)) AS n_input_nojudg,
    (SELECT string_agg(coalesce(nullif(b.name, ''), b.line_item), '、') FROM vi_bs_item_base b
      WHERE b.company_id = m.company_id AND (coalesce(b.haircut, 0) <> 0 OR coalesce(b.adjustment, 0) <> 0)
        AND NOT EXISTS (SELECT 1 FROM vi_lnk_bs_item_judgments bj WHERE bj.bs_item_id = b.id)) AS bs_nojudg,
    (SELECT string_agg(DISTINCT j.code, '、') FROM vi_judgment_base j WHERE coalesce(j.status, '') <> '已采纳' AND j.id IN (
        SELECT x.judgment_id FROM vi_lnk_epv_judgments x JOIN vi_epv_base e ON e.id = x.epv_id WHERE e.company_id = m.company_id
        UNION SELECT x.judgment_id FROM vi_lnk_growth_judgments x JOIN vi_growth_base g ON g.id = x.growth_id WHERE g.company_id = m.company_id
        UNION SELECT x.judgment_id FROM vi_lnk_bs_item_judgments x JOIN vi_bs_item_base b ON b.id = x.bs_item_id WHERE b.company_id = m.company_id)) AS judg_open,
    (SELECT coalesce(co.name, co.code, co.id::text) FROM vi_company_base co WHERE co.id = m.company_id AND co.capital_basis = '股权'
        AND EXISTS (SELECT 1 FROM vi_bs_item_base b WHERE b.company_id = co.id AND b.category = '有息负债')) AS debt_in_equity,
    (SELECT string_agg(u.business_name, '、') FROM vi_gw_unit u WHERE u.company_id = m.company_id AND u.n_post = 0) AS no_maint,
    (SELECT CASE WHEN co.av_basis = '不适用' THEN co.name END FROM vi_company_base co WHERE co.id = m.company_id) AS av_na
  FROM m
), g AS (
  SELECT c.*, judg_open IS NULL AS judg_ok, cardinality(string_to_array(judg_open, '、')) AS n_judg_open FROM c
)
SELECT company_id * 100 + k AS id, company_id, company_name, code, name,
       CASE WHEN code LIKE 'G%' AND n_epv = 0 AND (code <> 'G07' OR debt_in_equity IS NULL) THEN '不适用' ELSE result END AS result,
       CASE WHEN code LIKE 'G%' AND n_epv = 0 AND (code <> 'G07' OR debt_in_equity IS NULL) THEN '还没有三层估值输入' ELSE detail END AS detail
FROM g CROSS JOIN LATERAL (VALUES
  (6, 'C06', '股价数据新鲜',
      CASE WHEN latest_price_date IS NULL THEN '阻断' WHEN vi_today() - latest_price_date > 7 THEN '提示' ELSE '通过' END,
      format('最新股价日期 %s', coalesce(latest_price_date::text, '无'))),
  (11, 'C11', '自动采集健康',
      CASE WHEN n_alert > 0 THEN '提示' ELSE '通过' END,
      format('%s 个启用的采集源需要处理', n_alert)),
  (12, 'C12', '无效高频数据',
      CASE WHEN n_invalid > 0 THEN '提示' ELSE '通过' END,
      format('%s 条观察超出指标合理范围（已排除在计算之外，原值保留）', n_invalid)),
  (14, 'C14', '竞争壁垒检验',
      CASE WHEN n_moat = 0 OR n_moat_without_evidence > 0 THEN '提示' ELSE '通过' END,
      CASE WHEN n_moat = 0 THEN '还没有识别竞争壁垒（商业模式 / 竞争壁垒）'
           ELSE format('%s 项候选壁垒（%s）；伪壁垒以外还有 %s 项缺少依据',
                       n_moat, moat_mix, n_moat_without_evidence) END),
  (15, 'C15', '治理与资本配置',
      CASE WHEN n_gov < 4 OR n_gov_without_evidence > 0 THEN '提示' ELSE '通过' END,
      CASE WHEN n_gov = 0 THEN '还没有建档治理与资本配置（分析与假设 / 治理与资本配置）'
           ELSE format('已维护 %s / 4 项（缺少 %s 项依据）', n_gov, n_gov_without_evidence)
                || CASE WHEN n_gov < 4 THEN '；四项要素还没写齐' ELSE '' END END),
  (19, 'C19', '风险分析',
      CASE WHEN n_risk = 0 OR risk_unpriced IS NOT NULL OR risk_no_signal IS NOT NULL OR risk_incomplete IS NOT NULL THEN '提示' ELSE '通过' END,
      CASE WHEN n_risk = 0 THEN '还没有做风险分析（商业模式 / 风险分析）'
           ELSE format('%s 条风险（%s）', n_risk, risk_mix)
                || coalesce('；重大风险未计入估值：' || risk_unpriced || '（在悲观情景或参数里体现，或在传导与影响里说明为什么不计）', '')
                || coalesce('；重大、重要风险缺预警信号：' || risk_no_signal, '')
                || coalesce('；可能性、冲击或估值处理没填：' || risk_incomplete, '')
                || CASE WHEN risk_unpriced IS NULL AND risk_no_signal IS NULL AND risk_incomplete IS NULL
                        THEN '；重大风险都已计入估值，重大、重要风险都有预警信号' ELSE '' END END),
  (21, 'G01', '资产负债表对账',
      CASE WHEN items_missing IS NOT NULL OR items_dup IS NOT NULL THEN '阻断'
           WHEN n_stmt_rows = 0 THEN '提示'
           WHEN equity_parent IS NULL THEN '提示'
           WHEN abs(book_sum - equity_parent) <= 0.5 THEN '通过' ELSE '阻断' END,
      CASE WHEN items_missing IS NOT NULL THEN '这些报表科目在截至日 ' || coalesce(as_of::text, '（未填）') || ' 的资产负债表里找不到：' || items_missing
           WHEN items_dup IS NOT NULL THEN '同一报表科目写了多行：' || items_dup
           WHEN n_stmt_rows = 0 THEN '还没有按资产负债表逐项归类'
           WHEN equity_parent IS NULL THEN '截至日 ' || coalesce(as_of::text, '（未填）') || ' 没有资产负债表，无法对账'
           ELSE format('报表科目的账面计入值合计 %s 亿元，报表归母股东权益 %s 亿元，相差 %s 亿元%s', vi_fmt(book_sum, 2), vi_fmt(equity_parent, 2),
                       vi_fmt(book_sum - equity_parent, 2),
                       CASE WHEN abs(book_sum - equity_parent) <= 0.5 THEN '：每个科目只计一次，不漏不重' ELSE '：有科目漏了或重复了' END) END),
  (22, 'G02', '输入完整',
      CASE WHEN incomplete IS NULL AND rows_missing IS NULL THEN '通过' ELSE '阻断' END,
      concat_ws('；', '算不出价值：' || incomplete, '有增长、没有调整后利润表：' || rows_missing)
      || CASE WHEN incomplete IS NULL AND rows_missing IS NULL THEN '每块业务的调整后利润表都算得出' ELSE '' END),
  (23, 'G03', '永续增长低于门槛', CASE WHEN bad_g IS NULL THEN '通过' ELSE '阻断' END,
      coalesce('优势年限留空（永续增长）但增长率不低于门槛 ' || vi_pct(h, 1) || '：' || bad_g, '永续增长的业务，增长率都低于门槛 ' || vi_pct(h, 1))),
  (24, 'G04', '超额回报有壁垒支撑', CASE WHEN ronic_unbacked IS NULL THEN '通过' ELSE '提示' END,
      CASE WHEN n_ronic_high = 0 THEN '暂无采用高于门槛 RONIC 的增长假设'
           ELSE coalesce('新增投资回报率高于门槛，但依据未关联合格的同业务或集团级强壁垒：' || ronic_unbacked,
                         n_ronic_high || ' 块业务的新增投资回报高于门槛，依据已关联同业务或集团级强壁垒') END),
  (25, 'G05', '每个数都有依据', CASE WHEN n_input_nojudg = 0 AND bs_nojudg IS NULL THEN '通过' ELSE '阻断' END,
      concat_ws('；', CASE WHEN n_input_nojudg > 0 THEN n_input_nojudg || ' 行调整后利润表或增长没有关联假设依据' END,
                '有折价或调整额但没有关联假设依据：' || bs_nojudg)
      || CASE WHEN n_input_nojudg = 0 AND bs_nojudg IS NULL THEN '调整后利润表、增长与资产负债调整都关联了假设依据' ELSE '' END),
  (26, 'G06', '依据已采纳', CASE WHEN judg_ok THEN '通过' ELSE '提示' END,
      CASE WHEN judg_ok THEN '用到的假设依据都已采纳'
           ELSE format('%s 条用到的假设依据还不是“已采纳”（%s）：数字可用，但还没最终确认', n_judg_open, judg_open) END),
  (27, 'G07', '口径开关一致', CASE WHEN debt_in_equity IS NOT NULL THEN '阻断' ELSE '通过' END,
      coalesce('公司采用股权口径（利润已扣利息），但资产负债桥仍有“有息负债”，债务会扣两次：' || debt_in_equity
               || '。股权口径的公司把有息负债归为经营负债', '企业口径：有息负债在资产负债桥里扣；股权口径：有息负债归为经营负债')),
  (28, 'G08', '维持性投入已估', CASE WHEN no_maint IS NULL THEN '通过' ELSE '提示' END,
      coalesce('调整后利润表没有税后调整（折旧摊销、维持性资本开支），按两者相等处理：' || no_maint, '每块业务都估了折旧摊销与维持性资本开支')),
  (29, 'G09', '主估值层', CASE WHEN value_layer IS NULL THEN '提示' WHEN value_layer = '资产价值' AND av_na IS NOT NULL THEN '阻断' ELSE '通过' END,
      CASE WHEN value_layer IS NULL THEN '没选主估值层：只展示三层，不给结论'
           WHEN value_layer = '资产价值' AND av_na IS NOT NULL THEN '主估值层是资产价值，但公司的资产价值口径是“不适用”'
           ELSE '主估值层：' || value_layer END)
) AS x(k, code, name, result, detail);

-- 7) 归属人：与研究库既有对象保持一致，避免视图读取新表时报权限错误
ALTER TABLE vi_governance_base OWNER TO vi_workbench;
ALTER TABLE vi_lnk_governance_qual_basis OWNER TO vi_workbench;
ALTER TABLE vi_lnk_governance_quant_basis OWNER TO vi_workbench;
ALTER VIEW vi_governance OWNER TO vi_workbench;
ALTER VIEW vi_check OWNER TO vi_workbench;
ALTER FUNCTION vi_governance_dml() OWNER TO vi_workbench;

-- 8) 清理旧对象
DROP VIEW IF EXISTS vi_fit_score CASCADE;
DROP FUNCTION IF EXISTS vi_fit_score_dml() CASCADE;
DROP TABLE IF EXISTS vi_fit_score_base CASCADE;

COMMIT;
