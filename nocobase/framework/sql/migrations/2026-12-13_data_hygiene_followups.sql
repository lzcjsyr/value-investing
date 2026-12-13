-- Phase 4.2 遗留与数据卫生收尾（2026-12-13）
-- 1) 实体 vs_us 去掉研究推导句与卖方口径（用户口径：研究推导不是事实，这类全部清掉；卖方汇编不算出处）
-- 2) 腾讯音乐 D016 删除无出处的 2026-07 观察（用户口径：无出处就删除）
-- 3) 中国建筑 2026M09 三条经营简报观察补挂来源行
-- 4) 长江电力三个 Wind 日频指标 source_kind 更正为「手工整理」（序列止于 2026-09-17、无启用采集源）
-- 5) 五家公司价格回补观察（doc_id 为空且无采集记录）补挂腾讯 K 线来源行

BEGIN;

-- ============================================================
-- 一、实体 vs_us 清理
-- ============================================================

CREATE TEMP TABLE tmp_entity_fix (
  id bigint PRIMARY KEY,
  vs_us text,
  log_title text,
  basis text,
  verification text,
  company_id bigint
) ON COMMIT DROP;

INSERT INTO tmp_entity_fix (id, vs_us, log_title, basis, verification, company_id) VALUES
(312, '对照意义：抽水蓄能是长江电力的新方向；南网储能已在运，ROE 约 7.5%（2025 年归母净利÷期末归母净资产 7.46%；年报加权平均 7.66%）。',
 '南网储能 vs_us 删除卖方规模口径与推导句',
 '南网储能 2025 年年度报告（600900.SH-S038）；抽蓄项目进展以 600900.SH-F007 为准',
 '删除「在建约 800—900 万千瓦、2028 年起投产」（卖方转述，已同步从 F007 删除）与「说明抽蓄是受管制的合理回报」（推导）', 1),
(322, '规模远超小米但利润率低（全年净利指引约 30 亿元）。',
 '零跑汽车 vs_us 删除推导句',
 '01810.HK-F042（零跑 2026 年中期业绩电话会 CFO 口径，公开报道）',
 '删除「说明卖得多不等于赚得多」（推导），保留公司净利指引', 21),
(406, '对照意义：付费率比腾讯音乐高约 14 个百分点；毛利率只有 30% 出头。',
 'Spotify vs_us 删除推导句',
 '库内 01698.HK-T003（Spotify 毛利率）与腾讯音乐付费率指标（公开财报口径）',
 '删除两句「说明…」（推导），保留可核对的差值与毛利率', 11);

CREATE TEMP TABLE tmp_entity_old AS
SELECT e.id, e.vs_us AS old_vs
FROM vi_entity_base e
JOIN tmp_entity_fix t ON t.id = e.id;

UPDATE vi_entity_base e
SET vs_us = t.vs_us,
    updated_at = now()
FROM tmp_entity_fix t
WHERE e.id = t.id;

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13', t.log_title,
       'vi_entity_base id ' || t.id || ' vs_us',
       o.old_vs, t.vs_us,
       '用户决定：研究推导不是事实，这类全部清掉；卖方汇编不算出处',
       t.basis, t.verification, t.company_id
FROM tmp_entity_fix t
JOIN tmp_entity_old o ON o.id = t.id
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = t.company_id AND l.title = t.log_title);

-- ============================================================
-- 二、腾讯音乐 D016：删除无出处的 2026-07 观察
-- ============================================================

