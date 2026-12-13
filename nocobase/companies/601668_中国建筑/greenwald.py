"""中国建筑 → Greenwald 三层估值（2026-12-11）。

估值基准：2026 年第三季度合并报表（2026-09-30）。金额为人民币亿元。
股权口径（沿用业务划分 B1 的边界）：现金、长期股权投资、带息负债与少数股东都留在资本与利润里，不进资产负债桥，
所以调整后利润表以利润总额为起点（财务费用、投资收益、减值损失都计入），再扣所得税与少数股东，
得到归属于母公司普通股股东的调整后利润；资产负债重估把全部资产与全部负债归入经营资产／经营负债。
资产负债桥只处理两件事：少数股东在账面权益中的份额高于其利润份额的差额，以及母公司永续债 90 亿元。
第二层取滚动四季度（TTM）归母净利润，折旧摊销与维持性资本开支按 2025 年报的 192.01 亿元配平。
第三层 g＝0：收入下滑、订单含金量下降，不为增长付钱。
生成与执行：python3 framework/greenwald_seed.py 601668.SH
"""
import json
import pathlib
import subprocess

AS_OF = '2026-09-30'
SHARES = 413.2039         # 亿股（2024 年回购注销限制性股票后，2025 年末与 2026 年中相同）
DA_2025 = 192.01          # 2025 年报折旧摊销（亿元）
MAINT_RATIO_OLD = 0.74    # 旧模型 J-CB2026：维持资本＝折旧×74%（只用于敏感性）
OLD_TAX = 0.24            # 旧模型 J-CB2026 所得税率（只用于敏感性）
OLD_MINORITY = 0.26       # 旧模型 J-CB2026 少数股东占比（只用于敏感性）
ROOT = pathlib.Path(__file__).resolve().parents[2]

OPERATING_ASSETS = ['货币资金', '交易性金融资产', '应收票据及应收账款', '应收款项融资', '预付款项', '其他应收款(合计)',
                    '存货', '划分为持有待售的资产', '一年内到期的非流动资产', '其他流动资产', '债权投资', '其他债权投资',
                    '长期股权投资', '投资性房地产', '长期应收款', '其他权益工具投资', '其他非流动金融资产',
                    '在建工程合计', '固定资产及清理合计', '合同资产', '使用权资产', '无形资产', '商誉',
                    '长期待摊费用', '递延所得税资产', '其他非流动资产']
OPERATING_LIABS = ['短期借款', '应付票据及应付账款', '预收款项', '合同负债', '应付职工薪酬', '应交税费',
                   '其他应付款合计', '一年内到期的非流动负债', '其他流动负债', '长期借款', '应付债券', '租赁负债',
                   '长期应付职工薪酬', '长期应付款合计', '预计非流动负债', '长期递延收益', '递延所得税负债',
                   '其他非流动负债']
OTHER_CLAIMS = ['少数股东权益']
SKIP = ['流动资产合计', '非流动资产合计', '资产总计', '流动负债合计', '非流动负债合计', '负债合计', '应收票据', '应收账款',
        '应付票据', '应付账款', '其他权益工具', '永续债', '实收资本(或股本)', '资本公积', '其他综合收益', '专项储备',
        '盈余公积', '一般风险准备', '未分配利润', '归属于母公司股东权益合计', '所有者权益(或股东权益)合计',
        '负债和所有者权益(或股东权益)总计']


def q(sql):
    p = subprocess.run([str(ROOT / 'psql.sh'), '-At', '-c',
                        f"SELECT coalesce(json_agg(t), '[]') FROM ({sql}) t"],
                       capture_output=True, text=True, check=True)
    return json.loads(p.stdout)


def ttm(cid, formula):
    r = q(f"SELECT value FROM vi_stmt_series({cid}, '{formula}') WHERE basis = '滚动四季度' ORDER BY period DESC LIMIT 1")
    return r[0]['value'] if r else None


def annual(cid, formula, year):
    r = q(f"SELECT value FROM vi_stmt_series({cid}, '{formula}') WHERE basis = '全年' AND period = '{year}'")
    return r[0]['value'] if r else None


