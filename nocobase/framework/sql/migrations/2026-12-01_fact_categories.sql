BEGIN;

-- A few seed scripts still import the historical labels. Normalize them as facts are written.
CREATE OR REPLACE FUNCTION vi_normalize_fact_category() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  NEW.category := CASE NEW.category
    WHEN '资本开支' THEN '财务'
    WHEN '分红' THEN '财务'
    WHEN '债务' THEN '财务'
    WHEN '估值方法' THEN '财务'
    WHEN '治理' THEN '治理与监管'
    WHEN '政策' THEN CASE
      WHEN NEW.title ~ '化债回款|政府逾期债权' THEN '财务'
      WHEN NEW.title ~ '长协电价|各电站定价方式' THEN '经营'
      ELSE '治理与监管' END
    WHEN '水文' THEN '经营'
    WHEN '其他' THEN CASE
      WHEN NEW.title = '外盘浆价' OR NEW.title LIKE '浆价：外盘%' THEN '宏观'
      ELSE '经营' END
    ELSE NEW.category END;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS vi_fact_category_normalize ON vi_fact_base;
CREATE TRIGGER vi_fact_category_normalize
  BEFORE INSERT OR UPDATE OF category ON vi_fact_base
  FOR EACH ROW EXECUTE FUNCTION vi_normalize_fact_category();

UPDATE vi_fact_base SET category = category
WHERE category IN ('资本开支', '分红', '债务', '估值方法', '治理', '政策', '水文', '其他');

ALTER TABLE vi_fact_base DROP CONSTRAINT IF EXISTS vi_fact_category_check;
ALTER TABLE vi_fact_base ADD CONSTRAINT vi_fact_category_check
  CHECK (category IN ('宏观', '经营', '财务', '治理与监管'));

COMMENT ON COLUMN vi_fact_base.category IS '类别（可选：宏观、经营、财务、治理与监管）';

-- Older research databases also store dropdown options in collection metadata.
DO $$
DECLARE choices constant jsonb := '[{"value": "宏观", "label": "宏观", "color": "cyan"}, {"value": "经营", "label": "经营", "color": "blue"}, {"value": "财务", "label": "财务", "color": "geekblue"}, {"value": "治理与监管", "label": "治理与监管", "color": "purple"}]'::jsonb;
BEGIN
  IF to_regclass('public.fields') IS NOT NULL THEN
    UPDATE public.fields
    SET options = (coalesce(options::jsonb, '{}'::jsonb)
                   || jsonb_build_object('enum', choices,
                     'uiSchema', coalesce(options::jsonb->'uiSchema', '{}'::jsonb)
                       || jsonb_build_object('enum', choices, 'title', '类别')))::json
    WHERE "collectionName" = 'vi_fact' AND name = 'category';
  END IF;
END;
$$;

COMMIT;
