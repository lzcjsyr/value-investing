-- Run with psql after nocobase/backup.sh. Archival, conversion and DDL are atomic.
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;
SET LOCAL extra_float_digits = 3;

-- Block concurrent edits to the records and evidence included in the snapshot.
LOCK TABLE vi_value_chain_base, vi_competitor_base, vi_lnk_value_chain_facts, vi_lnk_competitor_facts
  IN ACCESS EXCLUSIVE MODE;
SELECT EXISTS (
  SELECT 1 FROM pg_attribute
  WHERE attrelid = 'vi_value_chain_base'::regclass AND attname = 'code' AND NOT attisdropped
) AS migrate_industry_competition \gset
\if :migrate_industry_competition
LOCK TABLE vi_lnk_value_chain_basis_metrics IN ACCESS EXCLUSIVE MODE;

CREATE TABLE IF NOT EXISTS vi_analysis_legacy_archive (
  collection text NOT NULL,
  record_id bigint NOT NULL,
  snapshot jsonb NOT NULL,
  PRIMARY KEY (collection, record_id)
);

INSERT INTO vi_analysis_legacy_archive (collection, record_id, snapshot)
SELECT 'vi_value_chain_before_20261208', v.id, to_jsonb(v) || jsonb_build_object(
  'facts', ARRAY(SELECT f.fact_id FROM vi_lnk_value_chain_facts f WHERE f.value_chain_id = v.id ORDER BY f.fact_id),
  'basis_metrics', ARRAY(SELECT m.metric_id FROM vi_lnk_value_chain_basis_metrics m WHERE m.value_chain_id = v.id ORDER BY m.metric_id),
  'fact_links', COALESCE((SELECT jsonb_agg(to_jsonb(f) ORDER BY f.fact_id)
    FROM vi_lnk_value_chain_facts f WHERE f.value_chain_id = v.id), '[]'::jsonb),
  'basis_metric_links', COALESCE((SELECT jsonb_agg(to_jsonb(m) ORDER BY m.metric_id)
    FROM vi_lnk_value_chain_basis_metrics m WHERE m.value_chain_id = v.id), '[]'::jsonb))
FROM vi_value_chain_base v;

INSERT INTO vi_analysis_legacy_archive (collection, record_id, snapshot)
SELECT 'vi_competitor_before_20261208', v.id, to_jsonb(v) || jsonb_build_object(
  'facts', ARRAY(SELECT f.fact_id FROM vi_lnk_competitor_facts f WHERE f.competitor_id = v.id ORDER BY f.fact_id),
  'fact_links', COALESCE((SELECT jsonb_agg(to_jsonb(f) ORDER BY f.fact_id)
    FROM vi_lnk_competitor_facts f WHERE f.competitor_id = v.id), '[]'::jsonb))
FROM vi_competitor_base v;

ALTER TABLE vi_value_chain_base ADD COLUMN stage text, ADD COLUMN parent_id bigint,
  DROP CONSTRAINT vi_value_chain_position_check;
ALTER TABLE vi_competitor_base ADD COLUMN key_metrics text;

