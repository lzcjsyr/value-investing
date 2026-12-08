-- 自动生成：framework/gen_sql.py。界面视图与写入触发器（依赖 02_calc.sql）

BEGIN;

DROP VIEW IF EXISTS vi_company CASCADE;

CREATE VIEW vi_company AS
SELECT b.id,
       b.code,
       b.name,
       b.exchange,
       b.industry,
       b.currency,
       b.volume_label,
       b.volume_unit,
       b.price_label,
       b.price_unit,
       b.is_default,
       b.scope_breaks,
       b.pe_ttm,
       b.pb,
       b.pe_pb_date,
       b.shares,
       b.as_of,
       b.value_layer,
       b.layer_reason,
       b.av_basis,
       b.repro_cost,
       b.profile,
       b.notes,
       b.price_metric_id,
       b.price_fx_metric_id,
       c.latest_price,
       c.latest_price_date,
       c.latest_price_raw,
       c.latest_fx,
       c.macro_used,
       b.updated_at,
       b.capital_basis
FROM vi_company_base b LEFT JOIN vi_company_calc c ON c.id = b.id;

COMMENT ON VIEW vi_company IS '公司（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_company.code IS '证券代码：登记交易所后缀的证券标识，如 600900.SH';

COMMENT ON COLUMN vi_company.name IS '公司名称：用于公司导航、驾驶舱和估值结论的展示名称';

COMMENT ON COLUMN vi_company.exchange IS '交易所：登记公司所选证券代码对应的上市交易场所';

COMMENT ON COLUMN vi_company.industry IS '行业：标明主营业务归属，用于对比同业与经营环境';

COMMENT ON COLUMN vi_company.currency IS '记账币种：金额统一为该币种亿元';

COMMENT ON COLUMN vi_company.volume_label IS '业务量名称：收入驱动的“量”，如发电量、销量';

COMMENT ON COLUMN vi_company.volume_unit IS '业务量单位：注明经营量的计量单位，如亿千瓦时或万吨';

COMMENT ON COLUMN vi_company.price_label IS '单价名称：收入驱动的“价”，如综合电价';

COMMENT ON COLUMN vi_company.price_unit IS '单价单位：填单价的计量单位，确保乘业务量可得到收入';

COMMENT ON COLUMN vi_company.is_default IS '驾驶舱默认展示：旧驾驶舱默认标记，现由各公司独立入口展示';

COMMENT ON COLUMN vi_company.scope_breaks IS '口径变化年份：填并表或披露口径变更年份，这些年份跳过同比';

COMMENT ON COLUMN vi_company.pe_ttm IS '市盈率TTM：由行情工具同步市场滚动市盈率，供驾驶舱展示';

COMMENT ON COLUMN vi_company.pb IS '市净率：填与市盈率同交易日的市场口径最新值';

COMMENT ON COLUMN vi_company.pe_pb_date IS '市盈率/市净率日期：上面两个数对应的交易日';

COMMENT ON COLUMN vi_company.shares IS '股本（亿股）：填估值所用的普通股总数，单位为亿股';

COMMENT ON COLUMN vi_company.as_of IS '估值截至日：选取同日资产负债表，并作为估值滚算起点';

COMMENT ON COLUMN vi_company.value_layer IS '主估值层：决定以哪层得出每股价值和隐含回报结论';

COMMENT ON COLUMN vi_company.layer_reason IS '主估值层依据：交代为何以所选价值层作为估值结论';

COMMENT ON COLUMN vi_company.av_basis IS '资产价值口径：全公司首层在重估净资产、重建成本和不适用之间选择';

COMMENT ON COLUMN vi_company.capital_basis IS '估值口径：企业取息前利润并在桥里扣债，股权取息后并将债归经营';

COMMENT ON COLUMN vi_company.repro_cost IS '重建成本（亿元）：填当前重建同等竞争地位的成本，仅用于重建成本法';

COMMENT ON COLUMN vi_company.profile IS '公司简介：概述主营业务、关键产品和经营区域，供驾驶舱展示';

COMMENT ON COLUMN vi_company.notes IS '备注：记录公司层的研究口径、长期风险或背景补充';

COMMENT ON COLUMN vi_company.price_metric_id IS '股价指标：驾驶舱和估值结论读取的股价来自这个指标';

COMMENT ON COLUMN vi_company.price_fx_metric_id IS '股价汇率指标：股价异币时填一单位报价币兑记账币的指标，留空不折算';

COMMENT ON COLUMN vi_company.latest_price IS '最新股价（元）：驾驶舱和估值引用的最新有效股价，按记账币种展示';

COMMENT ON COLUMN vi_company.latest_price_date IS '最新股价日期：显示最新有效股价对应的实际交易日期';

COMMENT ON COLUMN vi_company.latest_price_raw IS '最新股价（原币）：显示股价指标的最新有效报价，保留原币种';

COMMENT ON COLUMN vi_company.latest_fx IS '折算汇率：取股价日或之前最近有效汇率，无需折算时为空';

COMMENT ON COLUMN vi_company.macro_used IS '用到的宏观数据：汇总股价、换汇及订阅使用的宏观指标';

