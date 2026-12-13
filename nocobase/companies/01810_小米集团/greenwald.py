"""小米集团 → Greenwald 三层估值（2026-12-11）。

估值基准：2026 年第三季度合并报表（2026-09-30）。金额为人民币亿元。
企业口径：现金、存款与对外投资、有息负债都在资产负债桥里，调整后利润表只算经营利润（不含利息收入、融资成本、
投资公允价值重估、政府补助），与公司披露的两个分部口径一致。
两块业务按公司披露分部：手机×AIoT（E1）、智能电动汽车及AI等创新业务（S4，含 AI 大模型、芯片与机器人投入；
公司不披露汽车与 AI 的成本拆分，本模型不再估算拆分，AI 的期权价值也不单列）。
第二层：E1 按 TTM 收入 × 正常化毛利率与 14% 费用率（存储周期低谷不作为常态）；S4 按披露分部的 TTM 经营亏损。
第三层：E1 用 g＝3%、RONIC＝25%、优势期 10 年（M1、M6 强壁垒）；S4 用分项预测（group_income）走到 2030 年稳态
（交付 90 万辆、ASP 22 万元、汽车经营利润率 7%，并扣 AI 常态投入 80 亿元/年），增量资本按门槛回报 6% 计。
生成与执行：python3 framework/greenwald_seed.py 01810.HK
"""
import json
import pathlib
import subprocess

AS_OF = '2026-09-30'
SHARES = 257.5274          # 亿股（2026-09-30 在外股份，事实 1870）
OP_CASH = 300.0            # 经营所需现金（亿元，旧模型 J-CASH：约一个月营业成本）
INV_HAIRCUT = 0.30         # 对外投资折价（旧模型 J-INV）
INDIA_FROZEN = 35.36       # 印度受限资金（事实 1868）
REPAT_COST = 30.0          # 资金汇出成本（旧模型 J-REPAT 估算）
SUBSIDY_CAP = 100.0        # 政府补助常态部分资本化（旧模型 J-SUB）
DA_2025 = 87.57            # 2025 年折旧摊销（亿元）
CAPEX_SPLIT_E1 = 30.18 / (30.18 + 38.77)   # 2026 年上半年资本开支分部占比（事实 1874）
PHONE_GM, IOT_GM, NET_GM, OTHER_GM = 0.118, 0.200, 0.765, -0.0128   # 正常化毛利率（J-PHONE/J-AIOT/J-NET；其他相关业务取 2026Q3 披露）
OPEX_RATE = 0.140          # 生态共用费用率（J-OPEX 正常化）
EV_UNITS_2030, EV_ASP_2030, EV_OTHER = 90.0, 22.0, 0.03   # 旧模型 J-EV：90 万辆、22 万元/辆、其他收入 3%
EV_MARGIN_2030 = 0.07      # 旧模型 J-EV：汽车稳态经营利润率 7%（不含 AI）
AI_RUNRATE = 80.0          # 旧模型 J-AI：2028 年后 AI 常态投入 80 亿元/年
E1_G, E1_RONIC, ADV_YEARS = 0.03, 0.25, 10
EV_RONIC = 0.06            # 汽车与 AI 的增量资本按门槛回报计（M5 仍属待验证，不假设超额回报）
ROOT = pathlib.Path(__file__).resolve().parents[2]
TTM_Q = ('2025Q4', '2026Q1', '2026Q2', '2026Q3')

OPERATING_ASSETS = ['物业厂房及设备', '无形资产', '递延税项资产', '非流动资产其他项目', '存货', '应收帐款',
                    '预付款按金及其他应收款', '贷款及垫款(流动)']
CASH_INVEST = ['现金及等价物', '短期存款', '中长期存款', '受限制存款及现金', '短期投资',
               '指定以公允价值记账之金融资产(流动)', '指定以公允价值记账之金融资产', '长期投资', '其他投资']
FAIR_VALUE_ITEMS = ['指定以公允价值记账之金融资产(流动)', '指定以公允价值记账之金融资产']
OPERATING_LIABS = ['应付帐款', '应付税项', '其他应付款及应计费用', '预收款项', '拨备(流动)', '递延税项负债',
                   '拨备(非流动)', '其他非流动负债']
DEBT = ['短期贷款', '长期贷款']
OTHER_CLAIMS = ['少数股东权益']
SKIP = ['非流动资产合计', '流动资产合计', '总资产', '流动负债合计', '净流动资产', '总资产减流动负债', '非流动负债合计',
        '总负债', '净资产', '股本', '储备', '股东权益', '总权益', '总权益及非流动负债', '总权益及总负债']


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


def obs_ttm(cid, name):
    """公司披露指标的滚动四季度合计（四个单季相加）"""
    r = q(f"""SELECT o.period, o.value FROM vi_observation_base o JOIN vi_metric_base m ON m.id = o.metric_id
              WHERE m.company_id = {cid} AND m.name = '{name}' AND o.basis = '单季'
                AND o.period IN {TTM_Q}""")
    assert len(r) == 4, f'{name} 缺少季度数据：{[x["period"] for x in r]}'
    return sum(x['value'] for x in r)


def obs(cid, name, period, basis='单季'):
    r = q(f"""SELECT o.value FROM vi_observation_base o JOIN vi_metric_base m ON m.id = o.metric_id
              WHERE m.company_id = {cid} AND m.name = '{name}' AND o.period = '{period}' AND o.basis = '{basis}'""")
    return r[0]['value'] if r else None


