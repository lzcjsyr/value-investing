BEGIN;
SELECT format('SET LOCAL ROLE %I', pg_get_userbyid(relowner)) FROM pg_class WHERE oid = 'vi_source_base'::regclass \gexec

-- 统一底层基础表与视图的主编号物理列名为 code，中文注释统一为「编号」。
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'vi_source_base' AND column_name = 'source_number'
  ) THEN
    ALTER TABLE vi_source_base RENAME COLUMN source_number TO code;
  END IF;

  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'vi_fact_base' AND column_name = 'fact_number'
  ) THEN
    ALTER TABLE vi_fact_base RENAME COLUMN fact_number TO code;
  END IF;
END $$;

-- 更新来源编号自动分配触发器
CREATE OR REPLACE FUNCTION vi_assign_tme_source_number() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE ordinal text;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.code IS NOT NULL THEN
    NEW.code := OLD.code;
  ELSIF NEW.code IS NULL AND EXISTS (
    SELECT 1 FROM vi_company_base WHERE id = NEW.company_id AND code = '01698.HK'
  ) THEN
    ordinal := nextval('vi_tme_source_number_seq')::text;
    NEW.code := '01698.HK-' || lpad(ordinal, greatest(3, length(ordinal)), '0');
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS vi_source_number_assign ON vi_source_base;
CREATE TRIGGER vi_source_number_assign
  BEFORE INSERT OR UPDATE OF company_id, code ON vi_source_base
  FOR EACH ROW EXECUTE FUNCTION vi_assign_tme_source_number();

-- 更新定性事实编号自动分配触发器
CREATE OR REPLACE FUNCTION vi_assign_fact_number() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  v_prefix text;
  v_ordinal bigint;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.code IS NOT NULL THEN
    NEW.code := OLD.code;
    RETURN NEW;
  END IF;

  IF NEW.code IS NULL THEN
    SELECT coalesce(c.code, 'GLOBAL') INTO v_prefix
    FROM (SELECT NEW.company_id AS cid) x
    LEFT JOIN vi_company_base c ON c.id = x.cid;

    INSERT INTO vi_fact_number_counter (prefix, last_value)
    VALUES (v_prefix, 1)
    ON CONFLICT (prefix) DO UPDATE
    SET last_value = vi_fact_number_counter.last_value + 1
    RETURNING last_value INTO v_ordinal;

    NEW.code := v_prefix || '-F' || lpad(v_ordinal::text, greatest(3, length(v_ordinal::text)), '0');
  END IF;

  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS vi_fact_number_assign ON vi_fact_base;
CREATE TRIGGER vi_fact_number_assign
  BEFORE INSERT OR UPDATE OF company_id, code ON vi_fact_base
  FOR EACH ROW EXECUTE FUNCTION vi_assign_fact_number();

-- 重建 vi_source 视图与 INSTEAD OF 触发器（列名 source_number -> code）
DROP VIEW IF EXISTS vi_source;
CREATE VIEW vi_source AS
SELECT id, title, source_type, publisher, publish_date, url, reliability, verify_status,
       retrieved_on, summary, limitations, company_id, updated_at, source_category,
       reliability_grade, material_type, classification, code
FROM vi_source_base
WHERE source_type IS DISTINCT FROM '研究推导';

CREATE OR REPLACE FUNCTION vi_source_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_source_base (title, source_type, publisher, publish_date, url, reliability, verify_status, retrieved_on, summary, limitations, company_id)
    VALUES (NEW.title, NEW.source_type, NEW.publisher, NEW.publish_date, NEW.url, NEW.reliability, NEW.verify_status, NEW.retrieved_on, NEW.summary, NEW.limitations, NEW.company_id)
    RETURNING id, code INTO NEW.id, NEW.code;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_source_base
    SET title = NEW.title, source_type = NEW.source_type, publisher = NEW.publisher, publish_date = NEW.publish_date,
        url = NEW.url, reliability = NEW.reliability, verify_status = NEW.verify_status, retrieved_on = NEW.retrieved_on,
        summary = NEW.summary, limitations = NEW.limitations, company_id = NEW.company_id
    WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_source_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_source_dml
  INSTEAD OF INSERT OR DELETE OR UPDATE ON vi_source
  FOR EACH ROW EXECUTE FUNCTION vi_source_dml();

-- 重建 vi_fact 视图与 INSTEAD OF 触发器（列名 fact_number -> code）
DROP VIEW IF EXISTS vi_fact;
CREATE VIEW vi_fact AS
SELECT id, title, category, statement, period, as_of, verify_status, notes,
       company_id, event_id, source_id, updated_at, code
FROM vi_fact_base b;

CREATE OR REPLACE FUNCTION vi_fact_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_fact_base (title, category, statement, period, as_of, verify_status, notes, company_id, event_id, source_id)
    VALUES (NEW.title, NEW.category, NEW.statement, NEW.period, NEW.as_of, NEW.verify_status, NEW.notes, NEW.company_id, NEW.event_id, NEW.source_id)
    RETURNING id, code INTO NEW.id, NEW.code;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_fact_base
    SET title = NEW.title, category = NEW.category, statement = NEW.statement, period = NEW.period,
        as_of = NEW.as_of, verify_status = NEW.verify_status, notes = NEW.notes,
        company_id = NEW.company_id, event_id = NEW.event_id, source_id = NEW.source_id
    WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_fact_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_fact_dml
  INSTEAD OF INSERT OR DELETE OR UPDATE ON vi_fact
  FOR EACH ROW EXECUTE FUNCTION vi_fact_dml();

