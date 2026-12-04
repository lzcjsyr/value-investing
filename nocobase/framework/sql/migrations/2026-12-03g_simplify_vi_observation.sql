-- 2026-12-03g: 清理 vi_observation_base 孤儿记录并退役冗余字段 collected_at

BEGIN;

-- 1. 清理已删除指标留下的无主孤儿记录
DELETE FROM vi_observation_base WHERE metric_id IS NULL;

-- 2. 更新依赖视图（改用 updated_at + id 判定最新记录）
CREATE OR REPLACE VIEW vi_obs_current AS
SELECT
  o.metric_id,
  o.basis,
  o.period,
  o.obs_date,
  o.value,
  o.yoy,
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
  );

CREATE OR REPLACE VIEW vi_observation_calc AS
SELECT
  o.id,
  m.unit,
  m.source_kind,
  row_number() OVER (
    PARTITION BY o.metric_id, o.basis, o.obs_date
    ORDER BY o.updated_at DESC, o.id DESC
  ) = 1 AS is_current,
  o.value IS NOT NULL
    AND o.value >= COALESCE(m.valid_min, '-Infinity'::double precision)
    AND o.value <= COALESCE(m.valid_max, 'Infinity'::double precision) AS is_valid
FROM vi_observation_base o
LEFT JOIN vi_metric_base m ON m.id = o.metric_id;

-- 3. 重建界面视图与写入触发器（移除 collected_at）
DROP VIEW IF EXISTS vi_observation;

CREATE VIEW vi_observation AS
SELECT
  b.id,
  b.obs_date,
  b.period,
  b.basis,
  b.value,
  b.yoy,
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
      obs_date, period, basis, value, yoy, summary, metric_id, doc_id, raw_capture_id
    )
    VALUES (
      NEW.obs_date, NEW.period, COALESCE(NEW.basis, '时点'), NEW.value, NEW.yoy,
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
      yoy = NEW.yoy,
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

-- 4. 更新采集入库函数（采集时间保留在 vi_raw_capture_base.collected_at）
CREATE OR REPLACE FUNCTION public.vi_ingest()
RETURNS TABLE(raw_id bigint, status text)
LANGUAGE sql
AS $function$
WITH c AS (
  SELECT r.id, k.metric_id, k.url, x.parsed_date, x.parsed_value, x.decision
  FROM vi_raw_capture_base r
  JOIN vi_raw_capture_calc x ON x.id = r.id
  JOIN vi_collector_base k ON k.id = r.collector_id
  WHERE r.status = '待入库'
), ins AS (
  INSERT INTO vi_observation_base (metric_id, obs_date, value, raw_capture_id)
  SELECT metric_id, parsed_date, parsed_value, id
  FROM c WHERE decision = '可入库'
  RETURNING raw_capture_id
)
UPDATE vi_raw_capture_base r
SET status = CASE WHEN c.decision = '可入库' THEN '已入库'
                  WHEN c.decision = '抓取失败' THEN '抓取失败'
                  WHEN c.decision LIKE '重复%' THEN '重复未入库'
                  ELSE '校验失败' END
FROM c WHERE r.id = c.id
RETURNING r.id::bigint, r.status::text
$function$;

-- 5. 删除冗余列并完善注释
ALTER TABLE vi_observation_base DROP COLUMN IF EXISTS collected_at;

COMMENT ON COLUMN vi_observation_base.yoy IS '同比：留空由系统自动计算，仅在缺去年基数但原文披露了同比时手填';
COMMENT ON COLUMN vi_observation_base.summary IS '说明：可记录单期数据的口径、来源细节或补充备注';

-- 6. 恢复 vi_workbench 所有权
ALTER VIEW vi_obs_current OWNER TO vi_workbench;
ALTER VIEW vi_observation_calc OWNER TO vi_workbench;
ALTER VIEW vi_observation OWNER TO vi_workbench;
ALTER FUNCTION vi_observation_dml() OWNER TO vi_workbench;
ALTER FUNCTION vi_ingest() OWNER TO vi_workbench;

COMMIT;
