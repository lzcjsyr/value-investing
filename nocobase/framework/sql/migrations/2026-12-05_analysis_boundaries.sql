-- Rehome the evidence before removing the old analysis rows. Run on the research database.
\set ON_ERROR_STOP on
BEGIN;

LOCK TABLE vi_biz_model_base, vi_business_base, vi_competitor_base, vi_moat_base, vi_value_chain_base
  IN SHARE ROW EXCLUSIVE MODE;

CREATE TABLE IF NOT EXISTS vi_analysis_legacy_archive (
  collection text NOT NULL,
  record_id bigint NOT NULL,
  snapshot jsonb NOT NULL,
  PRIMARY KEY (collection, record_id)
);
COMMENT ON TABLE vi_analysis_legacy_archive IS '分析重构前的原始记录及依据关系。仅供迁移追溯。';

INSERT INTO vi_analysis_legacy_archive
SELECT 'vi_biz_model', x.id, to_jsonb(x) || jsonb_build_object(
  'facts', ARRAY(SELECT fact_id FROM vi_lnk_biz_model_facts WHERE biz_model_id=x.id),
  'basis_metrics', ARRAY(SELECT metric_id FROM vi_lnk_biz_model_basis_metrics WHERE biz_model_id=x.id))
FROM vi_biz_model_base x
WHERE x.element IN ('客户细分','价值主张','渠道通路','客户关系','收入来源','成本结构','核心资源','关键业务','重要合作')
ON CONFLICT DO NOTHING;

INSERT INTO vi_analysis_legacy_archive
SELECT 'vi_competitor', x.id, to_jsonb(x) || jsonb_build_object(
  'facts', ARRAY(SELECT fact_id FROM vi_lnk_competitor_facts WHERE competitor_id=x.id))
FROM vi_competitor_base x
WHERE x.relation IN ('上游', '下游与渠道', '同业对标', '海外对标') ON CONFLICT DO NOTHING;

DO $$
BEGIN
  IF to_regclass('vi_lnk_value_chain_competitors') IS NOT NULL THEN
    INSERT INTO vi_analysis_legacy_archive
    SELECT 'vi_value_chain',x.id,to_jsonb(x) || jsonb_build_object(
      'facts', ARRAY(SELECT fact_id FROM vi_lnk_value_chain_facts WHERE value_chain_id=x.id),
      'basis_metrics', ARRAY(SELECT metric_id FROM vi_lnk_value_chain_basis_metrics WHERE value_chain_id=x.id),
      'competitors', ARRAY(SELECT competitor_id FROM vi_lnk_value_chain_competitors WHERE value_chain_id=x.id))
    FROM vi_value_chain_base x ON CONFLICT DO NOTHING;
  END IF;
END $$;

ALTER TABLE vi_business_base ADD COLUMN IF NOT EXISTS competition_summary text;
ALTER TABLE vi_moat_base ADD COLUMN IF NOT EXISTS business_id bigint;
ALTER TABLE vi_value_chain_base ADD COLUMN IF NOT EXISTS source_id bigint REFERENCES vi_source_base(id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS vi_moat_business_idx ON vi_moat_base (company_id, business_id);
CREATE INDEX IF NOT EXISTS vi_value_chain_source_idx ON vi_value_chain_base (source_id);

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='vi_moat_base'::regclass AND conname='vi_moat_business_company_fk') THEN
    ALTER TABLE vi_moat_base ADD CONSTRAINT vi_moat_business_company_fk
      FOREIGN KEY (company_id, business_id) REFERENCES vi_business_base (company_id, id);
    ALTER TABLE vi_moat_base ADD CONSTRAINT vi_moat_business_requires_company
      CHECK (business_id IS NULL OR company_id IS NOT NULL);
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS vi_lnk_business_competition_facts (
  business_id bigint REFERENCES vi_business_base(id) ON DELETE CASCADE,
  fact_id bigint REFERENCES vi_fact_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(), "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, fact_id)
);
CREATE TABLE IF NOT EXISTS vi_lnk_business_competition_metrics (
  business_id bigint REFERENCES vi_business_base(id) ON DELETE CASCADE,
  metric_id bigint REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(), "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, metric_id)
);

-- Older installations have unassigned canvases and chain rows for the three single-division companies.
UPDATE vi_business_base b SET research_market = v.market
FROM vi_company_base c, (VALUES
  ('600900.SH', '长江干流水电及外送受电省份的电力市场'),
  ('002078.SZ', '中国文化纸、包装纸、生活与特种纸及制浆市场，涵盖老挝林浆供应'),
  ('601668.SH', '中国房建与基建工程总承包及房地产开发市场')
) v(code,market)
WHERE c.id=b.company_id AND c.code=v.code AND b.code='B1' AND nullif(btrim(b.research_market),'') IS NULL;

DO $$
DECLARE
  target text;
BEGIN
  FOREACH target IN ARRAY ARRAY['vi_biz_model_base', 'vi_value_chain_base', 'vi_competitor_base'] LOOP
    EXECUTE format('UPDATE %I x SET business_id=b.id FROM vi_business_base b JOIN vi_company_base c ON c.id=b.company_id
      WHERE x.company_id=b.company_id AND x.business_id IS NULL AND b.code=''B1''
        AND c.code IN (''600900.SH'',''002078.SZ'',''601668.SH'',''01698.HK'')%s',
      target, CASE WHEN target='vi_biz_model_base'
        THEN ' AND NOT EXISTS (SELECT 1 FROM vi_biz_model_base y WHERE y.company_id=x.company_id AND y.business_id=b.id AND (y.code=x.code OR y.element=x.element))'
        ELSE '' END);
  END LOOP;
