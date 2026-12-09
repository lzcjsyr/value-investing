-- Run with psql after nocobase/backup.sh. Renames, new constraints and the rebuilt view are atomic.
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;

-- Block concurrent edits while the tables, their links and the chain nodes are rewritten.
LOCK TABLE vi_value_chain_base IN ACCESS EXCLUSIVE MODE;

SELECT to_regclass('public.vi_competitor_base') IS NOT NULL AS migrate_competitor_to_entity \gset

\if :migrate_competitor_to_entity

LOCK TABLE vi_competitor_base, vi_lnk_competitor_facts IN ACCESS EXCLUSIVE MODE;

CREATE TEMP TABLE entity_view_access ON COMMIT DROP AS
SELECT relowner, relacl FROM pg_class WHERE oid = 'vi_competitor'::regclass;

CREATE TEMP TABLE entity_function_owner ON COMMIT DROP AS
SELECT proowner FROM pg_proc WHERE oid = 'vi_competitor_dml'::regproc;

DROP VIEW vi_competitor;
DROP FUNCTION vi_competitor_dml();

-- 1. 表、序列、索引、约束与触发器改名
ALTER TABLE vi_competitor_base RENAME TO vi_entity_base;
ALTER TABLE vi_entity_base RENAME CONSTRAINT vi_competitor_base_pkey TO vi_entity_base_pkey;
ALTER TABLE vi_entity_base RENAME CONSTRAINT vi_competitor_base_company_id_fkey TO vi_entity_base_company_id_fkey;
ALTER TABLE vi_entity_base RENAME CONSTRAINT vi_competitor_base_source_id_fkey TO vi_entity_base_source_id_fkey;
ALTER TABLE vi_entity_base RENAME CONSTRAINT vi_competitor_business_company_fk TO vi_entity_business_company_fk;
ALTER TABLE vi_entity_base RENAME CONSTRAINT vi_competitor_business_requires_company TO vi_entity_business_requires_company;
ALTER SEQUENCE vi_competitor_base_id_seq RENAME TO vi_entity_base_id_seq;
ALTER INDEX vi_competitor_base_company_id_idx RENAME TO vi_entity_base_company_id_idx;
ALTER INDEX vi_competitor_base_source_id_idx RENAME TO vi_entity_base_source_id_idx;
ALTER INDEX vi_competitor_business_idx RENAME TO vi_entity_business_idx;
ALTER TRIGGER vi_competitor_base_touch ON vi_entity_base RENAME TO vi_entity_base_touch;

ALTER TABLE vi_lnk_competitor_facts RENAME TO vi_lnk_entity_facts;
ALTER TABLE vi_lnk_entity_facts RENAME COLUMN competitor_id TO entity_id;
ALTER TABLE vi_lnk_entity_facts RENAME CONSTRAINT vi_lnk_competitor_facts_pkey TO vi_lnk_entity_facts_pkey;
ALTER TABLE vi_lnk_entity_facts RENAME CONSTRAINT vi_lnk_competitor_facts_competitor_id_fkey TO vi_lnk_entity_facts_entity_id_fkey;
ALTER TABLE vi_lnk_entity_facts RENAME CONSTRAINT vi_lnk_competitor_facts_fact_id_fkey TO vi_lnk_entity_facts_fact_id_fkey;
ALTER INDEX vi_lnk_competitor_facts_competitor_id RENAME TO vi_lnk_entity_facts_entity_id;
ALTER INDEX vi_lnk_competitor_facts_fact_id RENAME TO vi_lnk_entity_facts_fact_id;

-- 2. 环节挂载：纵向关键企业与横向对象互斥
ALTER TABLE vi_entity_base ADD COLUMN value_chain_id bigint;
CREATE INDEX vi_entity_value_chain_idx ON vi_entity_base (value_chain_id);
ALTER TABLE vi_entity_base ALTER COLUMN relation DROP NOT NULL;
ALTER TABLE vi_entity_base DROP CONSTRAINT vi_competitor_uniq;
ALTER TABLE vi_entity_base ADD CONSTRAINT vi_entity_uniq
  UNIQUE NULLS NOT DISTINCT (company_id, business_id, value_chain_id, name);
