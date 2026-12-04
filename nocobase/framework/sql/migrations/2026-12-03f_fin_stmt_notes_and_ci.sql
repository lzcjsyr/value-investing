-- 2026-12-03f: 为 vi_fin_stmt_base 增加 notes 列，并规整腾讯音乐利润表其他综合收益的措辞拆分科目

BEGIN;

-- 1. 增加 notes 列并添加注释
ALTER TABLE vi_fin_stmt_base
  ADD COLUMN IF NOT EXISTS notes text;

COMMENT ON COLUMN vi_fin_stmt_base.notes IS '备注：重点记录科目名称变更、措辞归并（如原报英文科目名）或分类调整等情况';

-- 2. 重建 vi_fin_stmt 视图与触发器（保留 vi_workbench 所有权）
DROP VIEW IF EXISTS vi_fin_stmt;

CREATE VIEW vi_fin_stmt AS
SELECT
  id,
  period,
  period_end,
  stmt,
  item,
  seq,
  amount,
  company_id,
  updated_at,
  currency,
  unit,
  doc_id,
  notes
FROM vi_fin_stmt_base;

COMMENT ON VIEW vi_fin_stmt IS '财务报表（界面视图）';

CREATE OR REPLACE FUNCTION vi_fin_stmt_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_fin_stmt_base (
      period, period_end, stmt, item, seq, amount, company_id, currency, unit, doc_id, notes
    )
    VALUES (
      NEW.period, NEW.period_end, NEW.stmt, NEW.item, NEW.seq, NEW.amount,
      NEW.company_id, NEW.currency, NEW.unit, NEW.doc_id, NEW.notes
    )
    RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_fin_stmt_base
    SET
      period = NEW.period,
      period_end = NEW.period_end,
      stmt = NEW.stmt,
      item = NEW.item,
      seq = NEW.seq,
      amount = NEW.amount,
      company_id = NEW.company_id,
      currency = NEW.currency,
      unit = NEW.unit,
      doc_id = NEW.doc_id,
      notes = NEW.notes
    WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_fin_stmt_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_fin_stmt_dml
INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_fin_stmt
FOR EACH ROW EXECUTE FUNCTION vi_fin_stmt_dml();

ALTER VIEW vi_fin_stmt OWNER TO vi_workbench;
ALTER FUNCTION vi_fin_stmt_dml() OWNER TO vi_workbench;

-- 3. 规整腾讯音乐（01698.HK）利润表其他综合收益英文措辞，原报科目留痕写入 notes
UPDATE vi_fin_stmt_base
SET
  notes = COALESCE(NULLIF(notes, ''), '原报科目：' || replace(item, '其他综合收益：', '') || '（名称规范化）'),
  item = '其他综合收益：金融资产公允价值变动'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
  AND stmt = '利润表'
  AND item LIKE '其他综合收益：Fair value changes on financial assets%';

UPDATE vi_fin_stmt_base
SET
  notes = COALESCE(NULLIF(notes, ''), '原报科目：' || replace(item, '其他综合收益：', '') || '（名称规范化，对应不可重分类项）'),
  item = '其他综合收益：货币折算差额（不可重分类）'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
  AND stmt = '利润表'
  AND item = '其他综合收益：Currency translation differences';

UPDATE vi_fin_stmt_base
SET
  notes = COALESCE(NULLIF(notes, ''), '原报科目：' || replace(item, '其他综合收益：', '') || '（历年措辞微调归并）'),
  item = '其他综合收益：应占联营公司其他综合收益'
WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '01698.HK')
  AND stmt = '利润表'
  AND item LIKE '其他综合收益：Share of other comprehensive%';

COMMIT;
