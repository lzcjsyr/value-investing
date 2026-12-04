BEGIN;
SELECT format('SET LOCAL ROLE %I', pg_get_userbyid(relowner)) FROM pg_class WHERE oid = 'vi_source_base'::regclass \gexec

-- ============================================================================
-- 1. 信息来源（vi_source_base）：统一编号格式为 <公司代码或GLOBAL>-S001
-- ============================================================================
CREATE TABLE IF NOT EXISTS vi_source_number_counter (
  prefix text PRIMARY KEY,
  last_value bigint NOT NULL
);

DROP TRIGGER IF EXISTS vi_source_number_assign ON vi_source_base;

-- 1a. 已有腾讯音乐来源编号 01698.HK-001 -> 01698.HK-S001（保留原序号）
UPDATE vi_source_base
SET code = regexp_replace(code, '-([0-9]+)$', '-S\1')
WHERE code ~ '^[0-9]{5,6}\.[A-Z]{2}-[0-9]+$';

-- 1b. 为其余公司及通用来源（code IS NULL）按前缀与 id 顺序补齐 <前缀>-S001
WITH existing_max AS (
  SELECT
    coalesce(c.code, 'GLOBAL') AS prefix,
    coalesce(max(substring(s.code FROM '-S([0-9]+)$')::bigint), 0) AS max_val
  FROM vi_source_base s
  LEFT JOIN vi_company_base c ON c.id = s.company_id
  GROUP BY coalesce(c.code, 'GLOBAL')
),
to_assign AS (
  SELECT
    s.id,
    coalesce(c.code, 'GLOBAL') AS prefix,
    coalesce(em.max_val, 0) + row_number() OVER (PARTITION BY coalesce(c.code, 'GLOBAL') ORDER BY s.id) AS ord
  FROM vi_source_base s
  LEFT JOIN vi_company_base c ON c.id = s.company_id
  LEFT JOIN existing_max em ON em.prefix = coalesce(c.code, 'GLOBAL')
  WHERE s.code IS NULL
)
UPDATE vi_source_base s
SET code = ta.prefix || '-S' || lpad(ta.ord::text, greatest(3, length(ta.ord::text)), '0')
FROM to_assign ta
WHERE s.id = ta.id;

-- 1c. 初始化/同步计数器表
INSERT INTO vi_source_number_counter (prefix, last_value)
SELECT
  coalesce(c.code, 'GLOBAL') AS prefix,
  max(substring(s.code FROM '-S([0-9]+)$')::bigint) AS last_value
FROM vi_source_base s
LEFT JOIN vi_company_base c ON c.id = s.company_id
WHERE s.code ~ '-S[0-9]+$'
GROUP BY coalesce(c.code, 'GLOBAL')
ON CONFLICT (prefix) DO UPDATE
SET last_value = greatest(vi_source_number_counter.last_value, EXCLUDED.last_value);

-- 1d. 重建通用来源自动编号触发器（所有公司 + GLOBAL，首次编号后不可修改）
CREATE OR REPLACE FUNCTION vi_assign_source_number() RETURNS trigger LANGUAGE plpgsql AS $$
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

    INSERT INTO vi_source_number_counter (prefix, last_value)
    VALUES (v_prefix, 1)
    ON CONFLICT (prefix) DO UPDATE
    SET last_value = vi_source_number_counter.last_value + 1
    RETURNING last_value INTO v_ordinal;

    NEW.code := v_prefix || '-S' || lpad(v_ordinal::text, greatest(3, length(v_ordinal::text)), '0');
  END IF;

  RETURN NEW;
END $$;

CREATE TRIGGER vi_source_number_assign
  BEFORE INSERT OR UPDATE OF company_id, code ON vi_source_base
  FOR EACH ROW EXECUTE FUNCTION vi_assign_source_number();

-- 1e. 同步替换文本列里对旧来源编号（如 01698.HK-061）的引用
UPDATE vi_fact_base
SET notes = regexp_replace(notes, '([0-9]{5,6}\.[A-Z]{2})-([0-9]{3})(?![0-9])', '\1-S\2', 'g')
WHERE notes ~ '[0-9]{5,6}\.[A-Z]{2}-[0-9]{3}(?![0-9])';

UPDATE vi_source_base
SET limitations = regexp_replace(limitations, '([0-9]{5,6}\.[A-Z]{2})-([0-9]{3})(?![0-9])', '\1-S\2', 'g')
WHERE limitations ~ '[0-9]{5,6}\.[A-Z]{2}-[0-9]{3}(?![0-9])';

