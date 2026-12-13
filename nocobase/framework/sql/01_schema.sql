-- 自动生成：framework/gen_sql.py。价值投资研究框架输入表

BEGIN;

CREATE OR REPLACE FUNCTION vi_touch_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at := now(); RETURN NEW; END $$;

CREATE TABLE vi_company_base (
  id bigserial PRIMARY KEY,
  code text,
  name text,
  exchange text,
  industry text,
  currency text,
  volume_label text,
  volume_unit text,
  price_label text,
  price_unit text,
  is_default boolean,
  scope_breaks text,
  pe_ttm double precision,
  pb double precision,
  pe_pb_date date,
  shares double precision,
  as_of date,
  value_layer text,
  layer_reason text,
  av_basis text DEFAULT '调整后净资产',
  capital_basis text NOT NULL CHECK (capital_basis IN ('企业', '股权')) DEFAULT '企业',
  repro_cost double precision,
  profile text,
  notes text,
  price_metric_id bigint,
  price_fx_metric_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_company_base IS '公司：研究的公司：股价取数、业务量口径与估值设置（截至日、股本、主估值层）；引用【指标】；各表都按公司归属。研究对象。业务量/单价的名称和单位用于历史年度与图表；资产价值口径和重建成本在「① 资产价值」维护，其余估值设置在「⑤ 股权价值」维护。';

COMMENT ON COLUMN vi_company_base.code IS '证券代码：登记交易所后缀的证券标识，如 600900.SH';

COMMENT ON COLUMN vi_company_base.name IS '公司名称：用于公司导航、驾驶舱和估值结论的展示名称';

COMMENT ON COLUMN vi_company_base.exchange IS '交易所：登记公司所选证券代码对应的上市交易场所';

COMMENT ON COLUMN vi_company_base.industry IS '行业：标明主营业务归属，用于对比同业与经营环境';

COMMENT ON COLUMN vi_company_base.currency IS '记账币种：金额统一为该币种亿元';

COMMENT ON COLUMN vi_company_base.volume_label IS '业务量名称：收入驱动的“量”，如发电量、销量';

COMMENT ON COLUMN vi_company_base.volume_unit IS '业务量单位：注明经营量的计量单位，如亿千瓦时或万吨';

COMMENT ON COLUMN vi_company_base.price_label IS '单价名称：收入驱动的“价”，如综合电价';

COMMENT ON COLUMN vi_company_base.price_unit IS '单价单位：填单价的计量单位，确保乘业务量可得到收入';

COMMENT ON COLUMN vi_company_base.is_default IS '驾驶舱默认展示：旧驾驶舱默认标记，现由各公司独立入口展示';

COMMENT ON COLUMN vi_company_base.scope_breaks IS '口径变化年份：填并表或披露口径变更年份，这些年份跳过同比';

COMMENT ON COLUMN vi_company_base.pe_ttm IS '市盈率TTM：由行情工具同步市场滚动市盈率，供驾驶舱展示';

COMMENT ON COLUMN vi_company_base.pb IS '市净率：填与市盈率同交易日的市场口径最新值';

COMMENT ON COLUMN vi_company_base.pe_pb_date IS '市盈率/市净率日期：上面两个数对应的交易日';

COMMENT ON COLUMN vi_company_base.shares IS '股本（亿股）：填估值所用的普通股总数，单位为亿股';

COMMENT ON COLUMN vi_company_base.as_of IS '估值截至日：选取同日资产负债表，并作为估值滚算起点';

COMMENT ON COLUMN vi_company_base.value_layer IS '主估值层：决定以哪层得出每股价值和隐含回报结论';

COMMENT ON COLUMN vi_company_base.layer_reason IS '主估值层依据：交代为何以所选价值层作为估值结论';

COMMENT ON COLUMN vi_company_base.av_basis IS '资产价值口径：全公司首层在重估净资产、重建成本和不适用之间选择';

COMMENT ON COLUMN vi_company_base.capital_basis IS '估值口径：企业取息前利润并在桥里扣债，股权取息后并将债归经营';

COMMENT ON COLUMN vi_company_base.repro_cost IS '重建成本（亿元）：填当前重建同等竞争地位的成本，仅用于重建成本法';

COMMENT ON COLUMN vi_company_base.profile IS '公司简介：概述主营业务、关键产品和经营区域，供驾驶舱展示';

COMMENT ON COLUMN vi_company_base.notes IS '备注：记录公司层的研究口径、长期风险或背景补充';

COMMENT ON COLUMN vi_company_base.price_metric_id IS '股价指标：驾驶舱和估值结论读取的股价来自这个指标';

COMMENT ON COLUMN vi_company_base.price_fx_metric_id IS '股价汇率指标：股价异币时填一单位报价币兑记账币的指标，留空不折算';

CREATE TRIGGER vi_company_base_touch BEFORE UPDATE ON vi_company_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_source_base (
  id bigserial PRIMARY KEY,
  code text,
  classification text,
  title text,
  publisher text,
  publish_date date,
  url text,
  verify_status text,
  summary text,
  notes text,
  company_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_source_base IS '数据来源：所有数据和事实的出处；被【定性事实】【财务报表】【数据】【指标数值】引用。原始出处包括年报、公告、网页、数据库和 API。一个数据来源可支撑多条事实和逐期数据。';

COMMENT ON COLUMN vi_source_base.code IS '编号：系统分配永久编号，如 01698.HK-S001 或 GLOBAL-S001';

COMMENT ON COLUMN vi_source_base.classification IS '分类：按资料用途选择一个分类';

COMMENT ON COLUMN vi_source_base.title IS '标题：使用原资料的可检索名称，便于识别具体版本';

COMMENT ON COLUMN vi_source_base.publisher IS '发布方：填写发布资料的机构或平台，用于定位原出处';

COMMENT ON COLUMN vi_source_base.publish_date IS '发布日期：记录资料首次公开或本次更新的实际日期';

COMMENT ON COLUMN vi_source_base.url IS '链接：填写可直达原资料、公告或数据入口的地址';

COMMENT ON COLUMN vi_source_base.verify_status IS '核验状态：标记原文是否已核对，供引用时判断可信程度';

COMMENT ON COLUMN vi_source_base.summary IS '内容摘要：概括资料覆盖的主题、报告期或关键内容';

COMMENT ON COLUMN vi_source_base.notes IS '备注：可记录口径说明、数据局限、采集渠道或其他补充备注';

COMMENT ON COLUMN vi_source_base.company_id IS '公司：留空表示通用来源（如方法论、宏观数据）';

CREATE TRIGGER vi_source_base_touch BEFORE UPDATE ON vi_source_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_event_base (
  id bigserial PRIMARY KEY,
  name text,
  status text,
  occurred_at text,
  summary text,
  company_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_event_base IS '事项：一件事一行（并购、监管变化、竞争格局、资本运作等），短名称加简介；具体的可核验侧面是挂在它下面的定性事实；被【定性事实】引用。名称用短名词短语，不带数字；简介三五句讲清来龙去脉、关键条款和现状。每个侧面（日期、来源、核验状态各自独立）记在定性事实里，上层判断引用侧面；零散的一次性事实可以不挂事项。';

COMMENT ON COLUMN vi_event_base.name IS '事项：短名称，不带数字，如“喜马拉雅收购”';

COMMENT ON COLUMN vi_event_base.status IS '跟踪状态：标记事项当前的跟踪阶段，便于筛选待跟进事项';

COMMENT ON COLUMN vi_event_base.occurred_at IS '发生时间：记录事件发生日或持续期间，如 2026 或 2018—2025';

COMMENT ON COLUMN vi_event_base.summary IS '简介：概括事项背景、关键条款和现状，细节写入各个侧面';

COMMENT ON COLUMN vi_event_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE TRIGGER vi_event_base_touch BEFORE UPDATE ON vi_event_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_fact_base (
  id bigserial PRIMARY KEY,
  title text,
  category text,
  statement text,
  occurred_at text,
  verify_status text,
  notes text,
  code text,
  company_id bigint,
  event_id bigint,
  source_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_fact_base IS '定性事实：数字以外、会改变判断的事实：制度监管、合作授权、并购与资本运作、人事、诉讼、管理层表态、关键企业动作，以及外部观点与估值参照；引用【数据来源】【事项】；被【商业模式拆解】【纵向产业链】【关键企业】【竞争壁垒】【治理与回报】【风险分析】【假设依据】引用。一条可核验的定性事实，通常是某个事项的一个侧面。按期重复的数字不放这里：它们在「指标／数据」里，上层判断用“定量依据”引用；一次性的数字（并购对价、回购额度）可以写进事实。';

COMMENT ON COLUMN vi_fact_base.title IS '侧面：短名称，说明是事项的哪个侧面，如“交易对价与商誉”';

COMMENT ON COLUMN vi_fact_base.category IS '类别：标记事实涉及的内容类别，供底稿筛选';

COMMENT ON COLUMN vi_fact_base.statement IS '陈述：写清这个侧面发生了什么、关键数字与出处';

COMMENT ON COLUMN vi_fact_base.occurred_at IS '发生时间：支持精确日期（2026-05-18）、季度/半年/年（2026Q3、2025H1、2025）或跨年区间（2018—2025）';

COMMENT ON COLUMN vi_fact_base.verify_status IS '核验状态：标记陈述及出处是否核对，区分未核实的建议值';

COMMENT ON COLUMN vi_fact_base.notes IS '备注：补充核验经过、引用范围或陈述正文之外的局限';

COMMENT ON COLUMN vi_fact_base.code IS '编号：系统分配永久编号，如 01698.HK-F001，删除后不复用';

COMMENT ON COLUMN vi_fact_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_fact_base.event_id IS '所属事项：关联该事实所属事项，零散事实可留空';

COMMENT ON COLUMN vi_fact_base.source_id IS '数据来源：关联可核对该条陈述的原始资料或数据出处';

CREATE TRIGGER vi_fact_base_touch BEFORE UPDATE ON vi_fact_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_business_base (
  id bigserial PRIMARY KEY,
  code text,
  name text,
  boundary text,
  in_analysis boolean NOT NULL DEFAULT true,
  sort integer,
  company_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_business_base IS '业务分部：维护公司的业务划分、边界和独立分析范围；被【商业模式拆解】【纵向产业链】【关键企业】【竞争壁垒】【风险分析】【调整后利润表】【增长】引用。每块业务一行，涵盖独立分析业务及观察或期权业务。商业模式、产业与竞争和估值共用同一业务身份。';

COMMENT ON COLUMN vi_business_base.code IS '业务编号：使用公司内稳定的短编号，供分析与估值引用';

COMMENT ON COLUMN vi_business_base.name IS '业务名称：使用能识别经营活动的名称，供切换器展示';

COMMENT ON COLUMN vi_business_base.boundary IS '业务边界：明确纳入及排除的产品、资产或经营活动';

COMMENT ON COLUMN vi_business_base.in_analysis IS '纳入独立分析：勾选后进入独立分析切换器，留作观察时关闭';

COMMENT ON COLUMN vi_business_base.sort IS '排序：控制业务在切换器和列表中的展示顺序';

COMMENT ON COLUMN vi_business_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE TRIGGER vi_business_base_touch BEFORE UPDATE ON vi_business_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_biz_model_base (
  id bigserial PRIMARY KEY,
  code text,
  element text,
  title text,
  content text,
  trend text,
  company_id bigint,
  business_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_biz_model_base IS '商业模式拆解：用五项投研要素解释内部赚钱机制；引用【定性事实】【业务分部】【指标】。每块业务每项一行。依次解释产品价值、获客交付、盈利公式、成本结构与资本循环，覆盖量价、单位经济学、CapEx、营运资本和现金循环。资本循环为资产价值（AV）和新增投资回报率（RONIC）提供商业解释。';

COMMENT ON COLUMN vi_biz_model_base.code IS '编号：按画布要素的展示顺序使用 B1 到 B5';

COMMENT ON COLUMN vi_biz_model_base.element IS '要素：指定经营解释对应的画布要素，按 B1 到 B5 排列';

COMMENT ON COLUMN vi_biz_model_base.title IS '要点：提炼成画布列表可快速扫读的一句话结论';

COMMENT ON COLUMN vi_biz_model_base.content IS '说明：解释该要素的经营机制，并交代关键证据口径';

COMMENT ON COLUMN vi_biz_model_base.trend IS '经营跟踪重点：写经营口径和日常观察项，下行风险另记';

COMMENT ON COLUMN vi_biz_model_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_biz_model_base.business_id IS '所属业务：关联同公司业务，留空表示集团整体或共性';

CREATE TRIGGER vi_biz_model_base_touch BEFORE UPDATE ON vi_biz_model_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_value_chain_base (
  id bigserial PRIMARY KEY,
  position text,
  name text NOT NULL,
  participant text,
  trend text,
  key_scale text,
  analysis text,
  company_id bigint,
  business_id bigint,
  parent_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_value_chain_base IS '纵向产业链：沿交易链与外生力量追踪外部议价及利润分配，本环节记录自身所处环节的结构；引用【定性事实】【业务分部】【指标】；被【关键企业】引用。本环节是交易链的中心锚点，每块业务一条，记录行业集中度、利润池规模与竞争烈度；上游、下游以衔接节点连到本环节，监管与互补方可挂在受影响的节点。区分直接交易与间接瓶颈，在交易分析中记录议价双面性，用趋势标明边际变化。';

COMMENT ON COLUMN vi_value_chain_base.position IS '方向：区分本环节、交易链方向、监管规则和互补生态';

COMMENT ON COLUMN vi_value_chain_base.name IS '环节名称：用两至八字简明标记该交易环节或外生力量名称';

COMMENT ON COLUMN vi_value_chain_base.participant IS '参与方概况：概括该环节主要参与主体类型，重点个体另记于关键企业';

COMMENT ON COLUMN vi_value_chain_base.trend IS '变化方向：以公司为主语判断未来的影响方向';

COMMENT ON COLUMN vi_value_chain_base.key_scale IS '核心数据：写明对本公司的关键数字、单位及口径，缺失时留空';

COMMENT ON COLUMN vi_value_chain_base.analysis IS '交易与议价分析：分析交易结构与议价双面性，本环节写集中度与竞争烈度';

COMMENT ON COLUMN vi_value_chain_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_value_chain_base.business_id IS '所属业务：关联同公司的业务，供产业地图分业务展示';

COMMENT ON COLUMN vi_value_chain_base.parent_id IS '衔接节点：选择同业务更靠近本环节的一环，留空直接连到本环节';

CREATE TRIGGER vi_value_chain_base_touch BEFORE UPDATE ON vi_value_chain_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_entity_base (
  id bigserial PRIMARY KEY,
  name text NOT NULL,
  ticker text,
  relation text,
  segment text,
  key_metrics text,
  strategy text,
  vs_us text,
  threat text,
  trend text,
  company_id bigint,
  business_id bigint,
  value_chain_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_entity_base IS '关键企业：关键企业的规模、经营动向与依存或竞争关系；引用【定性事实】【业务分部】【纵向产业链】【指标】。环节写结构、企业写个体：关键企业必须挂在所属环节下；挂在「本环节」的企业填关系，上下游、监管与互补环节的企业关系留空。核心指标每行写明期次与口径；第三方估算在依据的来源里注明。';

COMMENT ON COLUMN vi_entity_base.name IS '名称：使用读者可识别的企业、品牌或竞品名称';

COMMENT ON COLUMN vi_entity_base.ticker IS '证券代码：填写可定位上市关键企业的证券代码，未上市则留空';

COMMENT ON COLUMN vi_entity_base.relation IS '关系：横向关系，本环节必填，外部环节留空';

COMMENT ON COLUMN vi_entity_base.segment IS '业务 / 关联领域：注明比较涉及的产品、地理市场或客户群';

COMMENT ON COLUMN vi_entity_base.key_metrics IS '核心指标：每行填写一项指标名与数值，保留单位、期次及统计口径';

COMMENT ON COLUMN vi_entity_base.strategy IS '经营与战略动向：概括该企业的经营打法、扩张方向或战略动作';

COMMENT ON COLUMN vi_entity_base.vs_us IS '相对强弱 / 依存关系：对照本公司写明强弱对比，或与本公司的依存与议价';

COMMENT ON COLUMN vi_entity_base.threat IS '威胁程度：判断该企业对本业务利润、供给或客户的威胁程度';

COMMENT ON COLUMN vi_entity_base.trend IS '势头：标记该企业自身经营势头及对本业务压力的变化';

COMMENT ON COLUMN vi_entity_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_entity_base.business_id IS '所属业务：关联公司内被比较的业务，供关键企业按业务分组';

COMMENT ON COLUMN vi_entity_base.value_chain_id IS '所属环节：关键企业必挂的环节，本环节填关系外部环节留空';

CREATE TRIGGER vi_entity_base_touch BEFORE UPDATE ON vi_entity_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_moat_base (
  id bigserial PRIMARY KEY,
  code text,
  title text,
  category text,
  verdict text,
  trend text,
  analysis text,
  financial_link text,
  counter text,
  monitoring text,
  company_id bigint,
  business_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_moat_base IS '竞争壁垒：检验超额回报的防御机制和可持续性；引用【定性事实】【业务分部】【指标】；被【假设依据】【质量自检】引用。解释差异化机制如何维持 RONIC 高于门槛：壁垒分析写机制、证据与复制难度，反证与削弱写反面证据，检验与跟踪写下一步要核对的证据及改判条件；跟踪指标关联到指标定义。';

COMMENT ON COLUMN vi_moat_base.code IS '编号：使用稳定的公司内短编号，供估值依据引用，如 M1';

COMMENT ON COLUMN vi_moat_base.title IS '壁垒：用一句话点明公司优势及其依赖的经营能力';

COMMENT ON COLUMN vi_moat_base.category IS '类别：选择支撑优势的机制类别，便于按类型比较';

COMMENT ON COLUMN vi_moat_base.verdict IS '判定：按证据强度分四档判断该优势能否守住超额回报';

COMMENT ON COLUMN vi_moat_base.trend IS '趋势：标记壁垒正在增强、持平或被侵蚀的方向';

COMMENT ON COLUMN vi_moat_base.analysis IS '壁垒分析：写清机制、支持证据与竞争者复制难度，说明为何能带来超额回报';

COMMENT ON COLUMN vi_moat_base.financial_link IS '财务体现：指明优势体现在哪项回报率、成本或现金流指标';

COMMENT ON COLUMN vi_moat_base.counter IS '反证与削弱：归纳反例、削弱判断的证据与外部威胁，供证伪核对';

COMMENT ON COLUMN vi_moat_base.monitoring IS '检验与跟踪：下一步要核对的证据及足以改变壁垒判定的条件';

COMMENT ON COLUMN vi_moat_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_moat_base.business_id IS '所属业务：关联同公司业务，留空表示集团级共性壁垒';

CREATE TRIGGER vi_moat_base_touch BEFORE UPDATE ON vi_moat_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_governance_base (
  id bigserial PRIMARY KEY,
  element text NOT NULL CHECK (element IN ('股权治理', '管理激励', '资本配置', '披露财务')),
  title text,
  analysis text,
  counter text,
  company_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_governance_base IS '治理与回报：评估公司治理结构、管理激励、资本配置与披露纪律，回答生意赚的钱能否落到中小股东手里；引用【定性事实】【指标】；被【质量自检】引用。按公司维护固定四项（股权治理、管理激励、资本配置、披露财务），不按业务拆分。客观记录制度安排、历史兑现与隐患反证；已构成具体下行事件的另在风险分析立项，此处不重复展开。';

COMMENT ON COLUMN vi_governance_base.element IS '要素：选择公司治理与资本配置的四项固定维度之一';

COMMENT ON COLUMN vi_governance_base.title IS '要点：提炼成概览卡片可快速扫读的一句话结论';

COMMENT ON COLUMN vi_governance_base.analysis IS '现状与机制：客观写明制度安排、历史行为与正反证据，说明对股东回报的影响';

COMMENT ON COLUMN vi_governance_base.counter IS '隐患与反证：记录治理折价点、利益冲突、执行短板或待验证缺口';

COMMENT ON COLUMN vi_governance_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE TRIGGER vi_governance_base_touch BEFORE UPDATE ON vi_governance_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_risk_base (
  id bigserial PRIMARY KEY,
  code text,
  title text,
  category text,
  probability text,
  impact text,
  trend text,
  treatment text,
  status text,
  analysis text,
  counter text,
  monitoring text,
  company_id bigint,
  business_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_risk_base IS '风险分析：可能让这笔投资亏钱的事件；引用【定性事实】【业务分部】【指标】；被【假设依据】【质量自检】引用。会让这笔投资亏钱的不利事件：传导与影响写路径和量化冲击，可能性×冲击自动定级，缓冲因素、在估值里怎么处理、预警与应对合成一条监控规则。盯哪些数关联预警指标，制约哪条估值假设在假设依据里反向关联。';

COMMENT ON COLUMN vi_risk_base.code IS '编号：使用公司内稳定短编号，供判断与变更记录引用';

COMMENT ON COLUMN vi_risk_base.title IS '风险：用一句话写成可能发生且可验证的不利事件';

COMMENT ON COLUMN vi_risk_base.category IS '类别：按风险的主要来源分类，供风险矩阵和清单筛选';

COMMENT ON COLUMN vi_risk_base.probability IS '可能性：未来三年内发生的可能性';

COMMENT ON COLUMN vi_risk_base.impact IS '冲击：发生后对每股价值的冲击：高＝超过 20%，中＝5%—20%，低＝5% 以内';

COMMENT ON COLUMN vi_risk_base.trend IS '趋势：标记该项风险较上次研究是在上升或下降';

COMMENT ON COLUMN vi_risk_base.treatment IS '估值处理：说明风险如何反映在估值中，未计入时交代原因';

COMMENT ON COLUMN vi_risk_base.status IS '状态：记录风险仍待观察、已经发生或已消退的阶段';

COMMENT ON COLUMN vi_risk_base.analysis IS '传导与影响：从事件到收入利润现金估值的路径，量化影响与时间窗口';

COMMENT ON COLUMN vi_risk_base.counter IS '缓冲因素：写明能降低损失程度或发生概率的缓冲因素';

COMMENT ON COLUMN vi_risk_base.monitoring IS '预警与应对：写清预警信号与触发后要复核的判断或估值参数';

COMMENT ON COLUMN vi_risk_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_risk_base.business_id IS '所属业务：关联同公司业务，留空表示集团级共性风险';

CREATE TRIGGER vi_risk_base_touch BEFORE UPDATE ON vi_risk_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_judgment_base (
  id bigserial PRIMARY KEY,
  code text,
  title text,
  fact_layer text,
  judgment text,
  transmission text,
  parameter text,
  change_threshold text,
  no_change_condition text,
  counter_evidence text,
  status text,
  company_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_judgment_base IS '假设依据：每个估值参数为什么这样设；引用【定性事实】【竞争壁垒】【风险分析】【指标】；被【资产负债重估】【调整后利润表】【增长】引用。事实 → 判断 → 参数：解释证据如何影响估值参数、何时调整，以及什么情况下维持原假设。';

COMMENT ON COLUMN vi_judgment_base.code IS '编号：使用稳定的假设编号，供估值参数双向追溯';

COMMENT ON COLUMN vi_judgment_base.title IS '判断主题：点明本条判断影响哪个经营问题或估值假设';

COMMENT ON COLUMN vi_judgment_base.fact_layer IS '事实层：交代作出判断前需要核对的事实与数据';

COMMENT ON COLUMN vi_judgment_base.judgment IS '判断：写清从已有证据得出的判断及其适用范围';

COMMENT ON COLUMN vi_judgment_base.transmission IS '数学传导：参数变化如何传到利润、现金和估值';

COMMENT ON COLUMN vi_judgment_base.parameter IS '影响参数：指明本条判断具体作用到哪些估值输入';

COMMENT ON COLUMN vi_judgment_base.change_threshold IS '修改门槛：写出足以调整假设或参数的证据门槛';

COMMENT ON COLUMN vi_judgment_base.no_change_condition IS '不改模型的情况：列出即便条件变化也应暂时维持参数的情形';

COMMENT ON COLUMN vi_judgment_base.counter_evidence IS '反证或替代解释：记录与主判断不符的证据或可检验的解释';

COMMENT ON COLUMN vi_judgment_base.status IS '状态：标明判断从形成建议、采纳到失效的阶段';

COMMENT ON COLUMN vi_judgment_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE TRIGGER vi_judgment_base_touch BEFORE UPDATE ON vi_judgment_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_fin_stmt_base (
  id bigserial PRIMARY KEY,
  period text,
  period_end date,
  stmt text,
  item text,
  seq integer,
  amount double precision,
  currency text,
  unit text,
  notes text,
  company_id bigint,
  doc_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_fin_stmt_base IS '财务报表：公司的季度三大报表原值；引用【数据来源】；被【资产负债重估】【调整后利润表】【历史年度】【指标数值】【质量自检】引用。季度完整三大报表（资产负债表、利润表、现金流量表），一行＝公司×报表×报告期×科目，金额为报表原值折亿元。合并报表科目以这里为准，由 tools/fin_stmt.py 取数检验后入库，不手录（A 股用新浪财报，小米用东方财富，均经 akshare；腾讯音乐用 SEC 文件及公司业绩公告）。空白科目＝该期未披露。资产负债表是时点余额；利润表/现金流量表是年初至报告期末的累计数。';

COMMENT ON COLUMN vi_fin_stmt_base.period IS '报告期：填写披露期间代码，如 2025Q3，Q4 对应年报';

COMMENT ON COLUMN vi_fin_stmt_base.period_end IS '期末日期：填原披露对应的报告期末日期，供跨表对齐';

COMMENT ON COLUMN vi_fin_stmt_base.stmt IS '报表：归入资产负债表、利润表或现金流量表';

COMMENT ON COLUMN vi_fin_stmt_base.item IS '科目：规范化后的报表科目名，用于跨期串联';

COMMENT ON COLUMN vi_fin_stmt_base.seq IS '行次：沿用原报表科目的行序，供明细按原顺序展示';

COMMENT ON COLUMN vi_fin_stmt_base.amount IS '数值：一般金额按亿元，每股数据按元/股';

COMMENT ON COLUMN vi_fin_stmt_base.currency IS '列报币种：填写原披露采用的币种代码，如 CNY 或 HKD';

COMMENT ON COLUMN vi_fin_stmt_base.unit IS '单位：注明原值的计量单位，如亿元或元每股，留空待核对';

COMMENT ON COLUMN vi_fin_stmt_base.notes IS '备注：记录科目更名、原文归并或分类调整的原因';

COMMENT ON COLUMN vi_fin_stmt_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_fin_stmt_base.doc_id IS '数据来源：关联本期报表原值对应的原始财务披露文件';

CREATE TRIGGER vi_fin_stmt_base_touch BEFORE UPDATE ON vi_fin_stmt_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_metric_base (
  id bigserial PRIMARY KEY,
  code text,
  name text,
  unit text,
  category text,
  source_kind text DEFAULT '自动采集',
  display_basis text DEFAULT '时点',
  formula text,
  source_name text,
  frequency text,
  valid_min double precision,
  valid_max double precision,
  notes text,
  company_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_metric_base IS '指标：一家公司要看的每一个数（经营、财务、行情与环境），一个指标一行：从哪来、最新值、是否到期；被【公司】【商业模式拆解】【纵向产业链】【关键企业】【竞争壁垒】【治理与回报】【风险分析】【假设依据】【数据】【采集配置】【历史年度】【指标数值】【质量自检】引用。每期的数在「数据」里，口径记在每期数据上。来源方式：自动采集、公司披露／年报／手工整理（在「数据」里录）、报表计算（按报表公式从三大报表实时算，不另存）。所属公司为空的是宏观数据。';

COMMENT ON COLUMN vi_metric_base.code IS '指标代码：使用稳定的唯一代码，供图表与研究证据引用';

COMMENT ON COLUMN vi_metric_base.name IS '指标名称：使用图表和证据引用中可辨识的中文名称';

COMMENT ON COLUMN vi_metric_base.unit IS '单位：利率类直接存百分数值，如 1.65 表示 1.65%';

COMMENT ON COLUMN vi_metric_base.category IS '类别：区分宏观外部数据、经营驱动和财务结果';

COMMENT ON COLUMN vi_metric_base.source_kind IS '来源方式：报表计算＝按“报表公式”从三大报表实时算出，不在「数据」里存数';

COMMENT ON COLUMN vi_metric_base.display_basis IS '展示口径：决定最新值及趋势取哪种口径，逐期值按同类口径录入';

COMMENT ON COLUMN vi_metric_base.formula IS '报表公式：用规范报表科目写加减或比率公式，除号用÷';

COMMENT ON COLUMN vi_metric_base.source_name IS '取数说明：注明固定取数渠道或脚本，逐期出处另记';

COMMENT ON COLUMN vi_metric_base.frequency IS '频率：说明正常更新节奏，供采集与缺数提示判断';

COMMENT ON COLUMN vi_metric_base.valid_min IS '合理下限：超出范围的观察标记为无效，不参与计算';

COMMENT ON COLUMN vi_metric_base.valid_max IS '合理上限：高于此值的观察视为无效，排除在计算之外';

COMMENT ON COLUMN vi_metric_base.notes IS '说明：补充口径、计算或定义沿革，保留报表公式之外的信息';

COMMENT ON COLUMN vi_metric_base.company_id IS '所属公司：留空＝宏观数据：不属于任何公司，各公司按需使用';

CREATE TRIGGER vi_metric_base_touch BEFORE UPDATE ON vi_metric_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_observation_base (
  id bigserial PRIMARY KEY,
  obs_date date,
  period text,
  basis text DEFAULT '时点',
  value double precision,
  summary text,
  metric_id bigint,
  doc_id bigint,
  raw_capture_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_observation_base IS '数据：每个指标每一期的数：统计时间、口径、数值、同比、数据来源和说明；引用【数据来源】【指标】【原始采集记录】；被【历史年度】【指标数值】【质量自检】引用。一行＝某个指标在某一期、某个口径下的一个数：自动采集的按天（股价、利率、水位），公司披露的按期（发电量、销量、新签合同额）。同一指标、同一口径、同一日期多次采集时取最后一次为“当前版本”；超出合理范围的为无效。报表计算的指标不在这里存数。出处只记一处：公司披露和历史补数关联“数据来源”，自动采集关联“原始采集记录”（只做解析与范围校验，不是财务核验）。';

COMMENT ON COLUMN vi_observation_base.obs_date IS '对应日期：时期数据填期末日，时点数据填实际观察日';

COMMENT ON COLUMN vi_observation_base.period IS '统计时间：填写期间代码供分组，如 2026Q2，日度值可留空';

COMMENT ON COLUMN vi_observation_base.basis IS '口径：标记本期值的覆盖范围，时点数据使用时点口径';

COMMENT ON COLUMN vi_observation_base.value IS '数值：填该日期或期间的原始数值，单位沿用指标定义';

COMMENT ON COLUMN vi_observation_base.summary IS '说明：可记录单期数据的口径、来源细节或补充备注';

COMMENT ON COLUMN vi_observation_base.metric_id IS '指标：关联定义本条数据的指标，复用其名称与单位';

COMMENT ON COLUMN vi_observation_base.doc_id IS '数据来源：公司披露和历史补数关联数据来源';

COMMENT ON COLUMN vi_observation_base.raw_capture_id IS '原始采集记录：自动采集写入的观察会关联原始响应（采集时间见原始采集记录）';

CREATE TRIGGER vi_observation_base_touch BEFORE UPDATE ON vi_observation_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_bs_item_base (
  id bigserial PRIMARY KEY,
  category text,
  line_item text,
  name text,
  haircut double precision,
  adjustment double precision,
  basis text,
  sort integer,
  company_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_bs_item_base IS '资产负债重估：资产负债表逐科目归类与重估（全公司口径）：经营资产与经营负债＝经营资本（第一层），其余＝资产负债桥（独立资产与调整）；引用【假设依据】【财务报表】；被【三层价值·业务】【三层价值·结果】引用。一行一个报表科目或一项报表外研究调整，不分业务（负债往往是全公司共用的）。重估＝账面×(1−折价)＋调整额；资产计正，负债与索取权计负。报表科目行的账面合计＝归母股东权益（G01）。';

COMMENT ON COLUMN vi_bs_item_base.category IS '类别：决定项目在经营资本或资产负债桥的位置与计入方向';

COMMENT ON COLUMN vi_bs_item_base.line_item IS '报表科目：填写资产负债表科目全名，留空为报表外研究项目';

COMMENT ON COLUMN vi_bs_item_base.name IS '项目：填写页面展示的项目名称，留空时沿用报表科目';

COMMENT ON COLUMN vi_bs_item_base.haircut IS '折价：按账面额扣除的比例，不计入的资产填百分之百';

COMMENT ON COLUMN vi_bs_item_base.adjustment IS '调整额（亿元）：折价后再加减的金额，负债行填正数表示负债增加';

COMMENT ON COLUMN vi_bs_item_base.basis IS '依据：交代资产归类、估值处理与入账金额的推导';

COMMENT ON COLUMN vi_bs_item_base.sort IS '排序：控制资产重估和资产负债桥中各项目的展示次序';

COMMENT ON COLUMN vi_bs_item_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE TRIGGER vi_bs_item_base_touch BEFORE UPDATE ON vi_bs_item_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_epv_base (
  id bigserial PRIMARY KEY,
  sort integer,
  name text,
  section text,
  direction text,
  formula text,
  method text,
  value double precision,
  from_year integer,
  to_year integer,
  note text,
  company_id bigint,
  business_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_epv_base IS '调整后利润表：第二层：每块业务一张调整后利润表，一行一个项目，从报表利润一路算到可持续现金收益 E；引用【业务分部】【假设依据】【财务报表】；被【三层价值·业务】引用。收入 − 成本费用 ＝ 报表经营利润；± 税前调整 ＝ 调整后经营利润；− 所得税 ＝ 税后经营利润；± 税后调整（折旧摊销、维持性资本开支）；− 少数股东 ＝ E；盈利能力价值＝E÷门槛。每行的报表公式给出历年数，正常化值按取值方式算。';

COMMENT ON COLUMN vi_epv_base.sort IS '排序：控制利润表分段内的项目排序与界面阅读顺序';

COMMENT ON COLUMN vi_epv_base.name IS '项目：使用可辨识的收入、成本、税费或调整项目名称';

COMMENT ON COLUMN vi_epv_base.section IS '段落：决定本行进入利润表的计算段落或仅供对照';

COMMENT ON COLUMN vi_epv_base.direction IS '方向：税前调整、税后调整用：加回还是扣除';

COMMENT ON COLUMN vi_epv_base.formula IS '报表公式：按规范报表科目写历史取数式，同名时加报表前缀';

COMMENT ON COLUMN vi_epv_base.method IS '取值方式：选择金额、收入比例或历史期数等正常化取值方式';

COMMENT ON COLUMN vi_epv_base.value IS '数值：金额（亿元）或比例、比率（小数）';

COMMENT ON COLUMN vi_epv_base.from_year IS '起始年：选定纳入历史平均计算的首个财务年度';

COMMENT ON COLUMN vi_epv_base.to_year IS '结束年：选定纳入历史平均计算的末个财务年度';

COMMENT ON COLUMN vi_epv_base.note IS '说明：补充取值口径、历史代表性或正常化调整依据';

COMMENT ON COLUMN vi_epv_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_epv_base.business_id IS '业务：对应独立估值业务，决定本行计入哪张调整后利润表';

CREATE TRIGGER vi_epv_base_touch BEFORE UPDATE ON vi_epv_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_growth_base (
  id bigserial PRIMARY KEY,
  growth double precision,
  ronic double precision,
  adv_years integer,
  note text,
  revenue_plan text,
  company_id bigint,
  business_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_growth_base IS '增长：第三层输入：每块业务一行，增长与新增投资回报；引用【业务分部】【假设依据】；被【三层价值·业务】引用。优势年限内每年增长 g、再投入 g÷新增投资回报率 的收益，之后增长不再创造价值；新增投资回报率等于门槛时增长一分不值。不填或增长率为 0＝含增长价值等于盈利能力价值。';

COMMENT ON COLUMN vi_growth_base.growth IS '增长率：填写竞争优势期内采用的年增长率，使用小数';

COMMENT ON COLUMN vi_growth_base.ronic IS '新增投资回报率：填为增长新投入资本的税后回报率，增长非零时必填';

COMMENT ON COLUMN vi_growth_base.adv_years IS '优势年限：填超额回报维持年数，留空时永续增长须低于门槛';

COMMENT ON COLUMN vi_growth_base.note IS '说明：写明增长假设成立所需条件及尚待跟踪的变量';

COMMENT ON COLUMN vi_growth_base.revenue_plan IS '分项收入预测：各收入行的两段增速与集团预测参数（JSON）';

COMMENT ON COLUMN vi_growth_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_growth_base.business_id IS '业务：对应使用这组增长假设的独立估值业务';

CREATE TRIGGER vi_growth_base_touch BEFORE UPDATE ON vi_growth_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_issue_base (
  id bigserial PRIMARY KEY,
  code text,
  title text,
  severity text,
  impact text,
  done_condition text,
  status text,
  progress text,
  company_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_issue_base IS '待办清单：做完即关的研究与工程待办：数据源、核验、模型缺口、待定的策略选择；不放对公司的判断。人工维护、做完即关的待办：数据源待接通、数值待核验、模型缺口、来源待核对，以及等你拍板的策略选择（如安全边际取哪一档）。壁垒的检验条件写在竞争壁垒，模型修改门槛写在假设依据；持续盯的数据在假设依据的「跟踪指标」和风险分析的「预警指标」，数据能自动判断的在“质量自检”。';

COMMENT ON COLUMN vi_issue_base.code IS '编号：使用公司内稳定的事项编号，供复核与变更记录引用';

COMMENT ON COLUMN vi_issue_base.title IS '待办：写成要做的一件事或要补的一个缺口，不写成对公司的判断';

COMMENT ON COLUMN vi_issue_base.severity IS '级别：区分影响估值结论、局部数字、策略和取数的优先级';

COMMENT ON COLUMN vi_issue_base.impact IS '影响范围：交代未解决时会影响哪些判断、数字或操作';

COMMENT ON COLUMN vi_issue_base.done_condition IS '完成条件：写清判定问题已解决所需的证据或交付结果';

COMMENT ON COLUMN vi_issue_base.status IS '状态：标记当前处理阶段，便于筛选未完成事项';

COMMENT ON COLUMN vi_issue_base.progress IS '进展：记录已完成的步骤、当前障碍或下一项工作';

COMMENT ON COLUMN vi_issue_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE TRIGGER vi_issue_base_touch BEFORE UPDATE ON vi_issue_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_change_log_base (
  id bigserial PRIMARY KEY,
  change_date date,
  title text,
  target text,
  old_value text,
  new_value text,
  reason text,
  basis text,
  verification text,
  company_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_change_log_base IS '变更日志：每次改假设或数据的记录。每次修改假设或数据：旧值、新值、理由、依据、验证。';

COMMENT ON COLUMN vi_change_log_base.change_date IS '日期：填写变更实际生效或被记录的日期';

COMMENT ON COLUMN vi_change_log_base.title IS '变更：简述本次研究、数据或估值设置发生的变化';

COMMENT ON COLUMN vi_change_log_base.target IS '对象：指出变更涉及的模型、参数、记录或功能';

COMMENT ON COLUMN vi_change_log_base.old_value IS '旧值：记下变更前的取值或做法，便于前后核对';

COMMENT ON COLUMN vi_change_log_base.new_value IS '新值：记下变更后的取值或做法，供复现当前结果';

COMMENT ON COLUMN vi_change_log_base.reason IS '理由：解释此次变更要解决的问题或改变判断的原因';

COMMENT ON COLUMN vi_change_log_base.basis IS '依据：写明支持变更的来源、数据或推导过程';

COMMENT ON COLUMN vi_change_log_base.verification IS '验证：记录怎么复核本次变更及结果是否符合预期';

COMMENT ON COLUMN vi_change_log_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE TRIGGER vi_change_log_base_touch BEFORE UPDATE ON vi_change_log_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_setting_base (
  id bigserial PRIMARY KEY,
  name text,
  hurdle double precision,
  note text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_setting_base IS '统一设置：全部公司共用的研究参数（只有一行）；被【三层价值·结果】引用。投资回报率要求（门槛）对五家公司一视同仁：三层估值、统一估值引擎、股息贴现都用它资本化收益、判断隐含回报够不够、算最高买入价。各公司不再单独设门槛。';

COMMENT ON COLUMN vi_setting_base.name IS '设置：固定填写全局，用来定位共享的估值设置';

COMMENT ON COLUMN vi_setting_base.hurdle IS '投资回报率要求（门槛）：设置各层估值共用的要求回报率，使用小数';

COMMENT ON COLUMN vi_setting_base.note IS '说明：为什么定这个数、什么时候改';

CREATE TRIGGER vi_setting_base_touch BEFORE UPDATE ON vi_setting_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_collector_base (
  id bigserial PRIMARY KEY,
  name text,
  url text,
  parser text,
  parser_param text,
  enabled boolean,
  max_lag_days integer,
  last_selfcheck timestamptz,
  selfcheck_result text,
  notes text,
  metric_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_collector_base IS '采集配置：自动采集从哪里取数、写进哪个指标；引用【指标】；被【原始采集记录】【质量自检】引用。自动采集的数据源：地址、解析器与参数、写入哪个指标。新增股票或水文站只需加一行配置。';

COMMENT ON COLUMN vi_collector_base.name IS '名称：用来源与标的区分各个采集任务，供运维识别';

COMMENT ON COLUMN vi_collector_base.url IS '采集地址：填写每次自动采集实际请求的来源地址';

COMMENT ON COLUMN vi_collector_base.parser IS '解析器：按响应格式选择行情、汇率、利率或水位解析器';

COMMENT ON COLUMN vi_collector_base.parser_param IS '解析参数：输入与解析器匹配的证券、汇率或站点参数';

COMMENT ON COLUMN vi_collector_base.enabled IS '启用：打开后参与自动及手动批量采集，停用则跳过';

COMMENT ON COLUMN vi_collector_base.max_lag_days IS '允许观察滞后（天）：设置观察日允许滞后的天数，供健康检查';

COMMENT ON COLUMN vi_collector_base.last_selfcheck IS '最近自检：保留上次批量自检写入时的时间戳';

COMMENT ON COLUMN vi_collector_base.selfcheck_result IS '自检结果：保留上次批量自检的结论和通知结果';

COMMENT ON COLUMN vi_collector_base.notes IS '说明：记录来源限制、维护要求或取数故障处理经验';

COMMENT ON COLUMN vi_collector_base.metric_id IS '写入指标：指定解析后的数值写入哪一个指标的观察序列';

CREATE TRIGGER vi_collector_base_touch BEFORE UPDATE ON vi_collector_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_collect_run_base (
  id bigserial PRIMARY KEY,
  label text,
  trigger_source text,
  status text,
  company_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_collect_run_base IS '采集运行：每次手动触发采集的记录和结果；被【原始采集记录】引用。每按一次“立即采集”新增一行，触发“④ 手动采集”工作流跑完 采集→入库→自检；有公司时只采这家公司和通用指标，结果按本次的原始记录自动统计。';

COMMENT ON COLUMN vi_collect_run_base.label IS '运行：标识同一轮批量采集，供运行列表快速查找';

COMMENT ON COLUMN vi_collect_run_base.trigger_source IS '发起方式：区分由用户手动发起还是由计划任务发起';

COMMENT ON COLUMN vi_collect_run_base.status IS '状态：记录本轮批量采集从排队到结束的处理阶段';

COMMENT ON COLUMN vi_collect_run_base.company_id IS '公司：限制为该公司使用的指标，留空时采集所有启用来源';

CREATE TRIGGER vi_collect_run_base_touch BEFORE UPDATE ON vi_collect_run_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

CREATE TABLE vi_raw_capture_base (
  id bigserial PRIMARY KEY,
  run_label text,
  collected_at timestamptz,
  status text,
  fetch_result text,
  raw_response text,
  collector_id bigint,
  run_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE vi_raw_capture_base IS '原始采集记录：每次采集拿到的原始响应；引用【采集配置】【采集运行】；被【数据】引用。每次采集保存完整原始响应；解析、校验、去重全部由 SQL 视图完成，可追溯。';

COMMENT ON COLUMN vi_raw_capture_base.run_label IS '运行标识：记录当次采集的来源和发起方式，兼容旧记录';

COMMENT ON COLUMN vi_raw_capture_base.collected_at IS '采集时间：记录请求取得响应的时间，用于回溯采集过程';

COMMENT ON COLUMN vi_raw_capture_base.status IS '处理状态：记录响应处理阶段和最终入库或跳过原因';

COMMENT ON COLUMN vi_raw_capture_base.fetch_result IS '抓取结果（原文）：采集工作流写入：HTTP 状态码，或连接错误原文';

COMMENT ON COLUMN vi_raw_capture_base.raw_response IS '原始响应：原样保留来源响应，供重新解析和核对取数';

COMMENT ON COLUMN vi_raw_capture_base.collector_id IS '采集配置：关联这次请求使用的采集地址及解析配置';

COMMENT ON COLUMN vi_raw_capture_base.run_id IS '采集运行：关联本条响应所属的那一轮批量采集';

CREATE TRIGGER vi_raw_capture_base_touch BEFORE UPDATE ON vi_raw_capture_base FOR EACH ROW EXECUTE FUNCTION vi_touch_updated_at();

ALTER TABLE vi_company_base ADD FOREIGN KEY (price_metric_id) REFERENCES vi_metric_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_company_base (price_metric_id);

ALTER TABLE vi_company_base ADD FOREIGN KEY (price_fx_metric_id) REFERENCES vi_metric_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_company_base (price_fx_metric_id);

ALTER TABLE vi_source_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_source_base (company_id);

ALTER TABLE vi_event_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_event_base (company_id);

ALTER TABLE vi_fact_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_fact_base (company_id);

ALTER TABLE vi_fact_base ADD FOREIGN KEY (event_id) REFERENCES vi_event_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_fact_base (event_id);

ALTER TABLE vi_fact_base ADD FOREIGN KEY (source_id) REFERENCES vi_source_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_fact_base (source_id);

ALTER TABLE vi_business_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_business_base (company_id);

ALTER TABLE vi_biz_model_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_biz_model_base (company_id);

ALTER TABLE vi_biz_model_base ADD FOREIGN KEY (business_id) REFERENCES vi_business_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_biz_model_base (business_id);

ALTER TABLE vi_value_chain_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_value_chain_base (company_id);

ALTER TABLE vi_entity_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_entity_base (company_id);

ALTER TABLE vi_moat_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_moat_base (company_id);

ALTER TABLE vi_governance_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_governance_base (company_id);

ALTER TABLE vi_risk_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_risk_base (company_id);

ALTER TABLE vi_judgment_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_judgment_base (company_id);

ALTER TABLE vi_fin_stmt_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_fin_stmt_base (company_id);

ALTER TABLE vi_fin_stmt_base ADD FOREIGN KEY (doc_id) REFERENCES vi_source_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_fin_stmt_base (doc_id);

ALTER TABLE vi_metric_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_metric_base (company_id);

ALTER TABLE vi_observation_base ADD FOREIGN KEY (metric_id) REFERENCES vi_metric_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_observation_base (metric_id);

ALTER TABLE vi_observation_base ADD FOREIGN KEY (doc_id) REFERENCES vi_source_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_observation_base (doc_id);

ALTER TABLE vi_observation_base ADD FOREIGN KEY (raw_capture_id) REFERENCES vi_raw_capture_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_observation_base (raw_capture_id);

ALTER TABLE vi_bs_item_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_bs_item_base (company_id);

ALTER TABLE vi_epv_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_epv_base (company_id);

ALTER TABLE vi_epv_base ADD FOREIGN KEY (business_id) REFERENCES vi_business_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_epv_base (business_id);

ALTER TABLE vi_growth_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_growth_base (company_id);

ALTER TABLE vi_growth_base ADD FOREIGN KEY (business_id) REFERENCES vi_business_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_growth_base (business_id);

ALTER TABLE vi_issue_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_issue_base (company_id);

ALTER TABLE vi_change_log_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_change_log_base (company_id);

ALTER TABLE vi_collector_base ADD FOREIGN KEY (metric_id) REFERENCES vi_metric_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_collector_base (metric_id);

ALTER TABLE vi_collect_run_base ADD FOREIGN KEY (company_id) REFERENCES vi_company_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_collect_run_base (company_id);

ALTER TABLE vi_raw_capture_base ADD FOREIGN KEY (collector_id) REFERENCES vi_collector_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_raw_capture_base (collector_id);

ALTER TABLE vi_raw_capture_base ADD FOREIGN KEY (run_id) REFERENCES vi_collect_run_base(id) ON DELETE SET NULL;

CREATE INDEX ON vi_raw_capture_base (run_id);

ALTER TABLE vi_company_base ADD CONSTRAINT vi_company_uniq UNIQUE (code);

ALTER TABLE vi_metric_base ADD CONSTRAINT vi_metric_uniq UNIQUE (code);

ALTER TABLE vi_setting_base ADD CONSTRAINT vi_setting_uniq UNIQUE (name);

ALTER TABLE vi_fin_stmt_base ADD CONSTRAINT vi_fin_stmt_uniq UNIQUE (company_id, stmt, period_end, item);

ALTER TABLE vi_event_base ADD CONSTRAINT vi_event_uniq UNIQUE (company_id, name);

ALTER TABLE vi_judgment_base ADD CONSTRAINT vi_judgment_uniq UNIQUE (company_id, code);

ALTER TABLE vi_business_base ADD CONSTRAINT vi_business_uniq UNIQUE (company_id, code);

ALTER TABLE vi_growth_base ADD CONSTRAINT vi_growth_uniq UNIQUE (business_id);

ALTER TABLE vi_biz_model_base ADD CONSTRAINT vi_biz_model_uniq UNIQUE NULLS NOT DISTINCT (company_id, business_id, code);

ALTER TABLE vi_entity_base ADD CONSTRAINT vi_entity_uniq UNIQUE NULLS NOT DISTINCT (company_id, business_id, value_chain_id, name);

ALTER TABLE vi_moat_base ADD CONSTRAINT vi_moat_uniq UNIQUE (company_id, code);

ALTER TABLE vi_governance_base ADD CONSTRAINT vi_governance_uniq UNIQUE (company_id, element);

ALTER TABLE vi_risk_base ADD CONSTRAINT vi_risk_uniq UNIQUE (company_id, code);

CREATE TABLE vi_lnk_company_macro_metrics (
  company_id bigint NOT NULL REFERENCES vi_company_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (company_id, metric_id)
);

COMMENT ON TABLE vi_lnk_company_macro_metrics IS '公司 ↔ 订阅的宏观数据（多对多）';

CREATE TABLE vi_lnk_biz_model_qual_basis (
  biz_model_id bigint NOT NULL REFERENCES vi_biz_model_base(id) ON DELETE CASCADE,
  fact_id bigint NOT NULL REFERENCES vi_fact_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (biz_model_id, fact_id)
);

COMMENT ON TABLE vi_lnk_biz_model_qual_basis IS '商业模式拆解 ↔ 定性依据（多对多）';

CREATE TABLE vi_lnk_biz_model_quant_basis (
  biz_model_id bigint NOT NULL REFERENCES vi_biz_model_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (biz_model_id, metric_id)
);

COMMENT ON TABLE vi_lnk_biz_model_quant_basis IS '商业模式拆解 ↔ 定量依据（多对多）';

CREATE TABLE vi_lnk_value_chain_qual_basis (
  value_chain_id bigint NOT NULL REFERENCES vi_value_chain_base(id) ON DELETE CASCADE,
  fact_id bigint NOT NULL REFERENCES vi_fact_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (value_chain_id, fact_id)
);

COMMENT ON TABLE vi_lnk_value_chain_qual_basis IS '纵向产业链 ↔ 定性依据（多对多）';

CREATE TABLE vi_lnk_value_chain_quant_basis (
  value_chain_id bigint NOT NULL REFERENCES vi_value_chain_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (value_chain_id, metric_id)
);

COMMENT ON TABLE vi_lnk_value_chain_quant_basis IS '纵向产业链 ↔ 定量依据（多对多）';

CREATE TABLE vi_lnk_entity_qual_basis (
  entity_id bigint NOT NULL REFERENCES vi_entity_base(id) ON DELETE CASCADE,
  fact_id bigint NOT NULL REFERENCES vi_fact_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (entity_id, fact_id)
);

COMMENT ON TABLE vi_lnk_entity_qual_basis IS '关键企业 ↔ 定性依据（多对多）';

CREATE TABLE vi_lnk_entity_quant_basis (
  entity_id bigint NOT NULL REFERENCES vi_entity_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (entity_id, metric_id)
);

COMMENT ON TABLE vi_lnk_entity_quant_basis IS '关键企业 ↔ 定量依据（多对多）';

CREATE TABLE vi_lnk_moat_qual_basis (
  moat_id bigint NOT NULL REFERENCES vi_moat_base(id) ON DELETE CASCADE,
  fact_id bigint NOT NULL REFERENCES vi_fact_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (moat_id, fact_id)
);

COMMENT ON TABLE vi_lnk_moat_qual_basis IS '竞争壁垒 ↔ 定性依据（多对多）';

CREATE TABLE vi_lnk_moat_quant_basis (
  moat_id bigint NOT NULL REFERENCES vi_moat_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (moat_id, metric_id)
);

COMMENT ON TABLE vi_lnk_moat_quant_basis IS '竞争壁垒 ↔ 定量依据（多对多）';

CREATE TABLE vi_lnk_moat_metrics (
  moat_id bigint NOT NULL REFERENCES vi_moat_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (moat_id, metric_id)
);

COMMENT ON TABLE vi_lnk_moat_metrics IS '竞争壁垒 ↔ 跟踪指标（多对多）';

CREATE TABLE vi_lnk_governance_qual_basis (
  governance_id bigint NOT NULL REFERENCES vi_governance_base(id) ON DELETE CASCADE,
  fact_id bigint NOT NULL REFERENCES vi_fact_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (governance_id, fact_id)
);

COMMENT ON TABLE vi_lnk_governance_qual_basis IS '治理与回报 ↔ 定性依据（多对多）';

CREATE TABLE vi_lnk_governance_quant_basis (
  governance_id bigint NOT NULL REFERENCES vi_governance_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (governance_id, metric_id)
);

COMMENT ON TABLE vi_lnk_governance_quant_basis IS '治理与回报 ↔ 定量依据（多对多）';

CREATE TABLE vi_lnk_risk_metrics (
  risk_id bigint NOT NULL REFERENCES vi_risk_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (risk_id, metric_id)
);

COMMENT ON TABLE vi_lnk_risk_metrics IS '风险分析 ↔ 预警指标（多对多）';

CREATE TABLE vi_lnk_risk_qual_basis (
  risk_id bigint NOT NULL REFERENCES vi_risk_base(id) ON DELETE CASCADE,
  fact_id bigint NOT NULL REFERENCES vi_fact_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (risk_id, fact_id)
);

COMMENT ON TABLE vi_lnk_risk_qual_basis IS '风险分析 ↔ 定性依据（多对多）';

CREATE TABLE vi_lnk_risk_quant_basis (
  risk_id bigint NOT NULL REFERENCES vi_risk_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (risk_id, metric_id)
);

COMMENT ON TABLE vi_lnk_risk_quant_basis IS '风险分析 ↔ 定量依据（多对多）';

CREATE TABLE vi_lnk_judgment_qual_basis (
  judgment_id bigint NOT NULL REFERENCES vi_judgment_base(id) ON DELETE CASCADE,
  fact_id bigint NOT NULL REFERENCES vi_fact_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (judgment_id, fact_id)
);

COMMENT ON TABLE vi_lnk_judgment_qual_basis IS '假设依据 ↔ 定性依据（多对多）';

CREATE TABLE vi_lnk_judgment_quant_basis (
  judgment_id bigint NOT NULL REFERENCES vi_judgment_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (judgment_id, metric_id)
);

COMMENT ON TABLE vi_lnk_judgment_quant_basis IS '假设依据 ↔ 定量依据（多对多）';

CREATE TABLE vi_lnk_judgment_moats (
  judgment_id bigint NOT NULL REFERENCES vi_judgment_base(id) ON DELETE CASCADE,
  moat_id bigint NOT NULL REFERENCES vi_moat_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (judgment_id, moat_id)
);

COMMENT ON TABLE vi_lnk_judgment_moats IS '假设依据 ↔ 依据壁垒（多对多）';

CREATE TABLE vi_lnk_judgment_risks (
  judgment_id bigint NOT NULL REFERENCES vi_judgment_base(id) ON DELETE CASCADE,
  risk_id bigint NOT NULL REFERENCES vi_risk_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (judgment_id, risk_id)
);

COMMENT ON TABLE vi_lnk_judgment_risks IS '假设依据 ↔ 相关风险（多对多）';

CREATE TABLE vi_lnk_judgment_metrics (
  judgment_id bigint NOT NULL REFERENCES vi_judgment_base(id) ON DELETE CASCADE,
  metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (judgment_id, metric_id)
);

COMMENT ON TABLE vi_lnk_judgment_metrics IS '假设依据 ↔ 跟踪指标（多对多）';

CREATE TABLE vi_lnk_bs_item_judgments (
  bs_item_id bigint NOT NULL REFERENCES vi_bs_item_base(id) ON DELETE CASCADE,
  judgment_id bigint NOT NULL REFERENCES vi_judgment_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (bs_item_id, judgment_id)
);

COMMENT ON TABLE vi_lnk_bs_item_judgments IS '资产负债重估 ↔ 假设依据（多对多）';

CREATE TABLE vi_lnk_epv_judgments (
  epv_id bigint NOT NULL REFERENCES vi_epv_base(id) ON DELETE CASCADE,
  judgment_id bigint NOT NULL REFERENCES vi_judgment_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (epv_id, judgment_id)
);

COMMENT ON TABLE vi_lnk_epv_judgments IS '调整后利润表 ↔ 假设依据（多对多）';

CREATE TABLE vi_lnk_growth_judgments (
  growth_id bigint NOT NULL REFERENCES vi_growth_base(id) ON DELETE CASCADE,
  judgment_id bigint NOT NULL REFERENCES vi_judgment_base(id) ON DELETE CASCADE,
  "createdAt" timestamptz NOT NULL DEFAULT now(),
  "updatedAt" timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (growth_id, judgment_id)
);

COMMENT ON TABLE vi_lnk_growth_judgments IS '增长 ↔ 假设依据（多对多）';

-- 业务身份的公司归属：商业模式拆解、调整后利润表、增长里的业务必须属于同一家公司。
CREATE OR REPLACE FUNCTION vi_business_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.business_id IS NOT NULL AND NOT EXISTS
     (SELECT 1 FROM vi_business_base WHERE id = NEW.business_id AND company_id = NEW.company_id) THEN
    RAISE EXCEPTION '业务必须属于当前公司';
  END IF;
  IF TG_TABLE_NAME IN ('vi_epv_base', 'vi_growth_base') AND NEW.business_id IS NULL THEN RAISE EXCEPTION '必须选业务'; END IF;
  RETURN NEW;
END $$;
-- 资产负债重估是全公司口径（不分业务）：只查类别与折价
CREATE OR REPLACE FUNCTION vi_bs_item_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.category IS NULL OR NEW.category NOT IN ('经营资产', '经营负债', '现金与投资', '参照估值', '有息负债', '其他索取权') THEN
    RAISE EXCEPTION '请填写有效的类别';
  END IF;
  IF NEW.haircut IS NOT NULL AND (NEW.haircut < 0 OR NEW.haircut > 1) THEN RAISE EXCEPTION '折价必须在 0 到 1 之间'; END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS vi_biz_model_business_scope ON vi_biz_model_base;
CREATE TRIGGER vi_biz_model_business_scope BEFORE INSERT OR UPDATE ON vi_biz_model_base
  FOR EACH ROW EXECUTE FUNCTION vi_business_scope_guard();
DROP TRIGGER IF EXISTS vi_bs_item_business_scope ON vi_bs_item_base;
DROP TRIGGER IF EXISTS vi_bs_item_check ON vi_bs_item_base;
CREATE TRIGGER vi_bs_item_check BEFORE INSERT OR UPDATE ON vi_bs_item_base
  FOR EACH ROW EXECUTE FUNCTION vi_bs_item_guard();
DROP TRIGGER IF EXISTS vi_epv_business_scope ON vi_epv_base;
CREATE TRIGGER vi_epv_business_scope BEFORE INSERT OR UPDATE ON vi_epv_base
  FOR EACH ROW EXECUTE FUNCTION vi_business_scope_guard();
DROP TRIGGER IF EXISTS vi_growth_business_scope ON vi_growth_base;
CREATE TRIGGER vi_growth_business_scope BEFORE INSERT OR UPDATE ON vi_growth_base
  FOR EACH ROW EXECUTE FUNCTION vi_business_scope_guard();

-- 业务一旦被引用，不允许改变其所属公司或删除。
CREATE OR REPLACE FUNCTION vi_business_owner_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' OR NEW.company_id IS DISTINCT FROM OLD.company_id THEN
    IF EXISTS (SELECT 1 FROM vi_biz_model_base WHERE business_id = OLD.id)
       OR EXISTS (SELECT 1 FROM vi_epv_base WHERE business_id = OLD.id)
       OR EXISTS (SELECT 1 FROM vi_growth_base WHERE business_id = OLD.id) THEN
      RAISE EXCEPTION '业务仍被商业模式或估值引用，请先处理关联记录';
    END IF;
  END IF;
  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS vi_business_owner ON vi_business_base;
CREATE TRIGGER vi_business_owner BEFORE UPDATE OR DELETE ON vi_business_base
  FOR EACH ROW EXECUTE FUNCTION vi_business_owner_guard();

-- 统一设置只有一行（“全局”），删不掉；空库建好就有默认门槛 6%
ALTER TABLE vi_setting_base DROP CONSTRAINT IF EXISTS vi_setting_single;
ALTER TABLE vi_setting_base ADD CONSTRAINT vi_setting_single CHECK (name = '全局');
INSERT INTO vi_setting_base (name, hurdle, note) VALUES ('全局', 0.06, '全部公司统一使用的投资回报率要求；在这里改，所有估值同时更新。')
ON CONFLICT (name) DO NOTHING;
CREATE OR REPLACE FUNCTION vi_setting_keep() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN RAISE EXCEPTION '统一设置不能删除：全部估值都读这里的门槛，改数值即可'; END $$;
DROP TRIGGER IF EXISTS vi_setting_keep ON vi_setting_base;
CREATE TRIGGER vi_setting_keep BEFORE DELETE ON vi_setting_base FOR EACH ROW EXECUTE FUNCTION vi_setting_keep();

CREATE UNIQUE INDEX IF NOT EXISTS vi_business_company_id_uidx ON vi_business_base (company_id, id);

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'vi_value_chain_business_company_fk') THEN
    ALTER TABLE vi_value_chain_base ADD CONSTRAINT vi_value_chain_business_company_fk
      FOREIGN KEY (company_id, business_id) REFERENCES vi_business_base (company_id, id);
    ALTER TABLE vi_value_chain_base ADD CONSTRAINT vi_value_chain_business_requires_company
      CHECK (business_id IS NULL OR company_id IS NOT NULL);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'vi_entity_business_company_fk') THEN
    ALTER TABLE vi_entity_base ADD CONSTRAINT vi_entity_business_company_fk
      FOREIGN KEY (company_id, business_id) REFERENCES vi_business_base (company_id, id);
    ALTER TABLE vi_entity_base ADD CONSTRAINT vi_entity_business_requires_company
      CHECK (business_id IS NULL OR company_id IS NOT NULL);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'vi_moat_business_company_fk') THEN
    ALTER TABLE vi_moat_base ADD CONSTRAINT vi_moat_business_company_fk
      FOREIGN KEY (company_id, business_id) REFERENCES vi_business_base (company_id, id);
    ALTER TABLE vi_moat_base ADD CONSTRAINT vi_moat_business_requires_company
      CHECK (business_id IS NULL OR company_id IS NOT NULL);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'vi_risk_business_company_fk') THEN
    ALTER TABLE vi_risk_base ADD CONSTRAINT vi_risk_business_company_fk
      FOREIGN KEY (company_id, business_id) REFERENCES vi_business_base (company_id, id);
    ALTER TABLE vi_risk_base ADD CONSTRAINT vi_risk_business_requires_company
      CHECK (business_id IS NULL OR company_id IS NOT NULL);
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS vi_value_chain_business_idx ON vi_value_chain_base (company_id, business_id);
CREATE INDEX IF NOT EXISTS vi_entity_business_idx ON vi_entity_base (company_id, business_id);

CREATE INDEX IF NOT EXISTS vi_moat_business_idx ON vi_moat_base (company_id, business_id);
CREATE INDEX IF NOT EXISTS vi_risk_business_idx ON vi_risk_base (company_id, business_id);

-- 竞争壁垒判定收敛为四档：强壁垒 / 窄壁垒 / 待验证 / 伪壁垒。
ALTER TABLE vi_moat_base DROP CONSTRAINT IF EXISTS vi_moat_verdict_check;
ALTER TABLE vi_moat_base ADD CONSTRAINT vi_moat_verdict_check
  CHECK (verdict IS NULL OR verdict IN ('强壁垒','窄壁垒','待验证','伪壁垒'));

CREATE UNIQUE INDEX IF NOT EXISTS vi_biz_model_element_uidx
  ON vi_biz_model_base (company_id, business_id, element) NULLS NOT DISTINCT;
ALTER TABLE vi_biz_model_base ADD CONSTRAINT vi_biz_model_element_check
  CHECK (element IS NOT NULL AND element IN ('产品价值','获客交付','盈利公式','成本结构','资本循环'));

-- 治理与资本配置是公司级（不按业务拆）：必须有公司，每家公司固定四项要素各一条。
ALTER TABLE vi_governance_base ALTER COLUMN company_id SET NOT NULL;
ALTER TABLE vi_governance_base DROP CONSTRAINT IF EXISTS vi_governance_element_check;
ALTER TABLE vi_governance_base ADD CONSTRAINT vi_governance_element_check
  CHECK (element IS NOT NULL AND element IN ('股权治理','管理激励','资本配置','披露财务'));
-- Both analysis maps belong to a business. The scoped self-FK also guards parent edits.
-- 「本环节」是交易链的中心锚点：每块业务最多一条，衔接节点恒为空。
ALTER TABLE vi_value_chain_base
  ALTER COLUMN company_id SET NOT NULL,
  ALTER COLUMN business_id SET NOT NULL,
  ALTER COLUMN position SET NOT NULL,
  ADD CONSTRAINT vi_value_chain_position_check
    CHECK (position IS NOT NULL AND position IN ('上游','本环节','下游','监管','互补方')),
  ADD CONSTRAINT vi_value_chain_trend_check CHECK (trend IS NULL OR trend IN ('向好','稳定','承压')),
  ADD CONSTRAINT vi_value_chain_no_self_parent CHECK (parent_id IS NULL OR parent_id <> id),
  ADD CONSTRAINT vi_value_chain_self_no_parent CHECK (position <> '本环节' OR parent_id IS NULL),
  ADD CONSTRAINT vi_value_chain_scope_id_uniq UNIQUE (company_id, business_id, id),
  ADD CONSTRAINT vi_value_chain_parent_fk FOREIGN KEY (company_id, business_id, parent_id)
    REFERENCES vi_value_chain_base (company_id, business_id, id) ON DELETE SET NULL (parent_id);
CREATE INDEX vi_value_chain_parent_idx ON vi_value_chain_base (parent_id);
CREATE UNIQUE INDEX vi_value_chain_one_self_per_business
  ON vi_value_chain_base (company_id, business_id) WHERE position = '本环节';

CREATE OR REPLACE FUNCTION vi_value_chain_parent_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  ancestor vi_value_chain_base%ROWTYPE;
  next_id bigint;
  visited bigint[] := ARRAY[NEW.id];
BEGIN
  IF NEW.name IS NULL OR btrim(NEW.name, E' \t\r\n　') = '' THEN
    RAISE EXCEPTION USING ERRCODE = '23502', MESSAGE = '产业链环节名称不能为空';
  END IF;
  IF btrim(NEW.key_scale, E' \t\r\n　') IN ('', '—', '-') THEN
    NEW.key_scale := NULL;
  END IF;
  IF btrim(NEW.participant, E' \t\r\n　') IN ('', '—', '-') THEN
    NEW.participant := NULL;
  END IF;
  -- 本环节自身就是交易链的中心锚点，没有更靠近公司的一环。
  IF NEW.position = '本环节' AND NEW.parent_id IS NOT NULL THEN
    RAISE EXCEPTION USING ERRCODE = '23514', MESSAGE = '本环节不能设置衔接节点';
  END IF;
  IF TG_OP = 'UPDATE' THEN
    IF ROW(NEW.company_id, NEW.business_id, NEW.position, NEW.parent_id)
       IS NOT DISTINCT FROM ROW(OLD.company_id, OLD.business_id, OLD.position, OLD.parent_id) THEN
      RETURN NEW;
    END IF;
    -- 关键企业的关系约束按环节方向判定，换方向会绕过 vi_entity_base 的跨表约束。
    IF (NEW.position = '本环节') IS DISTINCT FROM (OLD.position = '本环节') AND EXISTS (
      SELECT 1 FROM vi_entity_base WHERE value_chain_id = NEW.id
    ) THEN
      RAISE EXCEPTION USING ERRCODE = '23514', MESSAGE = '该环节已关联关键企业，不能在本环节与外部环节之间切换方向';
    END IF;
    IF NEW.position IS DISTINCT FROM OLD.position AND EXISTS (
      SELECT 1 FROM vi_value_chain_base
      WHERE parent_id = NEW.id AND position IN ('上游','下游') AND position <> NEW.position
    ) THEN
      RAISE EXCEPTION USING ERRCODE = '23514', MESSAGE = '产业链衔接节点与交易方向不一致';
    END IF;
  END IF;

  next_id := NEW.parent_id;
  WHILE next_id IS NOT NULL LOOP
    IF next_id = ANY(visited) THEN
      RAISE EXCEPTION USING ERRCODE = '23514', MESSAGE = '产业链衔接节点不能形成循环';
    END IF;
    -- Lock ancestors through commit so concurrent edge writes cannot create a cycle.
    SELECT * INTO ancestor FROM vi_value_chain_base WHERE id = next_id FOR NO KEY UPDATE;
    IF NOT FOUND OR ROW(ancestor.company_id, ancestor.business_id)
        IS DISTINCT FROM ROW(NEW.company_id, NEW.business_id) THEN
      RAISE EXCEPTION USING ERRCODE = '23503', MESSAGE = '产业链衔接节点必须属于同一公司与业务';
    END IF;
    IF next_id = NEW.parent_id AND NEW.position IN ('上游','下游') AND ancestor.position <> NEW.position THEN
      RAISE EXCEPTION USING ERRCODE = '23514', MESSAGE = '产业链衔接节点与交易方向不一致';
    END IF;
    visited := array_append(visited, next_id);
    next_id := ancestor.parent_id;
  END LOOP;
  RETURN NEW;
END $$;
CREATE TRIGGER vi_value_chain_parent_guard BEFORE INSERT OR UPDATE ON vi_value_chain_base
  FOR EACH ROW EXECUTE FUNCTION vi_value_chain_parent_guard();

-- 关键企业：环节写结构、企业写个体。必须挂在某个环节下；挂在「本环节」的企业填关系，外部环节留空。
ALTER TABLE vi_entity_base
  ALTER COLUMN company_id SET NOT NULL,
  ALTER COLUMN business_id SET NOT NULL,
  ALTER COLUMN value_chain_id SET NOT NULL;
ALTER TABLE vi_entity_base ADD CONSTRAINT vi_entity_relation_values_check
  CHECK (relation IS NULL OR relation IN ('直接竞争','替代品','潜在进入者','标杆对标'));
CREATE OR REPLACE FUNCTION vi_entity_relation_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  stage_position text;
BEGIN
  -- 环节为空或不属于本公司本业务：交给 NOT NULL 与复合外键报错。
  IF NEW.value_chain_id IS NULL THEN
    RETURN NEW;
  END IF;
  SELECT position INTO stage_position FROM vi_value_chain_base
  WHERE id = NEW.value_chain_id AND company_id = NEW.company_id AND business_id = NEW.business_id;
  IF NOT FOUND THEN
    RETURN NEW;
  END IF;
  IF stage_position = '本环节' AND NEW.relation IS NULL THEN
    RAISE EXCEPTION USING ERRCODE = '23514', MESSAGE = '本环节的关键企业必须填写关系';
  END IF;
  IF stage_position <> '本环节' AND NEW.relation IS NOT NULL THEN
    RAISE EXCEPTION USING ERRCODE = '23514', MESSAGE = '外部环节的关键企业不应填写横向关系';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER vi_entity_relation_scope_guard BEFORE INSERT OR UPDATE ON vi_entity_base
  FOR EACH ROW EXECUTE FUNCTION vi_entity_relation_scope_guard();
-- 仍挂有关键企业的环节不能删（RESTRICT）；复合外键同时挡住跨公司、跨业务挂载。
ALTER TABLE vi_entity_base ADD CONSTRAINT vi_entity_value_chain_fk
  FOREIGN KEY (company_id, business_id, value_chain_id)
  REFERENCES vi_value_chain_base (company_id, business_id, id) ON DELETE RESTRICT;
CREATE INDEX vi_entity_value_chain_idx ON vi_entity_base (value_chain_id);


ALTER TABLE vi_metric_base ADD CONSTRAINT vi_metric_source_required CHECK (nullif(btrim(source_name), '') IS NOT NULL);
CREATE INDEX IF NOT EXISTS vi_fin_stmt_item_idx ON vi_fin_stmt_base (company_id, item);
CREATE INDEX IF NOT EXISTS vi_observation_mbp_idx ON vi_observation_base (metric_id, basis, period);
CREATE INDEX IF NOT EXISTS vi_observation_mbd_idx ON vi_observation_base (metric_id, obs_date, basis);

-- 旧快照未记录币种和单位。普通金额沿用既有亿元口径；
-- 历史每股收益曾按金额缩放，须由源数值明确写入单位。
CREATE OR REPLACE FUNCTION vi_fin_stmt_fill_units() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.currency IS NULL THEN
    SELECT CASE currency WHEN '人民币' THEN 'CNY' WHEN '港元' THEN 'HKD' WHEN '美元' THEN 'USD'
                         ELSE currency END
      INTO NEW.currency FROM vi_company_base WHERE id = NEW.company_id;
  END IF;
  IF NEW.unit IS NULL AND NEW.item !~ '每股' THEN
    NEW.unit := '亿元';
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS vi_fin_stmt_fill_units ON vi_fin_stmt_base;
CREATE TRIGGER vi_fin_stmt_fill_units BEFORE INSERT OR UPDATE ON vi_fin_stmt_base
FOR EACH ROW EXECUTE FUNCTION vi_fin_stmt_fill_units();


COMMIT;