CREATE TEMP TABLE industry_node_review (
  company text, business text, code text, position text, stage text,
  trend text, parent_code text, effect text, PRIMARY KEY (company, business, code)
) ON COMMIT DROP;
INSERT INTO industry_node_review VALUES
  -- 002078.SZ: reviewed direction from the company perspective.
  ('002078.SZ', 'B1', 'V2', '上游', '商品木浆', '稳定', NULL, NULL),
  ('002078.SZ', 'B1', 'V3', '上游', '林地木片', '向好', 'V2', NULL),
  ('002078.SZ', 'B1', 'V4', '上游', '再生纤维', '稳定', NULL, NULL),
  ('002078.SZ', 'B1', 'V5', '上游', '能源化工', '稳定', NULL, NULL),
  ('002078.SZ', 'B1', 'V6', '下游', '包装纸', '稳定', NULL, NULL),
  ('002078.SZ', 'B1', 'V7', '下游', '文化纸', '承压', NULL, NULL),
  ('002078.SZ', 'B1', 'V8', '下游', '浆品客户', '稳定', NULL, NULL),
  ('002078.SZ', 'B1', 'V12', '监管', '碳排与税制', '稳定', NULL, NULL),
  -- 01698.HK: reviewed direction from the company perspective.
  ('01698.HK', 'B1', 'V2', '上游', '版权授权', '承压', NULL, NULL),
  ('01698.HK', 'B1', 'V3', '下游', '付费会员', '承压', NULL, NULL),
  ('01698.HK', 'B1', 'V4', '下游', '广告投放', '承压', NULL, NULL),
  ('01698.HK', 'B1', 'V5', '上游', '流量与发现渠道', '承压', NULL, NULL),
  ('01698.HK', 'B1', 'V6', '上游', '流量与发现渠道', '稳定', NULL, NULL),
  ('01698.HK', 'B1', 'V10', '互补方', '演出与票务', '向好', NULL, NULL),
  ('01698.HK', 'B1', 'V11', '监管', '版权与合规', '承压', NULL, NULL),
  -- 01810.HK: reviewed direction from the company perspective.
  ('01810.HK', 'E1', 'V2', '上游', '存储芯片', '承压', NULL, NULL),
  ('01810.HK', 'E1', 'V3', '上游', '手机处理器', '稳定', NULL, NULL),
  ('01810.HK', 'S4', 'V4', '上游', '动力电池', '向好', NULL, NULL),
  ('01810.HK', 'E1', 'V5', '下游', '渠道与交付', '稳定', NULL, NULL),
  ('01810.HK', 'E1', 'V6', '下游', '终端消费者', '承压', 'V5', NULL),
  ('01810.HK', 'E1', 'V7', '互补方', '应用与广告', '稳定', NULL, NULL),
  ('01810.HK', 'E1', 'V11', '监管', '补贴与合规', '稳定', NULL, NULL),
  ('01810.HK', 'S4', 'V13', '下游', '购车用户', '稳定', 'V14', '中性'),
  ('01810.HK', 'S4', 'V14', '下游', '渠道与交付', '稳定', NULL, '有利'),
  ('01810.HK', 'S4', 'V15', '监管', '购置税与智驾', '承压', NULL, '中性'),
  -- 600900.SH: reviewed direction from the company perspective.
  ('600900.SH', 'B1', 'V2', '上游', '来水与调度', '稳定', NULL, NULL),
  ('600900.SH', 'B1', 'V3', '上游', '设备与工程', '稳定', NULL, NULL),
  ('600900.SH', 'B1', 'V4', '下游', '电网购电', '稳定', NULL, NULL),
  ('600900.SH', 'B1', 'V5', '下游', '受电市场', '承压', 'V4', NULL),
  ('600900.SH', 'B1', 'V9', '监管', '电价与税费', '稳定', NULL, NULL),
  ('600900.SH', 'B1', 'V10', '互补方', '抽蓄与外送', '向好', NULL, NULL),
  -- 601668.SH: reviewed direction from the company perspective.
  ('601668.SH', 'B1', 'V2', '上游', '分包与劳务', '稳定', NULL, NULL),
  ('601668.SH', 'B1', 'V3', '上游', '建材与构件', '稳定', NULL, NULL),
  ('601668.SH', 'B1', 'V4', '下游', '政企工程', '稳定', NULL, NULL),
  ('601668.SH', 'B1', 'V5', '下游', '住宅总包', '承压', NULL, NULL),
  ('601668.SH', 'B1', 'V6', '下游', '产业工程', '向好', NULL, NULL),
  ('601668.SH', 'B1', 'V7', '下游', '商品住宅', '承压', NULL, NULL),
  ('601668.SH', 'B1', 'V11', '监管', '考核与化债', '向好', NULL, NULL);

CREATE TEMP VIEW industry_node_mapping AS
SELECT v.id, r.position, r.stage, r.trend, r.effect, r.parent_code, parent.id AS parent_id
FROM vi_value_chain_base v
JOIN vi_company_base c ON c.id = v.company_id
JOIN vi_business_base b ON b.id = v.business_id AND b.company_id = v.company_id
JOIN industry_node_review r ON (r.company, r.business, r.code) = (c.code, b.code, v.code)
LEFT JOIN vi_value_chain_base parent
  ON (parent.company_id, parent.business_id, parent.code) = (v.company_id, v.business_id, r.parent_code);

