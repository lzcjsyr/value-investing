-- 第一层分析表双轨证据统一：qual_basis（定性依据）/ quant_basis（定量依据）。
-- 先运行 nocobase/backup.sh。单事务、幂等、可重复执行。
-- 保留 vi_lnk_risk_metrics 与 vi_lnk_judgment_metrics（预警/跟踪指标）不变。
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;

-- ---------------------------------------------------------------- Step 1.1 归档与清理前保护
DO $migration$
DECLARE
  target record;
  lines text[];
  rebuilt text;
  line text;
  suffix text;
  label text;
  period text;
BEGIN
  IF to_regclass('public.vi_entity_base') IS NULL THEN
    RAISE EXCEPTION 'vi_entity_base 不存在';
  END IF;

  -- 全量快照：原 source_id 与 as_of 完整留档。
  IF EXISTS (SELECT 1 FROM information_schema.columns
             WHERE table_schema = 'public' AND table_name = 'vi_entity_base' AND column_name = 'source_id') THEN
    INSERT INTO vi_analysis_legacy_archive (collection, record_id, snapshot)
    SELECT 'vi_entity_before_20261209b', e.id, to_jsonb(e)
    FROM vi_entity_base e
    ON CONFLICT (collection, record_id) DO NOTHING;
  END IF;

  -- 补全 key_metrics 行内期次：删除 as_of 后时间口径零丢失。
  -- 仅处理 as_of 仍在、key_metrics 非空且整段未出现年份/期次的记录。
  IF EXISTS (SELECT 1 FROM information_schema.columns
             WHERE table_schema = 'public' AND table_name = 'vi_entity_base' AND column_name = 'as_of') THEN
    FOR target IN
      SELECT e.id, e.as_of, e.key_metrics
      FROM vi_entity_base e
      WHERE e.as_of IS NOT NULL
        AND e.key_metrics IS NOT NULL
        AND btrim(e.key_metrics) <> ''
        AND e.key_metrics !~ '20[0-3][0-9]\s*(年|[-/]|Q[1-4]|H[12])|（\s*(19|20)[0-3][0-9]'
      ORDER BY e.id
    LOOP
      period := to_char(target.as_of, 'YYYY')
                || CASE
                     WHEN target.as_of = make_date(extract(year from target.as_of)::int, 12, 31) THEN ' 年'
                     WHEN target.as_of = make_date(extract(year from target.as_of)::int, 6, 30) THEN 'H1'
                     ELSE to_char(target.as_of, '-MM')
                   END;

      lines := string_to_array(target.key_metrics, E'\n');
      rebuilt := '';
      FOREACH line IN ARRAY lines LOOP
        IF btrim(line) = '' THEN
          rebuilt := rebuilt || line || E'\n';
          CONTINUE;
        END IF;
        -- 行内已带期次词（季度、半年、月份）时只补年份，避免与原有口径冲突。
        IF line ~ '(一|二|三|四)季度|上半年|下半年|全年|年末|月末|年初|[0-9]{1,2}\s*月' THEN
          label := to_char(target.as_of, 'YYYY') || ' 年';
        ELSE
          label := period;
        END IF;
        -- 不带 g 标志：只替换第一处「：」，期次紧跟指标名。
        IF line ~ '：' THEN
          rebuilt := rebuilt || regexp_replace(line, '：', '（' || label || '）：') || E'\n';
        ELSE
          rebuilt := rebuilt || line || '（' || label || '）' || E'\n';
        END IF;
      END LOOP;

      UPDATE vi_entity_base SET key_metrics = rtrim(rebuilt, E'\n') WHERE id = target.id;
    END LOOP;
  END IF;
END
$migration$;

-- ---------------------------------------------------------------- Step 1.2 重命名 9 张存量关联表
DO $migration$
DECLARE
  item record;
