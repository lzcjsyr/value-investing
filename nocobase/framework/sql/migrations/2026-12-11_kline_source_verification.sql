-- 2026-12-11 Phase 4.1（续）：行情来源数值复核（腾讯 K 线四家 + 长江电力 Wind 行情）
-- 做法：重新调用腾讯不复权 K 线接口（appstock/app/kline/kline），与挂在这几条来源下的历史观察逐日比对；
--       登记地址原为 fqkline/get（返回前复权序列），与库内不复权数值对不上，一并更正。
BEGIN;
LOCK TABLE vi_source_base IN SHARE ROW EXCLUSIVE MODE;

-- 太阳纸业
UPDATE vi_source_base SET
  url='https://web.ifzq.gtimg.cn/appstock/app/kline/kline?param=sz002078,day',
  verify_status='数值已核对',
  notes=concat_ws(E'\n', nullif(notes,''),
    '2026-12-11 核验：与腾讯不复权 K 线逐日比对，244 条历史观察（2025-10-20—2026-10-21）全部一致；自动采集值 2026-11-04／11-05／12-11 的 13.99／13.99／14.20 亦等于当日收盘价。',
    '原登记地址为 fqkline/get（返回前复权序列，244 条全部对不上），已更正为不复权接口 kline/kline。')
WHERE id=929 AND verify_status='待核验';

-- 中国建筑
UPDATE vi_source_base SET
  url='https://web.ifzq.gtimg.cn/appstock/app/kline/kline?param=sh601668,day',
  verify_status='数值已核对',
  notes=concat_ws(E'\n', nullif(notes,''),
    '2026-12-11 核验：与腾讯不复权 K 线逐日比对，245 条历史观察（2025-10-20—2026-10-22）全部一致。自动采集值中 2026-11-05 的 4.64 采集于 13:36（盘中），当日收盘 4.65；2026-10-23 另有盘中值 4.55（收盘 4.50）。盘中值与「收盘价」口径不符，已单列为待处理项。',
    '原登记地址为 fqkline/get（返回前复权序列，245 条中 180 条对不上），已更正为不复权接口 kline/kline。')
WHERE id=930 AND verify_status='待核验';

-- 腾讯音乐
UPDATE vi_source_base SET
  url='https://web.ifzq.gtimg.cn/appstock/app/kline/kline?param=hk01698,day',
  verify_status='数值已核对',
  notes=concat_ws(E'\n', nullif(notes,''),
    '2026-12-11 核验：与腾讯不复权 K 线逐日比对，248 条历史观察（2025-10-20—2026-10-22）全部一致；2026-12-11 自动采集值 41.76 等于当日收盘价。',
    '原登记地址为 fqkline/get，已更正为不复权接口 kline/kline。')
WHERE id=1369 AND verify_status='待核验';

-- 港元兑人民币
UPDATE vi_source_base SET
  url='https://web.ifzq.gtimg.cn/appstock/app/kline/kline?param=whHKDCNY,day',
  verify_status='已抽样核对',
  notes=concat_ws(E'\n', nullif(notes,''),
    '2026-12-11 核验：263 条历史观察（2025-10-20—2026-10-22）中 262 条与腾讯外汇 K 线当前值一致；2026-10-22 库内 0.8507 与接口当前值 0.8515 不一致（外汇 K 线会被事后修订），该行未改动，待人工确认。最新值 0.8524 来自腾讯外汇即时报价（采集于 2026-12-11 20:19），与 K 线收盘 0.8527 不同。',
    '原登记地址为 fqkline/get，已更正为不复权接口 kline/kline。')
WHERE id=926 AND verify_status='待核验';

-- 小米集团（上一条迁移已置数值已核对，此处只更正登记地址）
UPDATE vi_source_base SET
  url='https://web.ifzq.gtimg.cn/appstock/app/kline/kline?param=hk01810,day',
  notes=concat_ws(E'\n', nullif(notes,''),
    '2026-12-11 核验：248 条历史观察（2025-10-20—2026-10-22）与腾讯不复权 K 线逐日一致。原登记地址为 fqkline/get，已更正为不复权接口 kline/kline。')
WHERE id=932 AND strpos(coalesce(notes,''), '原登记地址为 fqkline/get')=0;

-- 长江电力（Wind，无法访问原始服务）
UPDATE vi_source_base SET
  notes=concat_ws(E'\n', nullif(notes,''),
    '2026-12-11 核验：本条只挂 1 条观察（2026-09-18，28.27 元），与腾讯不复权 K 线当日收盘一致；无法访问 Wind 核对原始口径，维持待核验。')
WHERE id=928 AND verify_status='待核验' AND strpos(coalesce(notes,''), '2026-12-11 核验：')=0;

-- 变更日志
INSERT INTO vi_change_log_base (change_date,title,target,old_value,new_value,reason,basis,verification)
SELECT DATE '2026-12-11',
  '核验行情来源（腾讯 K 线四家）并更正登记地址',
  'vi_source_base 929／930／1369／926／932',
  '929／930／1369／926 为待核验；五条来源的地址登记为 fqkline/get',
  '929（太阳纸业）／930（中国建筑）／1369（腾讯音乐）改为数值已核对，926（港元兑人民币）改为已抽样核对；五条地址更正为不复权接口 kline/kline；926 的 2026-10-22 一行不一致，未改动',
  'Phase 4.1 核验待核来源；库内数值为不复权口径，原登记地址无法复现',
  '腾讯不复权 K 线接口逐日比对（2026-12-11）',
  '太阳纸业 244／244、中国建筑 245／245、腾讯音乐 248／248、小米 248／248 零差异；港元兑人民币 262／263，差异行为 2026-10-22'
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base WHERE title='核验行情来源（腾讯 K 线四家）并更正登记地址');

COMMIT;