DO $$
DECLARE unreviewed text;
BEGIN
  SELECT string_agg(concat_ws('/', c.code, b.code, v.code, v.participant), '；' ORDER BY v.id) INTO unreviewed
  FROM vi_value_chain_base v
  LEFT JOIN vi_company_base c ON c.id = v.company_id
  LEFT JOIN vi_business_base b ON b.id = v.business_id
  LEFT JOIN industry_node_mapping m ON m.id = v.id
  WHERE m.id IS NULL OR (m.parent_code IS NOT NULL AND m.parent_id IS NULL);
  IF unreviewed IS NOT NULL THEN
    RAISE EXCEPTION '请先校准这些产业链节点及其衔接关系：%', unreviewed;
  END IF;
END $$;

UPDATE vi_value_chain_base v
SET position = m.position, stage = m.stage, parent_id = m.parent_id,
    effect = coalesce(m.effect, v.effect), trend = m.trend,
    profit_share = CASE WHEN btrim(v.profit_share, E' \t\r\n　') IN ('', '—', '-') THEN NULL ELSE v.profit_share END,
    analysis = CASE
      WHEN nullif(btrim(v.role), '') IS NOT NULL AND strpos(concat_ws(' ', v.participant, v.analysis), btrim(v.role)) = 0
      THEN concat_ws(E'。\n\n', '交易或作用：' || btrim(v.role), nullif(v.analysis, ''))
      ELSE v.analysis
    END
FROM industry_node_mapping m WHERE m.id = v.id;
DROP VIEW industry_node_mapping;

UPDATE vi_competitor_base p
SET key_metrics = nullif(concat_ws(E'\n',
  CASE WHEN p.scale_value IS NOT NULL THEN coalesce(nullif(btrim(p.scale_label), ''), '规模') || '：'
       || trim_scale(p.scale_value::text::numeric)::text
       || CASE WHEN p.scale_unit = '%' THEN '%' WHEN nullif(btrim(p.scale_unit), '') IS NOT NULL THEN ' ' || p.scale_unit ELSE '' END
       WHEN nullif(btrim(p.scale_label), '') IS NOT NULL THEN '规模口径：' || p.scale_label END,
  CASE WHEN p.scale_value IS NULL AND nullif(btrim(p.scale_unit), '') IS NOT NULL THEN '规模单位：' || p.scale_unit END,
  CASE WHEN p.paying_rate IS NOT NULL THEN (CASE WHEN c.code = '01810.HK' THEN '市占率：' ELSE '付费率：' END)
       || trim_scale(p.paying_rate::text::numeric * 100)::text || '%' END,
  '价格：' || nullif(btrim(p.price_point), ''),
  '毛利率：' || trim_scale(p.gross_margin::text::numeric * 100)::text || '%',
  '增速：' || trim_scale(p.growth::text::numeric * 100)::text || '%'), '')
FROM vi_company_base c WHERE c.id = p.company_id;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM vi_competitor_base p WHERE p.key_metrics IS NULL
      AND NOT (nullif(btrim(p.scale_label), '') IS NULL AND p.scale_value IS NULL
        AND nullif(btrim(p.scale_unit), '') IS NULL AND p.paying_rate IS NULL
        AND nullif(btrim(p.price_point), '') IS NULL AND p.gross_margin IS NULL AND p.growth IS NULL)
  ) THEN RAISE EXCEPTION '核心对标指标迁移遗漏了有值的记录'; END IF;
END $$;

-- Retain the existing owner and explicit grants for both API views.
CREATE TEMP TABLE industry_view_access ON COMMIT DROP AS
SELECT relname, relowner, relacl FROM pg_class
WHERE oid IN ('vi_value_chain'::regclass, 'vi_competitor'::regclass);

-- Use RESTRICT (the default) so dependencies cannot be silently removed.
DROP VIEW vi_value_chain, vi_competitor;
DROP TABLE vi_lnk_value_chain_basis_metrics;
ALTER TABLE vi_value_chain_base DROP CONSTRAINT vi_value_chain_uniq,
  DROP COLUMN code, DROP COLUMN role, DROP COLUMN power, DROP COLUMN source_id;
ALTER TABLE vi_competitor_base DROP COLUMN scale_label, DROP COLUMN scale_value, DROP COLUMN scale_unit,
  DROP COLUMN paying_rate, DROP COLUMN price_point, DROP COLUMN gross_margin, DROP COLUMN growth;

