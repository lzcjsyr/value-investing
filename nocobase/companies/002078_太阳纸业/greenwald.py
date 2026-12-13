"""太阳纸业 → Greenwald 三层估值（2026-12-11）。

估值基准：2026 年第三季度合并报表（2026-09-30）。金额为人民币亿元。
第二层以合并利润表为主干，按滚动四季度（TTM）取经营收入与成本费用，剔除财务费用、投资收益、
公允价值变动、政府补助与减值等非经营项；税率取旧模型 J-TAX 的终值 18%（税收优惠到期后回升，事实 1690），
而非当前 13.6% 的有效税率；税后调整按无增长稳态配平折旧摊销与维持性资本开支。
第三层按 g＝2.5%、优势期 10 年、RONIC＝当前税后 ROIC 计入增长价值（M1 自制浆与林浆纸一体化为强壁垒）。
生成与执行：python3 framework/greenwald_seed.py 002078.SZ
"""
import json
import pathlib
import subprocess

AS_OF = '2026-09-30'
SHARES = 28.5419         # 亿股（＝实收资本 28.541851 亿元，面值 1 元）
OP_CASH = 15.0           # 经营所需现金（亿元）
LONG_TAX = 0.18          # 长期有效税率（旧模型 J-TAX：2033 年起 18%；事实 1690 税收优惠到期时间表）
GROWTH_G = 0.025         # 优势期年增长率（销量约 1.5%＋吨价约 1%，见 J-GW-GROW）
ADV_YEARS = 10           # 优势期（年）
ROOT = pathlib.Path(__file__).resolve().parents[2]

OPERATING_ASSETS = ['应收票据及应收账款', '应收款项融资', '预付款项', '其他应收款(合计)', '存货', '其他流动资产',
                    '投资性房地产', '在建工程合计', '固定资产及清理合计', '使用权资产', '无形资产', '商誉',
                    '长期待摊费用', '递延所得税资产', '其他非流动资产']
OPERATING_LIABS = ['应付票据及应付账款', '合同负债', '应付职工薪酬', '应交税费', '其他应付款合计', '其他流动负债',
                   '长期递延收益', '递延所得税负债']
CASH_INVEST = ['货币资金', '长期股权投资', '其他权益工具投资', '其他非流动金融资产']
DEBT = ['短期借款', '一年内到期的非流动负债', '长期借款', '租赁负债']
OTHER_CLAIMS = ['少数股东权益']
SKIP = ['应收票据', '应收账款', '应付票据', '应付账款', '流动资产合计', '非流动资产合计', '资产总计', '流动负债合计',
        '非流动负债合计', '负债合计', '实收资本(或股本)', '资本公积', '减:库存股', '其他综合收益', '专项储备',
        '盈余公积', '未分配利润', '归属于母公司股东权益合计', '所有者权益(或股东权益)合计', '负债和所有者权益(或股东权益)总计']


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


def metric_value(cid, name, period, basis='全年'):
    r = q(f"""SELECT o.value FROM vi_observation_base o JOIN vi_metric_base m ON m.id = o.metric_id
              WHERE m.company_id = {cid} AND m.name = '{name}' AND o.period = '{period}' AND o.basis = '{basis}'""")
    return r[0]['value'] if r else None


