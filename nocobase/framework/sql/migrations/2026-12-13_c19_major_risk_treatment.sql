-- 2026-12-13 Phase 4.2：复核 C19「重大风险未计入估值」
-- 口径：
--   1) 逐条核对 8 条重大且 treatment='未计入估值' 的风险与 Phase 3 三层模型（vi_judgment_base 的基准与悲观情景）。
--   2) 模型已在悲观情景体现的，treatment 改为「体现在主估值层或门槛」，并在 analysis 注明所依据的判断编号与情景取值。
--   3) 模型未体现的，treatment 保持「未计入估值」，在 analysis 追加未计入的原因（引用判断编号与其基准取值）。
--   4) 不改任何模型参数、假设取值或判断状态；追加文字只描述库内已有的判断记录。
BEGIN;

CREATE TEMP TABLE tmp_c19 (risk_id bigint, new_treatment text, append_text text, basis text) ON COMMIT DROP;

INSERT INTO tmp_c19 (risk_id, new_treatment, append_text, basis) VALUES
-- 长江电力 R1 连续枯水：J-Q「悲观情景的业务量系数对应连续偏枯」
(8, '体现在主估值层或门槛',
 '体现在悲观情景：J-Q 注明悲观情景的业务量系数对应连续偏枯，上文悲观情景（电量 −10%、电价 −3%、付现成本 +5%、永续增长 0%）隐含回报 3.1%，比基准 4.9% 低 1.8 个百分点；基准情景按 J-Q 研究规则取观察到的来水与发电量，不做永久性下调。',
 'J-Q 来水与发电量（研究规则）'),
-- 太阳纸业 R3 扩产高峰延后：J-CAPEX 基准按资本开支逐年回落取值，未设不下降的情景
(17, '未计入估值',
 '未计入估值的原因：J-CAPEX 的基准按资本开支逐年回落取值（2026 年 70 亿元 → 2030 年 43 亿元），并计入老挝新项目约 50 亿元；没有设资本开支不下降的情景，J-CAPEX 只注明可用单参数试验看影响，触发后按其改判条件复核。',
 'J-CAPEX 维持与扩张资本（已形成建议）'),
-- 太阳纸业 R4 扩张后派息率仍未提高：J-PAYOUT 基准按派息率升至 2035 年 80% 取值
(18, '未计入估值',
 '未计入估值的原因：J-PAYOUT 的基准按派息率从 2026—2027 年 27% 升到 2035 年 80% 取值，股息贴现价值的大部分来自 2030 年后的股息与终值；没有设派息率不提高的情景，新一期分红规划 2027 年才发布，触发后按 J-PAYOUT 的改判条件复核。',
 'J-PAYOUT 派息率路径（已形成建议）'),
-- 中国建筑 R2 应收与合同资产回收低于模型预期：J-WC 基准按营运资本增加逐年下降取值
(20, '未计入估值',
 '未计入估值的原因：J-WC 的基准按营运资本增加逐年下降取值（2026 年 340 亿元 → 2032 年起 80 亿元），没有设回款恶化或化债退坡的情景数值，J-WC 只注明化债退坡的影响用情景展示、不机械改长期假设；触发后按 J-WC 的改判条件复核。',
 'J-WC 营运资本占用（已形成建议）'),
-- 腾讯音乐 R1 免费音乐分流：J-EPV-MEMBER 以并表后会员收入年化为零增长基线
(23, '未计入估值',
 '未计入估值的原因：J-EPV-MEMBER 以 2026Q3 并表后的会员收入年化 199.40 亿元为零增长基线，没有设会员收入下降的情景；公司自 2026Q1 起停披季度付费用户与 ARPPU，触发后按 J-EPV-MEMBER 的 change_threshold（年末付费用户低于 1.22 亿，或并表周年后可比会员收入转负）复核。',
 'J-EPV-MEMBER 会员服务运行基线（已形成建议）'),
-- 小米集团 R1 存储涨价后手机毛利率恢复不及预期：J-MEM 与 J-PHONE 均有悲观情景
(28, '体现在主估值层或门槛',
 '体现在悲观情景：J-MEM 的基准已计入 2026 年下半年 8.5%、2027 年 10.5% 的低毛利过渡期，悲观为 8.0%／9.5%；J-PHONE 的正常化毛利率基准 11.8%、悲观 10.0%（2028 年）。',
 'J-MEM 存储周期、J-PHONE 手机正常化毛利率（均已形成建议）'),
