-- Business scope shared by the canvas and industry analysis.
BEGIN;

ALTER TABLE vi_business_base ADD COLUMN IF NOT EXISTS research_market text;
ALTER TABLE vi_value_chain_base ADD COLUMN IF NOT EXISTS business_id bigint;
ALTER TABLE vi_competitor_base ADD COLUMN IF NOT EXISTS business_id bigint;
CREATE UNIQUE INDEX IF NOT EXISTS vi_business_company_id_uidx ON vi_business_base (company_id, id);

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'vi_value_chain_business_company_fk') THEN
    ALTER TABLE vi_value_chain_base ADD CONSTRAINT vi_value_chain_business_company_fk
      FOREIGN KEY (company_id, business_id) REFERENCES vi_business_base (company_id, id);
    ALTER TABLE vi_value_chain_base ADD CONSTRAINT vi_value_chain_business_requires_company
      CHECK (business_id IS NULL OR company_id IS NOT NULL);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'vi_competitor_business_company_fk') THEN
    ALTER TABLE vi_competitor_base ADD CONSTRAINT vi_competitor_business_company_fk
      FOREIGN KEY (company_id, business_id) REFERENCES vi_business_base (company_id, id);
    ALTER TABLE vi_competitor_base ADD CONSTRAINT vi_competitor_business_requires_company
      CHECK (business_id IS NULL OR company_id IS NOT NULL);
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS vi_value_chain_business_idx ON vi_value_chain_base (company_id, business_id);
CREATE INDEX IF NOT EXISTS vi_competitor_business_idx ON vi_competitor_base (company_id, business_id);

-- Imported relationship tables may lack defaults. The editor writes relation keys.
DO $$
DECLARE
  junction text;
BEGIN
  FOREACH junction IN ARRAY ARRAY[
    'vi_lnk_value_chain_facts', 'vi_lnk_value_chain_basis_metrics', 'vi_lnk_value_chain_competitors',
    'vi_lnk_competitor_facts', 'vi_lnk_biz_model_facts', 'vi_lnk_biz_model_basis_metrics'
  ] LOOP
    EXECUTE format('ALTER TABLE %I ALTER COLUMN "createdAt" SET DEFAULT now(), ALTER COLUMN "updatedAt" SET DEFAULT now()', junction);
  END LOOP;
END $$;

COMMENT ON COLUMN vi_business_base.research_market IS '竞争市场。填写后，该业务出现在商业模式和产业链与五力的业务切换器。';
COMMENT ON COLUMN vi_value_chain_base.business_id IS '所属业务。按当前业务过滤。';
COMMENT ON COLUMN vi_competitor_base.business_id IS '所属业务。不同业务可引用同一对手档案。';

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
       b.research_market
FROM vi_business_base b;

COMMENT ON VIEW vi_business IS '业务分部（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_business_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_business_base (code, name, boundary, asset_boundary, sort, capital_basis, company_id, research_market) VALUES (NEW.code, NEW.name, NEW.boundary, NEW.asset_boundary, NEW.sort, COALESCE(NEW.capital_basis, '企业'), NEW.company_id, NEW.research_market) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_business_base SET code = NEW.code, name = NEW.name, boundary = NEW.boundary, asset_boundary = NEW.asset_boundary, sort = NEW.sort, capital_basis = COALESCE(NEW.capital_basis, '企业'), company_id = NEW.company_id, research_market = NEW.research_market WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_business_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

COMMENT ON COLUMN vi_business.research_market IS '竞争市场。填写后纳入业务研究切换。';

CREATE OR REPLACE VIEW vi_value_chain AS
SELECT b.id,
       b.code,
       b.position,
       b.participant,
       b.role,
       b.force,
       b.power,
       b.effect,
       b.trend,
       b.profit_share,
       b.analysis,
       b.counter,
       b.company_id,
       b.updated_at,
       b.business_id
FROM vi_value_chain_base b;

COMMENT ON VIEW vi_value_chain IS '产业链与五力（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_value_chain_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_value_chain_base (code, position, participant, role, force, power, effect, trend, profit_share, analysis, counter, company_id, business_id) VALUES (NEW.code, NEW.position, NEW.participant, NEW.role, NEW.force, NEW.power, NEW.effect, NEW.trend, NEW.profit_share, NEW.analysis, NEW.counter, NEW.company_id, NEW.business_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_value_chain_base SET code = NEW.code, position = NEW.position, participant = NEW.participant, role = NEW.role, force = NEW.force, power = NEW.power, effect = NEW.effect, trend = NEW.trend, profit_share = NEW.profit_share, analysis = NEW.analysis, counter = NEW.counter, company_id = NEW.company_id, business_id = NEW.business_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_value_chain_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

COMMENT ON COLUMN vi_value_chain.business_id IS '所属业务。按当前业务过滤。';