BEGIN
  FOR item IN
    SELECT * FROM (VALUES
      ('vi_lnk_biz_model_facts',        'vi_lnk_biz_model_qual_basis',       'biz_model_id',   'fact_id',   '商业模式拆解 ↔ 定性依据（多对多）'),
      ('vi_lnk_value_chain_facts',      'vi_lnk_value_chain_qual_basis',     'value_chain_id', 'fact_id',   '纵向产业链 ↔ 定性依据（多对多）'),
      ('vi_lnk_entity_facts',           'vi_lnk_entity_qual_basis',          'entity_id',      'fact_id',   '关键企业 ↔ 定性依据（多对多）'),
      ('vi_lnk_moat_facts',             'vi_lnk_moat_qual_basis',            'moat_id',        'fact_id',   '竞争壁垒 ↔ 定性依据（多对多）'),
      ('vi_lnk_risk_facts',             'vi_lnk_risk_qual_basis',            'risk_id',        'fact_id',   '风险分析 ↔ 定性依据（多对多）'),
      ('vi_lnk_judgment_facts',         'vi_lnk_judgment_qual_basis',        'judgment_id',    'fact_id',   '假设依据 ↔ 定性依据（多对多）'),
      ('vi_lnk_biz_model_basis_metrics','vi_lnk_biz_model_quant_basis',      'biz_model_id',   'metric_id', '商业模式拆解 ↔ 定量依据（多对多）'),
      ('vi_lnk_moat_basis_metrics',     'vi_lnk_moat_quant_basis',           'moat_id',        'metric_id', '竞争壁垒 ↔ 定量依据（多对多）'),
      ('vi_lnk_judgment_basis_metrics', 'vi_lnk_judgment_quant_basis',       'judgment_id',    'metric_id', '假设依据 ↔ 定量依据（多对多）')
    ) AS t(old_name, new_name, owner_col, target_col, comment)
  LOOP
    IF to_regclass('public.' || item.old_name) IS NOT NULL
       AND to_regclass('public.' || item.new_name) IS NULL THEN
      EXECUTE format('ALTER TABLE %I RENAME TO %I', item.old_name, item.new_name);
      EXECUTE format('ALTER TABLE %I RENAME CONSTRAINT %I TO %I',
                     item.new_name, item.old_name || '_pkey', item.new_name || '_pkey');
      EXECUTE format('ALTER TABLE %I RENAME CONSTRAINT %I TO %I',
                     item.new_name, item.old_name || '_' || item.owner_col || '_fkey',
                     item.new_name || '_' || item.owner_col || '_fkey');
      EXECUTE format('ALTER TABLE %I RENAME CONSTRAINT %I TO %I',
                     item.new_name, item.old_name || '_' || item.target_col || '_fkey',
                     item.new_name || '_' || item.target_col || '_fkey');
      EXECUTE format('ALTER INDEX %I RENAME TO %I',
                     item.old_name || '_' || item.owner_col, item.new_name || '_' || item.owner_col);
      EXECUTE format('ALTER INDEX %I RENAME TO %I',
                     item.old_name || '_' || item.target_col, item.new_name || '_' || item.target_col);
    END IF;

    IF to_regclass('public.' || item.new_name) IS NOT NULL THEN
      EXECUTE format('COMMENT ON TABLE %I IS %L', item.new_name, item.comment);
    END IF;
  END LOOP;
END
$migration$;

-- ---------------------------------------------------------------- Step 1.3 新建 3 张缺失的定量依据关联表
DO $migration$
DECLARE
  item record;
  owner_name text;