CREATE OR REPLACE FUNCTION vi_company_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_company_base (code, name, exchange, industry, currency, volume_label, volume_unit, price_label, price_unit, is_default, scope_breaks, pe_ttm, pb, pe_pb_date, shares, as_of, value_layer, layer_reason, av_basis, capital_basis, repro_cost, profile, notes, price_metric_id, price_fx_metric_id) VALUES (NEW.code, NEW.name, NEW.exchange, NEW.industry, NEW.currency, NEW.volume_label, NEW.volume_unit, NEW.price_label, NEW.price_unit, NEW.is_default, NEW.scope_breaks, NEW.pe_ttm, NEW.pb, NEW.pe_pb_date, NEW.shares, NEW.as_of, NEW.value_layer, NEW.layer_reason, COALESCE(NEW.av_basis, '调整后净资产'), COALESCE(NEW.capital_basis, '企业'), NEW.repro_cost, NEW.profile, NEW.notes, NEW.price_metric_id, NEW.price_fx_metric_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_company_base SET code = NEW.code, name = NEW.name, exchange = NEW.exchange, industry = NEW.industry, currency = NEW.currency, volume_label = NEW.volume_label, volume_unit = NEW.volume_unit, price_label = NEW.price_label, price_unit = NEW.price_unit, is_default = NEW.is_default, scope_breaks = NEW.scope_breaks, pe_ttm = NEW.pe_ttm, pb = NEW.pb, pe_pb_date = NEW.pe_pb_date, shares = NEW.shares, as_of = NEW.as_of, value_layer = NEW.value_layer, layer_reason = NEW.layer_reason, av_basis = COALESCE(NEW.av_basis, '调整后净资产'), capital_basis = COALESCE(NEW.capital_basis, '企业'), repro_cost = NEW.repro_cost, profile = NEW.profile, notes = NEW.notes, price_metric_id = NEW.price_metric_id, price_fx_metric_id = NEW.price_fx_metric_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_company_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_company_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_company FOR EACH ROW EXECUTE FUNCTION vi_company_dml();

DROP VIEW IF EXISTS vi_source CASCADE;

CREATE VIEW vi_source AS
SELECT b.id,
       b.code,
       b.classification,
       b.title,
       b.publisher,
       b.publish_date,
       b.url,
       b.verify_status,
       b.summary,
       b.notes,
       b.company_id,
       b.updated_at
FROM vi_source_base b;

COMMENT ON VIEW vi_source IS '数据来源（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_source.code IS '编号：系统分配永久编号，如 01698.HK-S001 或 GLOBAL-S001';

COMMENT ON COLUMN vi_source.classification IS '分类：按资料用途选择一个分类';

COMMENT ON COLUMN vi_source.title IS '标题：使用原资料的可检索名称，便于识别具体版本';

COMMENT ON COLUMN vi_source.publisher IS '发布方：填写发布资料的机构或平台，用于定位原出处';

COMMENT ON COLUMN vi_source.publish_date IS '发布日期：记录资料首次公开或本次更新的实际日期';

COMMENT ON COLUMN vi_source.url IS '链接：填写可直达原资料、公告或数据入口的地址';

COMMENT ON COLUMN vi_source.verify_status IS '核验状态：标记原文是否已核对，供引用时判断可信程度';

COMMENT ON COLUMN vi_source.summary IS '内容摘要：概括资料覆盖的主题、报告期或关键内容';

COMMENT ON COLUMN vi_source.notes IS '备注：可记录口径说明、数据局限、采集渠道或其他补充备注';

COMMENT ON COLUMN vi_source.company_id IS '公司：留空表示通用来源（如方法论、宏观数据）';

CREATE OR REPLACE FUNCTION vi_source_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_source_base (code, classification, title, publisher, publish_date, url, verify_status, summary, notes, company_id) VALUES (NEW.code, NEW.classification, NEW.title, NEW.publisher, NEW.publish_date, NEW.url, NEW.verify_status, NEW.summary, NEW.notes, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_source_base SET code = NEW.code, classification = NEW.classification, title = NEW.title, publisher = NEW.publisher, publish_date = NEW.publish_date, url = NEW.url, verify_status = NEW.verify_status, summary = NEW.summary, notes = NEW.notes, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_source_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_source_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_source FOR EACH ROW EXECUTE FUNCTION vi_source_dml();

DROP VIEW IF EXISTS vi_event CASCADE;

CREATE VIEW vi_event AS
SELECT b.id,
       b.name,
       b.status,
       b.occurred_at,
       b.summary,
       b.company_id,
       c.fact_count,
       c.latest_as_of,
       b.updated_at
FROM vi_event_base b LEFT JOIN vi_event_calc c ON c.id = b.id;

COMMENT ON VIEW vi_event IS '事项（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_event.name IS '事项：短名称，不带数字，如“喜马拉雅收购”';

COMMENT ON COLUMN vi_event.status IS '跟踪状态：标记事项当前的跟踪阶段，便于筛选待跟进事项';

COMMENT ON COLUMN vi_event.occurred_at IS '发生时间：记录事件发生日或持续期间，如 2026 或 2018—2025';

COMMENT ON COLUMN vi_event.summary IS '简介：概括事项背景、关键条款和现状，细节写入各个侧面';

COMMENT ON COLUMN vi_event.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_event.fact_count IS '侧面数：挂在这个事项下的定性事实条数';

COMMENT ON COLUMN vi_event.latest_as_of IS '最近日期：各侧面截至日期的最大值';

CREATE OR REPLACE FUNCTION vi_event_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_event_base (name, status, occurred_at, summary, company_id) VALUES (NEW.name, NEW.status, NEW.occurred_at, NEW.summary, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_event_base SET name = NEW.name, status = NEW.status, occurred_at = NEW.occurred_at, summary = NEW.summary, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_event_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_event_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_event FOR EACH ROW EXECUTE FUNCTION vi_event_dml();

DROP VIEW IF EXISTS vi_fact CASCADE;

CREATE VIEW vi_fact AS
SELECT b.id,
       b.title,
       b.category,
       b.statement,
       b.occurred_at,
       b.verify_status,
       b.notes,
       b.code,
       b.company_id,
       b.event_id,
       b.source_id,
       b.updated_at
FROM vi_fact_base b;

COMMENT ON VIEW vi_fact IS '定性事实（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_fact.title IS '侧面：短名称，说明是事项的哪个侧面，如“交易对价与商誉”';

COMMENT ON COLUMN vi_fact.category IS '类别：标记事实涉及的内容类别，供底稿筛选';

COMMENT ON COLUMN vi_fact.statement IS '陈述：写清这个侧面发生了什么、关键数字与出处';

COMMENT ON COLUMN vi_fact.occurred_at IS '发生时间：支持精确日期（2026-05-18）、季度/半年/年（2026Q3、2025H1、2025）或跨年区间（2018—2025）';

COMMENT ON COLUMN vi_fact.verify_status IS '核验状态：标记陈述及出处是否核对，区分未核实的建议值';

COMMENT ON COLUMN vi_fact.notes IS '备注：补充核验经过、引用范围或陈述正文之外的局限';

COMMENT ON COLUMN vi_fact.code IS '编号：系统分配永久编号，如 01698.HK-F001，删除后不复用';

COMMENT ON COLUMN vi_fact.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_fact.event_id IS '所属事项：关联该事实所属事项，零散事实可留空';

COMMENT ON COLUMN vi_fact.source_id IS '数据来源：关联可核对该条陈述的原始资料或数据出处';

CREATE OR REPLACE FUNCTION vi_fact_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, code, company_id, event_id, source_id) VALUES (NEW.title, NEW.category, NEW.statement, NEW.occurred_at, NEW.verify_status, NEW.notes, NEW.code, NEW.company_id, NEW.event_id, NEW.source_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_fact_base SET title = NEW.title, category = NEW.category, statement = NEW.statement, occurred_at = NEW.occurred_at, verify_status = NEW.verify_status, notes = NEW.notes, code = NEW.code, company_id = NEW.company_id, event_id = NEW.event_id, source_id = NEW.source_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_fact_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_fact_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_fact FOR EACH ROW EXECUTE FUNCTION vi_fact_dml();

DROP VIEW IF EXISTS vi_business CASCADE;

CREATE VIEW vi_business AS
SELECT b.id,
       b.code,
       b.name,
       b.boundary,
       b.in_analysis,
       b.sort,
       b.company_id,
       b.updated_at
FROM vi_business_base b;

COMMENT ON VIEW vi_business IS '业务分部（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_business.code IS '业务编号：使用公司内稳定的短编号，供分析与估值引用';

COMMENT ON COLUMN vi_business.name IS '业务名称：使用能识别经营活动的名称，供切换器展示';

COMMENT ON COLUMN vi_business.boundary IS '业务边界：明确纳入及排除的产品、资产或经营活动';

COMMENT ON COLUMN vi_business.in_analysis IS '纳入独立分析：勾选后进入独立分析切换器，留作观察时关闭';

COMMENT ON COLUMN vi_business.sort IS '排序：控制业务在切换器和列表中的展示顺序';

COMMENT ON COLUMN vi_business.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE OR REPLACE FUNCTION vi_business_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_business_base (code, name, boundary, in_analysis, sort, company_id) VALUES (NEW.code, NEW.name, NEW.boundary, COALESCE(NEW.in_analysis, true), NEW.sort, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_business_base SET code = NEW.code, name = NEW.name, boundary = NEW.boundary, in_analysis = COALESCE(NEW.in_analysis, true), sort = NEW.sort, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_business_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_business_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_business FOR EACH ROW EXECUTE FUNCTION vi_business_dml();

DROP VIEW IF EXISTS vi_biz_model CASCADE;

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

COMMENT ON COLUMN vi_biz_model.code IS '编号：按画布要素的展示顺序使用 B1 到 B5';

COMMENT ON COLUMN vi_biz_model.element IS '要素：指定经营解释对应的画布要素，按 B1 到 B5 排列';

COMMENT ON COLUMN vi_biz_model.title IS '要点：提炼成画布列表可快速扫读的一句话结论';

COMMENT ON COLUMN vi_biz_model.content IS '说明：解释该要素的经营机制，并交代关键证据口径';

COMMENT ON COLUMN vi_biz_model.trend IS '经营跟踪重点：写经营口径和日常观察项，下行风险另记';

COMMENT ON COLUMN vi_biz_model.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_biz_model.business_id IS '所属业务：关联同公司业务，留空表示集团整体或共性';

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

CREATE TRIGGER vi_biz_model_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_biz_model FOR EACH ROW EXECUTE FUNCTION vi_biz_model_dml();

DROP VIEW IF EXISTS vi_value_chain CASCADE;

CREATE VIEW vi_value_chain AS
SELECT b.id,
       b.position,
       b.stage,
       b.participant,
       b.trend,
       b.profit_share,
       b.analysis,
       b.counter,
       b.company_id,
       b.updated_at,
       b.business_id,
       b.parent_id
FROM vi_value_chain_base b;

COMMENT ON VIEW vi_value_chain IS '纵向产业链（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_value_chain.position IS '方向：区分交易链、监管规则和互补生态';

COMMENT ON COLUMN vi_value_chain.stage IS '环节：用两至八字标记具体交易或影响环节';

COMMENT ON COLUMN vi_value_chain.participant IS '参与方：写明具体企业、机构或具有共同角色的参与方';

COMMENT ON COLUMN vi_value_chain.trend IS '变化方向：以公司为主语判断未来的影响方向';

COMMENT ON COLUMN vi_value_chain.profit_share IS '关键量级 / 占比：写明关键数字、单位及口径，缺失时留空';

COMMENT ON COLUMN vi_value_chain.analysis IS '交易与议价分析：解释交易结构、议价成因和对财报的传导';

COMMENT ON COLUMN vi_value_chain.counter IS '反面证据 / 反转条件：写明冲突证据或主判断容易失效的条件';

COMMENT ON COLUMN vi_value_chain.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_value_chain.business_id IS '所属业务：关联同公司的业务，供产业地图分业务展示';

COMMENT ON COLUMN vi_value_chain.parent_id IS '衔接节点：选择同业务更靠近公司的一环，留空直接连到公司';

CREATE OR REPLACE FUNCTION vi_value_chain_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_value_chain_base (position, stage, participant, trend, profit_share, analysis, counter, company_id, business_id, parent_id) VALUES (NEW.position, NEW.stage, NEW.participant, NEW.trend, NEW.profit_share, NEW.analysis, NEW.counter, NEW.company_id, NEW.business_id, NEW.parent_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_value_chain_base SET position = NEW.position, stage = NEW.stage, participant = NEW.participant, trend = NEW.trend, profit_share = NEW.profit_share, analysis = NEW.analysis, counter = NEW.counter, company_id = NEW.company_id, business_id = NEW.business_id, parent_id = NEW.parent_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_value_chain_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_value_chain_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_value_chain FOR EACH ROW EXECUTE FUNCTION vi_value_chain_dml();

DROP VIEW IF EXISTS vi_competitor CASCADE;

CREATE VIEW vi_competitor AS
SELECT b.id,
       b.name,
       b.ticker,
       b.relation,
       b.segment,
       b.key_metrics,
       b.as_of,
       b.strategy,
       b.vs_us,
       b.threat,
       b.trend,
       b.company_id,
       b.source_id,
       b.updated_at,
       b.business_id
FROM vi_competitor_base b;

COMMENT ON VIEW vi_competitor IS '竞争对手（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_competitor.name IS '名称：使用读者可识别的企业、品牌或竞品名称';

COMMENT ON COLUMN vi_competitor.ticker IS '证券代码：填写可定位上市对手的证券代码，未上市则留空';

COMMENT ON COLUMN vi_competitor.relation IS '关系：标杆对标涵盖境内外用于比较的企业，例如不同流域的水电公司';

COMMENT ON COLUMN vi_competitor.segment IS '竞争领域：注明比较涉及的产品、地理市场或客户群';

COMMENT ON COLUMN vi_competitor.key_metrics IS '核心对标指标：每行填写一项指标名与数值，保留单位及统计口径';

COMMENT ON COLUMN vi_competitor.as_of IS '截至：记录比较数据对应的日期，避免混用不同期次';

COMMENT ON COLUMN vi_competitor.strategy IS '打法：概括对手的商业打法、扩张方向或竞争动作';

COMMENT ON COLUMN vi_competitor.vs_us IS '相对本公司的强项与弱项：对照本公司写明对手在哪些能力上更强或更弱';

COMMENT ON COLUMN vi_competitor.threat IS '威胁程度：判断对手对本业务利润或客户的威胁程度';

COMMENT ON COLUMN vi_competitor.trend IS '势头：标记对手竞争势头和对本业务压力的变化';

COMMENT ON COLUMN vi_competitor.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_competitor.business_id IS '所属业务：关联公司内被比较的业务，供对手按业务分组';

COMMENT ON COLUMN vi_competitor.source_id IS '数据来源：关联可核对对手规模、价格或打法的资料';

CREATE OR REPLACE FUNCTION vi_competitor_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_competitor_base (name, ticker, relation, segment, key_metrics, as_of, strategy, vs_us, threat, trend, company_id, business_id, source_id) VALUES (NEW.name, NEW.ticker, NEW.relation, NEW.segment, NEW.key_metrics, NEW.as_of, NEW.strategy, NEW.vs_us, NEW.threat, NEW.trend, NEW.company_id, NEW.business_id, NEW.source_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_competitor_base SET name = NEW.name, ticker = NEW.ticker, relation = NEW.relation, segment = NEW.segment, key_metrics = NEW.key_metrics, as_of = NEW.as_of, strategy = NEW.strategy, vs_us = NEW.vs_us, threat = NEW.threat, trend = NEW.trend, company_id = NEW.company_id, business_id = NEW.business_id, source_id = NEW.source_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_competitor_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_competitor_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_competitor FOR EACH ROW EXECUTE FUNCTION vi_competitor_dml();

DROP VIEW IF EXISTS vi_moat CASCADE;

CREATE VIEW vi_moat AS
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

COMMENT ON COLUMN vi_moat.code IS '编号：使用稳定的公司内短编号，供估值依据引用，如 M1';

COMMENT ON COLUMN vi_moat.title IS '壁垒：用一句话点明公司优势及其依赖的经营能力';

COMMENT ON COLUMN vi_moat.moat_type IS '类型：选择支撑优势的机制类别，便于按类型比较';

COMMENT ON COLUMN vi_moat.verdict IS '判定：判断现有证据能否支持该优势形成真实壁垒';

COMMENT ON COLUMN vi_moat.strength IS '强度：评估壁垒现有的保护力度，供不同壁垒比较';

COMMENT ON COLUMN vi_moat.trend IS '趋势：标记壁垒正在增强、持平或被侵蚀的方向';

COMMENT ON COLUMN vi_moat.mechanism IS '机制：为什么能带来超额回报';

COMMENT ON COLUMN vi_moat.financial_link IS '财务体现：指明优势体现在哪项回报率、成本或现金流指标';

COMMENT ON COLUMN vi_moat.evidence IS '证据：归纳支持壁垒判断的关键事实与定量证据';

COMMENT ON COLUMN vi_moat.counter IS '反证：归纳反例和削弱判断的证据，供证伪核对';

COMMENT ON COLUMN vi_moat.replication IS '复制难度：竞争者复制需要多少时间、资本、组织能力和客户验证';

COMMENT ON COLUMN vi_moat.threats IS '削弱因素：新技术、监管、竞争者行为';

COMMENT ON COLUMN vi_moat.review_conditions IS '检验条件：下一步要核对的证据及改变壁垒判定的条件';

COMMENT ON COLUMN vi_moat.check_metric IS '自动检查·指标：选择用于阈值比较的历史年度指标，留空则跳过';

COMMENT ON COLUMN vi_moat.check_op IS '自动检查·条件：设置历史指标与阈值比较时所用的关系符号';

COMMENT ON COLUMN vi_moat.check_threshold IS '自动检查·阈值：填写触发检查的数值门槛，比率按小数填';

COMMENT ON COLUMN vi_moat.check_years IS '自动检查·连续年数：最近连续几年都满足条件才算触发';

COMMENT ON COLUMN vi_moat.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_moat.business_id IS '所属业务：关联同公司业务，留空表示集团级共性壁垒';

COMMENT ON COLUMN vi_moat.check_latest_year IS '最近年度：显示本项自动检查最近取到有效数据的年度';

COMMENT ON COLUMN vi_moat.check_latest_value IS '最近值：显示该年度参与阈值比较的历史指标值';

COMMENT ON COLUMN vi_moat.check_result IS '自动检查结果：汇总是否设置、数据是否足够及条件是否触发';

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

CREATE TRIGGER vi_moat_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_moat FOR EACH ROW EXECUTE FUNCTION vi_moat_dml();

DROP VIEW IF EXISTS vi_risk CASCADE;

CREATE VIEW vi_risk AS
SELECT b.id,
       b.code,
       b.title,
       b.category,
       b.mechanism,
       b.probability,
       b.impact,
       b.horizon,
       b.trend,
       b.impact_estimate,
       b.mitigants,
       b.treatment,
       b.early_warning,
       b.response,
       b.status,
       b.company_id,
       c.level,
       b.updated_at
FROM vi_risk_base b LEFT JOIN vi_risk_calc c ON c.id = b.id;

COMMENT ON VIEW vi_risk IS '风险分析（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_risk.code IS '编号：使用公司内稳定短编号，供判断与变更记录引用';

COMMENT ON COLUMN vi_risk.title IS '风险：用一句话写成可能发生且可验证的不利事件';

COMMENT ON COLUMN vi_risk.category IS '类别：按风险的主要来源分类，供风险矩阵和清单筛选';

COMMENT ON COLUMN vi_risk.mechanism IS '传导路径：从事件到收入、利润、现金、估值的路径';

COMMENT ON COLUMN vi_risk.probability IS '可能性：未来三年内发生的可能性';

COMMENT ON COLUMN vi_risk.impact IS '冲击：发生后对每股价值的冲击：高＝超过 20%，中＝5%—20%，低＝5% 以内';

COMMENT ON COLUMN vi_risk.horizon IS '时间窗口：指明风险主要在哪个时间段暴露或需要复核';

COMMENT ON COLUMN vi_risk.trend IS '趋势：标记该项风险较上次研究是在上升或下降';

COMMENT ON COLUMN vi_risk.impact_estimate IS '影响测算：能量化的写数：对利润、现金或每股价值的影响';

COMMENT ON COLUMN vi_risk.mitigants IS '缓冲因素：写明能降低损失程度或发生概率的缓冲因素';

COMMENT ON COLUMN vi_risk.treatment IS '估值处理：说明风险如何反映在估值中，未计入时交代原因';

COMMENT ON COLUMN vi_risk.early_warning IS '预警信号：写清预警指标或定性信号，以及何时视为触发';

COMMENT ON COLUMN vi_risk.response IS '触发后应对：说明触发后需复核的判断或估值参数';

COMMENT ON COLUMN vi_risk.status IS '状态：记录风险仍待观察、已经发生或已消退的阶段';

COMMENT ON COLUMN vi_risk.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_risk.level IS '风险等级：用发生可能性与价值冲击的等级乘积确定风险等级';

CREATE OR REPLACE FUNCTION vi_risk_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_risk_base (code, title, category, mechanism, probability, impact, horizon, trend, impact_estimate, mitigants, treatment, early_warning, response, status, company_id) VALUES (NEW.code, NEW.title, NEW.category, NEW.mechanism, NEW.probability, NEW.impact, NEW.horizon, NEW.trend, NEW.impact_estimate, NEW.mitigants, NEW.treatment, NEW.early_warning, NEW.response, NEW.status, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_risk_base SET code = NEW.code, title = NEW.title, category = NEW.category, mechanism = NEW.mechanism, probability = NEW.probability, impact = NEW.impact, horizon = NEW.horizon, trend = NEW.trend, impact_estimate = NEW.impact_estimate, mitigants = NEW.mitigants, treatment = NEW.treatment, early_warning = NEW.early_warning, response = NEW.response, status = NEW.status, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_risk_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_risk_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_risk FOR EACH ROW EXECUTE FUNCTION vi_risk_dml();

DROP VIEW IF EXISTS vi_fit_score CASCADE;

CREATE VIEW vi_fit_score AS
SELECT b.id,
       b.dimension,
       b.score,
       b.rationale,
       b.counter,
       b.sort,
       b.company_id,
       b.updated_at
FROM vi_fit_score_base b;

COMMENT ON VIEW vi_fit_score IS '价投适配度（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_fit_score.dimension IS '维度：选择本条评价对应的价值投资适配度维度';

COMMENT ON COLUMN vi_fit_score.score IS '评分（0—5）：按证据给当前维度打零至五分，汇入适配度总分';

COMMENT ON COLUMN vi_fit_score.rationale IS '理由与证据：说明为何给出当前分数，并列出主要支持证据';

COMMENT ON COLUMN vi_fit_score.counter IS '反证：记录限制得分或可能推翻当前评分的事实';

COMMENT ON COLUMN vi_fit_score.sort IS '排序：控制各适配维度在驾驶舱与列表中的次序';

COMMENT ON COLUMN vi_fit_score.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE OR REPLACE FUNCTION vi_fit_score_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_fit_score_base (dimension, score, rationale, counter, sort, company_id) VALUES (NEW.dimension, NEW.score, NEW.rationale, NEW.counter, NEW.sort, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_fit_score_base SET dimension = NEW.dimension, score = NEW.score, rationale = NEW.rationale, counter = NEW.counter, sort = NEW.sort, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_fit_score_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_fit_score_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_fit_score FOR EACH ROW EXECUTE FUNCTION vi_fit_score_dml();

DROP VIEW IF EXISTS vi_judgment CASCADE;

CREATE VIEW vi_judgment AS
SELECT b.id,
       b.code,
       b.title,
       b.fact_layer,
       b.judgment,
       b.transmission,
       b.parameter,
       b.change_threshold,
       b.no_change_condition,
       b.counter_evidence,
       b.status,
       b.company_id,
       b.updated_at
FROM vi_judgment_base b;

COMMENT ON VIEW vi_judgment IS '假设依据（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_judgment.code IS '编号：使用稳定的假设编号，供估值参数双向追溯';

COMMENT ON COLUMN vi_judgment.title IS '判断主题：点明本条判断影响哪个经营问题或估值假设';

COMMENT ON COLUMN vi_judgment.fact_layer IS '事实层：交代作出判断前需要核对的事实与数据';

COMMENT ON COLUMN vi_judgment.judgment IS '判断：写清从已有证据得出的判断及其适用范围';

COMMENT ON COLUMN vi_judgment.transmission IS '数学传导：参数变化如何传到利润、现金和估值';

COMMENT ON COLUMN vi_judgment.parameter IS '影响参数：指明本条判断具体作用到哪些估值输入';

COMMENT ON COLUMN vi_judgment.change_threshold IS '修改门槛：写出足以调整假设或参数的证据门槛';

COMMENT ON COLUMN vi_judgment.no_change_condition IS '不改模型的情况：列出即便条件变化也应暂时维持参数的情形';

COMMENT ON COLUMN vi_judgment.counter_evidence IS '反证或替代解释：记录与主判断不符的证据或可检验的解释';

COMMENT ON COLUMN vi_judgment.status IS '状态：标明判断从形成建议、采纳到失效的阶段';

COMMENT ON COLUMN vi_judgment.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE OR REPLACE FUNCTION vi_judgment_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_judgment_base (code, title, fact_layer, judgment, transmission, parameter, change_threshold, no_change_condition, counter_evidence, status, company_id) VALUES (NEW.code, NEW.title, NEW.fact_layer, NEW.judgment, NEW.transmission, NEW.parameter, NEW.change_threshold, NEW.no_change_condition, NEW.counter_evidence, NEW.status, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_judgment_base SET code = NEW.code, title = NEW.title, fact_layer = NEW.fact_layer, judgment = NEW.judgment, transmission = NEW.transmission, parameter = NEW.parameter, change_threshold = NEW.change_threshold, no_change_condition = NEW.no_change_condition, counter_evidence = NEW.counter_evidence, status = NEW.status, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_judgment_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_judgment_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_judgment FOR EACH ROW EXECUTE FUNCTION vi_judgment_dml();

DROP VIEW IF EXISTS vi_fin_stmt CASCADE;

CREATE VIEW vi_fin_stmt AS
SELECT b.id,
       b.period,
       b.period_end,
       b.stmt,
       b.item,
       b.seq,
       b.amount,
       b.currency,
       b.unit,
       b.notes,
       b.company_id,
       b.doc_id,
       b.updated_at
FROM vi_fin_stmt_base b;

COMMENT ON VIEW vi_fin_stmt IS '财务报表（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_fin_stmt.period IS '报告期：填写披露期间代码，如 2025Q3，Q4 对应年报';

COMMENT ON COLUMN vi_fin_stmt.period_end IS '期末日期：填原披露对应的报告期末日期，供跨表对齐';

COMMENT ON COLUMN vi_fin_stmt.stmt IS '报表：归入资产负债表、利润表或现金流量表';

COMMENT ON COLUMN vi_fin_stmt.item IS '科目：规范化后的报表科目名，用于跨期串联';

COMMENT ON COLUMN vi_fin_stmt.seq IS '行次：沿用原报表科目的行序，供明细按原顺序展示';

COMMENT ON COLUMN vi_fin_stmt.amount IS '数值：一般金额按亿元，每股数据按元/股';

COMMENT ON COLUMN vi_fin_stmt.currency IS '列报币种：填写原披露采用的币种代码，如 CNY 或 HKD';

COMMENT ON COLUMN vi_fin_stmt.unit IS '单位：注明原值的计量单位，如亿元或元每股，留空待核对';

COMMENT ON COLUMN vi_fin_stmt.notes IS '备注：记录科目更名、原文归并或分类调整的原因';

COMMENT ON COLUMN vi_fin_stmt.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_fin_stmt.doc_id IS '数据来源：关联本期报表原值对应的原始财务披露文件';

CREATE OR REPLACE FUNCTION vi_fin_stmt_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_fin_stmt_base (period, period_end, stmt, item, seq, amount, currency, unit, notes, company_id, doc_id) VALUES (NEW.period, NEW.period_end, NEW.stmt, NEW.item, NEW.seq, NEW.amount, NEW.currency, NEW.unit, NEW.notes, NEW.company_id, NEW.doc_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_fin_stmt_base SET period = NEW.period, period_end = NEW.period_end, stmt = NEW.stmt, item = NEW.item, seq = NEW.seq, amount = NEW.amount, currency = NEW.currency, unit = NEW.unit, notes = NEW.notes, company_id = NEW.company_id, doc_id = NEW.doc_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_fin_stmt_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_fin_stmt_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_fin_stmt FOR EACH ROW EXECUTE FUNCTION vi_fin_stmt_dml();

DROP VIEW IF EXISTS vi_metric CASCADE;

CREATE VIEW vi_metric AS
SELECT b.id,
       b.code,
       b.name,
       b.unit,
       b.category,
       b.source_kind,
       b.display_basis,
       b.formula,
       b.source_name,
       b.frequency,
       b.valid_min,
       b.valid_max,
       b.notes,
       b.company_id,
       c.obs_count,
       c.latest_value,
       c.latest_period,
       c.latest_date,
       c.trend,
       c.state,
       c.next_due,
       c.scope,
       c.used_by,
       c.used_by_codes,
       b.updated_at
FROM vi_metric_base b LEFT JOIN vi_metric_calc c ON c.id = b.id;

COMMENT ON VIEW vi_metric IS '指标（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_metric.code IS '指标代码：使用稳定的唯一代码，供图表与研究证据引用';

COMMENT ON COLUMN vi_metric.name IS '指标名称：使用图表和证据引用中可辨识的中文名称';

COMMENT ON COLUMN vi_metric.unit IS '单位：利率类直接存百分数值，如 1.65 表示 1.65%';

COMMENT ON COLUMN vi_metric.category IS '类别：区分宏观外部数据、经营驱动和财务结果';

COMMENT ON COLUMN vi_metric.source_kind IS '来源方式：报表计算＝按“报表公式”从三大报表实时算出，不在「数据」里存数';

COMMENT ON COLUMN vi_metric.display_basis IS '展示口径：决定最新值及趋势取哪种口径，逐期值按同类口径录入';

COMMENT ON COLUMN vi_metric.formula IS '报表公式：用规范报表科目写加减或比率公式，除号用÷';

COMMENT ON COLUMN vi_metric.source_name IS '取数说明：注明固定取数渠道或脚本，逐期出处另记';

COMMENT ON COLUMN vi_metric.frequency IS '频率：说明正常更新节奏，供采集与缺数提示判断';

COMMENT ON COLUMN vi_metric.valid_min IS '合理下限：超出范围的观察标记为无效，不参与计算';

COMMENT ON COLUMN vi_metric.valid_max IS '合理上限：高于此值的观察视为无效，排除在计算之外';

COMMENT ON COLUMN vi_metric.notes IS '说明：补充口径、计算或定义沿革，保留报表公式之外的信息';

COMMENT ON COLUMN vi_metric.company_id IS '所属公司：留空＝宏观数据：不属于任何公司，各公司按需使用';

COMMENT ON COLUMN vi_metric.obs_count IS '数据条数：存的数加上报表算出的数，各口径合计';

COMMENT ON COLUMN vi_metric.latest_value IS '最新值：按展示口径选取最新一期的有效指标值';

COMMENT ON COLUMN vi_metric.latest_period IS '最新统计时间：显示选中最新值对应的报告期或统计期';

COMMENT ON COLUMN vi_metric.latest_date IS '最新对应日期：显示选中最新值对应的观察日或期末日';

COMMENT ON COLUMN vi_metric.trend IS '趋势：返回按展示口径选取的最近十二期时序值';

COMMENT ON COLUMN vi_metric.state IS '状态：根据数据时效判断是否到期仍未更新';

COMMENT ON COLUMN vi_metric.next_due IS '下次应更新：依据指标频率推算下一次应取得数据的日期';

COMMENT ON COLUMN vi_metric.scope IS '归属：按所属公司是否为空区分公司指标和宏观指标';

COMMENT ON COLUMN vi_metric.used_by IS '使用公司：列出使用此指标的公司与具体引用用途';

COMMENT ON COLUMN vi_metric.used_by_codes IS '使用公司代码：汇总使用该指标的公司代码，用于范围筛选';

CREATE OR REPLACE FUNCTION vi_metric_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, formula, source_name, frequency, valid_min, valid_max, notes, company_id) VALUES (NEW.code, NEW.name, NEW.unit, NEW.category, COALESCE(NEW.source_kind, '自动采集'), COALESCE(NEW.display_basis, '时点'), NEW.formula, NEW.source_name, NEW.frequency, NEW.valid_min, NEW.valid_max, NEW.notes, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_metric_base SET code = NEW.code, name = NEW.name, unit = NEW.unit, category = NEW.category, source_kind = COALESCE(NEW.source_kind, '自动采集'), display_basis = COALESCE(NEW.display_basis, '时点'), formula = NEW.formula, source_name = NEW.source_name, frequency = NEW.frequency, valid_min = NEW.valid_min, valid_max = NEW.valid_max, notes = NEW.notes, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_metric_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_metric_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_metric FOR EACH ROW EXECUTE FUNCTION vi_metric_dml();

DROP VIEW IF EXISTS vi_observation CASCADE;

CREATE VIEW vi_observation AS
SELECT b.id,
       b.obs_date,
       b.period,
       b.basis,
       b.value,
       b.summary,
       b.metric_id,
       b.doc_id,
       b.raw_capture_id,
       c.unit,
       c.source_kind,
       c.is_current,
       c.is_valid,
       b.updated_at
FROM vi_observation_base b LEFT JOIN vi_observation_calc c ON c.id = b.id;

COMMENT ON VIEW vi_observation IS '数据（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_observation.obs_date IS '对应日期：时期数据填期末日，时点数据填实际观察日';

COMMENT ON COLUMN vi_observation.period IS '统计时间：填写期间代码供分组，如 2026Q2，日度值可留空';

COMMENT ON COLUMN vi_observation.basis IS '口径：标记本期值的覆盖范围，时点数据使用时点口径';

COMMENT ON COLUMN vi_observation.value IS '数值：填该日期或期间的原始数值，单位沿用指标定义';

COMMENT ON COLUMN vi_observation.summary IS '说明：可记录单期数据的口径、来源细节或补充备注';

COMMENT ON COLUMN vi_observation.metric_id IS '指标：关联定义本条数据的指标，复用其名称与单位';

COMMENT ON COLUMN vi_observation.doc_id IS '数据来源：公司披露和历史补数关联数据来源';

COMMENT ON COLUMN vi_observation.raw_capture_id IS '原始采集记录：自动采集写入的观察会关联原始响应（采集时间见原始采集记录）';

COMMENT ON COLUMN vi_observation.unit IS '单位：继承所关联指标的单位，使逐期数据可比';

COMMENT ON COLUMN vi_observation.source_kind IS '来源方式：继承所关联指标的取数方式，便于区分数据来源';

COMMENT ON COLUMN vi_observation.is_current IS '当前版本：标记同指标同日期最后一次采集形成的版本';

COMMENT ON COLUMN vi_observation.is_valid IS '有效：有数值且在指标合理范围内';

CREATE OR REPLACE FUNCTION vi_observation_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_observation_base (obs_date, period, basis, value, summary, metric_id, doc_id, raw_capture_id) VALUES (NEW.obs_date, NEW.period, COALESCE(NEW.basis, '时点'), NEW.value, NEW.summary, NEW.metric_id, NEW.doc_id, NEW.raw_capture_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_observation_base SET obs_date = NEW.obs_date, period = NEW.period, basis = COALESCE(NEW.basis, '时点'), value = NEW.value, summary = NEW.summary, metric_id = NEW.metric_id, doc_id = NEW.doc_id, raw_capture_id = NEW.raw_capture_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_observation_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_observation_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_observation FOR EACH ROW EXECUTE FUNCTION vi_observation_dml();

DROP VIEW IF EXISTS vi_bs_item CASCADE;

CREATE VIEW vi_bs_item AS
SELECT b.id,
       b.category,
       b.line_item,
       b.name,
       b.haircut,
       b.adjustment,
       b.basis,
       b.sort,
       b.company_id,
       c.as_of,
       c.book,
       c.revalued,
       c.book_signed,
       c.value_signed,
       c.role,
       b.updated_at
FROM vi_bs_item_base b LEFT JOIN vi_bs_item_calc c ON c.id = b.id;

COMMENT ON VIEW vi_bs_item IS '资产负债重估（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_bs_item.category IS '类别：决定项目在经营资本或资产负债桥的位置与计入方向';

COMMENT ON COLUMN vi_bs_item.line_item IS '报表科目：填写资产负债表科目全名，留空为报表外研究项目';

COMMENT ON COLUMN vi_bs_item.name IS '项目：填写页面展示的项目名称，留空时沿用报表科目';

COMMENT ON COLUMN vi_bs_item.haircut IS '折价：按账面额扣除的比例，不计入的资产填百分之百';

COMMENT ON COLUMN vi_bs_item.adjustment IS '调整额（亿元）：折价后再加减的金额，负债行填正数表示负债增加';

COMMENT ON COLUMN vi_bs_item.basis IS '依据：交代资产归类、估值处理与入账金额的推导';

COMMENT ON COLUMN vi_bs_item.sort IS '排序：控制资产重估和资产负债桥中各项目的展示次序';

COMMENT ON COLUMN vi_bs_item.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_bs_item.as_of IS '截至日：引用公司估值截至日，用于匹配报表余额';

COMMENT ON COLUMN vi_bs_item.book IS '账面金额（亿元）：取截至日的报表余额，研究项目按零起算';

COMMENT ON COLUMN vi_bs_item.revalued IS '重估金额（亿元）：在账面金额扣除折价后，加上项目调整金额';

COMMENT ON COLUMN vi_bs_item.book_signed IS '账面计入值（亿元）：按项目类别确定方向后的账面计入金额';

COMMENT ON COLUMN vi_bs_item.value_signed IS '重估计入值（亿元）：按项目类别确定方向后的重估计入金额';

COMMENT ON COLUMN vi_bs_item.role IS '用途：经营资本（经营资产、经营负债）或资产负债桥';

CREATE OR REPLACE FUNCTION vi_bs_item_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_bs_item_base (category, line_item, name, haircut, adjustment, basis, sort, company_id) VALUES (NEW.category, NEW.line_item, NEW.name, NEW.haircut, NEW.adjustment, NEW.basis, NEW.sort, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_bs_item_base SET category = NEW.category, line_item = NEW.line_item, name = NEW.name, haircut = NEW.haircut, adjustment = NEW.adjustment, basis = NEW.basis, sort = NEW.sort, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_bs_item_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_bs_item_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_bs_item FOR EACH ROW EXECUTE FUNCTION vi_bs_item_dml();

DROP VIEW IF EXISTS vi_epv CASCADE;

CREATE VIEW vi_epv AS
SELECT b.id,
       b.sort,
       b.name,
       b.section,
       b.direction,
       b.formula,
       b.method,
       b.value,
       b.from_year,
       b.to_year,
       b.note,
       b.company_id,
       b.business_id,
       c.history,
       c.normalized,
       c.ratio,
       b.updated_at
FROM vi_epv_base b LEFT JOIN vi_epv_calc c ON c.id = b.id;

COMMENT ON VIEW vi_epv IS '调整后利润表（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_epv.sort IS '排序：控制利润表分段内的项目排序与界面阅读顺序';

COMMENT ON COLUMN vi_epv.name IS '项目：使用可辨识的收入、成本、税费或调整项目名称';

COMMENT ON COLUMN vi_epv.section IS '段落：决定本行进入利润表的计算段落或仅供对照';

COMMENT ON COLUMN vi_epv.direction IS '方向：税前调整、税后调整用：加回还是扣除';

COMMENT ON COLUMN vi_epv.formula IS '报表公式：按规范报表科目写历史取数式，同名时加报表前缀';

COMMENT ON COLUMN vi_epv.method IS '取值方式：选择金额、收入比例或历史期数等正常化取值方式';

COMMENT ON COLUMN vi_epv.value IS '数值：金额（亿元）或比例、比率（小数）';

COMMENT ON COLUMN vi_epv.from_year IS '起始年：选定纳入历史平均计算的首个财务年度';

COMMENT ON COLUMN vi_epv.to_year IS '结束年：选定纳入历史平均计算的末个财务年度';

COMMENT ON COLUMN vi_epv.note IS '说明：补充取值口径、历史代表性或正常化调整依据';

COMMENT ON COLUMN vi_epv.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_epv.business_id IS '业务：对应独立估值业务，决定本行计入哪张调整后利润表';

COMMENT ON COLUMN vi_epv.history IS '历年数：返回报表公式的历年数及最近四个季度累计值';

COMMENT ON COLUMN vi_epv.normalized IS '正常化值（亿元）：所得税、少数股东为按比率算出的金额';

COMMENT ON COLUMN vi_epv.ratio IS '占正常化收入：计算该行正常化金额所占正常化收入的比例';

CREATE OR REPLACE FUNCTION vi_epv_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_epv_base (sort, name, section, direction, formula, method, value, from_year, to_year, note, company_id, business_id) VALUES (NEW.sort, NEW.name, NEW.section, NEW.direction, NEW.formula, NEW.method, NEW.value, NEW.from_year, NEW.to_year, NEW.note, NEW.company_id, NEW.business_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_epv_base SET sort = NEW.sort, name = NEW.name, section = NEW.section, direction = NEW.direction, formula = NEW.formula, method = NEW.method, value = NEW.value, from_year = NEW.from_year, to_year = NEW.to_year, note = NEW.note, company_id = NEW.company_id, business_id = NEW.business_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_epv_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_epv_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_epv FOR EACH ROW EXECUTE FUNCTION vi_epv_dml();

DROP VIEW IF EXISTS vi_growth CASCADE;

CREATE VIEW vi_growth AS
SELECT b.id,
       b.growth,
       b.ronic,
       b.adv_years,
       b.note,
       b.revenue_plan,
       b.company_id,
       b.business_id,
       b.updated_at
FROM vi_growth_base b;

COMMENT ON VIEW vi_growth IS '增长（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_growth.growth IS '增长率：填写竞争优势期内采用的年增长率，使用小数';

COMMENT ON COLUMN vi_growth.ronic IS '新增投资回报率：填为增长新投入资本的税后回报率，增长非零时必填';

COMMENT ON COLUMN vi_growth.adv_years IS '优势年限：填超额回报维持年数，留空时永续增长须低于门槛';

COMMENT ON COLUMN vi_growth.note IS '说明：写明增长假设成立所需条件及尚待跟踪的变量';

COMMENT ON COLUMN vi_growth.revenue_plan IS '分项收入预测：各收入行的两段增速与集团预测参数（JSON）';

COMMENT ON COLUMN vi_growth.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_growth.business_id IS '业务：对应使用这组增长假设的独立估值业务';

CREATE OR REPLACE FUNCTION vi_growth_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_growth_base (growth, ronic, adv_years, note, revenue_plan, company_id, business_id) VALUES (NEW.growth, NEW.ronic, NEW.adv_years, NEW.note, NEW.revenue_plan, NEW.company_id, NEW.business_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_growth_base SET growth = NEW.growth, ronic = NEW.ronic, adv_years = NEW.adv_years, note = NEW.note, revenue_plan = NEW.revenue_plan, company_id = NEW.company_id, business_id = NEW.business_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_growth_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_growth_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_growth FOR EACH ROW EXECUTE FUNCTION vi_growth_dml();

DROP VIEW IF EXISTS vi_issue CASCADE;

CREATE VIEW vi_issue AS
SELECT b.id,
       b.code,
       b.title,
       b.severity,
       b.impact,
       b.done_condition,
       b.status,
       b.progress,
       b.company_id,
       b.updated_at
FROM vi_issue_base b;

COMMENT ON VIEW vi_issue IS '待办清单（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_issue.code IS '编号：使用公司内稳定的事项编号，供复核与变更记录引用';

COMMENT ON COLUMN vi_issue.title IS '待办：写成要做的一件事或要补的一个缺口，不写成对公司的判断';

COMMENT ON COLUMN vi_issue.severity IS '级别：区分影响估值结论、局部数字、策略和取数的优先级';

COMMENT ON COLUMN vi_issue.impact IS '影响范围：交代未解决时会影响哪些判断、数字或操作';

COMMENT ON COLUMN vi_issue.done_condition IS '完成条件：写清判定问题已解决所需的证据或交付结果';

COMMENT ON COLUMN vi_issue.status IS '状态：标记当前处理阶段，便于筛选未完成事项';

COMMENT ON COLUMN vi_issue.progress IS '进展：记录已完成的步骤、当前障碍或下一项工作';

COMMENT ON COLUMN vi_issue.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE OR REPLACE FUNCTION vi_issue_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_issue_base (code, title, severity, impact, done_condition, status, progress, company_id) VALUES (NEW.code, NEW.title, NEW.severity, NEW.impact, NEW.done_condition, NEW.status, NEW.progress, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_issue_base SET code = NEW.code, title = NEW.title, severity = NEW.severity, impact = NEW.impact, done_condition = NEW.done_condition, status = NEW.status, progress = NEW.progress, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_issue_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_issue_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_issue FOR EACH ROW EXECUTE FUNCTION vi_issue_dml();

DROP VIEW IF EXISTS vi_change_log CASCADE;

CREATE VIEW vi_change_log AS
SELECT b.id,
       b.change_date,
       b.title,
       b.target,
       b.old_value,
       b.new_value,
       b.reason,
       b.basis,
       b.verification,
       b.company_id,
       b.updated_at
FROM vi_change_log_base b;

COMMENT ON VIEW vi_change_log IS '变更日志（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_change_log.change_date IS '日期：填写变更实际生效或被记录的日期';

COMMENT ON COLUMN vi_change_log.title IS '变更：简述本次研究、数据或估值设置发生的变化';

COMMENT ON COLUMN vi_change_log.target IS '对象：指出变更涉及的模型、参数、记录或功能';

COMMENT ON COLUMN vi_change_log.old_value IS '旧值：记下变更前的取值或做法，便于前后核对';

COMMENT ON COLUMN vi_change_log.new_value IS '新值：记下变更后的取值或做法，供复现当前结果';

COMMENT ON COLUMN vi_change_log.reason IS '理由：解释此次变更要解决的问题或改变判断的原因';

COMMENT ON COLUMN vi_change_log.basis IS '依据：写明支持变更的来源、数据或推导过程';

COMMENT ON COLUMN vi_change_log.verification IS '验证：记录怎么复核本次变更及结果是否符合预期';

COMMENT ON COLUMN vi_change_log.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

CREATE OR REPLACE FUNCTION vi_change_log_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id) VALUES (NEW.change_date, NEW.title, NEW.target, NEW.old_value, NEW.new_value, NEW.reason, NEW.basis, NEW.verification, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_change_log_base SET change_date = NEW.change_date, title = NEW.title, target = NEW.target, old_value = NEW.old_value, new_value = NEW.new_value, reason = NEW.reason, basis = NEW.basis, verification = NEW.verification, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_change_log_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_change_log_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_change_log FOR EACH ROW EXECUTE FUNCTION vi_change_log_dml();

DROP VIEW IF EXISTS vi_setting CASCADE;

CREATE VIEW vi_setting AS
SELECT b.id,
       b.name,
       b.hurdle,
       b.note,
       b.updated_at
FROM vi_setting_base b;

COMMENT ON VIEW vi_setting IS '统一设置（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_setting.name IS '设置：固定填写全局，用来定位共享的估值设置';

COMMENT ON COLUMN vi_setting.hurdle IS '投资回报率要求（门槛）：设置各层估值共用的要求回报率，使用小数';

COMMENT ON COLUMN vi_setting.note IS '说明：为什么定这个数、什么时候改';

CREATE OR REPLACE FUNCTION vi_setting_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_setting_base (name, hurdle, note) VALUES (NEW.name, NEW.hurdle, NEW.note) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_setting_base SET name = NEW.name, hurdle = NEW.hurdle, note = NEW.note WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_setting_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_setting_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_setting FOR EACH ROW EXECUTE FUNCTION vi_setting_dml();

DROP VIEW IF EXISTS vi_collector CASCADE;

CREATE VIEW vi_collector AS
SELECT b.id,
       b.name,
       b.url,
       b.parser,
       b.parser_param,
       b.enabled,
       b.max_lag_days,
       b.last_selfcheck,
       b.selfcheck_result,
       b.notes,
       b.metric_id,
       c.last_collected,
       c.last_obs_date,
       c.last_result,
       c.health,
       c.needs_alert,
       b.updated_at
FROM vi_collector_base b LEFT JOIN vi_collector_calc c ON c.id = b.id;

COMMENT ON VIEW vi_collector IS '采集配置（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_collector.name IS '名称：用来源与标的区分各个采集任务，供运维识别';

COMMENT ON COLUMN vi_collector.url IS '采集地址：填写每次自动采集实际请求的来源地址';

COMMENT ON COLUMN vi_collector.parser IS '解析器：按响应格式选择行情、汇率、利率或水位解析器';

COMMENT ON COLUMN vi_collector.parser_param IS '解析参数：输入与解析器匹配的证券、汇率或站点参数';

COMMENT ON COLUMN vi_collector.enabled IS '启用：打开后参与自动及手动批量采集，停用则跳过';

COMMENT ON COLUMN vi_collector.max_lag_days IS '允许观察滞后（天）：设置观察日允许滞后的天数，供健康检查';

COMMENT ON COLUMN vi_collector.last_selfcheck IS '最近自检：保留上次批量自检写入时的时间戳';

COMMENT ON COLUMN vi_collector.selfcheck_result IS '自检结果：保留上次批量自检的结论和通知结果';

COMMENT ON COLUMN vi_collector.notes IS '说明：记录来源限制、维护要求或取数故障处理经验';

COMMENT ON COLUMN vi_collector.metric_id IS '写入指标：指定解析后的数值写入哪一个指标的观察序列';

COMMENT ON COLUMN vi_collector.last_collected IS '最近采集：从原始采集记录取最近一次请求的时间';

COMMENT ON COLUMN vi_collector.last_obs_date IS '最近观察日：从目标指标的观察序列取最新有效日期';

COMMENT ON COLUMN vi_collector.last_result IS '最近运行结果：从原始采集记录取最近一次请求的处理结果';

COMMENT ON COLUMN vi_collector.health IS '健康状态：按采集结果及观察时效汇总当前运行状况';

COMMENT ON COLUMN vi_collector.needs_alert IS '需要处理：标记仍启用且当前健康检查出现异常的任务';

CREATE OR REPLACE FUNCTION vi_collector_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_collector_base (name, url, parser, parser_param, enabled, max_lag_days, last_selfcheck, selfcheck_result, notes, metric_id) VALUES (NEW.name, NEW.url, NEW.parser, NEW.parser_param, NEW.enabled, NEW.max_lag_days, NEW.last_selfcheck, NEW.selfcheck_result, NEW.notes, NEW.metric_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_collector_base SET name = NEW.name, url = NEW.url, parser = NEW.parser, parser_param = NEW.parser_param, enabled = NEW.enabled, max_lag_days = NEW.max_lag_days, last_selfcheck = NEW.last_selfcheck, selfcheck_result = NEW.selfcheck_result, notes = NEW.notes, metric_id = NEW.metric_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_collector_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_collector_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_collector FOR EACH ROW EXECUTE FUNCTION vi_collector_dml();

DROP VIEW IF EXISTS vi_collect_run CASCADE;

CREATE VIEW vi_collect_run AS
SELECT b.id,
       b.label,
       b.trigger_source,
       b.status,
       b.company_id,
       c.requested_at,
       c.finished_at,
       c.seconds,
       c.raw_count,
       c.ingested,
       c.duplicates,
       c.fetch_failed,
       c.invalid,
       c.summary,
       b.updated_at
FROM vi_collect_run_base b LEFT JOIN vi_collect_run_calc c ON c.id = b.id;

COMMENT ON VIEW vi_collect_run IS '采集运行（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_collect_run.label IS '运行：标识同一轮批量采集，供运行列表快速查找';

COMMENT ON COLUMN vi_collect_run.trigger_source IS '发起方式：区分由用户手动发起还是由计划任务发起';

COMMENT ON COLUMN vi_collect_run.status IS '状态：记录本轮批量采集从排队到结束的处理阶段';

COMMENT ON COLUMN vi_collect_run.company_id IS '公司：限制为该公司使用的指标，留空时采集所有启用来源';

COMMENT ON COLUMN vi_collect_run.requested_at IS '发起时间：以批量运行记录的创建时间作为请求时间';

COMMENT ON COLUMN vi_collect_run.finished_at IS '结束时间：显示批量运行完成的时间，未完成时留空';

COMMENT ON COLUMN vi_collect_run.seconds IS '用时（秒）：统计从发起到完成所耗秒数，未完成时为空';

COMMENT ON COLUMN vi_collect_run.raw_count IS '数据源数：统计本轮生成的原始采集记录数量';

COMMENT ON COLUMN vi_collect_run.ingested IS '新入库：统计本轮通过校验后写入逐期数据的记录数';

COMMENT ON COLUMN vi_collect_run.duplicates IS '重复未入库：已有同一天、同一数值的观察';

COMMENT ON COLUMN vi_collect_run.fetch_failed IS '抓取失败：连不上网站：网络、代理或网站拒绝';

COMMENT ON COLUMN vi_collect_run.invalid IS '校验失败：统计本轮因解析异常或数值超限未入库的记录';

COMMENT ON COLUMN vi_collect_run.summary IS '结果：概括本轮入库、重复和失败情况，或提示运行进度';

CREATE OR REPLACE FUNCTION vi_collect_run_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_collect_run_base (label, trigger_source, status, company_id) VALUES (NEW.label, NEW.trigger_source, NEW.status, NEW.company_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_collect_run_base SET label = NEW.label, trigger_source = NEW.trigger_source, status = NEW.status, company_id = NEW.company_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_collect_run_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_collect_run_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_collect_run FOR EACH ROW EXECUTE FUNCTION vi_collect_run_dml();

DROP VIEW IF EXISTS vi_raw_capture CASCADE;

CREATE VIEW vi_raw_capture AS
SELECT b.id,
       b.run_label,
       b.collected_at,
       b.status,
       b.fetch_result,
       b.raw_response,
       b.collector_id,
       b.run_id,
       c.fetch_ok,
       c.fetch_note,
       c.parsed_date,
       c.parsed_value,
       c.is_valid,
       c.already_exists,
       c.decision,
       b.updated_at
FROM vi_raw_capture_base b LEFT JOIN vi_raw_capture_calc c ON c.id = b.id;

COMMENT ON VIEW vi_raw_capture IS '原始采集记录（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_raw_capture.run_label IS '运行标识：记录当次采集的来源和发起方式，兼容旧记录';

COMMENT ON COLUMN vi_raw_capture.collected_at IS '采集时间：记录请求取得响应的时间，用于回溯采集过程';

COMMENT ON COLUMN vi_raw_capture.status IS '处理状态：记录响应处理阶段和最终入库或跳过原因';

COMMENT ON COLUMN vi_raw_capture.fetch_result IS '抓取结果（原文）：采集工作流写入：HTTP 状态码，或连接错误原文';

COMMENT ON COLUMN vi_raw_capture.raw_response IS '原始响应：原样保留来源响应，供重新解析和核对取数';

COMMENT ON COLUMN vi_raw_capture.collector_id IS '采集配置：关联这次请求使用的采集地址及解析配置';

COMMENT ON COLUMN vi_raw_capture.run_id IS '采集运行：关联本条响应所属的那一轮批量采集';

COMMENT ON COLUMN vi_raw_capture.fetch_ok IS '抓取成功：以成功响应且内容非空判定抓取有效';

COMMENT ON COLUMN vi_raw_capture.fetch_note IS '抓取情况：概括响应状态及失败原因，供排查取数问题';

COMMENT ON COLUMN vi_raw_capture.parsed_date IS '解析日期：从响应中提取候选观察日，供校验与入库';

COMMENT ON COLUMN vi_raw_capture.parsed_value IS '解析数值：从响应中提取候选指标值，供校验与入库';

COMMENT ON COLUMN vi_raw_capture.is_valid IS '校验通过：日期在采集日前 0—7 天，数值在指标合理范围内';

COMMENT ON COLUMN vi_raw_capture.already_exists IS '已有相同观察：判断同指标同日期且同数值的观察是否存在';

COMMENT ON COLUMN vi_raw_capture.decision IS '入库判断：汇总抓取、校验和去重结果，确定是否可入库';

CREATE OR REPLACE FUNCTION vi_raw_capture_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_raw_capture_base (run_label, collected_at, status, fetch_result, raw_response, collector_id, run_id) VALUES (NEW.run_label, NEW.collected_at, NEW.status, NEW.fetch_result, NEW.raw_response, NEW.collector_id, NEW.run_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_raw_capture_base SET run_label = NEW.run_label, collected_at = NEW.collected_at, status = NEW.status, fetch_result = NEW.fetch_result, raw_response = NEW.raw_response, collector_id = NEW.collector_id, run_id = NEW.run_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_raw_capture_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_raw_capture_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_raw_capture FOR EACH ROW EXECUTE FUNCTION vi_raw_capture_dml();

COMMIT;
