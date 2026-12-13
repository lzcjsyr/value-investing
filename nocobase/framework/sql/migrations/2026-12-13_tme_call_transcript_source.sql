-- 腾讯音乐 F012／F013 改挂公开转录来源（2026-12-13）
-- 背景：两条事实为「已核验」，但来源 01698.HK-S007 状态为「仅定位入口」（官方回放入口，问答文字取自第三方转录）。
--       本轮取得公开转录与摘要（Alpha Spread、Nasdaq/MarketBeat、Webull、财报狗），登记为新来源并改挂；
--       S007 保留为官方回放入口，不再被事实引用。

BEGIN;

INSERT INTO vi_source_base (company_id, title, publisher, publish_date, url, classification, verify_status, summary, notes)
SELECT c.id,
       '腾讯音乐 2026 年二季度业绩电话会公开转录与摘要（2026-08-11）',
       'Alpha Spread、Nasdaq（MarketBeat）、Webull、财报狗',
       DATE '2026-08-11',
       'https://www.alphaspread.com/security/lse/0a2z/earnings-calls/q2-2026',
       '业绩交流', '已读原文',
       'CEO 梁柱：竞争对高价值用户（SVIP）影响不大，受影响的是轻度与休闲用户；策略是稳住 SVIP 基本盘并增加权益，包括周边商品、演出，以及喜马拉雅并入后的高价值长音频。CFO：下半年毛利率预计同比小幅下降，全年销售及运营费用小幅上升，净利率小幅下降，EBITDA 小幅上升；渠道投放转向更高回报项目，恢复喜马拉雅投放。',
       '第三方平台对 2026-08-11 业绩电话会的公开转录与摘要，措辞以官方录音为准。Nasdaq（MarketBeat）：https://www.nasdaq.com/articles/tencent-music-entertainment-group-q2-earnings-call-highlights ；Webull 转录：https://www.webull.com/news/15424387923198976 ；财报狗逐字稿：https://statementdog.com/analysis/TME/earnings_calls/317107 。官方回放入口见 01698.HK-S007。'
FROM vi_company_base c
WHERE c.code = '01698.HK'
  AND NOT EXISTS (SELECT 1 FROM vi_source_base s WHERE s.company_id = c.id AND s.title = '腾讯音乐 2026 年二季度业绩电话会公开转录与摘要（2026-08-11）');

CREATE TEMP TABLE tmp_fact_src (
  code text PRIMARY KEY,
  source_title text,
  note_append text,
  log_title text,
  basis text,
  verification text
) ON COMMIT DROP;

INSERT INTO tmp_fact_src (code, source_title, note_append, log_title, basis, verification) VALUES
('01698.HK-F012', '腾讯音乐 2026 年二季度业绩电话会公开转录与摘要（2026-08-11）',
 '2026-12-13：来源由 S007（官方回放，仅定位入口）改挂 S082（公开转录与摘要）。Alpha Spread 转录原文：「our high-value users, or SVIP, has not been heavily affected. What have been affected is for those casual and light users…try to put more benefits into the SVIP package…merchandise, performance concerts, and with Ximalaya, we can also provide more high-value long-form audios」；Nasdaq（MarketBeat）摘要：渠道投放转向更高回报项目、恢复喜马拉雅投放。',
 '腾讯音乐 F012 改挂公开转录来源',
 '01698.HK-S082 公开转录与摘要（已读原文）',
 '轻度用户受冲击、SVIP 权益扩充与恢复投放均由公开转录或摘要印证'),
('01698.HK-F013', '腾讯音乐 2026 年二季度业绩电话会公开转录与摘要（2026-08-11）',
 '2026-12-13：来源由 S007（官方回放，仅定位入口）改挂 S082（公开转录与摘要）。Nasdaq（MarketBeat）摘要：下半年毛利率预计同比小幅下降，全年销售及运营费用小幅上升，净利率小幅下降，EBITDA 小幅上升；Webull 转录要点：销售费用由 2.16 亿元升至 2.36 亿元（恢复喜马拉雅投放）。「考虑借款影响」一语未见于本轮公开摘要，保留原陈述（此前已按 Motley Fool 转录核对）。',
 '腾讯音乐 F013 改挂公开转录来源',
 '01698.HK-S082 公开转录与摘要（已读原文）',
 '毛利率、费用、净利率与 EBITDA 指引方向由公开摘要印证；借款影响一语待官方录音核对');

UPDATE vi_fact_base f
SET source_id = s.id,
    notes = f.notes || E'\n' || t.note_append,
    updated_at = now()
FROM tmp_fact_src t
JOIN vi_source_base s ON s.title = t.source_title
WHERE f.code = t.code;

DO $$
DECLARE v_bad int;
BEGIN
  SELECT count(*) INTO v_bad
  FROM tmp_fact_src t
  JOIN vi_fact_base f ON f.code = t.code
  LEFT JOIN vi_source_base s ON s.id = f.source_id
  WHERE s.title IS DISTINCT FROM t.source_title;
  IF v_bad > 0 THEN
    RAISE EXCEPTION 'source_title 未匹配：% 条', v_bad;
  END IF;
END $$;

UPDATE vi_source_base
SET notes = notes || E'\n2026-12-13：F012、F013 已改挂 01698.HK-S082（公开转录与摘要），本条保留为官方回放入口，不再被事实引用。',
    updated_at = now()
WHERE code = '01698.HK-S007';

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13', t.log_title,
       'vi_fact_base code ' || t.code || ' source_id、notes',
       'source_id＝01698.HK-S007（仅定位入口）', 'source_id＝01698.HK-S082（公开转录与摘要）',
       '已核验事实不应挂在「仅定位入口」来源上；公开转录与摘要可直接核对',
       t.basis, t.verification, 11
FROM tmp_fact_src t
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = t.log_title);

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13', '腾讯音乐 新增来源 S082（2026 年二季度业绩电话会公开转录与摘要）',
       'vi_source_base 01698.HK-S082', '（无）', '新增 1 条来源行',
       'F012／F013 改挂公开转录来源', 'Alpha Spread、Nasdaq（MarketBeat）、Webull、财报狗公开转录与摘要', '已读原文', 11
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 新增来源 S082（2026 年二季度业绩电话会公开转录与摘要）');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13', '腾讯音乐 S007 备注更新（不再被事实引用）',
       'vi_source_base 01698.HK-S007', '无本轮备注', '补注：F012、F013 已改挂 S082，本条保留为官方回放入口',
       '来源挂靠状态同步', '库内引用统计', '已读原文', 11
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 11 AND l.title = '腾讯音乐 S007 备注更新（不再被事实引用）');

COMMIT;