BEGIN
  SELECT pg_get_userbyid(relowner) INTO owner_name
  FROM pg_class WHERE oid = 'vi_moat_base'::regclass;

  FOR item IN
    SELECT * FROM (VALUES
      ('vi_lnk_value_chain_quant_basis', 'value_chain_id', 'vi_value_chain_base', '纵向产业链 ↔ 定量依据（多对多）'),
      ('vi_lnk_entity_quant_basis',      'entity_id',      'vi_entity_base',      '关键企业 ↔ 定量依据（多对多）'),
      ('vi_lnk_risk_quant_basis',        'risk_id',        'vi_risk_base',        '风险分析 ↔ 定量依据（多对多）')
    ) AS t(table_name, owner_col, owner_table, comment)
  LOOP
    IF to_regclass('public.' || item.table_name) IS NULL THEN
      EXECUTE format($sql$
        CREATE TABLE %I (
          %I bigint NOT NULL REFERENCES %I(id) ON DELETE CASCADE,
          metric_id bigint NOT NULL REFERENCES vi_metric_base(id) ON DELETE CASCADE,
          "createdAt" timestamptz NOT NULL DEFAULT now(),
          "updatedAt" timestamptz NOT NULL DEFAULT now(),
          PRIMARY KEY (%I, metric_id)
        )$sql$, item.table_name, item.owner_col, item.owner_table, item.owner_col);
      EXECUTE format('CREATE INDEX %I ON %I (%I)',
                     item.table_name || '_' || item.owner_col, item.table_name, item.owner_col);
      EXECUTE format('CREATE INDEX %I ON %I (metric_id)',
                     item.table_name || '_metric_id', item.table_name);
      EXECUTE format('ALTER TABLE %I OWNER TO %I', item.table_name, owner_name);
    END IF;
    EXECUTE format('COMMENT ON TABLE %I IS %L', item.table_name, item.comment);
  END LOOP;
END
$migration$;

-- ---------------------------------------------------------------- Step 1.4 删除 entity 的 source_id 与 as_of
DO $migration$
DECLARE
  view_owner oid;
  view_acl aclitem[];
  function_owner oid;
  has_legacy boolean;
  privilege record;
  grantee_name text;
