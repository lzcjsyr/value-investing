BEGIN;
ALTER TABLE vi_event_base DROP CONSTRAINT IF EXISTS vi_event_tracking_status_check;

UPDATE vi_event_base
SET status = CASE WHEN status = '已完成' THEN '已结束' ELSE '跟踪中' END
WHERE status IN ('进行中', '持续', '待观察', '已完成');

ALTER TABLE vi_event_base ADD CONSTRAINT vi_event_tracking_status_check
  CHECK (status IN ('跟踪中', '已结束'));

COMMENT ON COLUMN vi_event_base.status IS '跟踪状态（可选：跟踪中、已结束）';

-- Older research databases also store dropdown options in collection metadata.
DO $$
DECLARE choices constant jsonb := '[{"value": "跟踪中", "label": "跟踪中", "color": "blue"}, {"value": "已结束", "label": "已结束", "color": "green"}]'::jsonb;
BEGIN
  IF to_regclass('public.fields') IS NOT NULL THEN
    UPDATE public.fields
    SET options = (coalesce(options::jsonb, '{}'::jsonb)
                   || jsonb_build_object('enum', choices,
                     'uiSchema', coalesce(options::jsonb->'uiSchema', '{}'::jsonb)
                       || jsonb_build_object('enum', choices, 'title', '跟踪状态')))::json
    WHERE "collectionName" = 'vi_event' AND name = 'status';
  END IF;
END;
$$;

COMMIT;