-- Both analysis maps belong to a business. The scoped self-FK also guards parent edits.
ALTER TABLE vi_value_chain_base
  ALTER COLUMN company_id SET NOT NULL,
  ALTER COLUMN business_id SET NOT NULL,
  ALTER COLUMN position SET NOT NULL,
  ALTER COLUMN participant SET NOT NULL,
  ADD CONSTRAINT vi_value_chain_position_check
    CHECK (position IS NOT NULL AND position IN ('上游','下游','监管','互补方')),
  ADD CONSTRAINT vi_value_chain_effect_check CHECK (effect IS NULL OR effect IN ('有利','中性','不利')),
  ADD CONSTRAINT vi_value_chain_trend_check CHECK (trend IS NULL OR trend IN ('向好','稳定','承压')),
  ADD CONSTRAINT vi_value_chain_no_self_parent CHECK (parent_id IS NULL OR parent_id <> id),
  ADD CONSTRAINT vi_value_chain_scope_id_uniq UNIQUE (company_id, business_id, id),
  ADD CONSTRAINT vi_value_chain_parent_fk FOREIGN KEY (company_id, business_id, parent_id)
    REFERENCES vi_value_chain_base (company_id, business_id, id) ON DELETE SET NULL (parent_id);
CREATE INDEX vi_value_chain_parent_idx ON vi_value_chain_base (parent_id);

CREATE OR REPLACE FUNCTION vi_value_chain_parent_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  ancestor vi_value_chain_base%ROWTYPE;
  next_id bigint;
  visited bigint[] := ARRAY[NEW.id];
BEGIN
  IF btrim(NEW.profit_share, E' \t\r\n　') IN ('', '—', '-') THEN
    NEW.profit_share := NULL;
  END IF;
  IF TG_OP = 'UPDATE' THEN
    IF ROW(NEW.company_id, NEW.business_id, NEW.position, NEW.parent_id)
       IS NOT DISTINCT FROM ROW(OLD.company_id, OLD.business_id, OLD.position, OLD.parent_id) THEN
      RETURN NEW;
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

ALTER TABLE vi_competitor_base
  ALTER COLUMN company_id SET NOT NULL,
  ALTER COLUMN business_id SET NOT NULL,
  ALTER COLUMN relation SET NOT NULL,
  ALTER COLUMN name SET NOT NULL;

-- Validate the migrated edges through the same trigger used for subsequent writes.
-- Before attaching the trigger, graph constraints validate the FK and enum values.
DO $$
BEGIN
  IF EXISTS (
    WITH RECURSIVE walk(start_id, next_id, seen, cycle) AS (
      SELECT id, parent_id, ARRAY[id], false FROM vi_value_chain_base WHERE parent_id IS NOT NULL
      UNION ALL
      SELECT w.start_id, v.parent_id, w.seen || v.id, v.id = ANY(w.seen)
      FROM walk w JOIN vi_value_chain_base v ON v.id = w.next_id WHERE NOT w.cycle
    )
    SELECT 1 FROM walk WHERE cycle
  ) OR EXISTS (
    SELECT 1 FROM vi_value_chain_base child JOIN vi_value_chain_base p ON p.id = child.parent_id
    WHERE child.position IN ('上游','下游') AND child.position <> p.position
  ) THEN
    RAISE EXCEPTION '存量产业链衔接关系存在循环或交易方向不一致';
  END IF;
END $$;

