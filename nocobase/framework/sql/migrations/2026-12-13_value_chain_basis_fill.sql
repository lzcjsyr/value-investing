-- 2026-12-13 Phase 4.2 遗留：4 个产业链节点补量化依据（key_scale）+ 渠道与交付节点挂接销售费用率指标
-- 背景：Phase 4.2 遗留「4 个产业链节点无 quant_basis」：
--   388 002078.SZ 再生纤维（上游）      key_scale 为空
--   434 01810.HK 渠道与交付（下游）    key_scale 为「销售费用率约 7%」（无出处、无口径）
--   440 01810.HK 补贴与合规（监管）    key_scale 为空
--   624 01810.HK 购置税与智驾（监管）  key_scale 为空
-- 处理：
--   1) 新建指标 01810.HK-D063「销售及分销费用率」（报表计算：销售及分销费用 ÷ 营业额），
--      逐期由库内利润表计算（41 期，2015Q4—2026Q3），并挂到节点 434 作为量化依据。
--   2) 434 的 key_scale 按算出的最新值改写（原文「约 7%」无出处：2025 年 7.26%、2026 年前三季度 8.09%）。
--   3) 388／440／624 的 key_scale 用已核验事实补齐并注明口径：
--      388 ← 002078.SZ-F008（老挝基地产能构成）；440 ← 01810.HK-F034（其他收入，以政府补贴为主）；
--      624 ← 01810.HK-F057（财政部等 2023 年第 10 号公告）。
-- 说明：388／440／624 的依据是产能与政策参数，不是公司口径的时间序列，本次不建指标，仍无 quant_basis 链接。
BEGIN;

-- 1) 新指标
INSERT INTO vi_metric_base (code, name, unit, category, source_name, source_kind, frequency, display_basis, formula, notes, company_id)
VALUES ('01810.HK-D063', '销售及分销费用率', '%', '财务',
        '利润表计算（vi_fin_stmt_base）', '报表计算', '季', '全年',
        '销售及分销费用 ÷ 营业额',
        '2026-12-13 新建：由库内利润表「销售及分销费用」与「营业额」逐期相除得到，非公司披露口径。'
        '期次按利润表累计数：Q1＝单季、Q2＝半年累计、Q3＝前三季度累计、Q4＝全年；display_basis 取全年。'
        '用途：产业链节点 434「渠道与交付」的量化依据。',
        21);

-- 2) 观察值（逐期计算，41 期）
INSERT INTO vi_observation_base (obs_date, value, metric_id, period, basis, summary, doc_id)
SELECT s.period_end,
       round((s.amount / r.amount * 100)::numeric, 2)::double precision,
       (SELECT id FROM vi_metric_base WHERE code = '01810.HK-D063'),
       CASE right(s.period, 2)
         WHEN 'Q1' THEN s.period
         WHEN 'Q2' THEN left(s.period, 4) || 'H1'
         WHEN 'Q3' THEN left(s.period, 4) || 'Q1-Q3'
         ELSE left(s.period, 4) END,
       CASE right(s.period, 2)
         WHEN 'Q1' THEN '单季'
         WHEN 'Q2' THEN '半年累计'
         WHEN 'Q3' THEN '前三季度累计'
         ELSE '全年' END,
       '销售及分销费用 ' || round(s.amount::numeric, 2) || ' 亿元÷营业额 ' || round(r.amount::numeric, 2) || ' 亿元',
       s.doc_id
FROM vi_fin_stmt_base s
JOIN vi_fin_stmt_base r
  ON r.company_id = s.company_id AND r.stmt = '利润表' AND r.item = '营业额' AND r.period = s.period
WHERE s.company_id = 21 AND s.stmt = '利润表' AND s.item = '销售及分销费用';

-- 3) 节点 434 挂接量化依据
INSERT INTO vi_lnk_value_chain_quant_basis (value_chain_id, metric_id)
SELECT 434, id FROM vi_metric_base WHERE code = '01810.HK-D063';

-- 4) 四个节点的 key_scale
UPDATE vi_value_chain_base SET key_scale = '销售及分销费用率（销售及分销费用÷营业额）：2025 年 7.26%；2026 年前三季度 8.09%'
WHERE id = 434;

UPDATE vi_value_chain_base SET key_scale = '老挝基地再生纤维浆板产能 40 万吨（基地总产能约 150 万吨：40 万吨再生纤维浆板、2×40 万吨包装纸、30 万吨溶解浆）'
WHERE id = 388 AND (key_scale IS NULL OR key_scale = '');

UPDATE vi_value_chain_base SET key_scale = '其他收入（以政府补贴为主）：2025 年 27.4 亿元；2026 年上半年 32.5 亿元（二季度 21.6 亿元）'
WHERE id = 440 AND (key_scale IS NULL OR key_scale = '');

UPDATE vi_value_chain_base SET key_scale = '2026—2027 年新能源乘用车购置税减半征收，每辆减税额不超过 1.5 万元；2024—2025 年免征，每辆免税额不超过 3 万元'
WHERE id = 624 AND (key_scale IS NULL OR key_scale = '');

-- 5) 变更日志
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
VALUES (DATE '2026-12-13',
  '渠道与交付节点改挂销售费用率指标',
  'vi_metric_base 01810.HK-D063；vi_value_chain_base 434；vi_lnk_value_chain_quant_basis',
  'key_scale＝「销售费用率约 7%」（无出处、无口径）；节点无量化依据',
  '新建指标 01810.HK-D063（41 期观察，2015Q4—2026Q3）并挂接；key_scale＝2025 年 7.26%、2026 年前三季度 8.09%',
  '原值无出处；按「以最新可靠证据为准」改用库内利润表算出的值并注明口径',
  '库内利润表：销售及分销费用与营业额逐期相除（2025 年 332.14÷4,572.87；2026 年前三季度 255.07÷3,153.03）',
  '2026-12-13 逐期计算，41 期无异常值（2.86%—8.35%）',
  21),
(DATE '2026-12-13',
  '补三个产业链节点的规模口径',
  'vi_value_chain_base 388／440／624',
  'key_scale 为空',
  '388 老挝基地再生纤维浆板产能 40 万吨；440 其他收入（政府补贴为主）2025 年 27.4 亿元、2026H1 32.5 亿元；624 购置税 2026—2027 年减半、每辆减税不超过 1.5 万元',
  'Phase 4.2 遗留：节点缺规模口径',
  '002078.SZ-F008（老挝基地产能构成）；01810.HK-F034（其他收入）；01810.HK-F057（财政部等 2023 年第 10 号公告）——三条均已核验',
  '2026-12-13 与三条已核验事实逐项一致；388／440／624 仍无 quant_basis 链接（产能与政策参数，非公司口径时间序列）',
  NULL);

COMMIT;