WITH del AS (
  DELETE FROM vi_observation_base o
  WHERE o.id = 6184 AND o.metric_id = 133 AND o.doc_id = 1349
  RETURNING o.id, o.period, o.obs_date, o.value, o.summary
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13', '腾讯音乐 D016 删除无出处的 2026-07 观察',
       'vi_observation_base id 6184（01698.HK-D016，2026M07）',
       format('%s＝%s 百万；%s', del.period, del.value, del.summary), '（已删除）',
       '用户决定：无出处就删除',
       '公开检索未找到 2026 年 7 月汽水音乐月活的统计机构、原始报告或链接；2026-06 为 QuestMobile 1.67 亿（虎嗅转引，doc_id 1348）',
       '删除后 D016 止于 2026-06；口径提示写入指标备注', 11
FROM del
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 D016 删除无出处的 2026-07 观察');

UPDATE vi_source_base
SET notes = coalesce(notes, '') || E'\n2026-12-13：其唯一观察（2026M07，1.70 亿）因无统计机构、原始报告或链接，按「无出处即删除」已删除；本条无观察引用。',
    updated_at = now()
WHERE id = 1349;

UPDATE vi_metric_base
SET notes = CASE WHEN coalesce(notes, '') = '' THEN '' ELSE notes || E'\n' END
             || '2026-12-13：2026-07 观察（1.70 亿）因无出处已删除，系列止于 2026-06（QuestMobile 1.67 亿，虎嗅转引）。口径提示：2026-10 易观千帆口径为 1.59 亿（钛媒体 2026-12-12），与本系列 QuestMobile 口径不可直接比较。',
    updated_at = now()
WHERE id = 133;

-- ============================================================
-- 三、中国建筑 2026M09 经营简报观察补挂来源行
-- ============================================================

WITH upd AS (
  UPDATE vi_observation_base o
  SET doc_id = 869,
      updated_at = now()
  WHERE o.id IN (4088, 4089, 4090) AND o.doc_id IS NULL
  RETURNING o.id
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13', '中国建筑 2026M09 经营简报观察补挂来源行',
       'vi_observation_base id 4088、4089、4090（601668.SH-D022／D023／D024，2026M09）',
       'doc_id 为空', 'doc_id＝869（601668.SH-S005 2026 年经营情况简报 1—6、1—7、1—8、1—9 月）',
       'Phase 4.2 遗留：同月份的三季度累计行已挂 S005，月度行漏挂',
       '601668.SH-S005（已读原文）', format('共挂接 %s 行', s.n), 7
FROM (SELECT count(*) AS n FROM upd) s
WHERE s.n > 0
  AND NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 2026M09 经营简报观察补挂来源行');

-- ============================================================
-- 四、长江电力 Wind 日频指标 source_kind 更正
-- ============================================================

WITH upd AS (
  UPDATE vi_metric_base m
  SET source_kind = '手工整理',
      notes = CASE WHEN coalesce(m.notes, '') = '' THEN '' ELSE m.notes || E'\n' END
               || '2026-12-13：Wind 原始口径已无法访问，序列止于 2026-09-17（2026-08/09 手工备份），无启用采集源；source_kind 由「自动采集」更正为「手工整理」，不再计入 C12 自动采集高频观察。',
      updated_at = now()
  WHERE m.id IN (5, 6, 7) AND m.source_kind = '自动采集'
  RETURNING m.id
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13', '长江电力 Wind 日频指标 source_kind 更正为手工整理',
       'vi_metric_base id 5、6、7（SX.LEVEL.WIND、SX.INFLOW.WIND、XJB.INFLOW.WIND）',
       'source_kind＝自动采集', 'source_kind＝手工整理',
       '指标备注写明为 2026-08/09 手工备份，序列止于 2026-09-17 且无启用采集源；C12 只统计自动采集的高频观察',
       '采集源表仅 SX.LEVEL（id 4）有启用采集器；Wind 原始口径无法访问',
       format('共更正 %s 个指标；更正前后 C12 均为 0 条无效观察', s.n), 1
FROM (SELECT count(*) AS n FROM upd) s
WHERE s.n > 0
  AND NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 Wind 日频指标 source_kind 更正为手工整理');

UPDATE vi_metric_base
SET notes = replace(notes, 'Wind 仍在更新但存在负值，暂未接入自动采集', 'Wind 原始口径已无法访问，序列止于 2026-09-17，无启用采集源'),
    updated_at = now()
WHERE id = 7
  AND notes LIKE '%Wind 仍在更新但存在负值，暂未接入自动采集%';

-- ============================================================
-- 五、价格回补观察补挂腾讯 K 线来源行
-- ============================================================

WITH upd AS (
  UPDATE vi_observation_base o
  SET doc_id = s.id,
      updated_at = now()
  FROM vi_metric_base m
  JOIN vi_source_base s
    ON s.code = CASE m.code
                  WHEN '600900.SH.PRICE' THEN '600900.SH-S037'
                  WHEN '002078.SZ.PRICE' THEN '002078.SZ-S025'
                  WHEN '601668.SH.PRICE' THEN '601668.SH-S027'
                  WHEN '01698.HK.PRICE' THEN '01698.HK-S078'
                  WHEN '01810.HK.PRICE' THEN '01810.HK-S021'
                END
  WHERE o.metric_id = m.id
    AND m.code LIKE '%.PRICE'
    AND o.doc_id IS NULL
    AND o.raw_capture_id IS NULL
  RETURNING o.id, m.code AS metric_code, s.code AS src_code, m.company_id
)
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13', '价格回补观察补挂腾讯 K 线来源行',
       'vi_observation_base ' || u.metric_code || '（doc_id 为空且无采集记录的补录行）',
       'doc_id 为空', 'doc_id＝' || u.src_code,
       'Phase 4.2 遗留：2026-12-13 回补的缺日观察只在 summary 写了来源编号，未挂 doc_id',
       'backfill_price.py 的 SOURCE_CODE 映射；各公司腾讯 K 线来源行（数值已核对）',
       format('共挂接 %s 行', u.n), u.company_id
FROM (SELECT metric_code, src_code, company_id, count(*) AS n FROM upd GROUP BY 1, 2, 3) u
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = u.company_id AND l.title = '价格回补观察补挂腾讯 K 线来源行');

COMMIT;