-- 小米集团 R2 汽车交付和稳态利润率低于假设：J-EV 有悲观情景，J-GW-EV-GROW 给出 60 万辆时的增长价值
(29, '体现在主估值层或门槛',
 '体现在悲观情景：J-EV 的悲观为 2030 年 60 万辆、ASP 20.5 万元、其他收入 3%、7 倍、12.5% 折现率（基准 90 万辆、22 万元、3%、10 倍、11%）；J-GW-EV-GROW 给出只交付 60 万辆时增长价值约 1,058 亿元（每股约 4.16 元；基准约 1,297 亿元、每股约 5.09 元）。',
 'J-EV 汽车稳态、J-GW-EV-GROW 汽车及 AI 增长（均已形成建议）'),
-- 小米集团 R3 AI 直接估值缺少可验证收入支撑：J-AI 三个情景相同
(30, '未计入估值',
 '未计入估值的原因：J-AI 按用户指定把 AI 整体估 1,000 亿元，三个情景相同，没有设 AI 估值下调的情景；J-AI 另给出扣除剩余承诺投入税后现值约 331 亿元后 AI 约 669 亿元（每股约 −1.29 元）的敏感性。是否下调 AI 估值属用户判断。',
 'J-AI AI 直接估值（已形成建议）');

-- 写入前校验
DO $$
DECLARE n bigint;
BEGIN
  SELECT count(*) INTO n FROM tmp_c19 t WHERE NOT EXISTS (SELECT 1 FROM vi_risk_calc rc WHERE rc.id = t.risk_id AND rc.level = '重大');
  IF n > 0 THEN RAISE EXCEPTION 'tmp_c19：% 条风险不存在或非重大', n; END IF;

  SELECT count(*) INTO n FROM tmp_c19 t JOIN vi_risk_base r ON r.id = t.risk_id WHERE r.treatment IS DISTINCT FROM '未计入估值';
  IF n > 0 THEN RAISE EXCEPTION 'tmp_c19：% 条风险的 treatment 不是「未计入估值」', n; END IF;

  SELECT count(*) INTO n FROM tmp_c19 t WHERE t.new_treatment NOT IN ('已计入估值输入', '体现在主估值层或门槛', '未计入估值');
  IF n > 0 THEN RAISE EXCEPTION 'tmp_c19：% 条 treatment 取值不在选项内', n; END IF;

  SELECT count(*) INTO n FROM tmp_c19 t WHERE position(t.append_text IN coalesce((SELECT analysis FROM vi_risk_base r WHERE r.id = t.risk_id), '')) > 0;
  IF n > 0 THEN RAISE EXCEPTION 'tmp_c19：% 条追加文字已存在', n; END IF;
END $$;

CREATE TEMP TABLE tmp_c19_old AS
SELECT r.id, r.company_id, r.code, r.title, r.treatment AS old_treatment, r.analysis AS old_analysis
FROM vi_risk_base r JOIN tmp_c19 t ON t.risk_id = r.id;

UPDATE vi_risk_base r
SET treatment = t.new_treatment,
    analysis = r.analysis || E'\n' || t.append_text,
    updated_at = now()
FROM tmp_c19 t
WHERE r.id = t.risk_id;

-- 变更日志
INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-13',
       '风险 ' || o.code || ' 估值处理复核：' || o.title,
       'vi_risk_base.treatment／analysis（id ' || o.id || '）',
       'treatment=' || o.old_treatment || E'\n' || o.old_analysis,
       'treatment=' || t.new_treatment || E'\n' || r.analysis,
       CASE WHEN t.new_treatment = '未计入估值' THEN 'Phase 4.2：重大风险未计入估值，在 analysis 追加未计入的原因（模型未设对应情景）'
            ELSE 'Phase 4.2：重大风险已在模型的悲观情景体现，treatment 由「未计入估值」改为「体现在主估值层或门槛」' END,
       t.basis,
       '已逐条核对 vi_judgment_base 中所引判断的 judgment／transmission／change_threshold 原文；未改模型参数、假设取值与判断状态',
       o.company_id
FROM tmp_c19 t
JOIN tmp_c19_old o ON o.id = t.risk_id
JOIN vi_risk_base r ON r.id = t.risk_id
ORDER BY o.company_id, o.id;

COMMIT;