CREATE OR REPLACE VIEW vi_competitor AS
SELECT b.id,
       b.name,
       b.ticker,
       b.relation,
       b.segment,
       b.scale_label,
       b.scale_value,
       b.scale_unit,
       b.paying_rate,
       b.price_point,
       b.gross_margin,
       b.growth,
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

CREATE OR REPLACE FUNCTION vi_competitor_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_competitor_base (name, ticker, relation, segment, scale_label, scale_value, scale_unit, paying_rate, price_point, gross_margin, growth, as_of, strategy, vs_us, threat, trend, company_id, source_id, business_id) VALUES (NEW.name, NEW.ticker, NEW.relation, NEW.segment, NEW.scale_label, NEW.scale_value, NEW.scale_unit, NEW.paying_rate, NEW.price_point, NEW.gross_margin, NEW.growth, NEW.as_of, NEW.strategy, NEW.vs_us, NEW.threat, NEW.trend, NEW.company_id, NEW.source_id, NEW.business_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_competitor_base SET name = NEW.name, ticker = NEW.ticker, relation = NEW.relation, segment = NEW.segment, scale_label = NEW.scale_label, scale_value = NEW.scale_value, scale_unit = NEW.scale_unit, paying_rate = NEW.paying_rate, price_point = NEW.price_point, gross_margin = NEW.gross_margin, growth = NEW.growth, as_of = NEW.as_of, strategy = NEW.strategy, vs_us = NEW.vs_us, threat = NEW.threat, trend = NEW.trend, company_id = NEW.company_id, source_id = NEW.source_id, business_id = NEW.business_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_competitor_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

COMMENT ON COLUMN vi_competitor.business_id IS '所属业务。不同业务可引用同一对手档案。';

UPDATE vi_business_base b SET research_market = pilot.market
FROM vi_company_base c,
  (VALUES
    ('01810.HK', 'E1', '以智能手机市场为主，兼看 IoT 与互联网服务'),
    ('01810.HK', 'S4', '中国智能电动汽车'),
    ('01698.HK', 'B1', '中国在线音乐流媒体，关联长音频与短视频场景')
  ) AS pilot(ticker, business, market)
WHERE b.company_id = c.id AND c.code = pilot.ticker AND b.code = pilot.business
  AND b.research_market IS NULL;

-- Split the Xiaomi entries that previously combined the ecosystem and vehicle business.
UPDATE vi_value_chain_base v
SET participant = scope.participant, role = scope.role, analysis = scope.analysis,
    profit_share = scope.profit_share, business_id = b.id
FROM vi_company_base c JOIN vi_business_base b ON b.company_id = c.id AND b.code = 'E1',
  (VALUES
    ('V1', '小米手机 × AIoT', '产品设计、系统软件、设备交付与互联网服务',
      '附加值主要在系统软件、互联网服务、品牌及渠道。手机采用外包制造。', '生态经营利润率约 6%–8%（现有研究估算）'),
    ('V6', '手机和 IoT 消费者及家庭用户', '购买手机、IoT 设备及相关互联网服务',
      '手机用户的换机周期较长，对价格敏感。家居设备接入米家后，切换涉及设备兼容与重新配置。国补退坡后 IoT 需求回落。', NULL),
    ('V11', '消费品国补、以旧换新与境外监管', '补贴资格及境外经营约束',
      '国内补贴与以旧换新影响手机及 IoT 需求，境外需跟踪印度税务与外汇案件。', NULL)
  ) AS scope(code, participant, role, analysis, profit_share)
WHERE c.code = '01810.HK' AND v.company_id = c.id AND v.code = scope.code AND v.business_id IS NULL;

INSERT INTO vi_value_chain_base
  (company_id, business_id, code, position, participant, role, force, analysis)
SELECT c.id, b.id, node.code, node.position, node.participant, m.title, node.force,
       concat_ws(E'\n', m.content, nullif(m.trend, ''))
FROM vi_company_base c
JOIN vi_business_base b ON b.company_id = c.id AND b.code = 'S4'
JOIN vi_biz_model_base m ON m.business_id = b.id
JOIN (VALUES
  ('V12', '本公司环节', '小米智能电动汽车', '不适用', '关键业务'),
  ('V13', '下游客户', '智能电动车消费者', '买方议价能力', '客户细分'),
  ('V14', '渠道与流量', '汽车门店、线上入口与交付网络', '不适用', '渠道通路')
) AS node(code, position, participant, force, element) ON m.element = node.element
WHERE c.code = '01810.HK'
ON CONFLICT (company_id, code) DO NOTHING;

INSERT INTO vi_value_chain_base
  (company_id, business_id, code, position, participant, role, force, analysis)
SELECT c.id, b.id, 'V15', '监管', '新能源车购置税、数据与智驾法规',
  '购车成本及合规要求', '不适用', '跟踪购置税政策对终端成交价和需求的影响，以及数据与智驾法规对功能交付的约束。'
FROM vi_company_base c JOIN vi_business_base b ON b.company_id = c.id AND b.code = 'S4'
WHERE c.code = '01810.HK'
ON CONFLICT (company_id, code) DO NOTHING;

WITH origin AS (
  SELECT v.id AS target, m.id AS source
  FROM vi_value_chain_base v
  JOIN vi_business_base b ON b.id = v.business_id AND b.code = 'S4'
  JOIN vi_company_base c ON c.id = b.company_id AND c.code = '01810.HK'
  JOIN vi_biz_model_base m ON m.business_id = b.id
  JOIN (VALUES ('V12','关键业务'), ('V13','客户细分'), ('V14','渠道通路')) AS mapping(code, element)
       ON mapping.code = v.code AND mapping.element = m.element
)
INSERT INTO vi_lnk_value_chain_facts (value_chain_id, fact_id, "createdAt", "updatedAt")
SELECT origin.target, link.fact_id, now(), now() FROM origin JOIN vi_lnk_biz_model_facts link ON link.biz_model_id = origin.source
ON CONFLICT DO NOTHING;

WITH origin AS (
  SELECT v.id AS target, m.id AS source
  FROM vi_value_chain_base v
  JOIN vi_business_base b ON b.id = v.business_id AND b.code = 'S4'
  JOIN vi_company_base c ON c.id = b.company_id AND c.code = '01810.HK'
  JOIN vi_biz_model_base m ON m.business_id = b.id
  JOIN (VALUES ('V12','关键业务'), ('V13','客户细分'), ('V14','渠道通路')) AS mapping(code, element)
       ON mapping.code = v.code AND mapping.element = m.element
)
INSERT INTO vi_lnk_value_chain_basis_metrics (value_chain_id, metric_id, "createdAt", "updatedAt")
SELECT origin.target, link.metric_id, now(), now() FROM origin JOIN vi_lnk_biz_model_basis_metrics link ON link.biz_model_id = origin.source
ON CONFLICT DO NOTHING;

UPDATE vi_value_chain_base v SET business_id = b.id
FROM vi_company_base c JOIN vi_business_base b ON b.company_id = c.id
WHERE v.company_id = c.id AND v.business_id IS NULL
  AND ((c.code = '01698.HK' AND b.code = 'B1')
       OR (c.code = '01810.HK' AND b.code = CASE
         WHEN v.code IN ('V4', 'V9') THEN 'S4'
         WHEN v.code IN ('V2', 'V3', 'V5', 'V7', 'V8', 'V10') THEN 'E1'
       END));

UPDATE vi_competitor_base v SET business_id = b.id
FROM vi_company_base c JOIN vi_business_base b ON b.company_id = c.id
WHERE v.company_id = c.id AND v.business_id IS NULL
  AND ((c.code = '01698.HK' AND b.code = 'B1')
       OR (c.code = '01810.HK' AND b.code = CASE
         WHEN v.name IN ('比亚迪', '理想汽车', '零跑汽车', '鸿蒙智行（赛力斯等）') THEN 'S4'
         WHEN v.name IN ('华为', '苹果', 'OPPO / vivo', '传音控股', '三星电子') THEN 'E1'
         WHEN v.name IN ('智谱', 'MiniMax', '月之暗面（Kimi）', '阶跃星辰', 'DeepSeek', '百川智能') THEN 'S5'
       END));

-- Align the force classification with the existing direct-competitor record.
UPDATE vi_value_chain_base v
SET participant = '汽水音乐（字节跳动）', position = '同业竞争', force = '行业内竞争',
    profit_share = split_part(v.profit_share, '；', 1),
    analysis = replace(v.analysis, '是唯一能复制腾讯音乐规模的进入者', '具备在流量和内容两端挑战腾讯音乐的条件'),
    counter = replace(v.counter, '进入者的用户质量与粘性弱', '汽水音乐的用户质量与粘性弱')
FROM vi_company_base c
WHERE c.code = '01698.HK' AND v.company_id = c.id AND v.code = 'V7'
  AND v.participant = '汽水音乐、番茄音乐（字节跳动）';

WITH moved AS (
  DELETE FROM vi_lnk_value_chain_competitors link
  USING vi_value_chain_base v, vi_value_chain_base destination, vi_competitor_base p, vi_company_base c
  WHERE c.code = '01698.HK' AND v.company_id = c.id AND v.code = 'V7'
    AND destination.company_id = c.id AND destination.code = 'V9'
    AND p.company_id = c.id AND p.name = '番茄音乐'
    AND link.value_chain_id = v.id AND link.competitor_id = p.id
  RETURNING destination.id AS value_chain_id, p.id AS competitor_id
)
INSERT INTO vi_lnk_value_chain_competitors (value_chain_id, competitor_id, "createdAt", "updatedAt")
SELECT moved.value_chain_id, moved.competitor_id, now(), now() FROM moved
ON CONFLICT DO NOTHING;

COMMIT;
