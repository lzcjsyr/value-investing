-- 自动生成：framework/greenwald_seed.py。三层估值：公司估值设置、业务划分、假设依据、资产负债重估、调整后利润表、增长
BEGIN;
UPDATE vi_company_base SET capital_basis = '股权', as_of = '2026-06-30', shares = 413.2039, value_layer = NULL, layer_reason = NULL, av_basis = '调整后净资产', repro_cost = NULL, notes = '主要风险：地方政府与城投付款能力（政府背景业主占房建基建项目 40% 以上）、存量 PPP 与 BT 项目回款、地产存货跌价、风险房企应收、收入持续下滑而合同额不降（订单含金量下降）、少数股东与永续债分走利润（少数股东损益占净利约 27%）、央企目标函数不只是股东回报。

原估值模型说明（2026-11-11 估值按 Greenwald 三层重构前，留作历史；其中的股本口径仍适用）：经营假设（2026-10-22）：新签合同总额 2026—2028 年 45,400 亿元、之后 +1%/年；收入转化率 2026 年 0.395（2026-11-05 按三季报由 0.414 下调）、之后 0.405（收入 2026 年约 17,930 亿元见底、2027 年约 18,390 亿元）；核心利润率 6.6%→6.5%；其他净贡献（主要是减值）−215→−160 亿元；折旧 205 亿元起 +1%/年；所得税率 24%；少数股东占比 26%；派息率 31.4%→40%（每年 +1pt）。现金桥接按归母口径：营运资本占用 340→80 亿元、维持资本＝折旧×74%、扩张资本 110→70 亿元、净借款 2026—2028 年 +350 亿元后逐年还 50—80 亿元。期初资产负债取 2025 年末合并报表（东方财富 F10）：经营性长期资产 1,063.38＝固定资产 535.11＋在建工程 50.99＋无形资产 423.93＋使用权资产 53.35；长期股权投资 1,265.67；归母权益 4,825.56（普通股口径＝4,915.56 扣母公司永续债 90）；少数股东权益 3,309.53（含子公司永续债约 608）；带息负债 9,405.30（短期借款＋一年内到期非流动负债＋长期借款＋应付债券＋租赁负债）。风险溢价 6.0%（与太阳纸业相同）。安全边际两档并列 10%/30%。股本 413.2039 亿股（2024 年回购注销限制性股票后，2025 年末与 2026 年中相同）。' WHERE id = (SELECT id FROM vi_company_base WHERE code = '601668.SH');
DELETE FROM vi_bs_item_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH');
DELETE FROM vi_epv_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH');
DELETE FROM vi_growth_base WHERE company_id = (SELECT id FROM vi_company_base WHERE code = '601668.SH');
COMMIT;