BEGIN
  SELECT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'vi_entity_base'
      AND column_name IN ('source_id', 'as_of')
  ) INTO has_legacy;

  IF NOT has_legacy THEN
    RETURN;
  END IF;

  SELECT relowner, relacl INTO view_owner, view_acl
  FROM pg_class WHERE oid = 'vi_entity'::regclass;
  SELECT proowner INTO function_owner FROM pg_proc WHERE oid = 'vi_entity_dml'::regproc;

  DROP VIEW vi_entity;
  DROP FUNCTION vi_entity_dml();

  ALTER TABLE vi_entity_base DROP CONSTRAINT IF EXISTS vi_entity_base_source_id_fkey;
  DROP INDEX IF EXISTS vi_entity_base_source_id_idx;
  ALTER TABLE vi_entity_base DROP COLUMN IF EXISTS source_id;
  ALTER TABLE vi_entity_base DROP COLUMN IF EXISTS as_of;

  -- 列序与 gen_sql.py 完全一致：business_id、value_chain_id 保持在末尾。
  CREATE VIEW vi_entity AS
  SELECT b.id,
         b.name,
         b.ticker,
         b.relation,
         b.segment,
         b.key_metrics,
         b.strategy,
         b.vs_us,
         b.threat,
         b.trend,
         b.company_id,
         b.updated_at,
         b.business_id,
         b.value_chain_id
  FROM vi_entity_base b;

  COMMENT ON VIEW vi_entity IS '关键企业（界面视图：输入列＋自动计算列）';
  COMMENT ON COLUMN vi_entity.name IS '名称：使用读者可识别的企业、品牌或竞品名称';
  COMMENT ON COLUMN vi_entity.ticker IS '证券代码：填写可定位上市关键企业的证券代码，未上市则留空';
  COMMENT ON COLUMN vi_entity.relation IS '关系：横向关系，本环节必填，外部环节留空';
  COMMENT ON COLUMN vi_entity.segment IS '业务 / 关联领域：注明比较涉及的产品、地理市场或客户群';
  COMMENT ON COLUMN vi_entity.key_metrics IS '核心指标：每行填写一项指标名与数值，保留单位及统计口径';
  COMMENT ON COLUMN vi_entity.strategy IS '经营与战略动向：概括该企业的经营打法、扩张方向或战略动作';
  COMMENT ON COLUMN vi_entity.vs_us IS '相对强弱 / 依存关系：对照本公司写明强弱对比，或与本公司的依存与议价';
  COMMENT ON COLUMN vi_entity.threat IS '威胁程度：判断该企业对本业务利润、供给或客户的威胁程度';
  COMMENT ON COLUMN vi_entity.trend IS '势头：标记该企业自身经营势头及对本业务压力的变化';
  COMMENT ON COLUMN vi_entity.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';
  COMMENT ON COLUMN vi_entity.business_id IS '所属业务：关联公司内被比较的业务，供关键企业按业务分组';
  COMMENT ON COLUMN vi_entity.value_chain_id IS '所属环节：关键企业必挂的环节，本环节填关系外部环节留空';

  CREATE OR REPLACE FUNCTION vi_entity_dml() RETURNS trigger LANGUAGE plpgsql AS $$
  BEGIN
    IF TG_OP = 'INSERT' THEN
      INSERT INTO vi_entity_base (name, ticker, relation, segment, key_metrics, strategy, vs_us, threat, trend, company_id, business_id, value_chain_id)
      VALUES (NEW.name, NEW.ticker, NEW.relation, NEW.segment, NEW.key_metrics, NEW.strategy, NEW.vs_us, NEW.threat, NEW.trend, NEW.company_id, NEW.business_id, NEW.value_chain_id)
      RETURNING id INTO NEW.id;
      RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
      UPDATE vi_entity_base
      SET name = NEW.name, ticker = NEW.ticker, relation = NEW.relation, segment = NEW.segment,
          key_metrics = NEW.key_metrics, strategy = NEW.strategy, vs_us = NEW.vs_us,
          threat = NEW.threat, trend = NEW.trend, company_id = NEW.company_id,
          business_id = NEW.business_id, value_chain_id = NEW.value_chain_id
      WHERE id = OLD.id;
      RETURN NEW;
    ELSE
      DELETE FROM vi_entity_base WHERE id = OLD.id;
      RETURN OLD;
    END IF;
  END $$;

  CREATE TRIGGER vi_entity_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_entity
    FOR EACH ROW EXECUTE FUNCTION vi_entity_dml();

  EXECUTE format('ALTER VIEW vi_entity OWNER TO %I', pg_get_userbyid(view_owner));
  EXECUTE format('ALTER FUNCTION vi_entity_dml() OWNER TO %I', pg_get_userbyid(function_owner));

  -- 撤销迁移角色默认权限带来的多余授权，再按原 aclitem 逐项还原。
  IF view_acl IS NOT NULL THEN
    FOR privilege IN
      SELECT DISTINCT grant_entry.grantee
      FROM aclexplode(view_acl) grant_entry
      WHERE grant_entry.grantee <> view_owner
    LOOP
      grantee_name := CASE WHEN privilege.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(privilege.grantee)) END;
      EXECUTE format('REVOKE ALL ON vi_entity FROM %s', grantee_name);
    END LOOP;

    FOR privilege IN
      SELECT * FROM aclexplode(view_acl) WHERE grantee <> view_owner
    LOOP
      grantee_name := CASE WHEN privilege.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(privilege.grantee)) END;
      EXECUTE format('GRANT %s ON vi_entity TO %s%s', privilege.privilege_type, grantee_name,
        CASE WHEN privilege.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END);
    END LOOP;
  END IF;
END
$migration$;

-- ---------------------------------------------------------------- Step 1.5 表与列注释（与 spec.py 一致）
COMMENT ON TABLE vi_entity_base IS '关键企业：关键企业的规模、经营动向与依存或竞争关系；引用【定性事实】【指标】【业务分部】【纵向产业链】。环节写结构、企业写个体：关键企业必须挂在所属环节下；挂在「本环节」的企业填关系，上下游、监管与互补环节的企业关系留空。关键数字在核心指标行内写明期次；第三方估算在来源里注明。';
COMMENT ON COLUMN vi_entity_base.key_metrics IS '核心指标：每行填写一项指标名与数值，保留单位、期次及统计口径';
COMMENT ON COLUMN vi_entity_base.relation IS '关系：横向关系，本环节必填，外部环节留空';
COMMENT ON COLUMN vi_entity_base.value_chain_id IS '所属环节：关键企业必挂的环节，本环节填关系外部环节留空';

COMMIT;