UPDATE vi_source_base
SET summary = regexp_replace(summary, '([0-9]{5,6}\.[A-Z]{2})-([0-9]{3})(?![0-9])', '\1-S\2', 'g')
WHERE summary ~ '[0-9]{5,6}\.[A-Z]{2}-[0-9]{3}(?![0-9])';

-- ============================================================================
-- 2. 定量指标（vi_metric_base）：分隔符统一为 `-`，8 条公司财务/披露英文后缀归入 -Dxxx
-- ============================================================================

-- 2a. 已有 <公司代码>.Dxxx / <公司代码>.Txxx -> <公司代码>-Dxxx / <公司代码>-Txxx
UPDATE vi_metric_base
SET code = regexp_replace(code, '\.([DT][0-9]+)$', '-\1')
WHERE code ~ '^[0-9]{5,6}\.[A-Z]{2}\.[DT][0-9]+$';

-- 2b. 8 条公司披露/财务计算英文后缀指标归入对应公司的 -Dxxx 序列
WITH existing_d AS (
  SELECT
    c.id AS company_id,
    c.code AS company_code,
    coalesce(max(substring(m.code FROM '-D([0-9]+)$')::int), 0) AS max_d
  FROM vi_company_base c
  LEFT JOIN vi_metric_base m ON m.company_id = c.id AND m.code ~ '-D[0-9]+$'
  GROUP BY c.id, c.code
),
to_renumber AS (
  SELECT
    m.id,
    ed.company_code,
    ed.max_d + row_number() OVER (PARTITION BY m.company_id ORDER BY m.code) AS ord
  FROM vi_metric_base m
  JOIN existing_d ed ON ed.company_id = m.company_id
  WHERE m.code ~ '^[0-9]{5,6}\.[A-Z]{2}\.(BUYBACK_CASH_PAID|CASH_DIV_PAID|CORE_OPERATING_MARGIN|OPERATING_FLOAT|OPEX_RATIO|SELL_RATIO|OP\.AIOT_)'
)
UPDATE vi_metric_base m
SET code = tr.company_code || '-D' || lpad(tr.ord::text, 3, '0')
FROM to_renumber tr
WHERE m.id = tr.id;

-- 2c. 更新 vi_put_disclosed()，后续自动生成的公司披露指标使用 <公司代码>-D001
CREATE OR REPLACE FUNCTION vi_put_disclosed(p_company bigint, p_item text, p_basis text, p_unit text, p_period text, p_end date,
                                            p_value double precision, p_yoy double precision, p_summary text, p_doc bigint) RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE mid bigint; kind text; ccode text; n int; oid bigint;
BEGIN
  SELECT id, source_kind INTO mid, kind FROM vi_metric_base
   WHERE company_id = p_company AND source_kind <> '自动采集' AND name = p_item AND unit IS NOT DISTINCT FROM p_unit
   ORDER BY id LIMIT 1;
  IF kind = '报表计算' THEN
    RETURN NULL;
  END IF;
  IF mid IS NULL THEN
    SELECT code INTO ccode FROM vi_company_base WHERE id = p_company;
    SELECT coalesce(max(substring(code FROM '[-.]D(\d+)$')::int), 0) + 1 INTO n
      FROM vi_metric_base
     WHERE code LIKE ccode || '-D%' OR code LIKE ccode || '.D%';
    INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency)
    VALUES (ccode || '-D' || lpad(n::text, 3, '0'), p_item, p_unit, vi_disclosed_category(p_item), '公司披露', p_basis, p_company, '公司披露',
            CASE p_basis WHEN '单季' THEN '季' WHEN '时点' THEN '季' WHEN '半年累计' THEN '半年' WHEN '前三季度累计' THEN '年' WHEN '全年' THEN '年' END)
    RETURNING id INTO mid;
  END IF;
  DELETE FROM vi_observation_base WHERE metric_id = mid AND period IS NOT DISTINCT FROM p_period AND basis IS NOT DISTINCT FROM p_basis;
  INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, yoy, summary, doc_id, collected_at)
  VALUES (mid, p_end, p_period, p_basis, p_value, p_yoy, p_summary, p_doc, now())
  RETURNING id INTO oid;
  RETURN oid;
END $$;

COMMENT ON COLUMN vi_source_base.code IS '编号：信息来源永久编号（如 01698.HK-S001、GLOBAL-S001）';
COMMENT ON COLUMN vi_metric_base.code IS '编号：定量指标唯一编号（如 01698.HK-D001、01698.HK-T001）';

COMMIT;
