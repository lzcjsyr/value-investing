-- Run on an upgraded research database after taking a backup.
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path TO public, pg_temp;

DO $migration$
DECLARE
  business_owner oid;
  business_acl aclitem[];
  privilege record;
  reference_column record;
  referenced boolean;
  definition text;
  old_g07 constant text := '\( SELECT string_agg\(DISTINCT u\.business_name, .*? AS debt_in_enterprise,';
  old_g07_guard constant text := '(x.code ~~ ''G%''::text) AND (g.n_epv = 0)';
  uncovered text;
  fact_count integer;
  metric_count integer;
  routed_count integer;
BEGIN
  LOCK TABLE vi_company_base, vi_business_base IN SHARE ROW EXCLUSIVE MODE;
  IF NOT EXISTS (SELECT 1 FROM pg_attribute WHERE attrelid = 'vi_business_base'::regclass
                 AND attname = 'capital_basis' AND NOT attisdropped) THEN
    RETURN;
  END IF;

  ALTER TABLE vi_company_base ADD COLUMN capital_basis text NOT NULL DEFAULT '企业'
    CHECK (capital_basis IN ('企业', '股权'));
  UPDATE vi_company_base co SET capital_basis = '股权'
  WHERE EXISTS (SELECT 1 FROM vi_business_base b WHERE b.company_id = co.id AND b.capital_basis = '股权');

  ALTER TABLE vi_business_base ADD COLUMN in_analysis boolean NOT NULL DEFAULT true;
  UPDATE vi_business_base b SET in_analysis = false
  FROM vi_company_base co
  WHERE co.id = b.company_id AND co.code = '01810.HK' AND b.code = 'S5';

  LOCK TABLE vi_biz_model_base, vi_moat_base, vi_competitor_base,
    vi_lnk_biz_model_facts, vi_lnk_biz_model_basis_metrics,
    vi_lnk_moat_facts, vi_lnk_moat_basis_metrics, vi_lnk_competitor_facts,
    vi_lnk_business_competition_facts, vi_lnk_business_competition_metrics
    IN SHARE ROW EXCLUSIVE MODE;

  IF EXISTS (
    SELECT 1 FROM vi_business_base b JOIN vi_company_base co ON co.id = b.company_id
    WHERE co.code = '01810.HK' AND b.code IN ('E1', 'S4') AND nullif(btrim(b.asset_boundary), '') IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM vi_biz_model_base m
        WHERE m.company_id = co.id AND m.business_id = b.id AND m.element = '资本投入与现金循环')
  ) THEN
    RAISE EXCEPTION '找不到承接小米经营资产与投入边界的 B5 商业模式记录';
  END IF;

  UPDATE vi_biz_model_base m SET content = concat_ws(E'\n\n', nullif(btrim(m.content), ''), btrim(b.asset_boundary))
  FROM vi_business_base b JOIN vi_company_base co ON co.id = b.company_id
  WHERE co.code = '01810.HK' AND b.code IN ('E1', 'S4') AND m.company_id = co.id
    AND m.business_id = b.id AND m.element = '资本投入与现金循环'
    AND nullif(btrim(b.asset_boundary), '') IS NOT NULL
    AND strpos(coalesce(m.content, ''), btrim(b.asset_boundary)) = 0;

  -- The live audit found one uncovered fact. The AI substitute card discusses its playback data.
  INSERT INTO vi_lnk_competitor_facts (competitor_id, fact_id)
  SELECT p.id, old.fact_id
  FROM vi_lnk_business_competition_facts old
  JOIN vi_business_base b ON b.id = old.business_id
  JOIN vi_company_base co ON co.id = b.company_id
  JOIN vi_fact_base f ON f.id = old.fact_id AND f.company_id = co.id
  JOIN vi_competitor_base p ON p.company_id = co.id AND p.business_id = b.id
    AND p.name = 'AI 音乐生成平台（Suno、音潮等）'
  WHERE co.code = '01698.HK' AND b.code = 'B1' AND f.code = '01698.HK-F018'
    AND NOT EXISTS (SELECT 1 FROM vi_biz_model_base m JOIN vi_lnk_biz_model_facts l ON l.biz_model_id = m.id
      WHERE m.company_id = co.id AND l.fact_id = f.id)
    AND NOT EXISTS (SELECT 1 FROM vi_moat_base m JOIN vi_lnk_moat_facts l ON l.moat_id = m.id
      WHERE m.company_id = co.id AND l.fact_id = f.id)
    AND NOT EXISTS (SELECT 1 FROM vi_competitor_base c JOIN vi_lnk_competitor_facts l ON l.competitor_id = c.id
      WHERE c.company_id = co.id AND l.fact_id = f.id)
  ON CONFLICT DO NOTHING;
  GET DIAGNOSTICS routed_count = ROW_COUNT;

  WITH old_evidence AS (
    SELECT business_id, 'fact' AS kind, fact_id AS evidence_id FROM vi_lnk_business_competition_facts
    UNION ALL SELECT business_id, 'metric', metric_id FROM vi_lnk_business_competition_metrics
  ), covered AS (
    SELECT m.company_id, 'fact' AS kind, l.fact_id AS evidence_id
    FROM vi_biz_model_base m JOIN vi_lnk_biz_model_facts l ON l.biz_model_id = m.id
    UNION ALL SELECT m.company_id, 'fact', l.fact_id FROM vi_moat_base m JOIN vi_lnk_moat_facts l ON l.moat_id = m.id
    UNION ALL SELECT p.company_id, 'fact', l.fact_id FROM vi_competitor_base p JOIN vi_lnk_competitor_facts l ON l.competitor_id = p.id
    UNION ALL SELECT m.company_id, 'metric', l.metric_id FROM vi_biz_model_base m JOIN vi_lnk_biz_model_basis_metrics l ON l.biz_model_id = m.id
    UNION ALL SELECT m.company_id, 'metric', l.metric_id FROM vi_moat_base m JOIN vi_lnk_moat_basis_metrics l ON l.moat_id = m.id
  )
  SELECT string_agg(format('%s/%s/%s/%s', co.code, b.code, e.kind, e.evidence_id), ', '
                    ORDER BY co.code, b.code, e.kind, e.evidence_id)
  INTO uncovered
  FROM old_evidence e
  JOIN vi_business_base b ON b.id = e.business_id
  LEFT JOIN vi_company_base co ON co.id = b.company_id
  WHERE NOT EXISTS (SELECT 1 FROM covered c
    WHERE c.company_id = b.company_id AND c.kind = e.kind AND c.evidence_id = e.evidence_id);
  IF uncovered IS NOT NULL THEN
    RAISE EXCEPTION '仍有未归位的竞争证据（公司/业务/类别/ID）: %', uncovered;
  END IF;

  -- Retain the withdrawn prose and exact original link set for migration traceability.
  INSERT INTO vi_analysis_legacy_archive (collection, record_id, snapshot)
  SELECT 'vi_business_before_simplify', b.id, to_jsonb(b) - 'in_analysis' || jsonb_build_object(
    'facts', ARRAY(SELECT fact_id FROM vi_lnk_business_competition_facts WHERE business_id = b.id ORDER BY fact_id),
    'metrics', ARRAY(SELECT metric_id FROM vi_lnk_business_competition_metrics WHERE business_id = b.id ORDER BY metric_id))
  FROM vi_business_base b
  ON CONFLICT DO NOTHING;

  -- Fail closed if any FK still points at the three obsolete Xiaomi rows, including SET NULL/CASCADE FKs.
  FOR reference_column IN
    SELECT c.conrelid::regclass AS relation, a.attname AS field
    FROM pg_constraint c
    JOIN LATERAL unnest(c.conkey, c.confkey) AS pair(source_column, target_column) ON true
    JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = pair.source_column
    JOIN pg_attribute b ON b.attrelid = c.confrelid AND b.attnum = pair.target_column AND b.attname = 'id'
    WHERE c.contype = 'f' AND c.confrelid = 'vi_business_base'::regclass
  LOOP
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM %s x JOIN vi_business_base b ON b.id = x.%I
      JOIN vi_company_base co ON co.id = b.company_id
      WHERE co.code = ''01810.HK'' AND b.code IN (''S1'', ''S2'', ''S3''))',
      reference_column.relation, reference_column.field) INTO referenced;
    IF referenced THEN
      RAISE EXCEPTION '小米历史业务仍有引用: %.%', reference_column.relation, reference_column.field;
    END IF;
  END LOOP;

  DELETE FROM vi_business_base b USING vi_company_base co
  WHERE co.id = b.company_id AND co.code = '01810.HK' AND b.code IN ('S1', 'S2', 'S3');

  SELECT count(*) INTO fact_count FROM vi_lnk_business_competition_facts;
  SELECT count(*) INTO metric_count FROM vi_lnk_business_competition_metrics;
  DROP TABLE vi_lnk_business_competition_facts, vi_lnk_business_competition_metrics;

  -- Replace the two calculation definitions in place to retain downstream views and grants.
  definition := pg_get_viewdef('vi_gw_unit'::regclass);
  IF regexp_count(definition, 'bz\.capital_basis') <> 1 THEN
    RAISE EXCEPTION 'vi_gw_unit 的旧估值口径表达式与预期不符';
  END IF;
  EXECUTE 'CREATE OR REPLACE VIEW vi_gw_unit AS ' || replace(definition, 'bz.capital_basis', 'co.capital_basis');

  definition := pg_get_viewdef('vi_check'::regclass);
  IF regexp_count(definition, old_g07) <> 1 OR strpos(definition, old_g07_guard) = 0 THEN
    RAISE EXCEPTION 'vi_check 的旧估值口径检查与预期不符';
  END IF;
  definition := regexp_replace(definition, old_g07,
    $check$(SELECT coalesce(co.name, co.code, co.id::text) FROM vi_company_base co WHERE co.id = m.company_id AND co.capital_basis = '股权'
      AND EXISTS (SELECT 1 FROM vi_bs_item_base b WHERE b.company_id = co.id AND b.category = '有息负债')) AS debt_in_equity,$check$);
  definition := replace(definition, 'debt_in_enterprise', 'debt_in_equity');
  definition := replace(definition, old_g07_guard, old_g07_guard || ' AND (x.code <> ''G07'' OR g.debt_in_equity IS NULL)');
  definition := regexp_replace(definition, '[[:space:]]*(NULL::text AS |c\.)equity_no_debt,', '', 'g');
  definition := regexp_replace(definition, '[[:space:]]*WHEN \(g\.equity_no_debt IS NOT NULL\) THEN ''提示''::text', '');
  definition := replace(definition, '股权口径（利润已扣利息）的业务，但资产负债重估里还有“有息负债”进资产负债桥，债务会扣两次：',
    '公司采用股权口径（利润已扣利息），但资产负债桥仍有“有息负债”，债务会扣两次：');
  EXECUTE 'CREATE OR REPLACE VIEW vi_check AS ' || definition;

  SELECT relowner, relacl INTO STRICT business_owner, business_acl FROM pg_class WHERE oid = 'vi_business'::regclass;
  DROP VIEW vi_business;
  ALTER TABLE vi_business_base DROP COLUMN asset_boundary, DROP COLUMN capital_basis,
    DROP COLUMN research_market, DROP COLUMN competition_summary;

  CREATE VIEW vi_business AS
  SELECT b.id, b.code, b.name, b.boundary, b.in_analysis, b.sort, b.company_id, b.updated_at
  FROM vi_business_base b;
  EXECUTE format('ALTER VIEW vi_business OWNER TO %I', pg_get_userbyid(business_owner));
  FOR privilege IN SELECT * FROM aclexplode(business_acl) WHERE grantee <> business_owner LOOP
    EXECUTE format('GRANT %s ON vi_business TO %s%s', privilege.privilege_type,
      CASE WHEN privilege.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(privilege.grantee)) END,
      CASE WHEN privilege.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END);
  END LOOP;

  RAISE NOTICE '竞争证据覆盖检查通过：% 条事实、% 条指标，新增 % 条对手关联',
    fact_count, metric_count, routed_count;
END;
$migration$;

COMMENT ON COLUMN vi_company_base.capital_basis IS '估值口径：企业＝用息前利润，有息负债在资产负债桥里扣；股权＝用息后利润，有息负债归为经营负债。适用于全公司。（可选：企业、股权）';
COMMENT ON TABLE vi_business_base IS '业务分部：维护公司的业务划分、边界和独立分析范围；被【商业模式拆解】【纵向产业链】【竞争对手】【竞争壁垒】【调整后利润表】【增长】引用。每块业务一行，涵盖独立分析业务及观察或期权业务。商业模式、产业与竞争和估值共用同一业务身份。';
COMMENT ON COLUMN vi_business_base.in_analysis IS '纳入独立分析：勾选后纳入商业模式和产业与竞争分析；未勾选表示暂不单独建模的观察/期权业务';

CREATE OR REPLACE VIEW vi_company AS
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

COMMENT ON VIEW vi_business IS '业务分部（界面视图：输入列＋自动计算列）';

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

CREATE OR REPLACE TRIGGER vi_business_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_business FOR EACH ROW EXECUTE FUNCTION vi_business_dml();

COMMIT;