COMMENT ON TABLE vi_value_chain_base IS '纵向产业链：沿交易链与外生力量追踪外部议价及利润分配；引用【定性事实】【业务分部】。上游、下游以衔接节点连到公司；监管与互补方可挂在受影响的节点。区分直接交易、间接瓶颈和对公司的变化方向。';
COMMENT ON COLUMN vi_value_chain_base.position IS '方向：区分交易链、监管规则和互补生态';
COMMENT ON COLUMN vi_value_chain_base.stage IS '环节：用两至八字标记具体交易或影响环节';
COMMENT ON COLUMN vi_value_chain_base.participant IS '参与方：写明具体企业、机构或具有共同角色的参与方';
COMMENT ON COLUMN vi_value_chain_base.effect IS '对公司影响：判断该方对公司经营结果有利与否';
COMMENT ON COLUMN vi_value_chain_base.trend IS '变化方向：以公司为主语判断未来的影响方向';
COMMENT ON COLUMN vi_value_chain_base.profit_share IS '关键量级 / 占比：写明关键数字、单位及口径，缺失时留空';
COMMENT ON COLUMN vi_value_chain_base.analysis IS '交易与议价分析：解释交易结构、议价成因和对财报的传导';
COMMENT ON COLUMN vi_value_chain_base.counter IS '反面证据 / 反转条件：写明冲突证据或主判断容易失效的条件';
COMMENT ON COLUMN vi_value_chain_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';
COMMENT ON COLUMN vi_value_chain_base.business_id IS '所属业务：关联同公司的业务，供产业地图分业务展示';
COMMENT ON COLUMN vi_value_chain_base.parent_id IS '衔接节点：选择同业务更靠近公司的一环，留空直接连到公司';
COMMENT ON TABLE vi_competitor_base IS '竞争对手：具体竞争对手的规模、打法和威胁；引用【数据来源】【定性事实】【业务分部】。直接对手、替代品、潜在进入者与标杆对标。关键数字写明截至日期；第三方估算在来源里注明。';
COMMENT ON COLUMN vi_competitor_base.name IS '对手：使用读者可识别的企业、品牌或竞品名称';
COMMENT ON COLUMN vi_competitor_base.ticker IS '证券代码：填写可定位上市对手的证券代码，未上市则留空';
COMMENT ON COLUMN vi_competitor_base.relation IS '关系：标杆对标涵盖境内外用于比较的企业，例如不同流域的水电公司';
COMMENT ON COLUMN vi_competitor_base.segment IS '竞争领域：注明比较涉及的产品、地理市场或客户群';
COMMENT ON COLUMN vi_competitor_base.key_metrics IS '核心对标指标：每行填写一项指标名与数值，保留单位及统计口径';
COMMENT ON COLUMN vi_competitor_base.as_of IS '截至：记录比较数据对应的日期，避免混用不同期次';
COMMENT ON COLUMN vi_competitor_base.strategy IS '打法：概括对手的商业打法、扩张方向或竞争动作';
COMMENT ON COLUMN vi_competitor_base.vs_us IS '相对本公司的强项与弱项：对照本公司写明对手在哪些能力上更强或更弱';
COMMENT ON COLUMN vi_competitor_base.threat IS '威胁程度：判断对手对本业务利润或客户的威胁程度';
COMMENT ON COLUMN vi_competitor_base.trend IS '势头：标记对手竞争势头和对本业务压力的变化';
COMMENT ON COLUMN vi_competitor_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';
COMMENT ON COLUMN vi_competitor_base.business_id IS '所属业务：关联公司内被比较的业务，供对手按业务分组';
COMMENT ON COLUMN vi_competitor_base.source_id IS '数据来源：关联可核对对手规模、价格或打法的资料';

CREATE VIEW vi_value_chain AS
SELECT b.id,
       b.position,
       b.stage,
       b.participant,
       b.effect,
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

COMMENT ON COLUMN vi_value_chain.effect IS '对公司影响：判断该方对公司经营结果有利与否';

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
    INSERT INTO vi_value_chain_base (position, stage, participant, effect, trend, profit_share, analysis, counter, company_id, business_id, parent_id) VALUES (NEW.position, NEW.stage, NEW.participant, NEW.effect, NEW.trend, NEW.profit_share, NEW.analysis, NEW.counter, NEW.company_id, NEW.business_id, NEW.parent_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_value_chain_base SET position = NEW.position, stage = NEW.stage, participant = NEW.participant, effect = NEW.effect, trend = NEW.trend, profit_share = NEW.profit_share, analysis = NEW.analysis, counter = NEW.counter, company_id = NEW.company_id, business_id = NEW.business_id, parent_id = NEW.parent_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_value_chain_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_value_chain_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_value_chain FOR EACH ROW EXECUTE FUNCTION vi_value_chain_dml();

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

COMMENT ON COLUMN vi_competitor.name IS '对手：使用读者可识别的企业、品牌或竞品名称';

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
DO $$
DECLARE
  view_info record;
  privilege record;
BEGIN
  FOR view_info IN SELECT * FROM industry_view_access LOOP
    EXECUTE format('ALTER VIEW %I OWNER TO %I', view_info.relname, pg_get_userbyid(view_info.relowner));
    FOR privilege IN
      SELECT * FROM aclexplode(view_info.relacl) WHERE grantee <> view_info.relowner
    LOOP
      EXECUTE format('GRANT %s ON %I TO %s%s', privilege.privilege_type, view_info.relname,
        CASE WHEN privilege.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(privilege.grantee)) END,
        CASE WHEN privilege.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END);
    END LOOP;
  END LOOP;
END $$;

\else
\echo '产业与竞争数据模型已迁移，跳过。'
\endif
COMMIT;
