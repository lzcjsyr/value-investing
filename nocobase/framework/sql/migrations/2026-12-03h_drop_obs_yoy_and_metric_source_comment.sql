-- 2026-12-03h: 物理退役 vi_observation_base.yoy（改由 vi_obs_current 视图自动计算同比），并优化 vi_metric_base.source_name 注释

BEGIN;

-- 1. 更新 vi_obs_current：按同指标、同口径、去年同期自动计算 yoy
CREATE OR REPLACE VIEW vi_obs_current AS
WITH base AS (
  SELECT
    o.metric_id,
    o.basis,
    o.period,
    o.obs_date,
    o.value,
    o.id
  FROM vi_observation_base o
  JOIN vi_metric_base m ON m.id = o.metric_id
  WHERE o.value IS NOT NULL
    AND o.value >= COALESCE(m.valid_min, '-Infinity'::double precision)
    AND o.value <= COALESCE(m.valid_max, 'Infinity'::double precision)
    AND NOT EXISTS (
      SELECT 1
      FROM vi_observation_base o2
      WHERE o2.metric_id = o.metric_id
        AND o2.obs_date = o.obs_date
        AND NOT o2.basis IS DISTINCT FROM o.basis
        AND (
          o2.updated_at > o.updated_at
          OR (NOT o2.updated_at IS DISTINCT FROM o.updated_at AND o2.id > o.id)
        )
    )
)
SELECT
  b.metric_id,
  b.basis,
  b.period,
  b.obs_date,
  b.value,
  CASE
    WHEN prev.value IS NOT NULL AND prev.value > 0 THEN b.value / prev.value - 1
    ELSE NULL::double precision
  END AS yoy,
  b.id
FROM base b
LEFT JOIN base prev
  ON prev.metric_id = b.metric_id
 AND NOT prev.basis IS DISTINCT FROM b.basis
 AND b.period ~ '^\d{4}'
 AND prev.period = ((substring(b.period FROM 1 FOR 4)::int - 1)::text || substring(b.period FROM 5));

-- 2. 重建 vi_observation 界面视图与写入触发器（移除 yoy）
DROP VIEW IF EXISTS vi_observation;

CREATE VIEW vi_observation AS
SELECT
  b.id,
  b.obs_date,
  b.period,
  b.basis,
  b.value,
  b.summary,
  b.metric_id,
  b.doc_id,
  b.raw_capture_id,
  c.unit,
  c.source_kind,
  c.is_current,
  c.is_valid,
  b.updated_at
FROM vi_observation_base b
LEFT JOIN vi_observation_calc c ON c.id = b.id;

COMMENT ON VIEW vi_observation IS '逐期数据（界面视图：输入列＋自动计算列）';

CREATE OR REPLACE FUNCTION vi_observation_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_observation_base (
      obs_date, period, basis, value, summary, metric_id, doc_id, raw_capture_id
    )
    VALUES (
      NEW.obs_date, NEW.period, COALESCE(NEW.basis, '时点'), NEW.value,
      NEW.summary, NEW.metric_id, NEW.doc_id, NEW.raw_capture_id
    )
    RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_observation_base
    SET
      obs_date = NEW.obs_date,
      period = NEW.period,
      basis = COALESCE(NEW.basis, '时点'),
      value = NEW.value,
      summary = NEW.summary,
      metric_id = NEW.metric_id,
      doc_id = NEW.doc_id,
      raw_capture_id = NEW.raw_capture_id
    WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_observation_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_observation_dml
INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_observation
FOR EACH ROW EXECUTE FUNCTION vi_observation_dml();

-- 3. 删除冗余列 yoy，更新 vi_metric_base.source_name 注释
ALTER TABLE vi_observation_base DROP COLUMN IF EXISTS yoy;

COMMENT ON COLUMN vi_metric_base.source_name IS '取数说明：指标的取数渠道、口径或脚本说明；每期具体文档出处挂在逐期数据的「数据来源」上';

-- 4. 恢复 vi_workbench 所有权
ALTER VIEW vi_obs_current OWNER TO vi_workbench;
ALTER VIEW vi_observation OWNER TO vi_workbench;
ALTER FUNCTION vi_observation_dml() OWNER TO vi_workbench;

COMMIT;
