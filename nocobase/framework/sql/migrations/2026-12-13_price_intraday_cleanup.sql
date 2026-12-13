-- 2026-12-13 任务 #19：收盘价指标里的盘中采集值
-- 背景：采集器在交易时段运行时，把「即时价」写进了「收盘价」指标。共 10 条观察与收盘价口径不符
--       （2026-10-23 四家各 1 条、2026-10-26 两家各 1 条、2026-11-05 四家各 1 条）。
-- 证据：2026-12-13 重新调用腾讯不复权 K 线（appstock/app/kline/kline）逐日取数核对。
--       库内 2026-12-11 的收盘值与 K 线完全一致（002078 14.20、601668 4.69、600900 30.64、01810 24.10、01698 41.76），
--       说明盘后采集的即时价等于收盘价，只有盘中采集的 10 条不等。
-- 做法：
--   1) 2026-10-23 的 4 条盘中值与同日已有的收盘值重复（周六 11:40 补采的那条才是收盘价）→ 删除盘中重复行；
--   2) 2026-10-26、2026-11-05 的 5 条盘中值没有同日收盘值 → 按 K 线当日收盘更正数值，
--      raw_capture_id 置空（原采集记录与更正后的数值不再对应），原值、采集时刻与新来源写进 summary；
--   3) 002078 的 2026-11-05 盘中值 13.99 恰好等于当日收盘价，数值无需更正，只在变更日志留痕。
BEGIN;
LOCK TABLE vi_observation_base IN SHARE ROW EXCLUSIVE MODE;

-- 1) 删除 2026-10-23 的盘中重复行（同日已有周六补采的收盘值）
DELETE FROM vi_observation_base
WHERE id = 3097 AND obs_date = DATE '2026-10-23' AND value = 12.92 AND raw_capture_id = 145;   -- 002078 盘中 12.92，收盘 12.90（行 3105）
DELETE FROM vi_observation_base
WHERE id = 3094 AND obs_date = DATE '2026-10-23' AND value = 27.1 AND raw_capture_id = 150;    -- 01810 盘中 27.10，收盘 26.80（行 3109）
DELETE FROM vi_observation_base
WHERE id = 3095 AND obs_date = DATE '2026-10-23' AND value = 29.85 AND raw_capture_id = 142;   -- 600900 盘中 29.85，收盘 29.45（行 3104）
DELETE FROM vi_observation_base
WHERE id = 3099 AND obs_date = DATE '2026-10-23' AND value = 4.55 AND raw_capture_id = 147;    -- 601668 盘中 4.55，收盘 4.50（行 3106）

-- 2) 按 K 线收盘更正 5 条没有同日收盘值的盘中行
UPDATE vi_observation_base SET
  value = 13.02,
  raw_capture_id = NULL,
  summary = '原为盘中采集值 12.95（采集于 2026-10-26 11:56，raw_capture #173），与「收盘价」口径不符；'
            '2026-12-13 按腾讯不复权 K 线（002078.SZ-S025，https://web.ifzq.gtimg.cn/appstock/app/kline/kline?param=sz002078,day）当日收盘更正为 13.02。'
WHERE id = 3664 AND obs_date = DATE '2026-10-26' AND value = 12.95 AND raw_capture_id = 173;

UPDATE vi_observation_base SET
  value = 29.86,
  raw_capture_id = NULL,
  summary = '原为盘中采集值 29.62（采集于 2026-10-26 13:10，raw_capture #178），与「收盘价」口径不符；'
            '2026-12-13 按腾讯不复权 K 线（600900.SH-S037，https://web.ifzq.gtimg.cn/appstock/app/kline/kline?param=sh600900,day）当日收盘更正为 29.86。'
WHERE id = 3995 AND obs_date = DATE '2026-10-26' AND value = 29.62 AND raw_capture_id = 178;

UPDATE vi_observation_base SET
  value = 29.28,
  raw_capture_id = NULL,
  summary = '原为盘中采集值 29.16（采集于 2026-11-05 13:34，raw_capture #217），与「收盘价」口径不符；'
            '2026-12-13 按腾讯不复权 K 线（600900.SH-S037，https://web.ifzq.gtimg.cn/appstock/app/kline/kline?param=sh600900,day）当日收盘更正为 29.28。'
WHERE id = 10413 AND obs_date = DATE '2026-11-05' AND value = 29.16 AND raw_capture_id = 217;

UPDATE vi_observation_base SET
  value = 4.65,
  raw_capture_id = NULL,
  summary = '原为盘中采集值 4.64（采集于 2026-11-05 13:36，raw_capture #222），与「收盘价」口径不符；'
            '2026-12-13 按腾讯不复权 K 线（601668.SH-S027，https://web.ifzq.gtimg.cn/appstock/app/kline/kline?param=sh601668,day）当日收盘更正为 4.65。'
WHERE id = 10417 AND obs_date = DATE '2026-11-05' AND value = 4.64 AND raw_capture_id = 222;

