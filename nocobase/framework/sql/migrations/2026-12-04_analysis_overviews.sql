BEGIN;

-- A fresh seed may lack the legacy B1 division. Use the existing workbench boundaries
-- to create it only for companies with no divisions; preserve configured divisions.
WITH scope(company_code, market, business_name, boundary, capital_basis) AS (VALUES
  ('600900.SH', '长江干流水电及外送受电省份的电力市场', '长江干流水电',
    '三峡、葛洲坝、溪洛渡、向家坝、乌东德、白鹤滩六座电站的发电与售电；对外持股（国投电力、川投能源等）不在这里，在资产负债桥按账面计。', '企业'),
  ('002078.SZ', '中国文化纸、包装纸、生活与特种纸及制浆市场，涵盖老挝林浆供应', '林浆纸一体化',
    '文化用纸、包装纸、生活用纸、溶解浆与化机浆；国内山东、广西基地与老挝林浆基地。', '企业'),
  ('601668.SH', '中国房建与基建工程总承包及房地产开发市场', '建筑与地产（合并）',
    '房建、基建、勘察设计与地产开发（中海地产）合并为一块：旧模型只有集团口径的新签合同与收入转化率，还没有分板块的收入、利润率和资本。股权口径：现金、带息负债、少数股东都在资本与利润里，不进资产负债桥。', '股权')
)
INSERT INTO vi_business_base (company_id, code, name, boundary, sort, capital_basis, research_market)
SELECT c.id, 'B1', scope.business_name, scope.boundary, 1, scope.capital_basis, scope.market
FROM scope JOIN vi_company_base c ON c.code = scope.company_code
WHERE EXISTS (SELECT 1 FROM vi_business_base b WHERE b.company_id = c.id AND b.code = 'B1')
   OR NOT EXISTS (SELECT 1 FROM vi_business_base b WHERE b.company_id = c.id)
ON CONFLICT (company_id, code) DO UPDATE SET research_market = EXCLUDED.research_market
WHERE nullif(btrim(vi_business_base.research_market), '') IS NULL;

DO $$
DECLARE
  base_table text;
BEGIN
  FOREACH base_table IN ARRAY ARRAY['vi_biz_model_base', 'vi_value_chain_base', 'vi_competitor_base']
  LOOP
    EXECUTE format('UPDATE %I r SET business_id = b.id
      FROM vi_business_base b JOIN vi_company_base c ON c.id = b.company_id
      WHERE r.company_id = b.company_id AND r.business_id IS NULL AND b.code = ''B1''
        AND c.code IN (''600900.SH'', ''002078.SZ'', ''601668.SH'')', base_table);
  END LOOP;
END $$;

CREATE UNIQUE INDEX IF NOT EXISTS vi_biz_model_element_uidx
  ON vi_biz_model_base (company_id, business_id, element) NULLS NOT DISTINCT WHERE element IS NOT NULL;

UPDATE vi_value_chain_base v SET position = NULL, force = mapping.force
FROM (VALUES
  ('替代品', '替代品威胁'),
  ('潜在进入者', '新进入者威胁'),
  ('同业竞争', '行业内竞争')
) AS mapping(position, force)
WHERE v.position = mapping.position;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint
    WHERE conrelid = 'vi_value_chain_base'::regclass AND conname = 'vi_value_chain_position_check') THEN
    ALTER TABLE vi_value_chain_base ADD CONSTRAINT vi_value_chain_position_check
      CHECK (position IN ('上游供给', '本公司环节', '下游客户', '渠道与流量', '互补方', '监管'));
  END IF;
END $$;

COMMENT ON COLUMN vi_value_chain_base.position IS '环节：只填写产业链或生态位置；纯竞争角色可留空，由五力归类表示（可选：上游供给、本公司环节、下游客户、渠道与流量、互补方、监管）';

-- Preserve legacy numbers and their wording when the complete text is absent from the narrative.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute
    WHERE attrelid = 'vi_biz_model_base'::regclass AND attname = 'metric' AND NOT attisdropped) THEN
    UPDATE vi_biz_model_base
    SET content = concat_ws(E'\n\n', CASE WHEN nullif(btrim(content), '') IS NOT NULL THEN content END, '关键数字：' || btrim(metric))
    WHERE nullif(btrim(metric), '') IS NOT NULL
      AND strpos(coalesce(content, ''), btrim(metric)) = 0;
  END IF;
END $$;

-- PostgreSQL cannot remove a view column with CREATE OR REPLACE VIEW.
-- Preserve the workbench role and explicit grants when replacing the view.
DO $$
DECLARE
  view_owner name;
  view_acl aclitem[];
  privilege record;
BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute
    WHERE attrelid = 'vi_biz_model'::regclass AND attname = 'metric' AND NOT attisdropped) THEN
    SELECT pg_get_userbyid(relowner), relacl INTO view_owner, view_acl
    FROM pg_class WHERE oid = 'vi_biz_model'::regclass;

    DROP VIEW vi_biz_model;
    CREATE VIEW vi_biz_model AS
    SELECT id, code, element, title, content, trend, company_id, business_id, updated_at
    FROM vi_biz_model_base;
    EXECUTE format('ALTER VIEW vi_biz_model OWNER TO %I', view_owner);
    FOR privilege IN SELECT * FROM aclexplode(view_acl)
    LOOP
      IF privilege.grantee <> view_owner::regrole::oid THEN
        EXECUTE format('GRANT %s ON vi_biz_model TO %s%s', privilege.privilege_type,
          CASE WHEN privilege.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(privilege.grantee)) END,
          CASE WHEN privilege.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END);
      END IF;
    END LOOP;
  END IF;
END $$;

ALTER TABLE vi_biz_model_base DROP COLUMN IF EXISTS metric;
COMMENT ON VIEW vi_biz_model IS '商业模式拆解（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_biz_model_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_biz_model_base (code, element, title, content, trend, company_id, business_id) VALUES (NEW.code, NEW.element, NEW.title, NEW.content, NEW.trend, NEW.company_id, NEW.business_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_biz_model_base SET code = NEW.code, element = NEW.element, title = NEW.title, content = NEW.content, trend = NEW.trend, company_id = NEW.company_id, business_id = NEW.business_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_biz_model_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

DROP TRIGGER IF EXISTS vi_biz_model_dml ON vi_biz_model;
CREATE TRIGGER vi_biz_model_dml INSTEAD OF INSERT OR UPDATE OR DELETE
  ON vi_biz_model FOR EACH ROW EXECUTE FUNCTION vi_biz_model_dml();

COMMIT;