def build(db):
    cid = db.co['id']
    bs = db.bs(AS_OF)
    missing = set(bs) - set(OPERATING_ASSETS + OPERATING_LIABS + CASH_INVEST + DEBT + OTHER_CLAIMS + SKIP)
    assert not missing, f'资产负债表有未归类科目：{sorted(missing)}'
    equity = bs['归属于母公司股东权益合计']
    book_sum = (sum(bs[i] for i in OPERATING_ASSETS + CASH_INVEST) - sum(bs[i] for i in OPERATING_LIABS + DEBT)
                - bs['少数股东权益'])
    assert abs(book_sum - equity) <= 0.5, f'资产负债重估账面合计 {book_sum:.2f} 与归母权益 {equity:.2f} 差额过大'

    # 第二层：调整后利润表（滚动四季度）
    rev = ttm(cid, '营业收入')
    cost = ttm(cid, '营业成本')
    tax_surcharge = ttm(cid, '营业税金及附加')
    selling = ttm(cid, '销售费用')
    admin = ttm(cid, '管理费用')
    rnd = ttm(cid, '研发费用')
    nonop_out, nonop_in = ttm(cid, '营业外支出'), ttm(cid, '营业外收入')
    finance = ttm(cid, '财务费用')
    interest = ttm(cid, '利息费用')
    inv_income = ttm(cid, '投资收益')
    fv = ttm(cid, '公允价值变动收益')
    other_income = ttm(cid, '其他收益')
    pretax = ttm(cid, '利润总额')
    tax = ttm(cid, '所得税费用')
    net = ttm(cid, '净利润')
    minority_pl = ttm(cid, '少数股东损益')
    da = metric_value(cid, '折旧摊销', '2025')
    op_cost = cost + tax_surcharge + selling + admin + rnd
    ttm_tax_rate = tax / (pretax - inv_income - fv)
    tax_rate = max(ttm_tax_rate, LONG_TAX)
    minority_rate = minority_pl / net
    cash_cost = op_cost - da
    ebit = rev - op_cost - (nonop_out - nonop_in)
    nopat = ebit * (1 - tax_rate)
    earnings = nopat * (1 - minority_rate)

    # 第四层：资产负债桥
    op_assets = sum(bs[i] for i in OPERATING_ASSETS)
    op_liabs = sum(bs[i] for i in OPERATING_LIABS)
    op_capital = op_assets - op_liabs
    cash_invest = sum(bs[i] for i in CASH_INVEST)
    debt = sum(bs[i] for i in DEBT)
    nonop_net = cash_invest - OP_CASH - debt
    minority_nonop = nonop_net * minority_rate
    minority_adj = minority_nonop - bs['少数股东权益']
    bridge = nonop_net - minority_nonop
    attrib = 1 - minority_rate
    av_total = (op_capital + OP_CASH) * attrib
    epv_total = earnings / 0.06
    ronic = nopat / (op_capital + OP_CASH)
    k = (1.06 ** (72 / 365.25)) / SHARES   # 2026-09-30 → 2026-12-11（72 天），仅用于本文件内的量级说明
    epv_ps = (epv_total + bridge) * k
    av_ps = (av_total + bridge) * k
    q_ = (1 + GROWTH_G) / 1.06
    full_total = (earnings * (1 - GROWTH_G / ronic) / 1.06 * (1 - q_ ** ADV_YEARS) / (1 - q_)
                  + earnings * q_ ** ADV_YEARS / 0.06)
    full_ps = (full_total + bridge) * k
    rev_avg5 = sum(annual(cid, '营业收入', str(y)) for y in range(2021, 2026)) / 5
    capex_ttm = ttm(cid, '购建固定资产、无形资产和其他长期资产所支付的现金')

    items = []

    def add(category, line_item, name=None, haircut=None, adjustment=None, judgments=None, basis=None):
        items.append(dict(category=category, line_item=line_item, name=name, haircut=haircut,
                          adjustment=adjustment, judgments=judgments or [], basis=basis))

    book = f'{AS_OF} 合并资产负债表账面值'
    for i in OPERATING_ASSETS:
        add('经营资产', i, basis=book)
    add('经营资产', None, name='经营所需现金（从现金划入）', adjustment=OP_CASH, judgments=['J-GW-OPCASH'],
        basis=f'按约半个月付现经营成本估 {OP_CASH:.0f} 亿元（账面货币资金仅 {bs["货币资金"]:.2f} 亿元），从现金池划入经营资产')
    for i in OPERATING_LIABS:
        add('经营负债', i, basis=book)
    for i in CASH_INVEST:
        add('现金与投资', i, basis=book)
    add('现金与投资', None, name='划给经营的周转现金', adjustment=-OP_CASH, judgments=['J-GW-OPCASH'],
        basis='与经营资产中的同名划入项对冲，不改变资产价值总额')
    for i in DEBT:
        add('有息负债', i, basis=book)
    add('其他索取权', '少数股东权益', adjustment=round(minority_adj, 2), judgments=['J-GW-MINOR'],
        basis=f'只扣少数股东在非经营净资产中的份额：{nonop_net:,.2f}×{minority_rate:.3%}＝{minority_nonop:.3f} 亿元；'
              f'账面少数股东权益 {bs["少数股东权益"]:.2f} 亿元的其余部分在经营资产里，已由归母比例 {attrib:.3%} 扣过（J-GW-MINOR）')

    EPV = [
        ('营业收入', '收入', None, '营业收入', '滚动四季度', None, None, None, ['J-GW-REV'],
         f'TTM 2026Q3 ＝ {rev:.2f} 亿元（2021—2025 年五年均值 {rev_avg5:.2f} 亿元）。'
         '2026 年新增产能（颜店 14 万吨、PM47 70 万吨、60 万吨漂白化学浆）陆续投产，销量增长是收入上台阶的主因。'),
        ('营业成本', '成本费用', None, '营业成本', '滚动四季度', None, None, None, ['J-GW-COST'],
         f'TTM ＝ {cost:.2f} 亿元，对应毛利率 {1 - cost / rev:.2%}（2026 年上半年综合毛利率 15.66%，事实 1683）。'
         f'含折旧摊销约 {da:.2f} 亿元（2025 年报口径），木浆原料占成本 50%—60%（事实 1700）。'),
        ('营业税金及附加', '成本费用', None, '营业税金及附加', '滚动四季度', None, None, None, ['J-GW-COST'],
         f'TTM ＝ {tax_surcharge:.2f} 亿元。'),
        ('销售费用', '成本费用', None, '销售费用', '滚动四季度', None, None, None, ['J-GW-COST'], f'TTM ＝ {selling:.2f} 亿元。'),
        ('管理费用', '成本费用', None, '管理费用', '滚动四季度', None, None, None, ['J-GW-COST'],
         f'TTM ＝ {admin:.2f} 亿元，含股权激励费用（每月约 2,000 多万元，事实 1692），作为真实股东成本不加回。'),
        ('研发费用', '成本费用', None, '研发费用', '滚动四季度', None, None, None, ['J-GW-COST'], f'TTM ＝ {rnd:.2f} 亿元。'),
        ('营业外收支净额', '税前调整', '减', '营业外支出 − 营业外收入', '滚动四季度', None, None, None, ['J-GW-NONOP'],
         f'TTM 营业外支出 {nonop_out:.2f} 亿元、营业外收入 {nonop_in:.2f} 亿元，净额 {nonop_in - nonop_out:+.2f} 亿元，金额很小。'),
        ('所得税', '所得税', None, None, '比率', round(tax_rate, 6), None, None, ['J-GW-TAX'],
         f'取旧模型 J-TAX 的终值 {LONG_TAX:.0%}（2033 年起）与 TTM 经营有效税率 {ttm_tax_rate:.2%} 中较高者。'
         '广西北海 9% 优惠 2026 年起已到期、南宁 9% 2029 年到期、老挝免税至 2032 年后按 10%，有效税率逐年回升（事实 1690）。'),
        ('经营性折旧与摊销', '税后调整', '加', None, '金额', da, None, None, ['J-GW-MCAP'],
         f'2025 年报披露折旧摊销 {da:.2f} 亿元。旧模型 J-DA 预计随新产能投产升至 2026 年 29.0、2028 年 32.0、2035 年 37.1 亿元。'),
        ('维持性资本开支', '税后调整', '减', None, '金额', da, None, None, ['J-GW-MCAP'],
         f'按 Greenwald 无增长稳态约束与折旧摊销配平，取 {da:.2f} 亿元。TTM 实际资本开支 {capex_ttm:.2f} 亿元，'
         '其中大部分是扩张投入（老挝、南宁），不能当作永续维持投入。'),
        ('少数股东', '少数股东', None, None, '比率', round(minority_rate, 6), None, None, ['J-GW-MINOR'],
         f'TTM 少数股东损益 {minority_pl:.3f} ÷ 净利润 {net:.2f} ＝ {minority_rate:.3%}。'),
        ('财务费用（利息）', '不计入', None, '财务费用', '滚动四季度', None, None, None, [],
         f'TTM ＝ {finance:.2f} 亿元（利息费用 {interest:.2f} 亿元）。企业口径：有息负债 {debt:,.2f} 亿元已在资产负债桥扣除。'),
        ('投资收益', '不计入', None, '投资收益', '滚动四季度', None, None, None, [],
         f'TTM ＝ {inv_income:.2f} 亿元，对外持股在资产负债桥按账面计价。'),
        ('公允价值变动收益', '不计入', None, '公允价值变动收益', '滚动四季度', None, None, None, [],
         f'TTM ＝ {fv:.2f} 亿元，非经常性，不计入。'),
        ('其他收益（政府补助等）', '不计入', None, '其他收益', '滚动四季度', None, None, None, [],
         f'TTM ＝ {other_income:.2f} 亿元。2021—2025 年在 0.30—0.95 亿元之间，金额小且取决于地方政策，不计入。'),
        ('信用减值损失', '不计入', None, '信用减值损失', '滚动四季度', None, None, None, [],
         'TTM ＝ +0.31 亿元（2025 年转回），非经常性，不计入。'),
        ('资产减值损失', '不计入', None, '资产减值损失', '滚动四季度', None, None, None, [],
         'TTM ＝ −0.34 亿元，非经常性，不计入。'),
        ('资产处置收益', '不计入', None, '资产处置收益', '滚动四季度', None, None, None, [],
         'TTM ＝ −1.31 亿元（2024 年 −1.71），旧设备处置损失，不计入。'),
    ]
    epv = [dict(business='B1', sort=i, name=n, section=sec, direction=d, formula=f, method=m, value=v,
                from_year=a, to_year=b, judgments=j, note=note)
           for i, (n, sec, d, f, m, v, a, b, j, note) in enumerate(EPV, 1)]

    growth = [dict(business='B1', growth=GROWTH_G, ronic=round(ronic, 6), adv_years=ADV_YEARS, judgments=['J-GW-GROW'],
                   note=f'g＝{GROWTH_G:.1%}、RONIC＝{ronic:.2%}、优势期 {ADV_YEARS} 年：销量约 +1.5%（老挝、南宁新产能）＋吨价约 +1%（通胀）。')]

    judgments = [
        dict(code='J-GW-LAYER', title='主估值层：盈利能力价值（Greenwald 三层）', status='已形成建议',
             fact_layer='事实 1686（资本开支指引）、1695（经营现金流全部投入扩张）、1699（新产能吨利）',
             judgment=f'太阳纸业是重资产周期制造：调整后经营资本约 {op_capital:,.0f} 亿元，资产价值每股约 {av_ps:.1f} 元；'
                      f'盈利能力价值每股约 {epv_ps:.1f} 元，含增长价值约 {full_ps:.1f} 元。'
                      '资产价值说明不了价值：固定资产是按历史造价入账的浆纸产能，重建成本与账面接近但盈利能力取决于自制浆的成本优势（M1）。'
                      '增长价值取决于新产能的边际回报能否持续高于门槛，优势期只取 10 年。按 Greenwald 的顺序，以不增长的盈利能力价值作结论。',
             transmission='每股价值与隐含回报都按盈利能力价值计算；资产价值与含增长价值在总览里并列展示。',
             parameter='公司·主估值层',
             change_threshold='老挝新项目与南宁技改投产后吨利、ROIC 连续两年高于门槛，可上调优势期或增长率；纸价与浆价背离使利润率跌破 8% 时重新审视盈利能力。',
             no_change_condition='单季纸价、浆价与单季利润波动。', moats=['M1']),
        dict(code='J-GW-REV', title=f'收入基线：滚动四季度 {rev:.2f} 亿元（新产能投产后的运行水平）', status='已形成建议',
             fact_layer='事实 1680（浆纸产能）、1681（分产品销量）、2760（基地投产历程）、1700（外盘浆价）',
             judgment=f'以 TTM 2026Q3 营业收入 {rev:.2f} 亿元作为零增长运行基线（2021—2025 年 {annual(cid, "营业收入", "2021"):.2f}、'
                      f'{annual(cid, "营业收入", "2022"):.2f}、{annual(cid, "营业收入", "2023"):.2f}、{annual(cid, "营业收入", "2024"):.2f}、'
                      f'{annual(cid, "营业收入", "2025"):.2f} 亿元）。2026 年收入上台阶来自新增产能（颜店 14 万吨、PM47 70 万吨高档包装纸、'
                      '60 万吨漂白化学浆）而非纸价上涨，属于新的运行水平而非周期高点。TTM 经营利润率 '
                      f'{(ebit / rev):.1%} 低于旧模型 J-NORM 的十年中枢 12.9%，说明当前不是利润率顶部。',
             transmission=f'收入每下降 5%（约 {rev * 0.05:.1f} 亿元），按 TTM 毛利率 {1 - cost / rev:.1%} 传导，税前经营利润减少约 '
                          f'{rev * 0.05 * (1 - cost / rev):.1f} 亿元，归母 E 减少约 {rev * 0.05 * (1 - cost / rev) * (1 - tax_rate) * attrib:.1f} 亿元，'
                          f'每股 EPV 约 −{rev * 0.05 * (1 - cost / rev) * (1 - tax_rate) * attrib / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·营业收入',
             change_threshold='年度浆纸销量低于 1,000 万吨或综合毛利率连续两年低于 12%。',
             no_change_condition='单季纸价与单季销量波动。',
             counter_evidence='若 2027 年箱板纸与文化纸价格随浆价上行而回落，收入基线应下修。', moats=['M1', 'M3', 'M4']),
        dict(code='J-GW-COST', title=f'经营成本费用：企业口径 TTM 五项合计 {op_cost:.2f} 亿元（不含财务费用）', status='已形成建议',
             fact_layer='事实 1683（分产品毛利率）、1700（外盘浆价）、1692（股权激励考核）',
             judgment=f'成本费用取 TTM 营业成本 {cost:.2f}、营业税金及附加 {tax_surcharge:.2f}、销售费用 {selling:.2f}、'
                      f'管理费用 {admin:.2f}、研发费用 {rnd:.2f} 亿元，合计 {op_cost:.2f} 亿元。财务费用 {finance:.2f} 亿元不进经营成本：'
                      f'企业口径下有息负债 {debt:,.2f} 亿元在资产负债桥扣除。管理费用含股权激励费用（每月约 2,000 多万元），'
                      '按 TME 的处理作为真实股东成本不加回。木浆原料占成本 50%—60%，自制浆比例是成本优势的核心（M1）。',
             transmission=f'营业成本率每上升 1 个百分点（约 {rev * 0.01:.1f} 亿元），归母 E 减少约 {rev * 0.01 * (1 - tax_rate) * attrib:.1f} 亿元，'
                          f'每股 EPV 约 −{rev * 0.01 * (1 - tax_rate) * attrib / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·营业成本、营业税金及附加、销售费用、管理费用、研发费用',
             change_threshold='年度毛利率偏离 TTM 水平 2 个百分点以上，或自制浆比例显著下降。',
             no_change_condition='单季成本波动。', moats=['M1', 'M2']),
        dict(code='J-GW-NONOP', title=f'营业外收支净额：TTM {nonop_in - nonop_out:+.2f} 亿元作税前扣减', status='已形成建议',
             judgment=f'营业外支出 {nonop_out:.2f} 亿元、营业外收入 {nonop_in:.2f} 亿元（TTM），净额 {nonop_in - nonop_out:+.2f} 亿元，金额很小，在税前扣减。',
             transmission=f'营业外支出每 ±1 亿元，归母 E 约 ∓{(1 - tax_rate) * attrib:.2f} 亿元，每股 EPV 约 ∓{(1 - tax_rate) * attrib / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·营业外收支净额',
             change_threshold='年度营业外支出超过 2 亿元。', no_change_condition='单季波动。'),
        dict(code='J-GW-TAX', title=f'长期有效税率 {tax_rate:.0%}（税收优惠到期后回升，高于当前 TTM {ttm_tax_rate:.2%}）', status='已形成建议',
             fact_layer='事实 1690（税收优惠到期时间表，已核验）',
             judgment=f'TTM 经营有效税率只有 {ttm_tax_rate:.2%}（2026 年上半年 11.3%，四季度补提），但税收优惠正在逐项到期：'
                      '广西太阳（北海）9% 优惠 2021—2025 年、2026 年起 15%；南宁太阳 9% 2024—2028 年、2029 年起 15%；'
                      '老挝控股免利润税延长至 2032 年、之后 10%；山东母公司 25%、天章与生活用纸 15%（高新）。'
                      f'零增长永续口径应取长期税率，取旧模型 J-TAX 的终值 {LONG_TAX:.0%}（2033 年起）与 TTM 经营有效税率中较高者。'
                      '这是本模型相对旧模型最保守的一处处理。',
             transmission=f'税率每上升 1 个百分点，归母 E 减少约 {ebit * 0.01 * attrib:.1f} 亿元，每股 EPV 约 −{ebit * 0.01 * attrib / 0.06 * k:.2f} 元；'
                          f'若按 TTM 有效税率 {ttm_tax_rate:.2%} 计，每股 EPV 会高约 {(tax_rate - ttm_tax_rate) * ebit * attrib / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·所得税',
             change_threshold='老挝免税期延长或新增税收优惠，使长期税率低于 15%。',
             no_change_condition='单季税率波动（上半年税率历来偏低、四季度补提）。',
             counter_evidence='若老挝与广西的优惠以其他形式延续，长期税率可能低于 18%。'),
        dict(code='J-GW-MCAP', title=f'稳态配平：折旧摊销 {da:.2f} 亿元 ＝ 维持性资本开支 {da:.2f} 亿元', status='已形成建议',
             fact_layer='事实 1686（资本开支指引）、1695（经营现金流全部投入扩张）',
             judgment=f'2025 年报披露折旧摊销 {da:.2f} 亿元；旧模型 J-DA 预计随新产能投产升至 2026 年 29.0、2028 年 32.0、2035 年 37.1 亿元。'
                      f'按 Greenwald 无增长稳态约束（真实经营折旧不能永续高于维持性资本开支），维持性资本开支取与折旧摊销相等，税后调整净额 0。'
                      f'TTM 实际资本开支 {capex_ttm:.2f} 亿元、2025 年 79.29 亿元，远高于折旧，但其中大部分是扩张投入（老挝、南宁、颜店）；'
                      '管理层指引未来 2—3 年仍维持 50—60 亿元。扩张投入不能证明永续维持只需 25 亿元。',
             transmission=f'维持性资本开支每低于折旧摊销 1 亿元，归母 E 增加 {attrib:.3f} 亿元、每股 EPV 约 +{attrib / 0.06 * k:.3f} 元。'
                          f'若按旧模型 J-CAPEX 的维持资本 20—30 亿元（低约 {da - 25:.2f} 亿元），每股 EPV 约 +{(da - 25) * attrib / 0.06 * k:.1f} 元。',
             parameter='调整后利润表·经营性折旧与摊销、维持性资本开支',
             change_threshold='扩张期结束、资本开支降到折旧摊销附近且持续两年以上。',
             no_change_condition='单季资本开支波动。',
             counter_evidence='若老挝林地与自制浆资产的实际经济寿命长于折旧年限，维持性资本开支可能低于折旧摊销。', moats=['M1', 'M3']),
        dict(code='J-GW-MINOR', title=f'少数股东 {minority_rate:.3%}：经营部分乘 {attrib:.3%}，非经营部分在桥里扣', status='已形成建议',
             judgment=f'TTM 少数股东损益 {minority_pl:.3f} 亿元 ÷ 净利润 {net:.2f} 亿元 ＝ {minority_rate:.3%}（2024 年 0.31%、2023 年 0.49%）。'
                      f'经营部分：调整后利润表最后扣 {minority_rate:.3%}，资产价值也乘 {attrib:.3%}；'
                      f'非经营部分：资产负债桥只扣少数股东在非经营净资产（约 {nonop_net:,.2f} 亿元）中的份额 {minority_nonop:.3f} 亿元。'
                      f'账面少数股东权益 {bs["少数股东权益"]:.2f} 亿元不全额扣：其余部分在经营资产里，已被归母比例扣过。',
             transmission=f'少数股东比例每 ±1 个百分点，每股 EPV 约 ∓{(nopat / 0.06 - nonop_net) * 0.01 * k:.2f} 元。',
             parameter='调整后利润表·少数股东；资产负债重估·少数股东权益',
             change_threshold='少数股东损益占比变化超过 0.5 个百分点（如老挝项目引入当地股东）。',
             no_change_condition='单季少数股东损益波动。'),
        dict(code='J-GW-OPCASH', title=f'经营所需现金 {OP_CASH:.0f} 亿元（从现金池划入经营资产）', status='已形成建议',
             fact_layer='事实 1694（短期债务占比高）',
             judgment=f'TTM 付现经营成本约 {cash_cost:.0f} 亿元（营业成本 {cost:.2f} 减折旧摊销 {da:.2f} 加税金及附加、销售、管理、研发）'
                      f'÷ 12 ≈ {cash_cost / 12:.0f} 亿元/月。{AS_OF} 货币资金仅 {bs["货币资金"]:.2f} 亿元，低于一个月付现成本，'
                      f'实际周转靠经营现金流与银行授信（带息负债一半以上是短期借款与一年内到期长期借款）。取约半个月付现成本 {OP_CASH:.0f} 亿元。',
             transmission='划入后经营资本与税后经营利润口径一致，ROIC 才可比；一增一减互相抵销，不改变资产价值总额。',
             parameter='资产负债重估·经营所需现金',
             change_threshold='货币资金余额或短期债务结构显著变化。', no_change_condition='单季货币资金余额变化。'),
        dict(code='J-GW-AV', title='资产价值：调整后净资产口径（经营资本按账面）', status='已形成建议',
             fact_layer='事实 1680（浆纸产能）、1688（基地规模与利润）',
             judgment=f'全公司口径。{AS_OF} 经营资产账面 {op_assets:,.2f} 亿元、经营负债 {op_liabs:,.2f} 亿元，经营资本 {op_capital:,.2f} 亿元'
                      f'（商誉 {bs["商誉"]:.2f} 亿元，金额很小不折价）；划入经营所需现金 {OP_CASH:.0f} 亿元后 {op_capital + OP_CASH:,.2f} 亿元，'
                      f'乘归母比例 {attrib:.3%} 得 {av_total:,.2f} 亿元；资产负债桥为现金与投资 {cash_invest - OP_CASH:,.2f} − 有息负债 {debt:,.2f} '
                      f'− 少数股东非经营份额（{minority_nonop:.3f}）＝ {bridge:,.2f} 亿元。资产价值约 {av_total + bridge:,.0f} 亿元（每股约 {av_ps:.1f} 元）。',
             transmission=f'资产价值只用于第一层：说明重置这套浆纸产能要多少钱；不进主估值。税后经营利润 ÷ 报表口径经营资本约 {ronic:.1%}。',
             parameter='公司·资产价值口径',
             change_threshold='大额资产处置、减值；老挝林地与自制浆资产的计量方式变化。',
             no_change_condition='单季资产账面价值波动。', moats=['M1']),
        dict(code='J-GW-GROW', title=f'增长：g＝{GROWTH_G:.1%}、RONIC＝{ronic:.2%}、优势期 {ADV_YEARS} 年', status='已形成建议',
             fact_layer='事实 1686（资本开支指引）、1689（南宁技改项目）、1699（新产能吨利）、1701（碳市场与产能审批）',
             judgment=f'优势期取 {ADV_YEARS} 年（强壁垒的保守取值），增长率 {GROWTH_G:.1%}＝销量约 +1.5%（老挝新项目与南宁技改投产）＋吨价约 +1%（通胀，'
                      '旧模型 J-P 假设 2029 年起吨收入每年 +1%）；RONIC 取当前税后 ROIC '
                      f'（税后经营利润 {nopat:.2f} ÷ 调整后经营资本 {op_capital + OP_CASH:,.2f} ＝ {ronic:.2%}），'
                      '即假设新产能的边际回报不低于现有资产平均回报（PM47 盈利与山东高端箱板相当，事实 1699）。'
                      'RONIC 高于门槛 6%，由 M1（自制浆与林浆纸一体化，强壁垒）支撑。增长价值约 '
                      f'{(full_total - epv_total):,.0f} 亿元（每股约 {(full_ps - epv_ps):.2f} 元），只作上行空间，不进主估值。',
             transmission=f'增长价值对 RONIC 敏感：RONIC 每下降 1 个百分点（至 {ronic - 0.01:.2%}），增长价值减少约 '
                          f'{earnings * 0.01 / 0.06 * 0.5:.0f} 亿元量级；若 RONIC 降至门槛 6%，增长价值为 0。',
             parameter='增长·g、RONIC、优势期',
             change_threshold='老挝新项目或南宁技改投产后实际吨利低于现有资产平均，或行业新增产能使纸价跌破现金成本。',
             no_change_condition='单季纸价与单季产能利用率波动。',
             counter_evidence='若新产能的边际 ROIC 低于门槛（例如老挝项目净利率 9.7% 且资产 117.94 亿元），增长价值应归零。', moats=['M1', 'M3', 'M4']),
    ]

    company = dict(as_of=AS_OF, shares=SHARES, value_layer='盈利能力价值', av_basis='调整后净资产', repro_cost=None,
                   capital_basis='企业',
                   layer_reason='重资产周期制造，资产价值说明不了自制浆的成本优势；增长价值取决于新产能边际回报是否持续高于门槛，'
                                '优势期只取 10 年。先以不增长的盈利能力价值作结论，增长只作参照。见 J-GW-LAYER。',
                   notes=f'Greenwald 三层估值，基准 {AS_OF}（2026Q3 合并报表），金额人民币亿元。'
                         f'企业口径：有息负债 {debt:,.2f} 亿元在资产负债桥。调整后利润表按滚动四季度取数，'
                         f'长期有效税率 {tax_rate:.0%}（高于 TTM 的 {ttm_tax_rate:.2%}），少数股东 {minority_rate:.3%}，'
                         f'折旧摊销与维持性资本开支按 {da:.2f} 亿元配平。增长：g＝{GROWTH_G:.1%}、RONIC＝{ronic:.2%}、优势期 {ADV_YEARS} 年。'
                         f'旧模型的销量、吨价、派息率与净借款路径（2026—2035 年）保留在旧判断 J-* 中，不再驱动本模型。')
    biz = dict(code='B1', name='林浆纸一体化', sort=1,
               boundary='文化用纸、包装纸、生活用纸、溶解浆与化机浆；国内山东、广西基地与老挝林浆基地。')

    supplement = """
DO $basis$
DECLARE co bigint;
BEGIN
  SELECT id INTO STRICT co FROM vi_company_base WHERE code = '002078.SZ';
  INSERT INTO vi_lnk_judgment_qual_basis (judgment_id, fact_id, "createdAt", "updatedAt")
  SELECT j.id, f.id, now(), now()
  FROM (VALUES ('J-GW-LAYER','资本开支指引'),('J-GW-LAYER','经营现金流全部投入扩张'),
               ('J-GW-REV','浆纸产能约 1,600 万吨'),('J-GW-REV','分产品销量（2026 年上半年）'),('J-GW-REV','基地投产历程'),('J-GW-REV','外盘浆价'),
               ('J-GW-COST','分产品毛利率（2026 年上半年）'),('J-GW-COST','外盘浆价'),('J-GW-COST','股权激励考核'),
               ('J-GW-TAX','税收优惠到期时间表'),
               ('J-GW-MCAP','资本开支指引'),('J-GW-MCAP','经营现金流全部投入扩张'),
               ('J-GW-OPCASH','短期债务占比高'),
               ('J-GW-AV','浆纸产能约 1,600 万吨'),('J-GW-AV','基地规模与利润'),
               ('J-GW-GROW','资本开支指引'),('J-GW-GROW','南宁技改项目'),('J-GW-GROW','新产能吨利'),('J-GW-GROW','碳市场与产能审批')) v(jcode, ftitle)
  JOIN vi_judgment_base j ON j.company_id = co AND j.code = v.jcode
  JOIN vi_fact_base f ON f.company_id = co AND f.title = v.ftitle
  ON CONFLICT DO NOTHING;
  INSERT INTO vi_lnk_judgment_quant_basis (judgment_id, metric_id, "createdAt", "updatedAt")
  SELECT j.id, m.id, now(), now()
  FROM (VALUES ('J-GW-REV','营业收入'),('J-GW-REV','浆纸销量（纸＋外销浆）'),('J-GW-REV','吨收入（营业收入 ÷ 浆纸销量）'),
               ('J-GW-COST','营业成本'),('J-GW-COST','毛利率'),('J-GW-COST','吨营业成本（营业成本 ÷ 浆纸销量）'),
               ('J-GW-TAX','所得税'),('J-GW-TAX','利润总额'),
               ('J-GW-MCAP','折旧摊销'),('J-GW-MCAP','资本开支'),
               ('J-GW-MINOR','少数股东损益'),
               ('J-GW-OPCASH','货币资金'),('J-GW-OPCASH','带息负债'),
               ('J-GW-AV','归母净资产'),
               ('J-GW-GROW','浆纸销量（纸＋外销浆）'),('J-GW-GROW','资本开支')) v(jcode, mname)
  JOIN vi_judgment_base j ON j.company_id = co AND j.code = v.jcode
  JOIN vi_metric_base m ON m.company_id = co AND m.name = v.mname
  ON CONFLICT DO NOTHING;
END $basis$;
"""
    return dict(company=company, businesses=[biz], judgments=judgments, bs_items=items, epv=epv, growth=growth,
                supplement=supplement)