END $$;

-- Leave cross-division mechanisms and items with ambiguous scope at group level.
UPDATE vi_moat_base m SET business_id=b.id
FROM (VALUES
  ('01810.HK','M1','E1'), ('01810.HK','M5','S4'), ('01810.HK','M6','E1'), ('01810.HK','M7','S1'),
  ('01698.HK','M1','B1'), ('01698.HK','M2','B1'), ('01698.HK','M3','B1'), ('01698.HK','M5','B1'),
  ('01698.HK','M6','B1'), ('01698.HK','M7','B1'), ('01698.HK','M9','B1')
) scope(company_code, moat_code, business_code)
JOIN vi_company_base c ON c.code=scope.company_code
JOIN vi_business_base b ON b.company_id=c.id AND b.code=scope.business_code
WHERE m.company_id=c.id AND m.code=scope.moat_code AND m.business_id IS NULL
  AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='vi_biz_model_element_check' AND conrelid='vi_biz_model_base'::regclass);

CREATE TEMP TABLE old_canvas ON COMMIT DROP AS
SELECT x.*, c.code AS company_code, b.code AS business_code,
       CASE x.element
         WHEN '客户细分' THEN 1 WHEN '价值主张' THEN 1
         WHEN '渠道通路' THEN 2 WHEN '客户关系' THEN 2 WHEN '关键业务' THEN 2
         WHEN '收入来源' THEN 3 WHEN '成本结构' THEN 4 WHEN '核心资源' THEN 5
       END AS slot
FROM vi_biz_model_base x
JOIN vi_company_base c ON c.id=x.company_id
LEFT JOIN vi_business_base b ON b.id=x.business_id
WHERE x.element IN ('客户细分','价值主张','渠道通路','客户关系','收入来源','成本结构','核心资源','关键业务','重要合作');

