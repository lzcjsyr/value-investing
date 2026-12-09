-- Run with psql after nocobase/backup.sh. 事务性、幂等：重复执行不报错。
-- 「本公司」锚点升级为「本环节」正式节点：position = '本环节' 进入 vi_value_chain_base，
-- 每块业务最多一条、parent_id 恒为空；关键企业 value_chain_id 收紧为 NOT NULL，
-- 关系只在「本环节」必填，外部环节必须留空。
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;

-- 迁移期间挡住并发写入：两张表都要改约束与数据。
LOCK TABLE vi_value_chain_base, vi_entity_base IN ACCESS EXCLUSIVE MODE;

-- 1. 方向选项放开「本环节」，并锁定本环节的结构约束。
ALTER TABLE vi_value_chain_base DROP CONSTRAINT IF EXISTS vi_value_chain_position_check;
ALTER TABLE vi_value_chain_base ADD CONSTRAINT vi_value_chain_position_check
  CHECK (position IS NOT NULL AND position IN ('上游','本环节','下游','监管','互补方'));

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'vi_value_chain_self_no_parent') THEN
    ALTER TABLE vi_value_chain_base ADD CONSTRAINT vi_value_chain_self_no_parent
      CHECK (position <> '本环节' OR parent_id IS NULL);
  END IF;
END $$;

CREATE UNIQUE INDEX IF NOT EXISTS vi_value_chain_one_self_per_business
  ON vi_value_chain_base (company_id, business_id) WHERE position = '本环节';

-- 2. 衔接节点守卫：本环节不能挂父节点；已关联关键企业的环节不能在本环节与外部环节之间换方向。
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

-- 3. 存量回填：每块业务补一条本环节节点（in_analysis = false 的业务同样要补），再把横向企业挂上去。
--    旧的「留空即横向对象」检查会挡住回填，先卸掉，新约束在回填后收紧。
ALTER TABLE vi_entity_base DROP CONSTRAINT IF EXISTS vi_entity_relation_scope_check;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM vi_business_base
             WHERE company_id IS NULL OR name IS NULL OR btrim(name, E' \t\r\n　') = '') THEN
    RAISE EXCEPTION '存在缺公司或缺名称的业务，无法补本环节节点';
  END IF;
END $$;

INSERT INTO vi_value_chain_base (company_id, business_id, position, name)
SELECT b.company_id, b.id, '本环节', b.name
FROM vi_business_base b
WHERE NOT EXISTS (
  SELECT 1 FROM vi_value_chain_base v
  WHERE v.company_id = b.company_id AND v.business_id = b.id AND v.position = '本环节'
);

UPDATE vi_entity_base e
SET value_chain_id = v.id
FROM vi_value_chain_base v
WHERE e.value_chain_id IS NULL
  AND v.company_id = e.company_id
  AND v.business_id = e.business_id
  AND v.position = '本环节';

DO $$
DECLARE
  missing bigint;
BEGIN
  SELECT count(*) INTO missing FROM vi_entity_base WHERE value_chain_id IS NULL;
  IF missing > 0 THEN
    RAISE EXCEPTION '仍有 % 条关键企业没有归属产业链环节', missing;
  END IF;
  IF EXISTS (
    SELECT 1 FROM vi_business_base b
    WHERE NOT EXISTS (
      SELECT 1 FROM vi_value_chain_base v
      WHERE v.company_id = b.company_id AND v.business_id = b.id AND v.position = '本环节'
    )
  ) THEN
    RAISE EXCEPTION '仍有业务缺少本环节节点';
  END IF;
END $$;

-- 4. 收紧关键企业：环节必填，关系取值受控，关系与环节方向的匹配交给触发器。
ALTER TABLE vi_entity_base ALTER COLUMN value_chain_id SET NOT NULL;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'vi_entity_relation_values_check') THEN
    ALTER TABLE vi_entity_base ADD CONSTRAINT vi_entity_relation_values_check
      CHECK (relation IS NULL OR relation IN ('直接竞争','替代品','潜在进入者','标杆对标'));
  END IF;
END $$;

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

DROP TRIGGER IF EXISTS vi_entity_relation_scope_guard ON vi_entity_base;
CREATE TRIGGER vi_entity_relation_scope_guard BEFORE INSERT OR UPDATE ON vi_entity_base
  FOR EACH ROW EXECUTE FUNCTION vi_entity_relation_scope_guard();

-- 5. 视图、写入触发器与属主不得被破坏。
DO $$
BEGIN
  IF to_regclass('public.vi_value_chain') IS NULL OR to_regclass('public.vi_entity') IS NULL THEN
    RAISE EXCEPTION '界面视图缺失';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_class
             WHERE relname IN ('vi_value_chain', 'vi_entity')
               AND pg_get_userbyid(relowner) <> 'vi_workbench') THEN
    RAISE EXCEPTION '界面视图属主不是 vi_workbench';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'vi_value_chain_dml')
     OR NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'vi_entity_dml') THEN
    RAISE EXCEPTION '界面视图写入触发器缺失';
  END IF;
END $$;

COMMIT;