def build(db):
    cid = db.co['id']
    bs = db.bs(AS_OF)
    missing = set(bs) - set(OPERATING_ASSETS + OPERATING_LIABS + OTHER_CLAIMS + SKIP)
    assert not missing, f'资产负债表有未归类科目：{sorted(missing)}'
    equity_parent = bs['归属于母公司股东权益合计']
    equity_total = bs['所有者权益(或股东权益)合计']
    book_sum = (sum(bs[i] for i in OPERATING_ASSETS) - sum(bs[i] for i in OPERATING_LIABS)
                - bs['少数股东权益'])
    assert abs(book_sum - equity_parent) <= 0.5, f'资产负债重估账面合计 {book_sum:.2f} 与归母权益 {equity_parent:.2f} 差额过大'

    # 第二层：调整后利润表（股权口径，滚动四季度）
    rev = ttm(cid, '营业收入')
    cost = ttm(cid, '营业成本')
    tax_surcharge = ttm(cid, '营业税金及附加')
    selling = ttm(cid, '销售费用')
    admin = ttm(cid, '管理费用')
    rnd = ttm(cid, '研发费用')
    finance = ttm(cid, '财务费用')
    interest = ttm(cid, '利息费用')
    inv_income = ttm(cid, '投资收益')
    equity_inv = ttm(cid, '对联营企业和合营企业的投资收益')
    fv = ttm(cid, '公允价值变动收益')
    other_income = ttm(cid, '其他收益')
    imp_asset = ttm(cid, '资产减值损失')
    imp_credit = ttm(cid, '信用减值损失')
    disposal = ttm(cid, '资产处置收益')
    nonop_in, nonop_out = ttm(cid, '营业外收入'), ttm(cid, '营业外支出')
    pretax = ttm(cid, '利润总额')
    tax = ttm(cid, '所得税费用')
    net = ttm(cid, '净利润')
    minority_pl = ttm(cid, '少数股东损益')
    net_parent = ttm(cid, '归属于母公司所有者的净利润')
    capex = ttm(cid, '购建固定资产、无形资产和其他长期资产所支付的现金')
    ocf = ttm(cid, '经营活动产生的现金流量净额')

    op_cost = cost + tax_surcharge + selling + admin + rnd + finance
    pre_adj = (inv_income + fv + other_income + imp_asset + imp_credit + disposal + (nonop_in - nonop_out))
    tax_rate = tax / pretax
    minority_rate = minority_pl / net
    attrib = 1 - minority_rate
    ebit = rev - op_cost + pre_adj
    assert abs(ebit - pretax) < 0.05, f'税前利润重构 {ebit:.2f} 与利润总额 {pretax:.2f} 不一致'
    nopat = ebit * (1 - tax_rate)
    earnings = nopat * attrib
    assert abs(earnings - net_parent) < 0.05, f'调整后利润 {earnings:.2f} 与归母净利润 {net_parent:.2f} 不一致'

    # 第四层：资产负债桥（股权口径：只有少数股东差额与母公司永续债）
    op_assets = sum(bs[i] for i in OPERATING_ASSETS)
    op_liabs = sum(bs[i] for i in OPERATING_LIABS)
    op_capital = op_assets - op_liabs
    assert abs(op_capital - equity_total) < 0.05, f'经营资本 {op_capital:.2f} 与权益合计 {equity_total:.2f} 不一致'
    minority_revalued = bs['少数股东权益'] - equity_total * minority_rate
    minority_adj = minority_revalued - bs['少数股东权益']
    perp_parent = bs['其他权益工具']
    bridge = -minority_revalued - perp_parent
    av_total = op_capital * attrib
    common_equity = av_total + bridge
    assert abs(common_equity - (equity_parent - perp_parent)) < 0.05, '普通股归母权益对不上'
    epv_total = earnings / 0.06
    k = (1.06 ** (72 / 365.25)) / SHARES   # 2026-09-30 → 2026-12-11（72 天），仅用于本文件内的量级说明
    av_ps = common_equity * k
    epv_ps = (epv_total + bridge) * k
    roe = earnings / common_equity
    recv_contract = bs['应收账款'] + bs['合同资产']
    ppp_assets = bs['其他非流动资产'] + bs['长期应收款']
    debt = (bs['短期借款'] + bs['一年内到期的非流动负债'] + bs['长期借款'] + bs['应付债券'] + bs['租赁负债'])

    # 敏感性（只写进判断文本）
    e_200 = (epv_total * (200 / earnings) + bridge) * k
    maint_low = (epv_total + (DA_2025 * (1 - MAINT_RATIO_OLD)) * attrib) * k
    tax_old = ((ebit * (1 - OLD_TAX) * attrib) / 0.06 + bridge) * k
    minority_old = ((nopat * (1 - OLD_MINORITY)) / 0.06 + bridge) * k

    items = []

    def add(category, line_item, name=None, haircut=None, adjustment=None, judgments=None, basis=None):
        items.append(dict(category=category, line_item=line_item, name=name, haircut=haircut,
                          adjustment=adjustment, judgments=judgments or [], basis=basis))

    book = f'{AS_OF} 合并资产负债表账面值（股权口径：全部资产、全部负债都在经营资本里）'
    for i in OPERATING_ASSETS:
        add('经营资产', i, basis=book)
    for i in OPERATING_LIABS:
        add('经营负债', i, basis=book)
    add('其他索取权', '少数股东权益', adjustment=round(minority_adj, 2), judgments=['J-GW-MINOR'],
        basis=f'少数股东账面权益 {bs["少数股东权益"]:,.2f} 亿元（含子公司永续债与可续期贷款约 608 亿元，事实 1789）'
              f'高于按利润份额 {minority_rate:.2%} 归属的 {equity_total * minority_rate:,.2f} 亿元，'
              f'差额 {minority_revalued:,.2f} 亿元在桥里扣；其余部分已由归母比例 {attrib:.2%} 承担（J-GW-MINOR）')
    add('其他索取权', None, name='母公司永续债（其他权益工具）', adjustment=round(perp_parent, 2), judgments=['J-GW-PERP'],
        basis=f'{AS_OF} 其他权益工具（永续债）{perp_parent:.0f} 亿元计入归母权益，但属于永续债持有人的索取权，不是普通股股东的，'
              '在桥里全额扣除（事实 1789）')

    EPV = [
        ('营业收入', '收入', None, '营业收入', '滚动四季度', None, None, None, ['J-GW-REV'],
         f'TTM 2026Q3 ＝ {rev:,.2f} 亿元。2021—2025 年 {annual(cid, "营业收入", "2021"):,.0f}、{annual(cid, "营业收入", "2022"):,.0f}、'
         f'{annual(cid, "营业收入", "2023"):,.0f}、{annual(cid, "营业收入", "2024"):,.0f}、{annual(cid, "营业收入", "2025"):,.0f} 亿元，'
         '连续两年下滑；收入÷新签合同总额从 2021 年的 0.53 降到 2026 年的 0.39—0.40（事实 1776）。'),
        ('营业成本', '成本费用', None, '营业成本', '滚动四季度', None, None, None, ['J-GW-COST'],
         f'TTM ＝ {cost:,.2f} 亿元，综合毛利率 {1 - cost / rev:.2%}（2025 年 9.9%、2026H1 10.3%，事实 1790）。'
         '按性质：分包成本 37%、原材料 24%、劳务 12%、地产开发产品结转 11%（事实 1803）。'),
        ('营业税金及附加', '成本费用', None, '营业税金及附加', '滚动四季度', None, None, None, ['J-GW-COST'], f'TTM ＝ {tax_surcharge:.2f} 亿元。'),
        ('研发费用', '成本费用', None, '研发费用', '滚动四季度', None, None, None, ['J-GW-COST'],
         f'TTM ＝ {rnd:.2f} 亿元（约占收入 {rnd / rev:.1%}），是总承包能力的一部分（M2），不加回。'),
        ('销售费用', '成本费用', None, '销售费用', '滚动四季度', None, None, None, ['J-GW-COST'], f'TTM ＝ {selling:.2f} 亿元。'),
        ('管理费用', '成本费用', None, '管理费用', '滚动四季度', None, None, None, ['J-GW-COST'],
         f'TTM ＝ {admin:.2f} 亿元。含股权激励与人工成本，作为真实股东成本不加回。'),
        ('财务费用', '成本费用', None, '财务费用', '滚动四季度', None, None, None, ['J-GW-FIN'],
         f'TTM ＝ {finance:.2f} 亿元（利息费用 {interest:.2f} 亿元）。股权口径：带息负债 {debt:,.2f} 亿元留在经营负债里，'
         '利息就是经营成本（平均融资成本约 2%，事实 1788）。'),
        ('投资收益', '税前调整', '加', '投资收益', '滚动四季度', None, None, None, ['J-GW-NONOP'],
         f'TTM ＝ {inv_income:.2f} 亿元，其中权益法投资收益 {equity_inv:.2f} 亿元；'
         '以摊余成本计量的金融资产终止确认（应收账款转让）产生的损失是负数主因。长期股权投资在经营资产里按账面计价，收益计入。'),
        ('公允价值变动收益', '税前调整', '加', '公允价值变动收益', '滚动四季度', None, None, None, ['J-GW-NONOP'], f'TTM ＝ {fv:.2f} 亿元，金额很小。'),
        ('其他收益', '税前调整', '加', '其他收益', '滚动四季度', None, None, None, ['J-GW-NONOP'], f'TTM ＝ {other_income:.2f} 亿元（政府补助等）。'),
        ('资产减值损失', '税前调整', '加', '资产减值损失', '滚动四季度', None, None, None, ['J-GW-NONOP'],
         f'TTM ＝ {imp_asset:.2f} 亿元（2021—2025 年 {annual(cid, "资产减值损失", "2021"):.1f}、{annual(cid, "资产减值损失", "2022"):.1f}、'
         f'{annual(cid, "资产减值损失", "2023"):.1f}、{annual(cid, "资产减值损失", "2024"):.1f}、{annual(cid, "资产减值损失", "2025"):.1f} 亿元），'
         '逐年上升，作为经常性成本保留。'),
        ('信用减值损失', '税前调整', '加', '信用减值损失', '滚动四季度', None, None, None, ['J-GW-NONOP'],
         f'TTM ＝ {imp_credit:.2f} 亿元（2021—2025 年 {annual(cid, "信用减值损失", "2021"):.1f}、{annual(cid, "信用减值损失", "2022"):.1f}、'
         f'{annual(cid, "信用减值损失", "2023"):.1f}、{annual(cid, "信用减值损失", "2024"):.1f}、{annual(cid, "信用减值损失", "2025"):.1f} 亿元），'
         '是利润下滑的主因之一：应收账款与合同资产 2023—2025 年增长约 70%（事实 1782）。管理层指引 2026 年全年减值不超过上年（事实 1780）。'),
        ('资产处置收益', '税前调整', '加', '资产处置收益', '滚动四季度', None, None, None, ['J-GW-NONOP'], f'TTM ＝ {disposal:.2f} 亿元。'),
        ('营业外收支净额', '税前调整', '加', '营业外收入 − 营业外支出', '滚动四季度', None, None, None, ['J-GW-NONOP'],
         f'TTM 营业外收入 {nonop_in:.2f} 亿元、支出 {nonop_out:.2f} 亿元，净额 {nonop_in - nonop_out:+.2f} 亿元。'),
        ('所得税', '所得税', None, None, '比率', round(tax_rate, 6), None, None, ['J-GW-TAX'],
         f'TTM 所得税费用 {tax:.2f} ÷ 利润总额 {pretax:.2f} ＝ {tax_rate:.2%}（2023—2025 年 20.9%、21.6%、23.7%）。'
         f'高于法定 25% 与旧模型的 {OLD_TAX:.0%}，主因是部分减值与罚没支出不可税前扣除；按「TTM 与旧模型终值取高」取 TTM。'),
        ('经营性折旧与摊销', '税后调整', '加', None, '金额', DA_2025, None, None, ['J-GW-MCAP'],
         f'2025 年报披露折旧摊销 {DA_2025:.2f} 亿元（旧模型 J-CB2026：205 亿元起、每年 +1%）。'),
        ('维持性资本开支', '税后调整', '减', None, '金额', DA_2025, None, None, ['J-GW-MCAP'],
         f'按 Greenwald 无增长稳态约束与折旧摊销配平，取 {DA_2025:.2f} 亿元。TTM 实际资本开支 {capex:.2f} 亿元（2025 年 {annual(cid, "购建固定资产、无形资产和其他长期资产所支付的现金", "2025"):.2f} 亿元），'
         '其中无形资产（主要是特许经营权）2020 年以来翻倍（事实 1799），不能全部当作永续维持投入。'),
        ('少数股东', '少数股东', None, None, '比率', round(minority_rate, 6), None, None, ['J-GW-MINOR'],
         f'TTM 少数股东损益 {minority_pl:.2f} ÷ 净利润 {net:.2f} ＝ {minority_rate:.2%}（2023—2025 年 26.2%、26.4%、27.1%，事实 1789）。'
         '主要来自中海地产（43.90% 少数股东、2025 年分走 50.8 亿元）与中国建筑国际（38.19%、32.8 亿元）。'),
    ]
    epv = [dict(business='B1', sort=i, name=n, section=sec, direction=d, formula=f, method=m, value=v,
                from_year=a, to_year=b, judgments=j, note=note)
           for i, (n, sec, d, f, m, v, a, b, j, note) in enumerate(EPV, 1)]

    growth = [dict(business='B1', growth=0, ronic=None, adv_years=None, judgments=['J-GW-GROW'],
                   note='零增长：收入连续两年下滑、订单转化率下降、地产合约销售面积 −30.6%，不计入增长价值；'
                        f'归母 ROE {roe:.2%} 低于门槛 6%，增长本身也不创造价值。')]

    judgments = [
        dict(code='J-GW-LAYER', title='主估值层：盈利能力价值（股权口径）', status='已形成建议',
             fact_layer='事实 1782（应收与合同资产增长）、1783（经营现金流低于利润）、1789（少数股东与永续债构成）',
             judgment=f'股权口径：现金、长期股权投资、带息负债与少数股东都在资本与利润里，所以盈利能力价值直接按归母净利润口径算：'
                      f'每股资产价值约 {av_ps:.2f} 元（普通股归母权益 {common_equity:,.0f} 亿元）、盈利能力价值约 {epv_ps:.2f} 元、含增长价值相同。'
                      f'市价 4.69 元（2026-12-11）只有账面权益的 {4.69 / av_ps:.0%}、盈利能力价值的 {4.69 / epv_ps:.0%}。'
                      '资产价值高于盈利能力价值，是因为当前归母 ROE '
                      f'（{earnings:,.2f} ÷ {common_equity:,.0f} ＝ {roe:.2%}）略低于门槛 6%：'
                      '账面资产很大，但盈利只够覆盖资本成本。资产价值不能作结论：应收账款与合同资产合计 '
                      f'{recv_contract:,.0f} 亿元、PPP 相关长期资产 {ppp_assets:,.0f} 亿元、存货 {bs["存货"]:,.0f} 亿元，'
                      '账面能否兑现取决于业主付款能力，不在本模型里打折。按 Greenwald 的顺序，以不增长的盈利能力价值作结论。',
             transmission='每股价值与隐含回报都按盈利能力价值计算；资产价值在总览里并列展示，提示账面资产的打折空间。',
             parameter='公司·主估值层',
             change_threshold='归母 ROE 连续两年高于 8%（盈利能力价值将超过资产价值），或应收与合同资产的回款周期显著改善。',
             no_change_condition='单季利润与单季回款波动。', moats=['M1', 'M2']),
        dict(code='J-GW-REV', title=f'收入基线：滚动四季度 {rev:,.0f} 亿元（仍在下滑）', status='已形成建议',
             fact_layer='事实 1775（2026 年前三季度新签）、1776（收入转化变慢）、1792（订单结构）',
             judgment=f'以 TTM 2026Q3 营业收入 {rev:,.2f} 亿元作为零增长运行基线。2023 年见顶（{annual(cid, "营业收入", "2023"):,.0f} 亿元）后连续两年下滑，'
                      f'2025 年 {annual(cid, "营业收入", "2025"):,.0f} 亿元、TTM {rev:,.0f} 亿元。'
                      '新签合同额没降而收入在降：开工少、业主资金紧、工期拉长，收入÷新签合同总额从 0.53 降到 0.39—0.40（事实 1776）。'
                      '结构上有亮点：工业厂房与数据中心订单高增（事实 1792），但占收入还小。'
                      '零增长口径意味着把 TTM 当作可持续水平——考虑到收入还在降，这是偏乐观的处理，敏感性见下。',
             transmission=f'收入每下降 5%（约 {rev * 0.05:,.0f} 亿元），按 TTM 毛利率 {1 - cost / rev:.1%} 传导，'
                          f'税前利润减少约 {rev * 0.05 * (1 - cost / rev):,.0f} 亿元，归母 E 减少约 {rev * 0.05 * (1 - cost / rev) * (1 - tax_rate) * attrib:,.0f} 亿元，'
                          f'每股 EPV 约 −{rev * 0.05 * (1 - cost / rev) * (1 - tax_rate) * attrib / 0.06 * k:.2f} 元。'
                          f'若归母净利润继续按近三年的速度下滑到 200 亿元，每股 EPV 仍有约 {e_200:.2f} 元（仍高于市价 4.69 元）。',
             parameter='调整后利润表·营业收入',
             change_threshold='收入÷新签合同总额连续两年低于 0.39，或新签合同总额同比转为负增长。',
             no_change_condition='单季收入波动。',
             counter_evidence='若开工与业主资金改善、转化率回到 0.45，收入基线有上修空间。', moats=['M2', 'M3', 'M4']),
        dict(code='J-GW-COST', title=f'经营成本费用：TTM 六项合计 {op_cost:,.0f} 亿元（含财务费用）', status='已形成建议',
             fact_layer='事实 1790（分业务毛利率）、1791（核心利润率）、1803（成本构成）',
             judgment=f'成本费用取 TTM 营业成本 {cost:,.2f}、营业税金及附加 {tax_surcharge:.2f}、研发费用 {rnd:.2f}、'
                      f'销售费用 {selling:.2f}、管理费用 {admin:.2f}、财务费用 {finance:.2f} 亿元，合计 {op_cost:,.2f} 亿元。'
                      f'综合毛利率 {1 - cost / rev:.2%}，2026H1 10.3%、新接项目毛利率 +0.2pt（事实 1790）：'
                      '利润下滑不是施工毛利变薄，而是收入下降与减值上升（事实 1791）。研发费用约 422 亿元不加回：'
                      '它是总承包能力的一部分，也是真实的股东成本。',
             transmission=f'营业成本率每上升 1 个百分点（约 {rev * 0.01:,.0f} 亿元），归母 E 减少约 {rev * 0.01 * (1 - tax_rate) * attrib:,.0f} 亿元，'
                          f'每股 EPV 约 −{rev * 0.01 * (1 - tax_rate) * attrib / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·营业成本、营业税金及附加、研发费用、销售费用、管理费用',
             change_threshold='综合毛利率连续两年低于 9%，或分包成本占比继续上升。',
             no_change_condition='单季毛利率波动。', moats=['M2', 'M4']),
        dict(code='J-GW-FIN', title=f'财务费用计入经营成本：TTM {finance:.2f} 亿元（股权口径）', status='已形成建议',
             fact_layer='事实 1788（融资成本与资产负债率）',
             judgment=f'股权口径下带息负债 {debt:,.2f} 亿元留在经营负债里，利息费用 {interest:.2f} 亿元（TTM）就是经营成本，不进资产负债桥。'
                      '平均融资成本约 2%、资产负债率约 77% 接近国资委考核线（事实 1788）：低融资成本是 M1（央企信用）最直接的体现，'
                      '也是这家公司在 6% 门槛下还能勉强覆盖资本成本的原因之一。',
             transmission=f'融资成本每上升 50 个基点（约 {debt * 0.005:,.1f} 亿元），归母 E 减少约 {debt * 0.005 * (1 - tax_rate) * attrib:,.1f} 亿元，'
                          f'每股 EPV 约 −{debt * 0.005 * (1 - tax_rate) * attrib / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·财务费用',
             change_threshold='综合融资成本上升超过 50 个基点，或资产负债率突破 78%。',
             no_change_condition='单季利息费用波动。', moats=['M1']),
        dict(code='J-GW-NONOP', title=f'税前调整：TTM 合计 {pre_adj:.2f} 亿元（减值是主项）', status='已形成建议',
             fact_layer='事实 1780（2026 年减值指引）、1782（应收与合同资产增长）',
             judgment=f'投资收益 {inv_income:.2f}、公允价值变动 {fv:.2f}、其他收益 {other_income:.2f}、资产减值 {imp_asset:.2f}、'
                      f'信用减值 {imp_credit:.2f}、资产处置 {disposal:.2f}、营业外净额 {nonop_in - nonop_out:+.2f} 亿元，合计 {pre_adj:.2f} 亿元。'
                      '股权口径下这些都留在利润里：长期股权投资在经营资产里按账面计价，其收益自然计入；'
                      '减值（合计 280.5 亿元）不是一次性项目——2021—2025 年从 126 亿元升到 259 亿元，是应收账款与合同资产的常态化损耗，'
                      '按经常性成本保留，不加回。',
             transmission=f'减值每减少 50 亿元，归母 E 增加约 {50 * (1 - tax_rate) * attrib:.1f} 亿元，每股 EPV 约 +{50 * (1 - tax_rate) * attrib / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·投资收益、公允价值变动收益、其他收益、资产减值损失、信用减值损失、资产处置收益、营业外收支净额',
             change_threshold='年度资产及信用减值低于 150 亿元或高于 350 亿元。',
             no_change_condition='单季减值计提波动。',
             counter_evidence='管理层指引 2026 年全年减值不超过上年（事实 1780）；若化债回款顺利，信用减值有下降空间。'),
        dict(code='J-GW-TAX', title=f'有效税率 {tax_rate:.2%}（TTM，高于法定 25% 与旧模型 {OLD_TAX:.0%}）', status='已形成建议',
             judgment=f'TTM 所得税费用 {tax:.2f} ÷ 利润总额 {pretax:.2f} ＝ {tax_rate:.2%}，高于 2023—2025 年的 20.9%、21.6%、23.7%，'
                      f'主因是部分减值与罚没支出不可税前扣除、利润基数变小。按「TTM 与旧模型终值取高」取 TTM 的 {tax_rate:.2%}。'
                      f'若按旧模型 J-CB2026 的 {OLD_TAX:.0%} 计，每股 EPV 约 {tax_old:.2f} 元（高约 {tax_old - epv_ps:.2f} 元）。',
             transmission=f'税率每上升 1 个百分点，归母 E 减少约 {ebit * 0.01 * attrib:.1f} 亿元，每股 EPV 约 −{ebit * 0.01 * attrib / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·所得税',
             change_threshold='有效税率连续两年低于 25% 或高于 32%。', no_change_condition='单季税率波动。'),
        dict(code='J-GW-MCAP', title=f'稳态配平：折旧摊销 {DA_2025:.2f} 亿元 ＝ 维持性资本开支 {DA_2025:.2f} 亿元', status='已形成建议',
             fact_layer='事实 1799（投资性现金流出）',
             judgment=f'2025 年报披露折旧摊销 {DA_2025:.2f} 亿元（旧模型 J-CB2026：205 亿元起、每年 +1%）。'
                      f'按 Greenwald 无增长稳态约束，维持性资本开支取与折旧摊销相等，税后调整净额 0。'
                      f'TTM 实际资本开支 {capex:.2f} 亿元，2025 年 {annual(cid, "购建固定资产、无形资产和其他长期资产所支付的现金", "2025"):.2f} 亿元，'
                      '其中无形资产（主要是 PPP 特许经营权）2020 年以来翻倍（事实 1799）——特许经营权是获取工程项目的手段，'
                      '投入会形成长期资产，不能当作永续维持投入。',
             transmission=f'若按旧模型 J-CB2026 的维持资本＝折旧×{MAINT_RATIO_OLD:.0%}（低 {DA_2025 * (1 - MAINT_RATIO_OLD):.2f} 亿元），'
                          f'每股 EPV 约 {maint_low:.2f} 元（高约 {maint_low - epv_ps:.2f} 元）。',
             parameter='调整后利润表·经营性折旧与摊销、维持性资本开支',
             change_threshold='资本开支降到折旧摊销的 80% 以下且持续两年以上。', no_change_condition='单季资本开支波动。'),
        dict(code='J-GW-MINOR', title=f'少数股东 {minority_rate:.2%}：利润份额与账面份额的差额在桥里补扣', status='已形成建议',
             fact_layer='事实 1789（少数股东与永续债构成）',
             judgment=f'TTM 少数股东损益 {minority_pl:.2f} ÷ 净利润 {net:.2f} ＝ {minority_rate:.2%}（2023—2025 年 26.2%、26.4%、27.1%）。'
                      f'但账面少数股东权益 {bs["少数股东权益"]:,.2f} 亿元占权益合计的 {bs["少数股东权益"] / equity_total:.1%}，'
                      f'明显高于利润份额（主要是中海地产 43.90%、中国建筑国际 38.19% 的股权，以及子公司永续债与可续期贷款约 608 亿元）。'
                      f'处理：调整后利润表按利润份额 {minority_rate:.2%} 扣，归母 E ＝ {earnings:,.2f} 亿元；'
                      f'资产价值先乘 {attrib:.2%}，再在桥里把账面份额高于利润份额的差额 {minority_revalued:,.2f} 亿元扣掉，'
                      f'结果等于普通股归母权益 {common_equity:,.2f} 亿元。',
             transmission=f'少数股东比例每 ±1 个百分点，每股 EPV 约 ∓{(nopat / 0.06) * 0.01 * k:.2f} 元（桥的差额同步反向变动）。'
                          f'若按旧模型 J-CB2026 的 {OLD_MINORITY:.0%} 计，每股 EPV 约 {minority_old:.2f} 元。',
             parameter='调整后利润表·少数股东；资产负债重估·少数股东权益',
             change_threshold='少数股东损益占比变化超过 2 个百分点，或子公司永续债规模变化超过 100 亿元。',
             no_change_condition='单季少数股东损益波动。'),
        dict(code='J-GW-PERP', title=f'母公司永续债 {perp_parent:.0f} 亿元：计入归母权益但不是普通股，在桥里扣', status='已形成建议',
             fact_layer='事实 1789（少数股东与永续债构成）',
             judgment=f'{AS_OF} 其他权益工具（永续债）{perp_parent:.0f} 亿元计入归属于母公司股东权益合计 {equity_parent:,.2f} 亿元，'
                      f'但它是永续债持有人的索取权，不属于普通股股东，在资产负债桥里全额扣除；'
                      f'普通股归母权益 ＝ {equity_parent:,.2f} − {perp_parent:.0f} ＝ {equity_parent - perp_parent:,.2f} 亿元（与指标「归母净资产」口径一致）。'
                      '永续债利息在利润表里不单列（计入归母净利润），未单独扣除，按 90 亿元本金与约 3%—4% 的票息估算，'
                      '影响约 3 亿元/年、每股 EPV 约 −0.07 元，未计入。子公司层面的永续债与可续期贷款约 608 亿元已随少数股东权益扣除。',
             transmission=f'永续债每增加 100 亿元，资产价值减少 {100 * k:.2f} 元/股；盈利能力价值不受本金影响，只受利息影响。',
             parameter='资产负债重估·母公司永续债',
             change_threshold='母公司永续债余额变化超过 50 亿元，或赎回条款触发。', no_change_condition='利息重定价。'),
        dict(code='J-GW-AV', title='资产价值：普通股归母权益口径（不做资产打折）', status='已形成建议',
             fact_layer='事实 1782（应收与合同资产增长）、1783（经营现金流低于利润）、1785（PPP 存量）',
             judgment=f'股权口径：全部资产 {op_assets:,.2f} 亿元、全部负债 {op_liabs:,.2f} 亿元，经营资本 {op_capital:,.2f} 亿元＝权益合计；'
                      f'乘归母比例 {attrib:.2%} 后扣少数股东差额与母公司永续债，得普通股归母权益 {common_equity:,.2f} 亿元'
                      f'（每股约 {av_ps:.2f} 元）。本模型没有对资产打折，但资产价值能不能兑现是这家公司最大的问号：'
                      f'应收账款＋合同资产 {recv_contract:,.0f} 亿元、PPP 相关长期资产 {ppp_assets:,.0f} 亿元、存货 {bs["存货"]:,.0f} 亿元'
                      f'（合计占资产 {((recv_contract + ppp_assets + bs["存货"]) / op_assets):.0%}），'
                      f'而 TTM 经营现金流 {ocf:,.2f} 亿元只有归母净利润的 {ocf / earnings:.1f} 倍。'
                      '2025 年同业（应收账款＋合同资产）÷营业收入中位数 57.3%、中国建筑 48.2%，相对同业不算差。',
             transmission=f'资产价值只用于第一层参照：市价 4.69 元对应 {4.69 / av_ps:.0%} 的账面权益。若应收账款与合同资产整体打 9 折，'
                          f'资产价值约 −{(recv_contract * 0.1) * attrib * k:.2f} 元/股，仍高于市价。',
             parameter='公司·资产价值口径',
             change_threshold='大额资产减值、地产存货跌价或 PPP 项目出表。', no_change_condition='单季资产账面价值波动。', moats=['M1', 'M3']),
        dict(code='J-GW-GROW', title=f'增长：g＝0（归母 ROE {roe:.2%} 低于门槛，不计增长价值）', status='已形成建议',
             fact_layer='事实 1775（2026 年前三季度新签）、1776（收入转化变慢）、1793（以价换量与土储收缩）',
             judgment=f'不计入增长价值。理由有二：一是收入连续两年下滑、在手合同转化变慢（事实 1776），地产合约销售面积 2026 年 1—9 月 −30.6%（事实 1775）；'
                      f'二是归母 ROE 只有 {roe:.2%}，低于门槛 6%——在当前回报率下多投一块钱不创造价值。'
                      '旧模型 J-TV 假设永续增长 1%，本模型不采纳：1% 的增长若要成立，前提是收入先企稳，'
                      '而 2026 年的收入÷新签合同总额仍在下降。若未来归母 ROE 回到 8% 以上且收入企稳，可按 g＝1%、RONIC＝8% 重算增长价值。',
             transmission=f'增长价值对 ROE 最敏感：ROE 从 {roe:.2%} 回到 8%，按 g＝1%、优势期 10 年估算，增长价值约 {earnings * 0.125 / 0.06 * 0.5:,.0f} 亿元量级'
                          f'（每股约 {earnings * 0.125 / 0.06 * 0.5 * k:.2f} 元）。',
             parameter='增长·g、RONIC、优势期',
             change_threshold='收入连续两年正增长且归母 ROE 高于 8%。', no_change_condition='单季订单与单季收入波动。',
             counter_evidence='工业厂房、数据中心与海外订单（境外 +71.6%）高增，若占比足够大，结构变化可能带来高于门槛的边际回报。', moats=['M1', 'M2']),
    ]

    company = dict(as_of=AS_OF, shares=SHARES, value_layer='盈利能力价值', av_basis='调整后净资产', repro_cost=None,
                   capital_basis='股权',
                   layer_reason='股权口径：盈利能力价值按归母净利润口径直接算，资产价值＝普通股归母权益。当前归母 ROE 略低于门槛，'
                                '资产价值高于盈利能力价值，但账面资产能否兑现取决于业主付款能力；增长价值为零（收入下滑、ROE 低于门槛）。'
                                '见 J-GW-LAYER。',
                   notes=f'主要风险：地方政府与城投付款能力（政府背景业主占房建基建项目 40% 以上）、存量 PPP 与 BT 项目回款、地产存货跌价、'
                         f'风险房企应收、收入持续下滑而合同额不降（订单含金量下降）、少数股东与永续债分走利润（少数股东损益占净利约 27%）、'
                         f'央企目标函数不只是股东回报。\n'
                         f'Greenwald 三层估值（2026-12-11）：基准 {AS_OF}（2026Q3 合并报表），金额人民币亿元，股权口径。'
                         f'调整后利润表按滚动四季度取数，以利润总额为起点（财务费用、投资收益、减值损失都计入），'
                         f'有效税率 {tax_rate:.2%}、少数股东 {minority_rate:.2%}，折旧摊销与维持性资本开支按 {DA_2025:.2f} 亿元配平；'
                         f'资产负债桥只扣少数股东账面份额高于利润份额的差额与母公司永续债 {perp_parent:.0f} 亿元；增长 g＝0。'
                         f'旧模型 J-CB2026 的新签合同、收入转化率、派息率与净借款路径（2026—2035 年）保留在旧判断 J-* 中，不再驱动本模型。')
    biz = dict(code='B1', name='建筑与地产（合并）', sort=1,
               boundary='房建、基建、勘察设计与地产开发（中海地产）合并为一块：旧模型只有集团口径的新签合同与收入转化率，'
                        '还没有分板块的收入、利润率和资本。股权口径：现金、带息负债、少数股东都在资本与利润里，不进资产负债桥。')

    supplement = """
DO $basis$
DECLARE co bigint;
BEGIN
  SELECT id INTO STRICT co FROM vi_company_base WHERE code = '601668.SH';
  INSERT INTO vi_lnk_judgment_qual_basis (judgment_id, fact_id, "createdAt", "updatedAt")
  SELECT j.id, f.id, now(), now()
  FROM (VALUES ('J-GW-LAYER','应收与合同资产增长'),('J-GW-LAYER','经营现金流低于利润'),('J-GW-LAYER','少数股东与永续债构成'),
               ('J-GW-REV','2026 年前三季度新签'),('J-GW-REV','收入转化变慢'),('J-GW-REV','订单结构'),
               ('J-GW-COST','分业务毛利率'),('J-GW-COST','核心利润率'),('J-GW-COST','成本构成'),
               ('J-GW-FIN','融资成本与资产负债率'),
               ('J-GW-NONOP','2026 年减值指引'),('J-GW-NONOP','应收与合同资产增长'),
               ('J-GW-MCAP','投资性现金流出'),
               ('J-GW-MINOR','少数股东与永续债构成'),
               ('J-GW-PERP','少数股东与永续债构成'),
               ('J-GW-AV','应收与合同资产增长'),('J-GW-AV','经营现金流低于利润'),('J-GW-AV','PPP 存量'),
               ('J-GW-GROW','2026 年前三季度新签'),('J-GW-GROW','收入转化变慢'),('J-GW-GROW','以价换量与土储收缩')) v(jcode, ftitle)
  JOIN vi_judgment_base j ON j.company_id = co AND j.code = v.jcode
  JOIN vi_fact_base f ON f.company_id = co AND f.title = v.ftitle
  ON CONFLICT DO NOTHING;
  INSERT INTO vi_lnk_judgment_quant_basis (judgment_id, metric_id, "createdAt", "updatedAt")
  SELECT j.id, m.id, now(), now()
  FROM (VALUES ('J-GW-REV','营业收入'),('J-GW-REV','新签合同总额'),('J-GW-REV','建筑业务新签合同额'),
               ('J-GW-COST','营业成本'),('J-GW-COST','毛利率'),
               ('J-GW-FIN','财务费用'),('J-GW-FIN','带息负债'),
               ('J-GW-NONOP','资产及信用减值损失'),('J-GW-NONOP','投资收益'),('J-GW-NONOP','权益法投资收益'),
               ('J-GW-TAX','所得税'),('J-GW-TAX','利润总额'),
               ('J-GW-MCAP','折旧摊销'),('J-GW-MCAP','资本开支'),
               ('J-GW-MINOR','少数股东损益'),
               ('J-GW-PERP','归母净资产'),
               ('J-GW-AV','应收账款＋合同资产'),('J-GW-AV','PPP 相关长期资产（其他非流动资产＋长期应收款）'),('J-GW-AV','归母净资产'),
               ('J-GW-GROW','新签合同总额'),('J-GW-GROW','地产合约销售额'),('J-GW-GROW','房屋建筑新开工面积')) v(jcode, mname)
  JOIN vi_judgment_base j ON j.company_id = co AND j.code = v.jcode
  JOIN vi_metric_base m ON m.company_id = co AND m.name = v.mname
  ON CONFLICT DO NOTHING;
END $basis$;
"""
    return dict(company=company, businesses=[biz], judgments=judgments, bs_items=items, epv=epv, growth=growth,
                supplement=supplement)