CREATE TEMP TABLE canvas_rewrite (
  company_code text, business_code text, slot integer, title text, content text, trend text
) ON COMMIT DROP;
INSERT INTO canvas_rewrite VALUES
  ('600900.SH', 'B1', 1, '向电网交付清洁可调节电力', '直接客户为国家电网和南方电网，受电需求来自长三角、珠三角和华中等地区。梯级水电提供大规模电量以及调峰等调节能力。', '分开跟踪电量交易与调节服务。'),
  ('600900.SH', 'B1', 2, '合同、联合调度与电力交付', '中长期合同锁定主要电量，按月结算。梯级联合调度减少弃水，大坝和机组检修维持可发电量，电量经特高压通道外送。', '跟踪计划和市场化电量、调度执行、机组利用和送出量。'),
  ('600900.SH', 'B1', 3, '可售电量乘以实现售电价', '收入由可售电量 × 实现售电价驱动，境内水电占主要收入。来水、库水位和调度影响量，合同组合、送达电价和市场交易影响价。国际发配售电和相关服务分开对账。', '按可比电站范围跟踪入库流量、利用小时、售电量和实现售价。'),
  ('600900.SH', 'B1', 4, '固定成本和度电利润', '运行环节无燃料支出，折旧、人员和维护等固定成本占比较高，税费有随收入变化的部分。2025 年度电收入约 0.28 元、度电归母净利约 0.112 元。折旧约 0.064 元/千瓦时。', '按可比口径跟踪度电成本、折旧及期间费用。'),
  ('600900.SH', 'B1', 5, '重资产电站、扩张资本开支和现金留存', '六座大型电站构成主要经营资产，新增资本主要用于扩机、抽蓄和航运扩能。2025 年经营现金流 605.63 亿元、资本开支 184.88 亿元。用 J-CASH 从归母利润桥接可分配现金，区分不付现折旧、权益法收益与实际收回股息。', '区分维护与扩张开支，跟踪新项目资本投入、投产回报及融资现金流。'),
  ('002078.SZ', 'B1', 1, '纸箱、出版和纤维客户的用纸需求', '纸箱厂采购包装纸，出版与印刷企业采购文化纸，粘胶纤维厂采购溶解浆。纸张强度、质量一致性和交期影响客户选择，高端箱板和特种纸对性能要求更高。', '按纸种跟踪需求结构、产品组合和客户复购。'),
  ('002078.SZ', 'B1', 2, '直销、经销和连续生产交付', '通过直销及经销接单，主要面向内销。浆纸连续生产，按订单与规格组织供货，采购价格和订单报价按周期调整。', '按一致口径比较直销与经销的销量、毛利率和交付效率。'),
  ('002078.SZ', 'B1', 3, '按纸种和浆种拆销量与吨收入', '收入为各类浆纸销量 × 吨收入之和。包装纸需求主要随消费、出口和物流，文化纸随出版印刷用量变化。新产线的爬坡速度影响可售量，各纸种价格与产品组合决定综合吨收入。', '分别跟踪包装纸、文化纸、特种纸和浆的量价贡献。'),
  ('002078.SZ', 'B1', 4, '吨纸价差与吨利润', '吨纸收益来自纸价减木浆或纤维、能源、化工及物流成本。木浆原料占成本约 50%—60%。自制浆、热电联产和木片自给改变投入结构。2025 年约 929 万吨销量对应约 350 元吨归母净利。', '月度跟踪纸浆价差、自产浆比例、产能利用率及可比吨成本。'),
  ('002078.SZ', 'B1', 5, '产能投资与自由现金转化', '经营资产包括山东、广西的浆纸产线和老挝林浆基地。折旧使经营现金流高于利润，但 2019—2025 年累计经营现金流约 401 亿元，资本开支约 406 亿元。扩张期分别核算开支、融资和分红。', '跟踪基地建设与爬坡、存货、净负债及维护和扩张开支。'),
  ('601668.SH', 'B1', 1, '工程业主与购房者', '房建及基建面向政府、城投、开发商与工业能源等产业业主，交付设计、施工管理和项目成果。地产业务面向住宅及商业物业需求。', '跟踪新签项目的业主、行业和订单结构。'),
  ('601668.SH', 'B1', 2, '招投标、分包组织和节点验收', '施工以招投标获客，签约后组织采购、专业分包和劳务，按项目进度验收和付款。地产通过拿地、开发、销售和交付完成履约。', '跟踪中标向开工转换、项目进度和节点回款。'),
  ('601668.SH', 'B1', 3, '订单转化与交付结转', '施工收入由有效新签合同额、存量订单与转化率共同驱动，地产按可交付面积和结转均价确认收入。按房建、基建和地产区分增量来源与确认节奏。', '跟踪新签、在手合同、收入转化以及地产结转。'),
  ('601668.SH', 'B1', 4, '每百元收入的成本与归母利润', '2025 年成本费用中分包约 37%、材料约 24%、劳务约 12%。每百元收入对应约 90.1 元营业成本、4.2 元销售管理研发费用，扣除税费、融资、减值和少数权益后约 1.9 元归母净利。', '按业务跟踪施工毛利、核心利润率和归母利润转化。'),
  ('601668.SH', 'B1', 5, '施工先垫资、付款及资本占用', '业主按节点付款，质保金后付。每元收入对应的应收及合同资产由 2019 年约 0.21 元升至 2025 年约 0.48 元。购建长期资产约 260 亿元/年，营运资本是主要经营投入；地产与 PPP 投资也占用资金。', '跟踪 J-WC 所用应收与合同资产、应付款、回款与经营现金流口径。'),
  ('01698.HK', 'B1', 1, '从音乐订阅到粉丝消费', '听众分为免费用户、大众付费用户及超级会员。正版曲库、推荐、多端播放和粉丝权益驱动使用与订阅，广告主采购触达，演出与周边面向艺人粉丝。', '按会员层级和产品跟踪使用、续订及付费转化。'),
  ('01698.HK', 'B1', 2, '分发、内容运营与多端留存', '通过应用商店、腾讯生态、手机及车机入口触达听众。推荐、歌单、收藏及会员权益支持留存；演出、商品与长音频采用相应的履约方式。', '跟踪获客成本、续订与付费墙，统一可比口径。'),
  ('01698.HK', 'B1', 3, '会员、营销消费和社交娱乐的收入公式', '会员服务：付费用户 × 每付费用户收入，区分音乐与长音频并表贡献。
营销及消费服务：广告由流量、填充率和价格驱动，演出与周边由销量和客单价驱动。
社交娱乐及其他：虚拟礼物和互动服务取决于用户活跃、付费强度及分成。', '按披露分项对账，区分并表、涨价以及用户和权益结构变化。'),
  ('01698.HK', 'B1', 4, '内容采购、分成与单位利润', '版权和自制内容是在线音乐的核心成本，保底与收入分成的组合决定采购成本对收入增量的敏感度。主播分成、演出履约、商品与渠道成本随业务组合变化。', '跟踪版权成本、毛利率及会员价量变化，区分业务组合效应。'),
  ('01698.HK', 'B1', 5, '会员预收与内容结算形成现金循环', '现金回收受会员预收、版权与内容的结算周期、演出与商品垫资影响。资本需求按平台研发、内容投入与单独计价的投资区分。', '用经营现金流、应收预收和资本开支核对利润到自由现金流的转化。'),
  ('01810.HK', 'E1', 1, '手机、家庭设备与互联网服务客户', '手机覆盖入门到旗舰用户，IoT 面向家庭和个人设备场景。账户和系统连接跨设备体验，广告主、游戏用户等为互联网服务付费。', '跟踪复购、跨设备使用和实际商业化。'),
  ('01810.HK', 'E1', 2, '新零售、电商和跨设备留存', '商城、第三方电商、自有门店和海外渠道承担硬件触达与交付。账户、澎湃 OS 和米家维系活跃，设备入口支持互联网服务触达。', '跟踪开店销售效率、渠道费用及设备用户活跃情况。'),
  ('01810.HK', 'E1', 3, '硬件出货价量与服务变现', '智能手机：出货量 × 平均售价。
IoT 与生活消费产品：各品类销量 × 平均价格。
互联网服务：活跃用户与单用户变现，分别看广告和游戏。
其他相关业务：按同一披露口径对账。', '分开跟踪出货量、价格、品类组合和单用户变现。'),
  ('01810.HK', 'E1', 4, '硬件与服务毛利覆盖共享费用', '分别拆手机、IoT、互联网的毛利，观察器件、品类组合及渠道费用。分业务利润沿用 J-OPEX 的共享研发、销售及管理费用分摊。', '跟踪手机单机毛利、IoT 品类毛利及共享费用分摊。'),
  ('01810.HK', 'E1', 5, '硬件备货、研发与渠道资本循环', '硬件采购、存货和付款条件决定营运资本，直营门店与研发需要持续投入。经设备入口产生的服务收入与硬件销售采用不同现金周期。', '跟踪库存周转、应付款及门店与研发投入。'),
  ('01810.HK', 'S4', 1, '轿车与 SUV 用户的出行需求', '面向性能、智能体验和家庭使用需求，整车安全、设计、价格及系统体验决定购买价值。', '按车型、价格带和使用场景跟踪订单构成。'),
  ('01810.HK', 'S4', 2, '门店获客、汽车交付与售后', '通过汽车门店和线上入口获客，独立的交付和服务网络负责履约。质量管理、维修保养与软件更新覆盖车辆生命周期。', '跟踪订单转交付效率、交付周期和服务网络覆盖。'),
  ('01810.HK', 'S4', 3, '整车交付乘以单车售价', '新能源汽车收入由交付量 × 平均售价驱动，价格取决于车型、配置和促销。售后与 AI 等在创新分部其他收入内，按公开口径对账。', '引用单独披露的新能源汽车收入，按车型跟踪量价。'),
  ('01810.HK', 'S4', 4, '单车毛利和产能利用', '汽车售价扣除物料、制造和履约成本形成毛利，再覆盖研发、渠道与服务费用。分部披露毛利包含 AI 等创新业务，独立汽车利润参照 J-EV-SPLIT。', '按可比口径跟踪单车成本、产能利用和独立汽车利润。'),
  ('01810.HK', 'S4', 5, '工厂投入、备货和供应商结算', '进入量产需要工厂、产线、研发与交付网络。产能利用、材料和整车库存、预付款及供应商结算影响营运资本和自由现金流。', '分开跟踪工厂资本开支、存货和结算周期，观察新增资本的产出。');

CREATE TEMP TABLE canvas_changes ON COMMIT DROP AS
WITH parts AS (
  SELECT x.id,x.company_id,x.business_id,x.company_code,x.business_code,x.slot,x.title,x.code,
    CASE WHEN x.slot=4 THEN regexp_replace(x.content,'(资本：|现金：).*$', '', 's') ELSE x.content END AS content
  FROM old_canvas x WHERE x.slot IS NOT NULL
  UNION ALL
  SELECT x.id,x.company_id,x.business_id,x.company_code,x.business_code,5,'资本投入与现金循环',NULL,
    substring(x.content from '(?:资本：|现金：)(.*)$')
  FROM old_canvas x WHERE x.slot=4
), merged AS (
  SELECT company_id,business_id,company_code,business_code,slot,
    (array_agg(id ORDER BY CASE code WHEN 'B1' THEN 0 WHEN 'B3' THEN 0 WHEN 'B5' THEN 0 WHEN 'B9' THEN 0 WHEN 'B6' THEN 0 ELSE 1 END,id)
      FILTER (WHERE code IS NOT NULL))[1] AS keep_id,
    (array_agg(title ORDER BY code NULLS LAST,id))[1] AS title,
    string_agg(nullif(btrim(content),''), E'\n\n' ORDER BY code NULLS LAST,id) AS content
  FROM parts GROUP BY 1,2,3,4,5
)
SELECT m.company_id,m.business_id,m.slot,m.keep_id,'B'||m.slot AS code,
  (ARRAY['客户与产品价值','获客、交付与留存','收入与盈利公式','成本结构与单位经济学','资本投入与现金循环'])[m.slot] AS element,
  coalesce(r.title,m.title) AS title,coalesce(r.content,m.content) AS content,r.trend
FROM merged m LEFT JOIN canvas_rewrite r USING (company_code,business_code,slot);

-- Free the old short codes before assigning the new sequence. Reuse a primary record for each slot.
UPDATE vi_biz_model_base b SET code='migrating-'||b.id FROM old_canvas x WHERE b.id=x.id;
UPDATE vi_biz_model_base b SET code=t.code,element=t.element,title=t.title,content=t.content,trend=t.trend
FROM canvas_changes t WHERE b.id=t.keep_id;
WITH added AS (
  INSERT INTO vi_biz_model_base (company_id,business_id,code,element,title,content,trend)
  SELECT company_id,business_id,code,element,title,content,trend FROM canvas_changes WHERE keep_id IS NULL
  RETURNING id,company_id,business_id,code
)
UPDATE canvas_changes t SET keep_id=a.id FROM added a
WHERE a.company_id=t.company_id AND a.business_id IS NOT DISTINCT FROM t.business_id AND a.code=t.code;

INSERT INTO vi_lnk_biz_model_facts (biz_model_id,fact_id)
SELECT DISTINCT t.keep_id,l.fact_id FROM old_canvas x JOIN vi_lnk_biz_model_facts l ON l.biz_model_id=x.id
JOIN canvas_changes t ON t.company_id=x.company_id AND t.business_id IS NOT DISTINCT FROM x.business_id
 AND (t.slot=x.slot OR (x.slot=4 AND t.slot=5 AND EXISTS (
   SELECT 1 FROM vi_fact_base f WHERE f.id=l.fact_id AND f.title ~ '资本|现金|债|回款|存货|资产|扩产|投资|投入|结算')))
ON CONFLICT DO NOTHING;

-- Route each numerical series to the question it measures.
CREATE TEMP TABLE canvas_metric_routes ON COMMIT DROP AS
SELECT DISTINCT x.id AS old_id,x.company_id,x.business_id,l.metric_id,
  CASE
    WHEN m.name ~ '同业|领先.*中位数|占全国比重' THEN 0
    WHEN m.name ~ '资本开支|现金流|营运资本|应收|应付|存货|货币资金|净借款|带息负债|收到投资分红|投资收益' THEN 5
    WHEN m.name ~ '毛利|利润|损益|开支|费用率|财务费用|成本' THEN 4
    WHEN m.name ~ '收入|销量|电量|出货量|交付量|ASP|新签|合约销售' THEN 3
    WHEN x.slot=5 AND m.name ~ '月活|用户|设备' THEN 2
    ELSE x.slot
  END AS slot
FROM old_canvas x JOIN vi_lnk_biz_model_basis_metrics l ON l.biz_model_id=x.id
JOIN vi_metric_base m ON m.id=l.metric_id
WHERE x.slot IS NOT NULL;

DELETE FROM vi_lnk_biz_model_basis_metrics l USING canvas_metric_routes r
WHERE l.biz_model_id=r.old_id AND l.metric_id=r.metric_id;
INSERT INTO vi_lnk_biz_model_basis_metrics (biz_model_id,metric_id)
SELECT t.keep_id,r.metric_id FROM canvas_metric_routes r
JOIN canvas_changes t ON t.company_id=r.company_id AND t.business_id IS NOT DISTINCT FROM r.business_id AND t.slot=r.slot
ON CONFLICT DO NOTHING;
INSERT INTO vi_lnk_business_competition_metrics (business_id,metric_id)
SELECT business_id,metric_id FROM canvas_metric_routes
WHERE slot=0 AND business_id IS NOT NULL ON CONFLICT DO NOTHING;

-- The capital pane can cite the publicly maintained operating cash flow and capex series.
INSERT INTO vi_lnk_biz_model_basis_metrics (biz_model_id,metric_id)
SELECT t.keep_id,m.id FROM canvas_changes t
JOIN vi_company_base c ON c.id=t.company_id
JOIN vi_metric_base m ON m.company_id=c.id
WHERE t.slot=5 AND c.code IN ('002078.SZ','01698.HK','600900.SH','601668.SH')
  AND m.name IN ('经营活动现金流量净额','资本开支')
ON CONFLICT DO NOTHING;

-- V1 evidence belongs to the company activity; cooperation evidence belongs to the external ecosystem.
INSERT INTO vi_lnk_biz_model_facts (biz_model_id,fact_id)
SELECT DISTINCT t.keep_id,l.fact_id FROM vi_value_chain_base x JOIN vi_lnk_value_chain_facts l ON l.value_chain_id=x.id
JOIN canvas_changes t ON t.company_id=x.company_id AND t.business_id IS NOT DISTINCT FROM x.business_id AND t.slot=2
WHERE x.position='本公司环节' ON CONFLICT DO NOTHING;
INSERT INTO vi_lnk_biz_model_basis_metrics (biz_model_id,metric_id)
SELECT DISTINCT t.keep_id,l.metric_id FROM vi_value_chain_base x JOIN vi_lnk_value_chain_basis_metrics l ON l.value_chain_id=x.id
JOIN canvas_changes t ON t.company_id=x.company_id AND t.business_id IS NOT DISTINCT FROM x.business_id AND t.slot=2
WHERE x.position='本公司环节' ON CONFLICT DO NOTHING;

CREATE TEMP TABLE partner_nodes ON COMMIT DROP AS
SELECT x.id AS canvas_id, v.id AS node_id
FROM old_canvas x
JOIN LATERAL (
  SELECT id FROM vi_value_chain_base v WHERE v.company_id=x.company_id AND v.business_id IS NOT DISTINCT FROM x.business_id
    AND v.position IN ('上游供给','互补方','渠道与流量')
  ORDER BY CASE WHEN v.position='上游供给' THEN 0 ELSE 1 END, id LIMIT 1
) v ON true WHERE x.element='重要合作';
INSERT INTO vi_lnk_value_chain_facts (value_chain_id,fact_id)
SELECT node_id,fact_id FROM partner_nodes p JOIN vi_lnk_biz_model_facts l ON l.biz_model_id=p.canvas_id ON CONFLICT DO NOTHING;
INSERT INTO vi_lnk_value_chain_basis_metrics (value_chain_id,metric_id)
SELECT node_id,metric_id FROM partner_nodes p JOIN vi_lnk_biz_model_basis_metrics l ON l.biz_model_id=p.canvas_id ON CONFLICT DO NOTHING;

DELETE FROM vi_biz_model_base b USING old_canvas x
WHERE b.id=x.id AND NOT EXISTS (SELECT 1 FROM canvas_changes t WHERE t.keep_id=b.id);

-- Move aggregate competitive evidence into the business summary, keeping outside participants in the vertical chain.
CREATE TEMP TABLE old_chain ON COMMIT DROP AS
SELECT x.id,x.position,x.business_id,x.participant,x.analysis
FROM vi_value_chain_base x
WHERE x.position IS NULL OR x.position NOT IN ('上游供给','渠道与流量','下游客户','互补方','监管');
UPDATE vi_business_base b SET competition_summary=v.summary
FROM vi_company_base c, (VALUES
  ('600900.SH','B1','外送电在受电省份与本地煤电、核电、风光争取消纳和交易电量。其他流域水电可对标，雅下是长期潜在新增供给。'),
  ('002078.SZ','B1','竞争按纸种分化。箱板纸看玖龙、山鹰、理文及新增产能，文化纸面对电子化替代，特种纸看细分品类和客户认证。'),
  ('601668.SH','B1','房建与基建总包面对建筑央企与地方建工竞争。装配式、钢结构和代建改变部分项目的交付方式与竞争范围。'),
  ('01698.HK','B1','汽水音乐与网易云音乐争夺听众、会员和广告。短视频、长音频与 AI 音乐争夺用户时长，重点跟踪付费转化和流量迁移。'),
  ('01810.HK','E1','手机竞争横跨价位带，华为、苹果、OPPO、vivo、荣耀、三星和传音各有优势市场。AI 原生入口有可能分流设备与系统入口。'),
  ('01810.HK','S4','比亚迪、特斯拉、理想、鸿蒙智行等覆盖相近价格带。按车型和交付规模跟踪价格战、产能利用及盈利水平。'),
  ('01810.HK','S5','基础模型对手集中于头部模型厂商。比较模型能力、推理成本和商业化节奏。')
) v(company_code,business_code,summary)
WHERE c.id=b.company_id AND c.code=v.company_code AND b.code=v.business_code AND nullif(btrim(b.competition_summary),'') IS NULL;

UPDATE vi_business_base b SET competition_summary=v.summary
FROM (
  SELECT business_id,string_agg(concat_ws('。',participant,nullif(analysis,'—')),E'\n' ORDER BY id) AS summary
  FROM old_chain WHERE position IS DISTINCT FROM '本公司环节' GROUP BY business_id
) v WHERE b.id=v.business_id AND nullif(btrim(b.competition_summary),'') IS NULL;

INSERT INTO vi_lnk_business_competition_facts (business_id,fact_id)
SELECT DISTINCT x.business_id,l.fact_id FROM old_chain x JOIN vi_lnk_value_chain_facts l ON l.value_chain_id=x.id
WHERE x.business_id IS NOT NULL AND x.position IS DISTINCT FROM '本公司环节' ON CONFLICT DO NOTHING;
INSERT INTO vi_lnk_business_competition_metrics (business_id,metric_id)
SELECT DISTINCT x.business_id,l.metric_id FROM old_chain x JOIN vi_lnk_value_chain_basis_metrics l ON l.value_chain_id=x.id
WHERE x.business_id IS NOT NULL AND x.position IS DISTINCT FROM '本公司环节' ON CONFLICT DO NOTHING;



CREATE TEMP TABLE vendor_nodes ON COMMIT DROP AS
SELECT x.id AS vendor_id,n.id AS node_id
FROM vi_competitor_base x JOIN LATERAL (
  SELECT v.id FROM vi_value_chain_base v
  WHERE v.company_id=x.company_id AND v.business_id IS NOT DISTINCT FROM x.business_id
    AND (v.position=(CASE x.relation WHEN '上游' THEN '上游供给' ELSE '渠道与流量' END)
      OR (x.relation='下游与渠道' AND v.position='下游客户'))
    AND strpos(v.participant,x.name)>0
  ORDER BY v.id LIMIT 1
) n ON true WHERE x.relation IN ('上游','下游与渠道');

UPDATE vi_value_chain_base n SET source_id=coalesce(n.source_id,x.source_id),
  analysis=concat_ws(E'\n\n',nullif(n.analysis,''),nullif(x.strategy,'—')),
  counter=concat_ws(E'\n\n',nullif(n.counter,''),nullif(x.vs_us,'—'))
FROM vendor_nodes m JOIN vi_competitor_base x ON x.id=m.vendor_id WHERE n.id=m.node_id;
INSERT INTO vi_lnk_value_chain_facts (value_chain_id,fact_id)
SELECT m.node_id,l.fact_id FROM vendor_nodes m JOIN vi_lnk_competitor_facts l ON l.competitor_id=m.vendor_id
ON CONFLICT DO NOTHING;

WITH nodes AS (
  INSERT INTO vi_value_chain_base (company_id,business_id,code,position,participant,role,analysis,counter,source_id)
  SELECT x.company_id,x.business_id,'V' || (base.max_code+x.rn),
    CASE x.relation WHEN '上游' THEN '上游供给' ELSE '渠道与流量' END,
    x.name,x.segment,x.strategy,x.vs_us,x.source_id
  FROM (
    SELECT x.*,row_number() OVER (PARTITION BY x.company_id ORDER BY x.id) rn FROM vi_competitor_base x
    WHERE x.relation IN ('上游','下游与渠道') AND NOT EXISTS (SELECT 1 FROM vendor_nodes m WHERE m.vendor_id=x.id)
  ) x CROSS JOIN LATERAL (
    SELECT coalesce(max(substring(v.code from '^V([0-9]+)$')::integer),0) max_code
    FROM vi_value_chain_base v WHERE v.company_id=x.company_id
  ) base
  RETURNING id,company_id,business_id,participant
)
INSERT INTO vi_lnk_value_chain_facts (value_chain_id,fact_id)
SELECT n.id,l.fact_id FROM nodes n JOIN vi_competitor_base x ON x.company_id=n.company_id
 AND x.business_id IS NOT DISTINCT FROM n.business_id AND x.name=n.participant
JOIN vi_lnk_competitor_facts l ON l.competitor_id=x.id ON CONFLICT DO NOTHING;

DELETE FROM vi_competitor_base WHERE relation IN ('上游','下游与渠道');
UPDATE vi_competitor_base SET relation='标杆对标' WHERE relation IN ('同业对标','海外对标');
DELETE FROM vi_value_chain_base v USING old_chain x WHERE v.id=x.id;
DROP TABLE IF EXISTS vi_lnk_value_chain_competitors;

ALTER TABLE vi_biz_model_base DROP CONSTRAINT IF EXISTS vi_biz_model_element_check,
  ADD CONSTRAINT vi_biz_model_element_check CHECK (element IS NOT NULL AND element IN ('客户与产品价值','获客、交付与留存','收入与盈利公式','成本结构与单位经济学','资本投入与现金循环'));
CREATE UNIQUE INDEX IF NOT EXISTS vi_biz_model_element_uidx
  ON vi_biz_model_base (company_id, business_id, element) NULLS NOT DISTINCT;
ALTER TABLE vi_value_chain_base DROP CONSTRAINT IF EXISTS vi_value_chain_position_check,
  ADD CONSTRAINT vi_value_chain_position_check CHECK (position IS NOT NULL AND position IN ('上游供给','渠道与流量','下游客户','互补方','监管'));
ALTER TABLE vi_competitor_base DROP CONSTRAINT IF EXISTS vi_competitor_relation_check,
  ADD CONSTRAINT vi_competitor_relation_check CHECK (relation IS NOT NULL AND relation IN ('直接竞争','替代品','潜在进入者','标杆对标'));

-- Replacing the two shrinking views requires restoring their existing ownership and ACLs.
CREATE TEMP TABLE analysis_view_permissions ON COMMIT DROP AS
SELECT relname, relowner, relacl FROM pg_class
WHERE oid IN ('vi_biz_model'::regclass, 'vi_value_chain'::regclass);
DROP VIEW vi_biz_model, vi_value_chain;
ALTER TABLE vi_biz_model_base DROP COLUMN IF EXISTS metric;
ALTER TABLE vi_value_chain_base DROP COLUMN IF EXISTS force;

CREATE OR REPLACE VIEW vi_business AS
SELECT b.id,
       b.code,
       b.name,
       b.boundary,
       b.asset_boundary,
       b.sort,
       b.capital_basis,
       b.company_id,
       b.updated_at,
       b.research_market,
       b.competition_summary
FROM vi_business_base b;

COMMENT ON VIEW vi_business IS '业务分部（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_business_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_business_base (code, name, boundary, asset_boundary, sort, capital_basis, research_market, competition_summary, company_id) VALUES (NEW.code, NEW.name, NEW.boundary, NEW.asset_boundary, NEW.sort, COALESCE(NEW.capital_basis, '企业'), NEW.research_market, NEW.competition_summary, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_business_base SET code = NEW.code, name = NEW.name, boundary = NEW.boundary, asset_boundary = NEW.asset_boundary, sort = NEW.sort, capital_basis = COALESCE(NEW.capital_basis, '企业'), research_market = NEW.research_market, competition_summary = NEW.competition_summary, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_business_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

DROP TRIGGER IF EXISTS vi_business_dml ON vi_business;
CREATE TRIGGER vi_business_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_business FOR EACH ROW EXECUTE FUNCTION vi_business_dml();

CREATE OR REPLACE VIEW vi_moat AS
SELECT b.id,
       b.code,
       b.title,
       b.moat_type,
       b.verdict,
       b.strength,
       b.trend,
       b.mechanism,
       b.financial_link,
       b.evidence,
       b.counter,
       b.replication,
       b.threats,
       b.review_conditions,
       b.check_metric,
       b.check_op,
       b.check_threshold,
       b.check_years,
       b.company_id,
       c.check_latest_year,
       c.check_latest_value,
       c.check_result,
       b.updated_at,
       b.business_id
FROM vi_moat_base b LEFT JOIN vi_moat_calc c ON c.id = b.id;

COMMENT ON VIEW vi_moat IS '竞争壁垒（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_moat_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_moat_base (code, title, moat_type, verdict, strength, trend, mechanism, financial_link, evidence, counter, replication, threats, review_conditions, check_metric, check_op, check_threshold, check_years, company_id, business_id) VALUES (NEW.code, NEW.title, NEW.moat_type, NEW.verdict, NEW.strength, NEW.trend, NEW.mechanism, NEW.financial_link, NEW.evidence, NEW.counter, NEW.replication, NEW.threats, NEW.review_conditions, NEW.check_metric, NEW.check_op, NEW.check_threshold, NEW.check_years, NEW.company_id, NEW.business_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_moat_base SET code = NEW.code, title = NEW.title, moat_type = NEW.moat_type, verdict = NEW.verdict, strength = NEW.strength, trend = NEW.trend, mechanism = NEW.mechanism, financial_link = NEW.financial_link, evidence = NEW.evidence, counter = NEW.counter, replication = NEW.replication, threats = NEW.threats, review_conditions = NEW.review_conditions, check_metric = NEW.check_metric, check_op = NEW.check_op, check_threshold = NEW.check_threshold, check_years = NEW.check_years, company_id = NEW.company_id, business_id = NEW.business_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_moat_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

DROP TRIGGER IF EXISTS vi_moat_dml ON vi_moat;
CREATE TRIGGER vi_moat_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_moat FOR EACH ROW EXECUTE FUNCTION vi_moat_dml();

CREATE VIEW vi_biz_model AS
SELECT b.id,
       b.code,
       b.element,
       b.title,
       b.content,
       b.trend,
       b.company_id,
       b.business_id,
       b.updated_at
FROM vi_biz_model_base b;

COMMENT ON VIEW vi_biz_model IS '商业模式拆解（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_biz_model_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_biz_model_base (code, element, title, content, trend, company_id, business_id) VALUES (NEW.code, NEW.element, NEW.title, NEW.content, NEW.trend, NEW.company_id, NEW.business_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_biz_model_base SET code = NEW.code, element = NEW.element, title = NEW.title, content = NEW.content, trend = NEW.trend, company_id = NEW.company_id, business_id = NEW.business_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_biz_model_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

DROP TRIGGER IF EXISTS vi_biz_model_dml ON vi_biz_model;
CREATE TRIGGER vi_biz_model_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_biz_model FOR EACH ROW EXECUTE FUNCTION vi_biz_model_dml();

CREATE VIEW vi_value_chain AS
SELECT b.id,
       b.code,
       b.position,
       b.participant,
       b.role,
       b.power,
       b.effect,
       b.trend,
       b.profit_share,
       b.analysis,
       b.counter,
       b.company_id,
       b.updated_at,
       b.business_id,
       b.source_id
FROM vi_value_chain_base b;

COMMENT ON VIEW vi_value_chain IS '纵向产业链（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_value_chain_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_value_chain_base (code, position, participant, role, power, effect, trend, profit_share, analysis, counter, company_id, business_id, source_id) VALUES (NEW.code, NEW.position, NEW.participant, NEW.role, NEW.power, NEW.effect, NEW.trend, NEW.profit_share, NEW.analysis, NEW.counter, NEW.company_id, NEW.business_id, NEW.source_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_value_chain_base SET code = NEW.code, position = NEW.position, participant = NEW.participant, role = NEW.role, power = NEW.power, effect = NEW.effect, trend = NEW.trend, profit_share = NEW.profit_share, analysis = NEW.analysis, counter = NEW.counter, company_id = NEW.company_id, business_id = NEW.business_id, source_id = NEW.source_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_value_chain_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

DROP TRIGGER IF EXISTS vi_value_chain_dml ON vi_value_chain;
CREATE TRIGGER vi_value_chain_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_value_chain FOR EACH ROW EXECUTE FUNCTION vi_value_chain_dml();

COMMENT ON COLUMN vi_biz_model_base.element IS '五项投研要素，按 B1—B5 顺序';
COMMENT ON COLUMN vi_biz_model_base.trend IS '经营跟踪重点：经营口径和持续观察项';
COMMENT ON COLUMN vi_value_chain_base.position IS '仅记录外部参与方：上游供给、渠道与流量、下游客户、互补方、监管';
COMMENT ON COLUMN vi_value_chain_base.power IS '议价力：强、中、弱';
COMMENT ON COLUMN vi_competitor_base.relation IS '横向角色：直接竞争、替代品、潜在进入者、标杆对标';
COMMENT ON COLUMN vi_moat_base.business_id IS '所属业务，空值表示集团级';
COMMENT ON COLUMN vi_business_base.competition_summary IS '所属业务的竞争格局概述';

DO $$
DECLARE
  item record;
  privilege record;
  data_owner name;
  check_sql text;
BEGIN
  FOR item IN SELECT * FROM analysis_view_permissions LOOP
    EXECUTE format('ALTER VIEW %I OWNER TO %I', item.relname, pg_get_userbyid(item.relowner));
    FOR privilege IN SELECT * FROM aclexplode(item.relacl) WHERE grantee<>item.relowner LOOP
      EXECUTE format('GRANT %s ON %I TO %s%s', privilege.privilege_type,item.relname,
        CASE WHEN privilege.grantee=0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(privilege.grantee)) END,
        CASE WHEN privilege.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END);
    END LOOP;
  END LOOP;

  SELECT pg_get_userbyid(relowner) INTO data_owner FROM pg_class WHERE oid='vi_business_base'::regclass;
  EXECUTE format('ALTER TABLE vi_lnk_business_competition_facts OWNER TO %I', data_owner);
  EXECUTE format('ALTER TABLE vi_lnk_business_competition_metrics OWNER TO %I', data_owner);
  -- The archive is not registered in the application collection catalogue.

  -- Revise only G04 of the deployed view so local changes to other checks survive.
  check_sql := pg_get_viewdef('vi_check'::regclass);
  IF strpos(check_sql, 'mo.business_id')=0 THEN
    IF check_sql !~ 'mo.company_id = g(_[0-9]+)?[.]company_id' THEN
      RAISE EXCEPTION 'Cannot locate the G04 moat/company predicate';
    END IF;
    check_sql := regexp_replace(check_sql, 'mo.company_id = (g(?:_[0-9]+)?)[.]company_id',
      '(mo.company_id = \1.company_id AND (mo.business_id IS NULL OR mo.business_id = \1.business_id))');
    check_sql := regexp_replace(check_sql,
      ' AND [(][(]g(?:_[0-9]+)?[.]revenue_plan IS NOT NULL[)] OR [(]COALESCE[(]g(?:_[0-9]+)?[.]growth, [(]0[)]::double precision[)] > [(]0[)]::double precision[)][)](?= AND [(]g(?:_[0-9]+)?[.]ronic > m.h[)])',
      '', 'g');
    check_sql := replace(check_sql, '依据未关联通过当前证据复核的真实壁垒', '依据未关联合格的同业务或集团级真实壁垒');
    check_sql := replace(check_sql, '依据已关联当前判定为真实且未触发检查的壁垒', '依据已关联同业务或集团级真实壁垒，且未触发证伪');
    EXECUTE 'CREATE OR REPLACE VIEW vi_check AS ' || check_sql;
  END IF;
END $$;

COMMIT;
