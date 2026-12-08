-- 业务身份的公司归属：商业模式拆解、调整后利润表、增长里的业务必须属于同一家公司。
CREATE OR REPLACE FUNCTION vi_business_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.business_id IS NOT NULL AND NOT EXISTS
     (SELECT 1 FROM vi_business_base WHERE id = NEW.business_id AND company_id = NEW.company_id) THEN
    RAISE EXCEPTION '业务必须属于当前公司';
  END IF;
  IF TG_TABLE_NAME IN ('vi_epv_base', 'vi_growth_base') AND NEW.business_id IS NULL THEN RAISE EXCEPTION '必须选业务'; END IF;
  RETURN NEW;
END $$;
-- 资产负债重估是全公司口径（不分业务）：只查类别与折价
CREATE OR REPLACE FUNCTION vi_bs_item_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.category IS NULL OR NEW.category NOT IN ('经营资产', '经营负债', '现金与投资', '参照估值', '有息负债', '其他索取权') THEN
    RAISE EXCEPTION '请填写有效的类别';
  END IF;
  IF NEW.haircut IS NOT NULL AND (NEW.haircut < 0 OR NEW.haircut > 1) THEN RAISE EXCEPTION '折价必须在 0 到 1 之间'; END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS vi_biz_model_business_scope ON vi_biz_model_base;
CREATE TRIGGER vi_biz_model_business_scope BEFORE INSERT OR UPDATE ON vi_biz_model_base
  FOR EACH ROW EXECUTE FUNCTION vi_business_scope_guard();
DROP TRIGGER IF EXISTS vi_bs_item_business_scope ON vi_bs_item_base;
DROP TRIGGER IF EXISTS vi_bs_item_check ON vi_bs_item_base;
CREATE TRIGGER vi_bs_item_check BEFORE INSERT OR UPDATE ON vi_bs_item_base
  FOR EACH ROW EXECUTE FUNCTION vi_bs_item_guard();
DROP TRIGGER IF EXISTS vi_epv_business_scope ON vi_epv_base;
CREATE TRIGGER vi_epv_business_scope BEFORE INSERT OR UPDATE ON vi_epv_base
  FOR EACH ROW EXECUTE FUNCTION vi_business_scope_guard();
DROP TRIGGER IF EXISTS vi_growth_business_scope ON vi_growth_base;
CREATE TRIGGER vi_growth_business_scope BEFORE INSERT OR UPDATE ON vi_growth_base
  FOR EACH ROW EXECUTE FUNCTION vi_business_scope_guard();

-- 业务一旦被引用，不允许改变其所属公司或删除。
CREATE OR REPLACE FUNCTION vi_business_owner_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' OR NEW.company_id IS DISTINCT FROM OLD.company_id THEN
    IF EXISTS (SELECT 1 FROM vi_biz_model_base WHERE business_id = OLD.id)
       OR EXISTS (SELECT 1 FROM vi_epv_base WHERE business_id = OLD.id)
       OR EXISTS (SELECT 1 FROM vi_growth_base WHERE business_id = OLD.id) THEN
      RAISE EXCEPTION '业务仍被商业模式或估值引用，请先处理关联记录';
    END IF;
  END IF;
  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS vi_business_owner ON vi_business_base;
CREATE TRIGGER vi_business_owner BEFORE UPDATE OR DELETE ON vi_business_base
  FOR EACH ROW EXECUTE FUNCTION vi_business_owner_guard();

-- 统一设置只有一行（“全局”），删不掉；空库建好就有默认门槛 6%
ALTER TABLE vi_setting_base DROP CONSTRAINT IF EXISTS vi_setting_single;
ALTER TABLE vi_setting_base ADD CONSTRAINT vi_setting_single CHECK (name = '全局');
INSERT INTO vi_setting_base (name, hurdle, note) VALUES ('全局', 0.06, '全部公司统一使用的投资回报率要求；在这里改，所有估值同时更新。')
ON CONFLICT (name) DO NOTHING;
CREATE OR REPLACE FUNCTION vi_setting_keep() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN RAISE EXCEPTION '统一设置不能删除：全部估值都读这里的门槛，改数值即可'; END $$;
DROP TRIGGER IF EXISTS vi_setting_keep ON vi_setting_base;
CREATE TRIGGER vi_setting_keep BEFORE DELETE ON vi_setting_base FOR EACH ROW EXECUTE FUNCTION vi_setting_keep();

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
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'vi_moat_business_company_fk') THEN
    ALTER TABLE vi_moat_base ADD CONSTRAINT vi_moat_business_company_fk
      FOREIGN KEY (company_id, business_id) REFERENCES vi_business_base (company_id, id);
    ALTER TABLE vi_moat_base ADD CONSTRAINT vi_moat_business_requires_company
      CHECK (business_id IS NULL OR company_id IS NOT NULL);
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS vi_value_chain_business_idx ON vi_value_chain_base (company_id, business_id);
CREATE INDEX IF NOT EXISTS vi_competitor_business_idx ON vi_competitor_base (company_id, business_id);

CREATE INDEX IF NOT EXISTS vi_moat_business_idx ON vi_moat_base (company_id, business_id);

CREATE UNIQUE INDEX IF NOT EXISTS vi_biz_model_element_uidx
  ON vi_biz_model_base (company_id, business_id, element) NULLS NOT DISTINCT;
ALTER TABLE vi_biz_model_base ADD CONSTRAINT vi_biz_model_element_check
  CHECK (element IS NOT NULL AND element IN ('产品价值','获客交付','盈利公式','成本结构','资本循环'));
-- Both analysis maps belong to a business. The scoped self-FK also guards parent edits.
ALTER TABLE vi_value_chain_base
  ALTER COLUMN company_id SET NOT NULL,
  ALTER COLUMN business_id SET NOT NULL,
  ALTER COLUMN position SET NOT NULL,
  ADD CONSTRAINT vi_value_chain_position_check
    CHECK (position IS NOT NULL AND position IN ('上游','下游','监管','互补方')),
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
  ALTER COLUMN relation SET NOT NULL;
ALTER TABLE vi_competitor_base ADD CONSTRAINT vi_competitor_relation_check
  CHECK (relation IS NOT NULL AND relation IN ('直接竞争','替代品','潜在进入者','标杆对标'));