ALTER TABLE vi_entity_base DROP CONSTRAINT vi_competitor_relation_check;
ALTER TABLE vi_entity_base ADD CONSTRAINT vi_entity_relation_scope_check CHECK (
  (value_chain_id IS NULL AND relation IN ('直接竞争','替代品','潜在进入者','标杆对标'))
  OR
  (value_chain_id IS NOT NULL AND relation IS NULL)
);
-- 仍挂有关键企业的环节不能删（RESTRICT）；复合外键同时挡住跨公司、跨业务挂载。
ALTER TABLE vi_entity_base ADD CONSTRAINT vi_entity_value_chain_fk
  FOREIGN KEY (company_id, business_id, value_chain_id)
  REFERENCES vi_value_chain_base (company_id, business_id, id) ON DELETE RESTRICT;

-- 3. 注释（与 framework/spec.py 一致）
COMMENT ON TABLE vi_entity_base IS '关键企业：关键企业的规模、经营动向与依存或竞争关系；引用【数据来源】【定性事实】【业务分部】【纵向产业链】。环节写结构、企业写个体：与本公司同环的横向对象填关系；上下游、监管与互补环节的关键企业直接挂在所属环节下。关键数字写明截至日期；第三方估算在来源里注明。';
COMMENT ON COLUMN vi_entity_base.name IS '名称：使用读者可识别的企业、品牌或竞品名称';
COMMENT ON COLUMN vi_entity_base.ticker IS '证券代码：填写可定位上市关键企业的证券代码，未上市则留空';
COMMENT ON COLUMN vi_entity_base.relation IS '关系：横向关系，选所属环节时留空';
COMMENT ON COLUMN vi_entity_base.segment IS '业务 / 关联领域：注明比较涉及的产品、地理市场或客户群';
COMMENT ON COLUMN vi_entity_base.key_metrics IS '核心指标：每行填写一项指标名与数值，保留单位及统计口径';
COMMENT ON COLUMN vi_entity_base.as_of IS '截至：记录比较数据对应的日期，避免混用不同期次';
COMMENT ON COLUMN vi_entity_base.strategy IS '经营与战略动向：概括该企业的经营打法、扩张方向或战略动作';
COMMENT ON COLUMN vi_entity_base.vs_us IS '相对强弱 / 依存关系：对照本公司写明强弱对比，或与本公司的依存与议价';
COMMENT ON COLUMN vi_entity_base.threat IS '威胁程度：判断该企业对本业务利润、供给或客户的威胁程度';
COMMENT ON COLUMN vi_entity_base.trend IS '势头：标记该企业自身经营势头及对本业务压力的变化';
COMMENT ON COLUMN vi_entity_base.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';
COMMENT ON COLUMN vi_entity_base.business_id IS '所属业务：关联公司内被比较的业务，供关键企业按业务分组';
COMMENT ON COLUMN vi_entity_base.value_chain_id IS '所属环节：留空表示与本公司同环的横向对象，选择后直接继承该环节方向';
COMMENT ON COLUMN vi_entity_base.source_id IS '数据来源：关联可核对规模、价格或经营动向的资料';
COMMENT ON TABLE vi_lnk_entity_facts IS '关键企业 ↔ 依据事实（多对多）';

-- 4. 重建界面视图与写入触发器（列序与 gen_sql.py 完全一致：business_id、value_chain_id 保持在末尾）
CREATE VIEW vi_entity AS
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
       b.business_id,
       b.value_chain_id
FROM vi_entity_base b;