UPDATE vi_observation_base SET
  value = 31.3,
  raw_capture_id = NULL,
  summary = '原为盘中采集值 31.08（采集于 2026-11-05 13:36，raw_capture #225），与「收盘价」口径不符；'
            '2026-12-13 按腾讯不复权 K 线（01810.HK-S021，https://web.ifzq.gtimg.cn/appstock/app/kline/kline?param=hk01810,day）当日收盘更正为 31.30。'
WHERE id = 10420 AND obs_date = DATE '2026-11-05' AND value = 31.08 AND raw_capture_id = 225;

-- 3) 来源行留痕：原备注里的「已单列为待处理项」到此关闭
UPDATE vi_source_base SET notes = concat_ws(E'\n', nullif(notes, ''),
  '2026-12-13 处理完毕：2026-10-23 盘中值已删除（同日收盘值另有一条），2026-11-05 盘中值 4.64 已按本来源当日收盘更正为 4.65。')
WHERE id = 930 AND strpos(coalesce(notes, ''), '2026-12-13 处理完毕') = 0;

UPDATE vi_source_base SET notes = concat_ws(E'\n', nullif(notes, ''),
  '2026-12-13 处理完毕：2026-10-23 盘中值 12.92 已删除（同日收盘值 12.90 另有一条），2026-10-26 盘中值 12.95 已按本来源当日收盘更正为 13.02；2026-11-05 盘中值 13.99 恰等于当日收盘价，未改。')
WHERE id = 929 AND strpos(coalesce(notes, ''), '2026-12-13 处理完毕') = 0;

UPDATE vi_source_base SET notes = concat_ws(E'\n', nullif(notes, ''),
  '2026-12-13 处理完毕：2026-10-23 盘中值 27.10 已删除（同日收盘值 26.80 另有一条），2026-11-05 盘中值 31.08 已按本来源当日收盘更正为 31.30。')
WHERE id = 932 AND strpos(coalesce(notes, ''), '2026-12-13 处理完毕') = 0;

UPDATE vi_source_base SET notes = concat_ws(E'\n', nullif(notes, ''),
  '2026-12-13 处理完毕：2026-10-23 盘中值 29.85 已删除（同日收盘值 29.45 另有一条），2026-10-26 盘中值 29.62、2026-11-05 盘中值 29.16 已按本来源当日收盘分别更正为 29.86、29.28。')
WHERE id = 1479 AND strpos(coalesce(notes, ''), '2026-12-13 处理完毕') = 0;

-- 变更日志
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13',
  '收盘价指标：删除盘中重复值并按 K 线收盘更正',
  'vi_observation_base 3097／3664（太阳纸业）',
  '2026-10-23 盘中 12.92；2026-10-26 盘中 12.95',
  '删除 10-23 盘中行（同日收盘 12.90 已在库）；10-26 更正为 13.02',
  '采集器在交易时段运行时把即时价写进了「收盘价」指标，与指标口径不符',
  '腾讯不复权 K 线（002078.SZ-S025）2026-10-26 收盘 13.02；2026-11-05 盘中值 13.99 恰等于收盘价，未改',
  '2026-12-13 重新取数逐日核对；库内 2026-12-11 收盘 14.20 与 K 线一致',
  2;

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13',
  '收盘价指标：删除盘中重复值并按 K 线收盘更正',
  'vi_observation_base 3095／3995／10413（长江电力）',
  '2026-10-23 盘中 29.85；2026-10-26 盘中 29.62；2026-11-05 盘中 29.16',
  '删除 10-23 盘中行（同日收盘 29.45 已在库）；10-26 更正为 29.86；11-05 更正为 29.28',
  '采集器在交易时段运行时把即时价写进了「收盘价」指标，与指标口径不符',
  '腾讯不复权 K 线（600900.SH-S037）2026-10-26 收盘 29.86、2026-11-05 收盘 29.28',
  '2026-12-13 重新取数逐日核对；库内 2026-12-11 收盘 30.64 与 K 线一致',
  1;

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13',
  '收盘价指标：删除盘中重复值并按 K 线收盘更正',
  'vi_observation_base 3099／10417（中国建筑）',
  '2026-10-23 盘中 4.55；2026-11-05 盘中 4.64',
  '删除 10-23 盘中行（同日收盘 4.50 已在库）；11-05 更正为 4.65',
  '采集器在交易时段运行时把即时价写进了「收盘价」指标，与指标口径不符',
  '腾讯不复权 K 线（601668.SH-S027）2026-11-05 收盘 4.65',
  '2026-12-13 重新取数逐日核对；库内 2026-12-11 收盘 4.69 与 K 线一致',
  7;

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13',
  '收盘价指标：删除盘中重复值并按 K 线收盘更正',
  'vi_observation_base 3094／10420（小米集团）',
  '2026-10-23 盘中 27.10；2026-11-05 盘中 31.08',
  '删除 10-23 盘中行（同日收盘 26.80 已在库）；11-05 更正为 31.30',
  '采集器在交易时段运行时把即时价写进了「收盘价」指标，与指标口径不符',
  '腾讯不复权 K 线（01810.HK-S021）2026-11-05 收盘 31.30',
  '2026-12-13 重新取数逐日核对；库内 2026-12-11 收盘 24.10 与 K 线一致',
  21;

COMMIT;