def build(db):
    cid = db.co['id']
    bs = db.bs(AS_OF)
    missing = set(bs) - set(OPERATING_ASSETS + CASH_INVEST + OPERATING_LIABS + DEBT + OTHER_CLAIMS + SKIP)
    assert not missing, f'资产负债表有未归类科目：{sorted(missing)}'
    equity_parent = bs['股东权益']
    book_sum = (sum(bs[i] for i in OPERATING_ASSETS + CASH_INVEST) - sum(bs[i] for i in OPERATING_LIABS + DEBT)
                - bs['少数股东权益'])
    assert abs(book_sum - equity_parent) <= 0.5, f'资产负债重估账面合计 {book_sum:.2f} 与归母权益 {equity_parent:.2f} 差额过大'

    # 集团口径（滚动四季度）
    rev_g = ttm(cid, '营业额')
    cos_g = ttm(cid, '销售成本')
    other_income = ttm(cid, '其他收入')
    other_gains = ttm(cid, '其他收益')
    reval = ttm(cid, '重估盈余')
    interest_in = ttm(cid, '利息收入')
    finance = ttm(cid, '融资成本')
    pretax = ttm(cid, '除税前溢利')
    tax = ttm(cid, '税项')
    net = ttm(cid, '除税后溢利')
    minority_pl = ttm(cid, '少数股东损益')
    ebit_g = pretax - interest_in + finance - reval - other_gains - other_income   # 分部经营利润合计（不含投资重估、补助、利息）
    tax_rate_ttm = tax / ebit_g

    # 经营有效税率：2021—2025 年均值（剔除利息、投资重估、补助后的税负 ÷ 同期经营利润）
    rates = []
    for y in range(2021, 2026):
        e = (annual(cid, '除税前溢利', str(y)) - annual(cid, '利息收入', str(y)) + annual(cid, '融资成本', str(y))
             - annual(cid, '重估盈余', str(y)) - annual(cid, '其他收益', str(y)) - annual(cid, '其他收入', str(y)))
        rates.append(annual(cid, '税项', str(y)) / e)
    tax_rate = sum(rates) / len(rates)
    minority_rate = minority_pl / net
    attrib = 1 - minority_rate

    # 分部（滚动四季度，由四个单季披露值相加）
    e1_rev = obs_ttm(cid, '手机×AIoT 分部收入')
    ev_rev = obs_ttm(cid, '智能电动汽车及AI分部收入')
    phone_rev = obs_ttm(cid, '智能手机收入')
    iot_rev = obs_ttm(cid, 'IoT与生活消费产品收入')
    net_rev = obs_ttm(cid, '互联网服务收入')
    other_rev = e1_rev - phone_rev - iot_rev - net_rev
    e1_op = obs_ttm(cid, '生态经营利润（推算）')
    ev_op = obs_ttm(cid, '汽车及AI分部经营损益')
    ev_gross = sum(obs(cid, '汽车及AI分部毛利率', p) / 100 * obs(cid, '智能电动汽车及AI分部收入', p) for p in TTM_Q)
    ev_gm = ev_gross / ev_rev
    ev_cos = ev_rev - ev_gross
    ev_opex = ev_gross - ev_op
    e1_gross_ttm = sum(obs(cid, '手机×AIoT 分部毛利率', p) / 100 * obs(cid, '手机×AIoT 分部收入', p) for p in TTM_Q)
    e1_opex_ttm = e1_gross_ttm - e1_op
    assert abs((e1_rev + ev_rev) - rev_g) < 0.05, '分部收入合计与集团营业额不一致'
    assert abs((e1_op + ev_op) - ebit_g) < 0.05, '分部经营利润合计与集团经营利润不一致'

    # E1 正常化：TTM 收入 × 正常化毛利率，费用率 14%
    e1_cos = (phone_rev * (1 - PHONE_GM) + iot_rev * (1 - IOT_GM) + net_rev * (1 - NET_GM)
              + other_rev * (1 - OTHER_GM))
    e1_opex = e1_rev * OPEX_RATE
    e1_ebit = e1_rev - e1_cos - e1_opex
    ev_ebit = ev_op
    da_e1, da_ev = DA_2025 * CAPEX_SPLIT_E1, DA_2025 * (1 - CAPEX_SPLIT_E1)

    # 第四层：资产负债桥
    op_assets = sum(bs[i] for i in OPERATING_ASSETS)
    op_liabs = sum(bs[i] for i in OPERATING_LIABS)
    op_capital = op_assets - op_liabs
    fv_items = sum(bs[i] for i in FAIR_VALUE_ITEMS)
    cash_like = sum(bs[i] for i in CASH_INVEST if i not in FAIR_VALUE_ITEMS)
    cash_invest = cash_like + fv_items * (1 - INV_HAIRCUT)
    debt = sum(bs[i] for i in DEBT)
    nonop_net = cash_invest - OP_CASH - debt - INDIA_FROZEN - REPAT_COST
    minority_nonop = nonop_net * minority_rate
    minority_adj = minority_nonop - bs['少数股东权益']
    bridge = nonop_net - minority_nonop + SUBSIDY_CAP
    av_total = (op_capital + OP_CASH) * attrib
    av = av_total + bridge
    e1_nopat, ev_nopat = e1_ebit * (1 - tax_rate), ev_ebit * (1 - tax_rate)
    epv_total = (e1_nopat + ev_nopat) * attrib / 0.06
    k = (1.06 ** (72 / 365.25)) / SHARES   # 2026-09-30 → 2026-12-11（72 天），仅用于本文件内的量级说明
    av_ps = av * k
    epv_ps = (epv_total + bridge) * k

    # E1 增长价值（g、RONIC、优势期）
    e1_e = e1_nopat * attrib
    qv = (1 + E1_G) / 1.06
    e1_full = (e1_e * (1 - E1_G / E1_RONIC) / 1.06 * (1 - qv ** ADV_YEARS) / (1 - qv)
               + e1_e * qv ** ADV_YEARS / 0.06)
    e1_growth = e1_full - e1_e / 0.06

    # S4 分项预测（group_income）：收入走到 2030 年稳态，利润率按稳态（含 AI 常态投入）
    late = 0.03
    rc_gross, rc_selling = 0.05, -0.03

    def ev_plan(units):
        """稳态收入、三年复合增速与分项预测实际使用的稳态利润率（取整口径与 JSON 一致）"""
        rev_2030 = units * EV_ASP_2030 * (1 + EV_OTHER)
        margin = EV_MARGIN_2030 - AI_RUNRATE / rev_2030
        early = round((rev_2030 / ev_rev / (1 + late)) ** (1 / 3) - 1, 4)
        admin = round(rc_gross - rc_selling - (margin - ev_ebit / ev_rev), 4)
        return rev_2030, early, admin, ev_ebit / ev_rev + rc_gross - rc_selling - admin

    def ev_cash_path(units, ro=EV_RONIC):
        """与 vi_gw_group_cash_path 同口径：第 t 年现金流＝上一年盈利 − 本年新增投资，末项为稳态年盈利"""
        rev_2030, early, _, fm = ev_plan(units)
        flows, prev, earn_prev = [], ev_rev, ev_nopat * attrib
        for t in range(1, ADV_YEARS + 1):
            rev_t = ev_rev * (1 + early) ** min(t, 3) * (1 + late) ** max(t - 3, 0)
            earn_t = ev_nopat * attrib + (rev_t * fm - ev_ebit) * (1 - tax_rate) * attrib
            flows.append(earn_prev - max(rev_t - prev, 0) * max(fm * (1 - tax_rate) * attrib, 0) / ro)
            earn_prev, prev = earn_t, rev_t
        return sum(cf / 1.06 ** (i + 1) for i, cf in enumerate(flows)) + earn_prev / 0.06 / 1.06 ** ADV_YEARS

    ev_rev_2030, early, rc_admin, ev_margin = ev_plan(EV_UNITS_2030)
    assert rc_admin < 0
    plan = {'model': 'group_income',
            'lines': [{'name': '智能电动汽车及AI分部收入', 'early': early, 'late': late}],
            'rateChanges': {'gross': rc_gross, 'selling': rc_selling, 'admin': rc_admin}}
    ev_full = ev_cash_path(EV_UNITS_2030)
    ev_growth = ev_full - ev_nopat * attrib / 0.06
    full_total = e1_full + ev_full + bridge
    full_ps = full_total * k
    bear_rev, _, _, bear_margin = ev_plan(60.0)                 # 旧模型 J-EV 悲观情景：60 万辆
    bear_growth = ev_cash_path(60.0) - ev_nopat * attrib / 0.06

    price_hkd = q("SELECT o.value FROM vi_observation_base o JOIN vi_metric_base m ON m.id = o.metric_id "
                  "WHERE m.company_id = 21 AND m.name = '小米集团港股收盘价' ORDER BY o.id DESC LIMIT 1")[0]['value']
    hkdcny = q('SELECT value FROM vi_observation_base WHERE metric_id = 29 ORDER BY id DESC LIMIT 1')[0]['value']
    price_cny = price_hkd * hkdcny
    # 敏感性
    e1_ebit_ttm_margin = e1_op
    e1_tax17 = ((e1_ebit + ev_ebit) * (1 - 0.17) * attrib / 0.06 + bridge) * k
    e1_tax_ttm = ((e1_ebit + ev_ebit) * (1 - tax_rate_ttm) * attrib / 0.06 + bridge) * k
    e1_ttm_actual = ((e1_ebit_ttm_margin + ev_ebit) * (1 - tax_rate) * attrib / 0.06 + bridge) * k
    ev_only_auto = ((e1_ebit + ev_rev * 0.075) * (1 - tax_rate) * attrib / 0.06 + bridge) * k

    items = []

    def add(category, line_item, name=None, haircut=None, adjustment=None, judgments=None, basis=None):
        items.append(dict(category=category, line_item=line_item, name=name, haircut=haircut,
                          adjustment=adjustment, judgments=judgments or [], basis=basis))

    book = f'{AS_OF} 合并资产负债表账面值'
    for i in OPERATING_ASSETS:
        add('经营资产', i, basis=book)
    add('经营资产', None, name='经营所需现金（从现金划入）', adjustment=OP_CASH, judgments=['J-GW-OPCASH'],
        basis=f'按约一个月营业成本估 {OP_CASH:.0f} 亿元（旧模型 J-CASH），从现金池划入经营资产')
    for i in OPERATING_LIABS:
        add('经营负债', i, basis=book)
    for i in CASH_INVEST:
        if i in FAIR_VALUE_ITEMS:
            add('现金与投资', i, haircut=INV_HAIRCUT, judgments=['J-GW-INV'],
                basis=f'按公允价值计量的投资组合（含理财投资），按旧模型 J-INV 打 {INV_HAIRCUT:.0%} 折价：'
                      '优先股与基金份额是三级公允价值，流动性差、处置有税费。6 月末口径理财投资约 199 亿元也在这一行里，一并折价偏保守')
        else:
            add('现金与投资', i, basis=book)
    add('现金与投资', None, name='划给经营的周转现金', adjustment=-OP_CASH, judgments=['J-GW-OPCASH'],
        basis='与经营资产中的同名划入项对冲，不改变资产价值总额')
    add('现金与投资', None, name='印度受限资金（从现金里扣除）', adjustment=-INDIA_FROZEN, judgments=['J-GW-IND'],
        basis=f'截至 2026 年 6 月底受限 491.7 亿卢比（约 {INDIA_FROZEN:.2f} 亿元），案件在听证阶段、公司未计提重大拨备（事实 1868）；'
              '按旧模型 J-IND 视为不可用')
    add('现金与投资', None, name='资金汇出成本（估算）', adjustment=-REPAT_COST, judgments=['J-GW-REPAT'],
        basis=f'旧模型 J-REPAT 估算：约 600 亿元境内资金按 5% 协定税率汇出，扣 {REPAT_COST:.0f} 亿元。待读年报附注后更新')
    add('参照估值', None, name='政府补助常态部分资本化', adjustment=SUBSIDY_CAP, judgments=['J-GW-SUB'],
        basis=f'其他收入（以政府补贴为主）2025 年 27.4 亿元、2026 年上半年 32.5 亿元（事实 1875）；'
              f'旧模型 J-SUB 取常态 15 亿元/年、税后约 8 倍资本化，{SUBSIDY_CAP:.0f} 亿元。'
              f'按框架 6% 门槛永续约 {15 * (1 - tax_rate) / 0.06:.0f} 亿元，沿用旧模型的 {SUBSIDY_CAP:.0f} 亿元更保守。'
              '补助不计入分部经营利润，避免与业务价值混在一起')
    for i in DEBT:
        add('有息负债', i, basis=book)
    add('其他索取权', '少数股东权益', adjustment=round(minority_adj, 2), judgments=['J-GW-MINOR'],
        basis=f'只扣少数股东在非经营净资产中的份额：{nonop_net:,.2f}×{minority_rate:.4%}＝{minority_nonop:.3f} 亿元；'
              f'账面少数股东权益 {bs["少数股东权益"]:.2f} 亿元的其余部分在经营资产里，已由归母比例 {attrib:.4%} 扣过（J-GW-MINOR）')

    def row(business, sort, name, section, direction, formula, method, value, judgments, note):
        return dict(business=business, sort=sort, name=name, section=section, direction=direction, formula=formula,
                    method=method, value=value, judgments=judgments, note=note)

    epv = [
        row('E1', 1, '智能手机收入', '收入', None, None, '金额', round(phone_rev, 2), ['J-GW-E1-REV'],
            f'TTM（2025Q4＋2026Q1—Q3 单季相加）＝ {phone_rev:,.2f} 亿元。2026 年二季度出货同比降约四分之一、ASP 创历史新高（事实 1838）。'),
        row('E1', 2, 'IoT与生活消费产品收入', '收入', None, None, '金额', round(iot_rev, 2), ['J-GW-E1-REV'],
            f'TTM ＝ {iot_rev:,.2f} 亿元。2026 年二季度同比降约两成（国补退坡），境外高速增长（事实 1840）。'),
        row('E1', 3, '互联网服务收入', '收入', None, None, '金额', round(net_rev, 2), ['J-GW-E1-REV'],
            f'TTM ＝ {net_rev:,.2f} 亿元。2026 年二季度同比转为小幅下降，广告仍在增长（事实 1842、1843）。'),
        row('E1', 4, '其他相关业务收入', '收入', None, None, '金额', round(other_rev, 2), ['J-GW-E1-REV'],
            f'分部收入减三条主线的残差，TTM ＝ {other_rev:,.2f} 亿元（2025 年 41.37 亿元）。'),
        row('E1', 5, '智能手机销售成本', '成本费用', None, None, '金额', round(phone_rev * (1 - PHONE_GM), 2), ['J-GW-E1-COST'],
            f'按正常化毛利率 {PHONE_GM:.1%}（旧模型 J-PHONE：2021—2025 年收入加权，事实 1889）倒推。'
            f'TTM 实际毛利率约 {obs(cid, "智能手机毛利率", "2026Q3"):.2f}%（单季），受存储涨价压制（事实 1858、1859）。'),
        row('E1', 6, 'IoT销售成本', '成本费用', None, None, '金额', round(iot_rev * (1 - IOT_GM), 2), ['J-GW-E1-COST'],
            f'按正常化毛利率 {IOT_GM:.1%}（旧模型 J-AIOT）倒推；2025 年实际 23.07%、2026 年上半年 22.3%（事实 1891）。'),
        row('E1', 7, '互联网服务销售成本', '成本费用', None, None, '金额', round(net_rev * (1 - NET_GM), 2), ['J-GW-E1-COST'],
            f'按正常化毛利率 {NET_GM:.1%}（旧模型 J-NET）倒推；2025 年 76.50%、2026 年上半年 76.4%。'),
        row('E1', 8, '其他相关业务销售成本', '成本费用', None, None, '金额', round(other_rev * (1 - OTHER_GM), 2), ['J-GW-E1-COST'],
            f'按 2026 年三季度披露的其他相关业务毛利率 {OTHER_GM:.2%} 倒推（该业务毛利为负）。'),
        row('E1', 9, '生态共用营业费用', '成本费用', None, None, '金额', round(e1_opex, 2), ['J-GW-E1-OPEX'],
            f'按正常化费用率 {OPEX_RATE:.1%}（旧模型 J-OPEX）分摊到整个生态：{e1_rev:,.2f}×{OPEX_RATE:.1%}。'
            f'TTM 实际费用约 {e1_opex_ttm:,.2f} 亿元（{e1_opex_ttm / e1_rev:.1%}），2026 年上半年 14.5%（事实 1891、1855）。'
            '研发开支 TTM 370.26 亿元含在这里面，不加回。'),
        row('E1', 10, '所得税', '所得税', None, None, '比率', round(tax_rate, 6), ['J-GW-TAX'],
            f'经营有效税率取 2021—2025 年均值 {tax_rate:.2%}（剔除利息、投资重估、补助后的税负 ÷ 同期经营利润）。'
            f'TTM 为 {tax_rate_ttm:.1%}（亏损分部没有税盾，利润基数被压低）；旧模型 J-VE 用 17%。'),
        row('E1', 11, '经营性折旧与摊销（生态分摊）', '税后调整', '加', None, '金额', round(da_e1, 2), ['J-GW-MCAP'],
            f'2025 年折旧摊销 {DA_2025:.2f} 亿元，按 2026 年上半年资本开支分部占比 {CAPEX_SPLIT_E1:.1%} 分摊（事实 1874）。'),
        row('E1', 12, '维持性资本开支（生态分摊）', '税后调整', '减', None, '金额', round(da_e1, 2), ['J-GW-MCAP'],
            f'按无增长稳态约束与折旧摊销配平。2025 年实际购建固定资产 127.69 亿元、2026 年上半年 68.95 亿元，高出的部分是扩张与 AI 基础设施投入。'),
        row('E1', 13, '少数股东', '少数股东', None, None, '比率', round(minority_rate, 6), ['J-GW-MINOR'],
            f'TTM 少数股东损益 {minority_pl:.3f} ÷ 除税后溢利 {net:.2f} ＝ {minority_rate:.4%}。'),
        row('S4', 1, '智能电动汽车及AI分部收入', '收入', None, None, '金额', round(ev_rev, 2), ['J-GW-EV-REV'],
            f'公司披露分部（2026 年三季度起含 AI 等创新业务），TTM ＝ {ev_rev:,.2f} 亿元。'
            '2026 年一季度停售初代 SU7、二季度交付回升但 ASP 走低（事实 1848）。'),
        row('S4', 2, '销售成本', '成本费用', None, '−营业成本', '金额', round(ev_cos, 2), ['J-GW-EV-COST'],
            f'按四个单季披露的分部毛利率加权：TTM 毛利 {ev_gross:,.2f} 亿元、毛利率 {ev_gm:.2%}（2025 年 24.29%、2026 年三季度 19.20%）。'
            '公式名用于分项预测的利润率映射，取值方式为金额。'),
        row('S4', 3, '销售及营销费用（分摊占位）', '成本费用', None, '−销售及营销费用', '金额', round(ev_opex / 2, 2), ['J-GW-EV-OPEX'],
            f'分部经营开支 TTM {ev_opex:,.2f} 亿元（2025 年 248 亿元、2026 年一、二季度 71、74 亿元，事实 1854），公司不拆分销售与行政研发，'
            '此处对半占位；只有合计影响利润率，分项预测里三项合计数才是有意义的。'),
        row('S4', 4, '一般及行政费用（含研发，分摊占位）', '成本费用', None, '−一般及行政费用', '金额', round(ev_opex / 2, 2), ['J-GW-EV-OPEX'],
            f'同上，对半占位。分部经营开支里含 AI 大模型、芯片与机器人投入（2026 年规划约 160 亿元，事实 1856）。'),
        row('S4', 5, '所得税', '所得税', None, None, '比率', round(tax_rate, 6), ['J-GW-TAX'],
            f'与生态同一税率 {tax_rate:.2%}。亏损分部在主估值层按同一税率计算税盾，只有在增长层汽车转盈后才成立，偏乐观。'),
        row('S4', 6, '经营性折旧与摊销（汽车分摊）', '税后调整', '加', None, '金额', round(da_ev, 2), ['J-GW-MCAP'],
            f'2025 年折旧摊销按 2026 年上半年资本开支分部占比 {1 - CAPEX_SPLIT_E1:.1%} 分摊。'),
        row('S4', 7, '维持性资本开支（汽车分摊）', '税后调整', '减', None, '金额', round(da_ev, 2), ['J-GW-MCAP'],
            '与折旧摊销配平。汽车与 AI 的实际资本开支更高（2026 年上半年 38.77 亿元），差额是扩张投入。'),
        row('S4', 8, '少数股东', '少数股东', None, None, '比率', round(minority_rate, 6), ['J-GW-MINOR'],
            f'与生态同一比例 {minority_rate:.4%}。'),
    ]

    growth = [
        dict(business='E1', growth=E1_G, ronic=E1_RONIC, adv_years=ADV_YEARS, judgments=['J-GW-E1-GROW'],
             note=f'g＝{E1_G:.0%}、RONIC＝{E1_RONIC:.0%}、优势期 {ADV_YEARS} 年：月活个位数增长（事实 1844）＋单用户变现提升；'
                  'RONIC 取旧模型 AIoT 20% 与互联网 50% 的保守混合值。'),
        dict(business='S4', growth=None, ronic=EV_RONIC, adv_years=ADV_YEARS, judgments=['J-GW-EV-GROW'],
             revenue_plan=json.dumps(plan, ensure_ascii=False, separators=(',', ':')),
             note=f'分项预测：收入三年复合 {early:.1%} 到 2030 年 {ev_rev_2030:,.0f} 亿元（90 万辆×22 万元×1.03），之后 +3%；'
                  f'稳态经营利润率 {ev_margin:.2%}（汽车 7% 减 AI 常态投入 80 亿元）；增量资本按门槛回报 {EV_RONIC:.0%} 计。'),
    ]

    judgments = [
        dict(code='J-GW-LAYER', title='主估值层：盈利能力价值（企业口径，分部披露口径）', status='已形成建议',
             fact_layer='事实 1848（2026 年分部转亏）、1864（现金类资产明细与口径差）、1870（9 月末在外股份）',
             judgment=f'企业口径：现金、存款与对外投资 {cash_invest:,.0f} 亿元、有息负债 {debt:,.2f} 亿元都在资产负债桥里，'
                      f'调整后利润表只算经营利润。今天每股：资产价值约 {av_ps:.2f} 元、盈利能力价值约 {epv_ps:.2f} 元、含增长价值约 {full_ps:.2f} 元；'
                      f'市价 {price_hkd:.2f} 港元（折人民币约 {price_cny:.2f} 元）高于盈利能力价值、低于含增长价值：市场在为增长付钱。'
                      f'资产价值远低于市价，因为账面经营资本只有 {op_capital:,.0f} 亿元（经营资产 {op_assets:,.0f}、经营负债 {op_liabs:,.0f} 亿元），'
                      f'现金与投资 {cash_invest:,.0f} 亿元都在桥里；生态的价值来自用户与互联网变现（M1、M6），不是账面资产。'
                      '主估值层按不增长的盈利能力价值作结论，增长层只说明市价里已经计入了什么。'
                      '口径提醒：框架统一门槛 6%（约 16.7 倍），旧模型对小米用 9.1%、对汽车用 11%，两者价值不可直接比较。',
             transmission='每股价值与隐含回报按盈利能力价值计算；含增长价值并列展示，提示增长层的假设。',
             parameter='公司·主估值层',
             change_threshold='存储周期结束、生态经营利润率回到 8% 以上，或汽车分部连续四个季度经营盈利。',
             no_change_condition='单季毛利率与单季交付波动。', moats=['M1', 'M6']),
        dict(code='J-GW-E1-REV', title=f'生态收入基线：滚动四季度 {e1_rev:,.2f} 亿元（四条线）', status='已形成建议',
             fact_layer='事实 1838（2026 年二季度出货与 ASP）、1840（2026 年二季度 IoT 下降）、1842（互联网服务增速放缓）、1844（用户结构）',
             judgment=f'按公司披露的分部口径，TTM 收入 {e1_rev:,.2f} 亿元＝智能手机 {phone_rev:,.2f}＋IoT 与生活消费产品 {iot_rev:,.2f}'
                      f'＋互联网服务 {net_rev:,.2f}＋其他相关业务 {other_rev:,.2f} 亿元，与集团营业额 {rev_g:,.2f} 亿元'
                      f'减汽车及 AI 分部 {ev_rev:,.2f} 亿元一致。手机出货 2026 年二季度同比降约四分之一但 ASP 创新高，'
                      'IoT 受国补退坡回落，互联网增速放缓：收入基线取 TTM，不假设恢复。',
             transmission=f'生态收入每下降 5%（约 {e1_rev * 0.05:,.0f} 亿元），按正常化毛利率与费用率，'
                          f'税前利润减少约 {e1_rev * 0.05 * (1 - e1_cos / e1_rev - OPEX_RATE):,.0f} 亿元，'
                          f'每股 EPV 约 −{e1_rev * 0.05 * (1 - e1_cos / e1_rev - OPEX_RATE) * (1 - tax_rate) / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·生态四条收入线',
             change_threshold='全球月活增速转负，或手机出货连续两年下滑超过 15%。',
             no_change_condition='单季出货与单季 ASP 波动。', moats=['M1', 'M3', 'M4', 'M6']),
        dict(code='J-GW-E1-COST', title=f'生态销售成本：按正常化毛利率倒推，合计 {e1_cos:,.2f} 亿元', status='已形成建议',
             fact_layer='事实 1889（分业务毛利率 2019—2025 年）、1858（存储占物料成本的比重）、1859（管理层：涨价节奏）、1891（2026 年上半年分业务利润）',
             judgment=f'手机 {PHONE_GM:.1%}（2021—2025 年收入加权，旧模型 J-PHONE）、IoT {IOT_GM:.1%}（J-AIOT）、互联网 {NET_GM:.1%}（J-NET）、'
                      f'其他相关业务 {OTHER_GM:.2%}（2026 年三季度披露）。TTM 实际毛利率约 {e1_gross_ttm / e1_rev:.1%}，'
                      '低于正常化水平，原因是存储等核心器件涨价（400 美元以下机型存储占物料成本 60% 以上，事实 1858）；'
                      '管理层预计涨价在 2026 年四季度趋缓（事实 1859）。按旧模型 J-METHOD「不用周期底部或顶部的当年利润」，'
                      f'生态经营利润取正常化 {e1_ebit:,.2f} 亿元，而不是 TTM 实际的 {e1_op:,.2f} 亿元。',
             transmission=f'手机毛利率每 ±1 个百分点，税前利润 ±{phone_rev * 0.01:,.1f} 亿元，每股 EPV 约 ±{phone_rev * 0.01 * (1 - tax_rate) / 0.06 * k:.2f} 元。'
                          f'若按 TTM 实际利润率与费用率计（{e1_op:,.2f} 亿元），每股 EPV 约 {e1_ttm_actual:.2f} 元。',
             parameter='调整后利润表·生态四条销售成本',
             change_threshold='存储合约价见顶回落，手机毛利率连续两个季度回到 11% 以上。',
             no_change_condition='单季毛利率波动。', moats=['M2']),
        dict(code='J-GW-E1-OPEX', title=f'生态共用营业费用：{OPEX_RATE:.1%} 费用率，{e1_opex:,.2f} 亿元', status='已形成建议',
             fact_layer='事实 1855（分部营业费用率）、1857（研发规划）、1891（2026 年上半年分业务利润）',
             judgment=f'公司不拆分手机、AIoT 与互联网的营业费用，按收入分摊：正常化 {OPEX_RATE:.1%}（旧模型 J-OPEX，高于 2021—2025 年均值 13.1%，反映研发强度上升）。'
                      f'TTM 实际费用 {e1_opex_ttm:,.2f} 亿元（{e1_opex_ttm / e1_rev:.1%}），2026 年上半年 14.5%；公司预计 2026 年起五年累计研发超 2,000 亿元（事实 1857）。'
                      f'研发开支 TTM 370.26 亿元含在这里面，不加回。',
             transmission=f'费用率每上升 1 个百分点，税前利润减少 {e1_rev * 0.01:,.0f} 亿元，每股 EPV 约 −{e1_rev * 0.01 * (1 - tax_rate) / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·生态共用营业费用',
             change_threshold='费用率连续两年高于 15%。', no_change_condition='单季费用波动。', moats=['M2']),
        dict(code='J-GW-EV-REV', title=f'汽车及 AI 分部收入：滚动四季度 {ev_rev:,.2f} 亿元', status='已形成建议',
             fact_layer='事实 1848（2026 年分部转亏）、1850（2026 年交付目标与门店）、1851（9 月交付与澎程锁单）、1852（专家：全年交付预计）',
             judgment=f'按公司披露分部口径（2026 年三季度起为「智能电动汽车及AI等创新业务」），TTM 收入 {ev_rev:,.2f} 亿元。'
                      '2026 年目标 55 万辆，1—9 月约 28.6—28.7 万台，专家预计全年 46.5—48.5 万台（事实 1850—1852）。'
                      '分部收入里含少量 AI 与售后收入（2026 年二季度「其他相关业务」约 10 亿元，事实 1892）。',
             transmission=f'分部收入每 ±10%（约 {ev_rev * 0.1:,.0f} 亿元），按 TTM 毛利率 {ev_gm:.1%} 与费用不变，税前利润约 ±{ev_rev * 0.1 * ev_gm:,.0f} 亿元。',
             parameter='调整后利润表·汽车及 AI 分部收入',
             change_threshold='季度交付连续两个季度低于 8 万辆，或 2027 年交付指引低于 60 万辆。',
             no_change_condition='单月交付波动。', moats=['M5']),
        dict(code='J-GW-EV-COST', title=f'汽车及 AI 分部销售成本：TTM {ev_cos:,.2f} 亿元（毛利率 {ev_gm:.2%}）', status='已形成建议',
             fact_layer='事实 1848（2026 年分部转亏）、1883（整车厂毛利率 2026 年上半年）',
             judgment=f'按四个单季披露的分部毛利率加权，TTM 毛利 {ev_gross:,.2f} 亿元、毛利率 {ev_gm:.2%}（2025 年 24.29%，2026 年三季度 19.20%）。'
                      '2026 年毛利率走低的原因是价格战与 SU7 Ultra 占比下降；同业 2026 年上半年毛利率：比亚迪 18.8%、特斯拉 18.7%、吉利 17.9%（事实 1883）。'
                      '增长层的稳态假设里毛利率回升到约 25.6%（费用率同步下降），属于旧模型 J-EV 的稳态口径。',
             transmission=f'分部毛利率每 ±1 个百分点，税前利润 ±{ev_rev * 0.01:,.1f} 亿元，每股 EPV 约 ±{ev_rev * 0.01 * (1 - tax_rate) / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·汽车及 AI 分部销售成本',
             change_threshold='分部毛利率连续两个季度低于 17% 或高于 24%。', no_change_condition='单季毛利率波动。', moats=['M5']),
        dict(code='J-GW-EV-OPEX', title=f'汽车及 AI 分部经营开支：TTM {ev_opex:,.2f} 亿元（含 AI 大模型、芯片与机器人投入）', status='已形成建议',
             fact_layer='事实 1854（分部经营开支）、1856（AI 投入计划）、1873（股权激励费用与摊薄）',
             judgment=f'分部经营开支 TTM {ev_opex:,.2f} 亿元（2024 年 132 亿元、2025 年 248 亿元、2026 年一、二季度 71、74 亿元）。'
                      '公司不披露汽车与 AI 的成本拆分（旧模型 J-EV-SPLIT 估算汽车本身 2026 年经营利润率约 7.5%、AI 等约 170 亿元），'
                      '本模型不再估算拆分：分部经营亏损按披露口径整体计入主估值层，即 AI、芯片与机器人的全部投入都由主估值层承担。'
                      '这是本模型对旧模型 S4 边界（汽车不含 AI）的一处调整：边界改为公司披露分部整体。'
                      f'若按旧模型 J-EV-SPLIT 把汽车单独按 7.5% 利润率计（不含 AI 成本），每股 EPV 约 {ev_only_auto:.2f} 元，'
                      f'比本模型高约 {ev_only_auto - epv_ps:.2f} 元——差距就是 AI 等新业务投入在主估值层里的处理。',
             transmission=f'分部经营开支每 ±10 亿元，每股 EPV 约 ∓{10 * (1 - tax_rate) / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·汽车及 AI 分部经营开支',
             change_threshold='公司开始披露汽车与 AI 的成本拆分，或 AI 投入规划调整。',
             no_change_condition='单季经营开支波动。', moats=['M8']),
        dict(code='J-GW-TAX', title=f'经营有效税率 {tax_rate:.2%}（2021—2025 年均值）', status='已形成建议',
             fact_layer='事实 1877（实际税率）',
             judgment=f'报告口径实际税率 2024—2025 年约 16%（事实 1877），但那含不纳税的投资公允价值重估。'
                      f'剔除利息、投资重估与补助后，经营有效税率 2021—2025 年为 {rates[0]:.1%}、{rates[1]:.1%}、{rates[2]:.1%}、{rates[3]:.1%}、{rates[4]:.1%}，'
                      f'均值 {tax_rate:.2%}；TTM 达 {tax_rate_ttm:.1%}（亏损分部没有税盾，利润基数被压低，不作为长期税率）。'
                      f'取五年均值 {tax_rate:.2%}：高于旧模型 J-VE 的 17%，低于 TTM 的 {tax_rate_ttm:.1%}。',
             transmission=f'税率按旧模型 17% 计，每股 EPV 约 {e1_tax17:.2f} 元；按 TTM {tax_rate_ttm:.1%} 计约 {e1_tax_ttm:.2f} 元。',
             parameter='调整后利润表·所得税',
             change_threshold='汽车分部转盈后集团经营有效税率降到 20% 以下。', no_change_condition='单季税率波动。'),
        dict(code='J-GW-MCAP', title=f'稳态配平：折旧摊销 {DA_2025:.2f} 亿元 ＝ 维持性资本开支（按资本开支分部占比分摊）', status='已形成建议',
             fact_layer='事实 1874（资本开支分部）、1857（研发规划）',
             judgment=f'2025 年折旧摊销 {DA_2025:.2f} 亿元（2021 年 30.62 → 2025 年 87.57，翻了近三倍）。'
                      f'按 2026 年上半年资本开支的分部占比（手机×AIoT 30.18、汽车及 AI 38.77 亿元）分摊：生态 {da_e1:.2f}、汽车及 AI {da_ev:.2f} 亿元，'
                      '分摊只影响两块业务之间的切分，合计净额为 0。2025 年实际购建固定资产 127.69 亿元、2026 年上半年 68.95 亿元，'
                      '高出的部分是汽车工厂与 AI 基础设施的扩张投入，按无增长稳态约束不计入维持性资本开支。',
             transmission=f'维持性资本开支每低于折旧摊销 10 亿元，每股 EPV 约 +{10 * (1 - tax_rate) / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·经营性折旧与摊销、维持性资本开支',
             change_threshold='折旧摊销与资本开支的差额连续两年收窄到 20% 以内。', no_change_condition='单季资本开支波动。'),
        dict(code='J-GW-MINOR', title=f'少数股东 {minority_rate:.4%}：只在桥里扣非经营净资产的份额', status='已形成建议',
             judgment=f'TTM 少数股东损益 {minority_pl:.3f} 亿元 ÷ 除税后溢利 {net:.2f} 亿元 ＝ {minority_rate:.4%}，'
                      f'账面少数股东权益 {bs["少数股东权益"]:.2f} 亿元。处理：调整后利润表按 {minority_rate:.4%} 扣，'
                      f'资产价值乘 {attrib:.4%}，资产负债桥只扣少数股东在非经营净资产（约 {nonop_net:,.0f} 亿元）中的份额 {minority_nonop:.2f} 亿元。',
             transmission='少数股东比例每 ±0.1 个百分点，每股 EPV 约 ∓0.01 元，金额很小。',
             parameter='调整后利润表·少数股东；资产负债重估·少数股东权益',
             change_threshold='少数股东损益占比变化超过 0.5 个百分点。', no_change_condition='单季少数股东损益波动。'),
        dict(code='J-GW-OPCASH', title=f'经营所需现金 {OP_CASH:.0f} 亿元（从现金池划入经营资产）', status='已形成建议',
             fact_layer='事实 1864（现金类资产明细与口径差）、1867（租赁负债与无形资产应付款）',
             judgment=f'按约一个月营业成本估 {OP_CASH:.0f} 亿元（旧模型 J-CASH；TTM 销售成本 {cos_g:,.0f} 亿元 ÷ 12 ≈ {cos_g / 12:,.0f} 亿元）。'
                      f'{AS_OF} 现金及等价物 {bs["现金及等价物"]:.2f}、短期存款 {bs["短期存款"]:.2f}、中长期存款 {bs["中长期存款"]:.2f} 亿元。'
                      '租赁负债（6 月末 50.41 亿元）与购买无形资产应付款（50.75 亿元）都在经营负债里，不再从现金里重复扣（事实 1867）。',
             transmission='划入后经营资本与税后经营利润口径一致；一增一减互相抵销，不改变资产价值总额。',
             parameter='资产负债重估·经营所需现金',
             change_threshold='负营运资本大幅回流（应付账款下降超过 20%）。', no_change_condition='单季现金余额变化。'),
        dict(code='J-GW-INV', title=f'对外投资按 {INV_HAIRCUT:.0%} 折价：{fv_items:,.2f} → {fv_items * (1 - INV_HAIRCUT):,.2f} 亿元', status='已形成建议',
             fact_layer='事实 1865（对外投资构成）、1866（投资者负债）、1864（现金类资产明细与口径差）',
             judgment=f'按公允价值计量的投资组合 {fv_items:,.2f} 亿元（流动 {bs["指定以公允价值记账之金融资产(流动)"]:.2f}＋非流动 {bs["指定以公允价值记账之金融资产"]:.2f}），'
                      f'按旧模型 J-INV 打 {INV_HAIRCUT:.0%} 折价：优先股与基金份额是三级公允价值，流动性差、处置有税费。'
                      '公司口径共投资约 410 家公司、总账面价值 920 亿元（2025 年末，事实 1865）。'
                      '这一行里还含 6 月末约 199 亿元的理财投资（应按现金处理），本模型一并折价，偏保守约 60 亿元。'
                      '合并产业基金的外部出资人份额（6 月末非流动 142.32 亿元，事实 1866）已在其他非流动负债里，不再重复扣。',
             transmission=f'折价每 ±10 个百分点，每股价值约 ∓{fv_items * 0.1 * k:.2f} 元。',
             parameter='资产负债重估·按公允价值计量的投资',
             change_threshold='投资组合的公允价值层级结构变化，或理财投资从这一行里拆出。',
             no_change_condition='单季公允价值波动。', moats=['M9']),
        dict(code='J-GW-IND', title=f'印度受限资金 {INDIA_FROZEN:.2f} 亿元：从现金里扣除', status='已形成建议',
             fact_layer='事实 1868（资金冻结与案件进展）',
             judgment=f'自 2021 年 12 月起印度税务、外汇等部门调查小米印度，部分银行账户被扣押；截至 2026 年 6 月底 491.7 亿卢比（约 {INDIA_FROZEN:.2f} 亿元）受限，'
                      '案件在听证阶段，公司未计提重大拨备（事实 1868）。按旧模型 J-IND 视为不可用，从现金里扣除；潜在罚款不单独计价。',
             transmission=f'若最终全额解冻，每股价值约 +{INDIA_FROZEN * k:.2f} 元。',
             parameter='资产负债重估·印度受限资金',
             change_threshold='案件判决或和解。', no_change_condition='汇率波动。'),
        dict(code='J-GW-REPAT', title=f'资金汇出成本 {REPAT_COST:.0f} 亿元（旧模型估算）', status='已形成建议',
             judgment=f'旧模型 J-REPAT 估算：约 600 亿元境内资金按 5% 协定税率汇出，扣 {REPAT_COST:.0f} 亿元。'
                      '这是估算值，年报附注里没有直接对应科目；待读附注后更新。',
             transmission=f'每 ±10 亿元，每股价值约 ∓{10 * k:.2f} 元。',
             parameter='资产负债重估·资金汇出成本',
             change_threshold='年报附注披露境外资金分布与预提税。', no_change_condition='汇率波动。'),
        dict(code='J-GW-SUB', title=f'政府补助常态部分资本化 {SUBSIDY_CAP:.0f} 亿元', status='已形成建议',
             fact_layer='事实 1875（其他收入：补贴）',
             judgment=f'其他收入（以政府补贴为主）2019—2025 年 6.4—27.4 亿元、2026 年上半年 32.5 亿元（事实 1875），TTM {other_income:.2f} 亿元。'
                      f'旧模型 J-SUB 取常态 15 亿元/年、税后约 8 倍资本化得 {SUBSIDY_CAP:.0f} 亿元；按框架 6% 门槛永续约 {15 * (1 - tax_rate) / 0.06:.0f} 亿元。'
                      '补助不计入分部经营利润，避免与业务价值混在一起。',
             transmission=f'每 ±50 亿元，每股价值约 ±{50 * k:.2f} 元。',
             parameter='资产负债重估·政府补助资本化',
             change_threshold='补助连续两年低于 10 亿元或高于 40 亿元。', no_change_condition='单季补助确认。'),
        dict(code='J-GW-AV', title='资产价值：调整后净资产（桥里按公允价值与折价重估）', status='已形成建议',
             fact_layer='事实 1864（现金类资产明细与口径差）、1865（对外投资构成）、1867（租赁负债与无形资产应付款）',
             judgment=f'企业口径：经营资产 {op_assets:,.2f} 亿元、经营负债 {op_liabs:,.2f} 亿元，经营资本 {op_capital:,.2f} 亿元'
                      f'（划入经营所需现金 {OP_CASH:.0f} 亿元后 {op_capital + OP_CASH:,.2f} 亿元，乘归母比例 {attrib:.4%}）；'
                      f'资产负债桥＝现金与投资 {cash_invest:,.2f}（投资已折价）− 经营所需现金 {OP_CASH:.0f} − 有息负债 {debt:,.2f} '
                      f'− 印度受限 {INDIA_FROZEN:.2f} − 汇出成本 {REPAT_COST:.0f} ＋ 补助资本化 {SUBSIDY_CAP:.0f} '
                      f'− 少数股东非经营份额 {minority_nonop:.2f} ＝ {bridge:,.2f} 亿元。资产价值约 {av:,.0f} 亿元（每股约 {av_ps:.2f} 元）。',
             transmission=f'资产价值只用于第一层参照：市价约 {price_cny:.2f} 元，是资产价值的 {price_cny / av_ps:.1f} 倍。',
             parameter='公司·资产价值口径',
             change_threshold='投资组合公允价值大幅波动，或现金储备口径差额（6 月末 81.7 亿元）得到说明。',
             no_change_condition='单季现金余额变化。', moats=['M1']),
        dict(code='J-GW-E1-GROW', title=f'生态增长：g＝{E1_G:.0%}、RONIC＝{E1_RONIC:.0%}、优势期 {ADV_YEARS} 年', status='已形成建议',
             fact_layer='事实 1844（用户结构）、1843（广告与境外互联网收入）、1842（互联网服务增速放缓）、1841（2025 年大家电高增）',
             judgment=f'优势期 {ADV_YEARS} 年、增长率 {E1_G:.0%}：全球月活增速已降到个位数（事实 1844），增长来自单用户变现与境外（2025 年境外互联网收入 +15.2%，事实 1843）。'
                      f'RONIC 取 {E1_RONIC:.0%}：旧模型对 AIoT 用 20%、互联网用 50%（J-MULT），按利润加权约 49%，本模型取保守的 25%。'
                      f'RONIC 高于门槛，由 M1（生态用户与互联网变现）与 M6（米家家庭设备网络）两项强壁垒支撑。'
                      f'增长价值约 {e1_growth:,.0f} 亿元（每股约 {e1_growth * k:.2f} 元），只作上行空间，不进主估值。',
             transmission=f'RONIC 每下降 5 个百分点，增长价值减少约 {e1_growth * 0.12:,.0f} 亿元（每股约 {e1_growth * 0.12 * k:.2f} 元）；'
                          'RONIC 降到门槛 6% 时增长价值为 0。',
             parameter='增长·g、RONIC、优势期',
             change_threshold='月活增速转负，或互联网毛利率跌破 70%。', no_change_condition='单季广告与单季月活波动。', moats=['M1', 'M6']),
        dict(code='J-GW-EV-GROW', title=f'汽车及 AI 增长：分项预测到 2030 年稳态，增量资本按 {EV_RONIC:.0%} 计', status='已形成建议',
             fact_layer='事实 1850（2026 年交付目标与门店）、1852（专家：全年交付预计）、1856（AI 投入计划）、1853（单车利润估计分歧）',
             judgment=f'收入：三年复合 {early:.1%} 到 2030 年 {ev_rev_2030:,.0f} 亿元（交付 90 万辆、ASP 22 万元、其他收入 3%，旧模型 J-EV），之后每年 +3%。'
                      f'利润率：稳态 {ev_margin:.2%}＝汽车 7%（J-EV）− AI 常态投入 80 亿元/年（J-AI）占 2030 年收入的 {AI_RUNRATE / ev_rev_2030:.1%}。'
                      f'增量资本按门槛回报 {EV_RONIC:.0%} 计：汽车与 AI 仍在重投入期，M5（量产与供应链）属待验证壁垒，不假设超额回报。'
                      f'增长价值约 {ev_growth:,.0f} 亿元（每股约 {ev_growth * k:.2f} 元）：把主估值层里分部亏损 {ev_op:,.2f} 亿元的永续假设，'
                      '换成 2030 年稳态约 63 亿元经营利润的路径。AI 的期权价值（旧模型 J-AI 主观估值 1,000 亿元）不在本模型里单列，'
                      '2027—2028 年 AI 投入高峰（旧模型 200—230 亿元）也没有在分项预测里单独扣，均偏乐观与偏悲观互见。',
             transmission=f'稳态利润率每 ±1 个百分点，增长价值约 ±{ev_rev_2030 * 0.01 * (1 - tax_rate) / 0.06 * k:.2f} 元/股；'
                          f'若 2030 年只交付 60 万辆（旧模型悲观情景），收入约 {bear_rev:,.0f} 亿元、稳态利润率 {bear_margin:.2%}'
                          f'（AI 常态投入 80 亿元不变），增长价值降到约 {bear_growth:,.0f} 亿元（每股约 {bear_growth * k:.2f} 元）。',
             parameter='增长·分项预测（收入、利润率、增量资本回报）',
             change_threshold='季度交付连续两个季度低于 8 万辆，或单车利润持续低于 1 万元。',
             no_change_condition='单月交付与单季 ASP 波动。',
             counter_evidence='单车利润的第三方估计相差 4—5 倍（事实 1853）；若 2027 年价格战延续，稳态利润率 7% 难以实现。', moats=['M5', 'M8']),
    ]

    company = dict(as_of=AS_OF, shares=SHARES, value_layer='盈利能力价值', av_basis='调整后净资产', repro_cost=None,
                   capital_basis='企业',
                   layer_reason='企业口径：现金、存款与对外投资、有息负债都在资产负债桥里。资产价值远低于市价（账面经营资本很小），'
                                '生态的价值来自用户与互联网变现（M1、M6）。主估值层按不增长的盈利能力价值作结论：'
                                '生态按正常化盈利、汽车及 AI 分部按披露的经营亏损（含 AI 大模型、芯片与机器人投入）。'
                                '增长层说明市价里已经计入的假设：生态 g＝3%、汽车 2030 年 90 万辆且 AI 常态投入 80 亿元/年。见 J-GW-LAYER。',
                   notes='主要风险：存储等核心器件涨价（低端机型存储占物料成本 60% 以上）；国内手机份额被华为、苹果挤压；国补退坡后 IoT 需求回落；'
                         '汽车行业价格战与 50 万辆规模门槛；AI、芯片、机器人投入回报不确定；投资组合（约 410 家公司）公允价值波动；'
                         '印度税务与外汇调查（约 35 亿元资金被冻结）；同股不同权（雷军控制投票权）；港元报价与人民币记账之间的汇率。\n'
                         f'Greenwald 三层估值（2026-12-11）：基准 {AS_OF}（2026Q3 合并报表），金额人民币亿元，企业口径，股本 {SHARES:.4f} 亿股（9 月末在外）。'
                         f'两块业务按公司披露分部：手机×AIoT（TTM 收入 {e1_rev:,.2f} 亿元，正常化毛利率与 14% 费用率，经营利润 {e1_ebit:,.2f} 亿元）、'
                         f'智能电动汽车及AI等创新业务（TTM 收入 {ev_rev:,.2f} 亿元，披露经营亏损 {ev_op:,.2f} 亿元，含 AI 大模型、芯片与机器人投入）；'
                         f'经营有效税率 {tax_rate:.2%}（2021—2025 年均值）、少数股东 {minority_rate:.4%}、折旧摊销与维持性资本开支按 {DA_2025:.2f} 亿元配平；'
                         f'资产负债桥含投资 {INV_HAIRCUT:.0%} 折价、印度受限资金、汇出成本与补助资本化；'
                         f'增长：生态 g＝{E1_G:.0%}／RONIC＝{E1_RONIC:.0%}，汽车及 AI 用分项预测到 2030 年稳态、增量资本按 {EV_RONIC:.0%} 计。'
                         f'框架统一门槛 6%，与旧模型的 9.1%（汽车 11%）不同，价值不可直接比较。'
                         f'旧模型的销量、ASP、派息率与净借款路径（2026—2035 年）保留在旧判断 J-* 中，不再驱动本模型。')
    biz = [
        dict(code='E1', name='手机 × AIoT', sort=0,
             boundary='包括智能手机、IoT 与生活消费产品、互联网服务和本分部其他相关业务。'),
        dict(code='S4', name='智能电动汽车及AI等创新业务', sort=4,
             boundary='公司披露分部整体：汽车及相关服务，加上 AI 大模型、芯片与机器人（2026 年三季度起分部更名）。'
                      '公司不披露汽车与 AI 的成本拆分，本模型不再估算拆分（旧模型 J-EV-SPLIT 保留为估算依据）；'
                      'AI 的期权价值不在本模型里单列。'),
    ]

    supplement = """
DO $basis$
DECLARE co bigint;
BEGIN
  SELECT id INTO STRICT co FROM vi_company_base WHERE code = '01810.HK';
  INSERT INTO vi_lnk_judgment_qual_basis (judgment_id, fact_id, "createdAt", "updatedAt")
  SELECT j.id, f.id, now(), now()
  FROM (VALUES ('J-GW-LAYER','2026 年分部转亏'),('J-GW-LAYER','现金类资产明细与口径差'),('J-GW-LAYER','9 月末在外股份'),
               ('J-GW-E1-REV','2026 年二季度出货与 ASP'),('J-GW-E1-REV','2025 年下半年毛利率下滑'),('J-GW-E1-REV','2026 年二季度 IoT 下降'),
               ('J-GW-E1-REV','互联网服务增速放缓'),('J-GW-E1-REV','用户结构'),
               ('J-GW-E1-COST','分业务毛利率（2019—2025 年）'),('J-GW-E1-COST','存储占物料成本的比重'),('J-GW-E1-COST','管理层：涨价节奏'),
               ('J-GW-E1-COST','2026 年上半年分业务利润（分摊）'),
               ('J-GW-E1-OPEX','分部营业费用率（公司披露）'),('J-GW-E1-OPEX','研发规划'),
               ('J-GW-EV-REV','2026 年分部转亏'),('J-GW-EV-REV','2026 年交付目标与门店'),('J-GW-EV-REV','9 月交付与澎程锁单'),('J-GW-EV-REV','专家：全年交付预计'),
               ('J-GW-EV-COST','2026 年分部转亏'),('J-GW-EV-COST','整车厂毛利率（2026 年上半年）'),
               ('J-GW-EV-OPEX','分部经营开支'),('J-GW-EV-OPEX','AI 投入计划'),('J-GW-EV-OPEX','股权激励费用与摊薄'),
               ('J-GW-TAX','实际税率'),
               ('J-GW-MCAP','资本开支分部'),('J-GW-MCAP','研发规划'),
               ('J-GW-OPCASH','现金类资产明细与口径差'),('J-GW-OPCASH','租赁负债与无形资产应付款'),
               ('J-GW-INV','对外投资构成'),('J-GW-INV','投资者负债'),('J-GW-INV','现金类资产明细与口径差'),
               ('J-GW-IND','资金冻结与案件进展'),
               ('J-GW-SUB','其他收入（补贴）'),
               ('J-GW-AV','现金类资产明细与口径差'),('J-GW-AV','对外投资构成'),('J-GW-AV','租赁负债与无形资产应付款'),
               ('J-GW-E1-GROW','用户结构'),('J-GW-E1-GROW','广告与境外互联网收入'),('J-GW-E1-GROW','互联网服务增速放缓'),('J-GW-E1-GROW','2025 年大家电高增'),
               ('J-GW-EV-GROW','2026 年交付目标与门店'),('J-GW-EV-GROW','专家：全年交付预计'),('J-GW-EV-GROW','AI 投入计划'),
               ('J-GW-EV-GROW','单车利润估计分歧')) v(jcode, ftitle)
  JOIN vi_judgment_base j ON j.company_id = co AND j.code = v.jcode
  JOIN vi_fact_base f ON f.company_id = co AND f.title = v.ftitle
  ON CONFLICT DO NOTHING;
  INSERT INTO vi_lnk_judgment_quant_basis (judgment_id, metric_id, "createdAt", "updatedAt")
  SELECT j.id, m.id, now(), now()
  FROM (VALUES ('J-GW-E1-REV','手机×AIoT 分部收入'),('J-GW-E1-REV','智能手机收入'),('J-GW-E1-REV','IoT与生活消费产品收入'),
               ('J-GW-E1-REV','互联网服务收入'),('J-GW-E1-REV','其他相关业务收入'),('J-GW-E1-REV','智能手机出货量'),
               ('J-GW-E1-REV','智能手机ASP'),('J-GW-E1-REV','全球月活跃用户'),
               ('J-GW-E1-COST','智能手机毛利率'),('J-GW-E1-COST','IoT毛利率'),('J-GW-E1-COST','互联网服务毛利率'),
               ('J-GW-E1-COST','其他相关业务毛利率'),('J-GW-E1-COST','手机×AIoT 分部毛利率'),
               ('J-GW-E1-OPEX','生态营业费用率（推算）'),('J-GW-E1-OPEX','生态经营利润（推算）'),('J-GW-E1-OPEX','研发开支'),
               ('J-GW-EV-REV','智能电动汽车及AI分部收入'),('J-GW-EV-REV','汽车交付量'),('J-GW-EV-REV','汽车ASP'),
               ('J-GW-EV-COST','汽车及AI分部毛利率'),
               ('J-GW-EV-OPEX','汽车及AI分部经营损益'),
               ('J-GW-TAX','所得税'),('J-GW-TAX','利润总额'),
               ('J-GW-MCAP','折旧摊销'),('J-GW-MCAP','资本开支'),
               ('J-GW-MINOR','少数股东损益'),('J-GW-MINOR','少数股东权益'),
               ('J-GW-OPCASH','货币资金'),('J-GW-OPCASH','现金储备'),('J-GW-OPCASH','借款'),
               ('J-GW-INV','投资收益'),
               ('J-GW-IND','现金储备'),
               ('J-GW-REPAT','现金储备'),
               ('J-GW-AV','归母净资产'),('J-GW-AV','少数股东权益'),('J-GW-AV','货币资金'),
               ('J-GW-E1-GROW','全球月活跃用户'),('J-GW-E1-GROW','互联网服务收入'),
               ('J-GW-E1-GROW','AIoT平台连接设备数（不含手机和平板）'),('J-GW-E1-GROW','拥有五件及以上AIoT设备的用户数'),
               ('J-GW-EV-GROW','汽车交付量'),('J-GW-EV-GROW','汽车ASP'),('J-GW-EV-GROW','智能电动汽车及AI分部收入')) v(jcode, mname)
  JOIN vi_judgment_base j ON j.company_id = co AND j.code = v.jcode
  JOIN vi_metric_base m ON m.company_id = co AND m.name = v.mname
  ON CONFLICT DO NOTHING;
END $basis$;
"""
    return dict(company=company, businesses=biz, judgments=judgments, bs_items=items, epv=epv, growth=growth,
                supplement=supplement)