COMMENT ON VIEW vi_entity IS '关键企业（界面视图：输入列＋自动计算列）';
COMMENT ON COLUMN vi_entity.name IS '名称：使用读者可识别的企业、品牌或竞品名称';
COMMENT ON COLUMN vi_entity.ticker IS '证券代码：填写可定位上市关键企业的证券代码，未上市则留空';
COMMENT ON COLUMN vi_entity.relation IS '关系：横向关系，选所属环节时留空';
COMMENT ON COLUMN vi_entity.segment IS '业务 / 关联领域：注明比较涉及的产品、地理市场或客户群';
COMMENT ON COLUMN vi_entity.key_metrics IS '核心指标：每行填写一项指标名与数值，保留单位及统计口径';
COMMENT ON COLUMN vi_entity.as_of IS '截至：记录比较数据对应的日期，避免混用不同期次';
COMMENT ON COLUMN vi_entity.strategy IS '经营与战略动向：概括该企业的经营打法、扩张方向或战略动作';
COMMENT ON COLUMN vi_entity.vs_us IS '相对强弱 / 依存关系：对照本公司写明强弱对比，或与本公司的依存与议价';
COMMENT ON COLUMN vi_entity.threat IS '威胁程度：判断该企业对本业务利润、供给或客户的威胁程度';
COMMENT ON COLUMN vi_entity.trend IS '势头：标记该企业自身经营势头及对本业务压力的变化';
COMMENT ON COLUMN vi_entity.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';
COMMENT ON COLUMN vi_entity.business_id IS '所属业务：关联公司内被比较的业务，供关键企业按业务分组';
COMMENT ON COLUMN vi_entity.value_chain_id IS '所属环节：留空表示与本公司同环的横向对象，选择后直接继承该环节方向';
COMMENT ON COLUMN vi_entity.source_id IS '数据来源：关联可核对规模、价格或经营动向的资料';

CREATE OR REPLACE FUNCTION vi_entity_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_entity_base (name, ticker, relation, segment, key_metrics, as_of, strategy, vs_us, threat, trend, company_id, business_id, value_chain_id, source_id) VALUES (NEW.name, NEW.ticker, NEW.relation, NEW.segment, NEW.key_metrics, NEW.as_of, NEW.strategy, NEW.vs_us, NEW.threat, NEW.trend, NEW.company_id, NEW.business_id, NEW.value_chain_id, NEW.source_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_entity_base SET name = NEW.name, ticker = NEW.ticker, relation = NEW.relation, segment = NEW.segment, key_metrics = NEW.key_metrics, as_of = NEW.as_of, strategy = NEW.strategy, vs_us = NEW.vs_us, threat = NEW.threat, trend = NEW.trend, company_id = NEW.company_id, business_id = NEW.business_id, value_chain_id = NEW.value_chain_id, source_id = NEW.source_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_entity_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_entity_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_entity FOR EACH ROW EXECUTE FUNCTION vi_entity_dml();

-- 5. 恢复视图与函数的属主、权限
DO $$
DECLARE
  saved_access record;
  saved_owner oid;
  privilege record;
  grantee_name text;
BEGIN
  SELECT * INTO STRICT saved_access FROM entity_view_access;
  EXECUTE format('ALTER VIEW vi_entity OWNER TO %I', pg_get_userbyid(saved_access.relowner));

  -- Drop any grants inherited from the migration role's default privileges.
  FOR privilege IN
    SELECT DISTINCT grant_entry.grantee
    FROM pg_class c CROSS JOIN LATERAL aclexplode(c.relacl) grant_entry
    WHERE c.oid = 'vi_entity'::regclass AND grant_entry.grantee <> saved_access.relowner
  LOOP
    grantee_name := CASE WHEN privilege.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(privilege.grantee)) END;
    EXECUTE format('REVOKE ALL ON vi_entity FROM %s', grantee_name);
  END LOOP;

  FOR privilege IN
    SELECT * FROM aclexplode(saved_access.relacl) WHERE grantee <> saved_access.relowner
  LOOP
    grantee_name := CASE WHEN privilege.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(privilege.grantee)) END;
    EXECUTE format('GRANT %s ON vi_entity TO %s%s', privilege.privilege_type, grantee_name,
      CASE WHEN privilege.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END);
  END LOOP;

  SELECT proowner INTO STRICT saved_owner FROM entity_function_owner;
  EXECUTE format('ALTER FUNCTION vi_entity_dml() OWNER TO %I', pg_get_userbyid(saved_owner));
END $$;

\else
\echo '关键企业表已经就位，跳过。'
\endif

COMMIT;