-- 更新引用了 vi_source_base.code 的函数与视图
CREATE OR REPLACE FUNCTION vi_tme_stmt_source_refs(p_company bigint, p_formula text, p_basis text, p_period_end date, p_include_yoy boolean)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  WITH terms AS (
    SELECT btrim(regexp_replace(btrim(m[2]), '^(利润表|资产负债表|现金流量表)[:：]', '')) AS item,
           substring(btrim(m[2]) FROM '^(利润表|资产负债表|现金流量表)[:：]') AS stmt
    FROM unnest(string_to_array(p_formula, '÷')) u(x),
         regexp_matches(regexp_replace(btrim(x), '^（(.*)）$', '\1'), '([+＋−－-]?)\s*([^+＋−－-]+)', 'g') m
  ), quarters AS (
    SELECT extract(year FROM p_period_end)::int - lag AS y, extract(quarter FROM p_period_end)::int AS q
    FROM generate_series(0, CASE WHEN p_include_yoy THEN 1 ELSE 0 END) AS lag
  ), periods AS (
    SELECT (y || 'Q' || q) AS period FROM quarters
    UNION SELECT (y || 'Q' || (q-1)) FROM quarters WHERE p_basis='单季' AND q>1
    UNION SELECT ((y-1) || 'Q4') FROM quarters WHERE p_basis='滚动四季度'
    UNION SELECT ((y-1) || 'Q' || q) FROM quarters WHERE p_basis='滚动四季度'
  ), docs AS (
    SELECT DISTINCT f.doc_id
    FROM terms t
    JOIN vi_fin_stmt_base f ON f.company_id=p_company AND f.item=t.item
      AND f.stmt=coalesce(t.stmt, (SELECT min(x.stmt) FROM vi_fin_stmt_base x
                                   WHERE x.company_id=p_company AND x.item=t.item))
    JOIN periods p ON p.period=f.period
    WHERE f.amount IS NOT NULL
  )
  SELECT CASE WHEN count(*)=count(s.code) THEN
    jsonb_agg(jsonb_build_object('number',s.code,'title',s.title,'publisher',s.publisher,'url',s.url)
              ORDER BY s.code) END
  FROM docs LEFT JOIN vi_source_base s ON s.id=docs.doc_id
$function$;

CREATE OR REPLACE VIEW vi_metric_value AS
SELECT CASE WHEN x.observation_id IS NOT NULL THEN x.observation_id
            ELSE -(x.metric_id * 1000000 + abs(hashtext(x.basis || '|' || x.period)) % 1000000) END AS id,
       x.metric_id, m.company_id, x.period, x.basis, x.obs_date, x.value, x.yoy, m.unit,
       CASE WHEN x.observation_id IS NULL THEN '报表计算' ELSE '录入' END AS origin,
       o.summary,
       coalesce(d.id, live_quote.id) AS doc_id,
       coalesce(d.title, live_quote.title) AS doc_title,
       coalesce(d.code, live_quote.code) AS source_number,
       coalesce(d.url, live_quote.url) AS source_url,
       coalesce(d.publisher, live_quote.publisher) AS source_publisher,
       CASE WHEN x.observation_id IS NULL AND c.code = '01698.HK'
            THEN vi_tme_stmt_source_refs(m.company_id, m.formula, x.basis, x.obs_date, x.yoy IS NOT NULL)
            ELSE NULL::jsonb END AS source_refs
FROM vi_series x
JOIN vi_metric_base m ON m.id = x.metric_id
LEFT JOIN vi_company_base c ON c.id = m.company_id
LEFT JOIN vi_observation_base o ON o.id = x.observation_id
LEFT JOIN vi_source_base d ON d.id = o.doc_id
LEFT JOIN LATERAL (
  SELECT s.id, s.title, s.code, s.url, s.publisher
  FROM vi_raw_capture_base r
  JOIN vi_collector_base k ON k.id = r.collector_id
  JOIN vi_source_base s ON s.company_id = m.company_id AND s.url = k.url
  WHERE o.doc_id IS NULL AND m.code = '01698.HK.PRICE' AND r.id = o.raw_capture_id
  ORDER BY s.id
  LIMIT 1
) live_quote ON true;

-- 统一数据库列注释
COMMENT ON COLUMN vi_source_base.code IS '编号：信息来源永久编号（如 01698.HK-001）';
COMMENT ON COLUMN vi_fact_base.code IS '编号：定性事实永久编号（如 01698.HK-F001）';
COMMENT ON COLUMN vi_metric_base.code IS '编号：定量指标唯一编号（如 01698.HK.D001）';
COMMENT ON COLUMN vi_business_base.code IS '编号：业务范围唯一编号（如 B1、E1、S4）';

COMMIT;
