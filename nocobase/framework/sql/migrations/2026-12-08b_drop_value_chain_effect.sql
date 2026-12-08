-- Run with psql after nocobase/backup.sh.
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;

LOCK TABLE vi_value_chain_base IN ACCESS EXCLUSIVE MODE;
SELECT EXISTS (
  SELECT 1 FROM pg_attribute
  WHERE attrelid = 'vi_value_chain_base'::regclass AND attname = 'effect' AND NOT attisdropped
) AS drop_value_chain_effect \gset

\if :drop_value_chain_effect
CREATE TEMP TABLE value_chain_view_access ON COMMIT DROP AS
SELECT relowner, relacl FROM pg_class WHERE oid = 'vi_value_chain'::regclass;

DROP VIEW vi_value_chain;
ALTER TABLE vi_value_chain_base
  DROP CONSTRAINT IF EXISTS vi_value_chain_effect_check,
  DROP COLUMN effect;
COMMENT ON TABLE vi_value_chain_base IS '纵向产业链：沿交易链与外生力量追踪外部议价及利润分配；引用【定性事实】【业务分部】。上游、下游以衔接节点连到公司；监管与互补方可挂在受影响的节点。区分直接交易与间接瓶颈，在交易分析和反面证据中记录双面影响，用趋势标明边际变化。';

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

DO $$
DECLARE
  saved_access record;
  privilege record;
  grantee_name text;
BEGIN
  SELECT * INTO STRICT saved_access FROM value_chain_view_access;
  EXECUTE format('ALTER VIEW vi_value_chain OWNER TO %I', pg_get_userbyid(saved_access.relowner));

  -- Drop any grants inherited from the migration role's default privileges.
  FOR privilege IN
    SELECT DISTINCT grant_entry.grantee
    FROM pg_class c CROSS JOIN LATERAL aclexplode(c.relacl) grant_entry
    WHERE c.oid = 'vi_value_chain'::regclass AND grant_entry.grantee <> saved_access.relowner
  LOOP
    grantee_name := CASE WHEN privilege.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(privilege.grantee)) END;
    EXECUTE format('REVOKE ALL ON vi_value_chain FROM %s', grantee_name);
  END LOOP;

  FOR privilege IN
    SELECT * FROM aclexplode(saved_access.relacl) WHERE grantee <> saved_access.relowner
  LOOP
    grantee_name := CASE WHEN privilege.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(privilege.grantee)) END;
    EXECUTE format('GRANT %s ON vi_value_chain TO %s%s', privilege.privilege_type, grantee_name,
      CASE WHEN privilege.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END);
  END LOOP;
END $$;

\else
\echo '产业链字段已经精简，跳过。'
\endif
COMMIT;
