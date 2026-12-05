-- vi_event_base.category 已不在新库结构中（01_schema.sql 由 spec.py 生成时即无此列），
-- vi_event 视图与 vi_event_dml 触发器也已由 03_ui.sql / 02_calc.sql 按 spec 生成，
-- 其中事项时间列是 occurred_at。本迁移在新库链条中无需任何变更。
BEGIN;
COMMIT;
