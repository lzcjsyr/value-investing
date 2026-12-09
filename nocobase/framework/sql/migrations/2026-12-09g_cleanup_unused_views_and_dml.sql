-- 清理已无任何调用方的历史视图与退役旧表留下的孤儿 DML 触发器函数（幂等可重跑）
-- 1) vi_fin_metric：原专供 vi_check_eval 壁垒年度自动检查使用，2026-12-09e 删除 vi_check_eval 后 0 依赖。
-- 2) 12 个 vi_*_dml()：早期 Greenwald 估值重构前退役旧表遗留的触发器函数，0 个触发器挂载。
BEGIN;

DROP VIEW IF EXISTS vi_fin_metric;

DROP FUNCTION IF EXISTS
  vi_assumption_dml(),
  vi_fin_forecast_dml(),
  vi_fin_history_dml(),
  vi_forecast_dml(),
  vi_line_dml(),
  vi_model_dml(),
  vi_period_data_dml(),
  vi_scenario_dml(),
  vi_sotp_item_dml(),
  vi_sotp_segment_dml(),
  vi_trial_dml(),
  vi_val_input_dml();

COMMIT;
