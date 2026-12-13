"""长江电力 → Greenwald 三层估值（2026-12-11）。

估值基准：2026 年第三季度合并报表（2026-09-30）。金额为人民币亿元。
第一层与第四层采用同一期合并资产负债表；第二层遵循 Greenwald 盈利能力价值（EPV）方法，
以合并利润表为主干，剔除财务费用、投资收益与公允价值变动等非经营项（均在资产负债桥计价），
按滚动四季度（TTM）取经营收入与成本费用，税后调整按无增长稳态配平折旧摊销与维持性资本开支；
第三层不计入增长价值（来水波动、外送电价市场化、扩机与抽蓄项目回报尚未验证）。
生成与执行：python3 framework/greenwald_seed.py 600900.SH
"""
import json
import pathlib
import subprocess

AS_OF = '2026-09-30'
SHARES = 244.68          # 亿股
OP_CASH = 40.0           # 经营所需现金（亿元）
ROOT = pathlib.Path(__file__).resolve().parents[2]

# 资产负债表科目 → 类别（顺序＝报表顺序）。合计项、权益构成项与重复行不进入重估清单
OPERATING_ASSETS = ['应收票据及应收账款', '预付款项', '其他应收款(合计)', '存货', '其他流动资产', '投资性房地产',
                    '固定资产及清理合计', '在建工程合计', '使用权资产', '无形资产', '开发支出', '商誉',
                    '长期待摊费用', '递延所得税资产', '其他非流动资产']
OPERATING_LIABS = ['应付票据及应付账款', '合同负债', '应付职工薪酬', '应交税费', '其他应付款合计', '其他流动负债',
                   '预计非流动负债', '长期递延收益', '递延所得税负债']
CASH_INVEST = ['货币资金', '债权投资', '长期股权投资', '其他权益工具投资', '其他非流动金融资产']
DEBT = ['短期借款', '一年内到期的非流动负债', '长期借款', '应付债券', '租赁负债']
OTHER_CLAIMS = ['少数股东权益']
SKIP = ['应收账款', '应收股利', '应付账款', '应付股利', '流动资产合计', '非流动资产合计', '资产总计', '流动负债合计',
        '非流动负债合计', '负债合计', '实收资本(或股本)', '资本公积', '其他综合收益', '专项储备', '盈余公积',
        '未分配利润', '归属于母公司股东权益合计', '所有者权益(或股东权益)合计', '负债和所有者权益(或股东权益)总计']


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

    # 第二层：调整后利润表（全部取滚动四季度，税率与少数股东比例由报表算出）
    rev = ttm(cid, '营业收入')
    cost = ttm(cid, '营业成本')
    tax_surcharge = ttm(cid, '营业税金及附加')
    selling = ttm(cid, '销售费用')
    admin = ttm(cid, '管理费用')
    rnd = ttm(cid, '研发费用')
    nonop_out, nonop_in = ttm(cid, '营业外支出'), ttm(cid, '营业外收入')
    finance = ttm(cid, '财务费用')
    inv_income = ttm(cid, '投资收益')
    equity_income = ttm(cid, '对联营企业和合营企业的投资收益')
    fv = ttm(cid, '公允价值变动收益')
    other_income = ttm(cid, '其他收益')
    pretax = ttm(cid, '利润总额')
    tax = ttm(cid, '所得税费用')
    net = ttm(cid, '净利润')
    minority_pl = ttm(cid, '少数股东损益')
    da = metric_value(cid, '折旧摊销', '2025')
    op_cost = cost + tax_surcharge + selling + admin + rnd
    tax_rate = tax / (pretax - inv_income - fv)
    minority_rate = minority_pl / net
    cash_cost = op_cost - da                                       # 付现经营成本（营业成本已含折旧摊销）
    ebit = rev - op_cost - (nonop_out - nonop_in)
    nopat = ebit * (1 - tax_rate)
    earnings = nopat * (1 - minority_rate)
    tax_rate_2025 = (annual(cid, '所得税费用', '2025') / (annual(cid, '利润总额', '2025') - annual(cid, '投资收益', '2025')
                                                                    - annual(cid, '公允价值变动收益', '2025')))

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
    k = (1.06 ** (72 / 365.25)) / SHARES   # 2026-09-30 → 2026-12-11（72 天），仅用于本文件内的量级说明
    epv_ps = (epv_total + bridge) * k
    av_ps = (av_total + bridge) * k
    rev_avg3 = sum(annual(cid, '营业收入', y) for y in ('2023', '2024', '2025')) / 3
    ytd_rev, ytd_rev_py = (q(f"SELECT value FROM vi_stmt_series({cid}, '营业收入') WHERE basis = '年初至今累计' "
                             f"AND period = '{p}'")[0]['value'] for p in ('2026Q3', '2025Q3'))
    ytd_tax_rate = (q(f"SELECT value FROM vi_stmt_series({cid}, '所得税费用') WHERE basis = '年初至今累计' AND period = '2026Q3'")[0]['value']
                    / (q(f"SELECT value FROM vi_stmt_series({cid}, '利润总额') WHERE basis = '年初至今累计' AND period = '2026Q3'")[0]['value']
                       - q(f"SELECT value FROM vi_stmt_series({cid}, '投资收益') WHERE basis = '年初至今累计' AND period = '2026Q3'")[0]['value']
                       - q(f"SELECT value FROM vi_stmt_series({cid}, '公允价值变动收益') WHERE basis = '年初至今累计' AND period = '2026Q3'")[0]['value']))

    items = []

    def add(category, line_item, name=None, haircut=None, adjustment=None, judgments=None, basis=None):
        items.append(dict(category=category, line_item=line_item, name=name, haircut=haircut,
                          adjustment=adjustment, judgments=judgments or [], basis=basis))

    book = f'{AS_OF} 合并资产负债表账面值'
    for i in OPERATING_ASSETS:
        add('经营资产', i, basis=book)
    add('经营资产', None, name='经营所需现金（从现金划入）', adjustment=OP_CASH, judgments=['J-GW-OPCASH'],
        basis=f'按一个月付现经营成本加枯水期缓冲估 {OP_CASH:.0f} 亿元，从现金池划入经营资产')
    for i in OPERATING_LIABS:
        add('经营负债', i, basis=book)
    for i in CASH_INVEST:
        add('现金与投资', i, basis=book)
    add('现金与投资', None, name='划给经营的周转现金', adjustment=-OP_CASH, judgments=['J-GW-OPCASH'],
        basis='与经营资产中的同名划入项对冲，不改变资产价值总额')
    for i in DEBT:
        add('有息负债', i, basis=book)
    add('其他索取权', '少数股东权益', adjustment=round(minority_adj, 2), judgments=['J-GW-MINOR'],
        basis=f'只扣少数股东在非经营净资产中的份额：{nonop_net:,.2f}×{minority_rate:.2%}＝{minority_nonop:.2f} 亿元；'
              f'账面少数股东权益 {bs["少数股东权益"]:.2f} 亿元的其余部分在经营资产里，已由归母比例 {attrib:.2%} 扣过（J-GW-MINOR）')

    EPV = [
        ('营业收入', '收入', None, '营业收入', '滚动四季度', None, None, None, ['J-GW-REV'],
         f'TTM 2026Q3 ＝ {rev:.2f} 亿元。2026 年前三季度 {ytd_rev:.2f} 亿元、同比 {ytd_rev / ytd_rev_py - 1:+.1%}，'
         f'主因三季度来水偏枯；2023—2025 年三年均值 {rev_avg3:.2f} 亿元，与 TTM 基本一致。'),
        ('营业成本', '成本费用', None, '营业成本', '滚动四季度', None, None, None, ['J-GW-COST'],
         f'TTM ＝ {cost:.2f} 亿元，含折旧摊销约 {da:.2f} 亿元（2025 年报口径），付现部分刚性。'),
        ('营业税金及附加', '成本费用', None, '营业税金及附加', '滚动四季度', None, None, None, ['J-GW-COST'],
         f'TTM ＝ {tax_surcharge:.2f} 亿元。'),
        ('销售费用', '成本费用', None, '销售费用', '滚动四季度', None, None, None, ['J-GW-COST'], f'TTM ＝ {selling:.2f} 亿元。'),
        ('管理费用', '成本费用', None, '管理费用', '滚动四季度', None, None, None, ['J-GW-COST'], f'TTM ＝ {admin:.2f} 亿元。'),
        ('研发费用', '成本费用', None, '研发费用', '滚动四季度', None, None, None, ['J-GW-COST'], f'TTM ＝ {rnd:.2f} 亿元。'),
        ('营业外收支净额', '税前调整', '减', '营业外支出 − 营业外收入', '滚动四季度', None, None, None, ['J-GW-NONOP'],
         f'TTM 营业外支出 {nonop_out:.2f} 亿元、营业外收入 {nonop_in:.2f} 亿元，净额 {nonop_in - nonop_out:+.2f} 亿元。'
         '2021—2025 年营业外支出在 4.97—8.92 亿元之间，属经常性支出，在税前扣减而不剔除。'),
        ('所得税', '所得税', None, None, '比率', round(tax_rate, 6), None, None, ['J-GW-TAX'],
         f'经营有效税率 ＝ 所得税费用 ÷（利润总额 − 投资收益 − 公允价值变动收益）＝ {tax:.2f} ÷ {pretax - inv_income - fv:.2f} ＝ {tax_rate:.2%}。'
         f'集团有效税率（含免税的权益法收益）只有 {tax / pretax:.2%}，不能用于经营利润。'),
        ('经营性折旧与摊销', '税后调整', '加', None, '金额', da, None, None, ['J-GW-MCAP'],
         f'2025 年报披露折旧摊销 {da:.2f} 亿元（2023 年 192.13、2024 年 197.80）。现金流量表未入库折旧摊销明细，故按年报值取值。'),
        ('维持性资本开支', '税后调整', '减', None, '金额', da, None, None, ['J-GW-MCAP'],
         f'按 Greenwald 无增长稳态约束与折旧摊销配平，取 {da:.2f} 亿元。近端实际资本开支远低于折旧（2017—2021 年均约 31 亿元），'
         '但其中含白鹤滩、乌东德尾工与抽蓄、扩机等扩张投入，不能证明永续维持只需 55 亿元。'),
        ('少数股东', '少数股东', None, None, '比率', round(minority_rate, 6), None, None, ['J-GW-MINOR'],
         f'TTM 少数股东损益 {minority_pl:.2f} ÷ 净利润 {net:.2f} ＝ {minority_rate:.2%}。'),
        ('财务费用（利息）', '不计入', None, '财务费用', '滚动四季度', None, None, None, [],
         f'TTM ＝ {finance:.2f} 亿元。企业口径：有息负债 {debt:,.2f} 亿元已在资产负债桥扣除，利息由桥里的债务承担。'),
        ('投资收益（含权益法）', '不计入', None, '投资收益', '滚动四季度', None, None, None, [],
         f'TTM ＝ {inv_income:.2f} 亿元，其中权益法 {equity_income:.2f} 亿元。对外持股在资产负债桥按账面计价（见 J-GW-INV）。'),
        ('公允价值变动收益', '不计入', None, '公允价值变动收益', '滚动四季度', None, None, None, [],
         f'TTM ＝ {fv:.2f} 亿元，主要来自 2025Q4 的一次性收益；不可持续，不进经营利润。'),
        ('其他收益（政府补助等）', '不计入', None, '其他收益', '滚动四季度', None, None, None, [],
         f'TTM ＝ {other_income:.2f} 亿元，金额很小且不具持续性，不计入。'),
        ('信用减值损失与资产处置收益', '不计入', None, '信用减值损失 + 资产处置收益', '滚动四季度', None, None, None, [],
         'TTM 合计 −0.38 亿元，非经常性且金额小，不计入。'),
        ('资产减值损失', '不计入', None, '资产减值损失', '滚动四季度', None, None, None, [],
         '2025 年一次性减值 15.05 亿元（2026 年前三季度无此项），不计入经营利润。'),
    ]
    epv = [dict(business='B1', sort=i, name=n, section=sec, direction=d, formula=f, method=m, value=v,
                from_year=a, to_year=b, judgments=j, note=note)
           for i, (n, sec, d, f, m, v, a, b, j, note) in enumerate(EPV, 1)]

    growth = [dict(business='B1', growth=0, ronic=None, adv_years=None, judgments=['J-GW-GROW'],
                   note='零增长：不计入增长价值，含增长价值＝盈利能力价值。')]

    judgments = [
        dict(code='J-GW-LAYER', title='主估值层：盈利能力价值（Greenwald 三层）', status='已形成建议',
             fact_layer='事实 2（装机规模）、1824（六库联调增发）',
             judgment=f'长江电力是重资产公用事业：调整后经营资本约 {op_capital:,.0f} 亿元，资产价值每股约 {av_ps:.1f} 元，'
                      f'远低于盈利能力价值（每股约 {epv_ps:.1f} 元）——六座梯级电站的坝址、库容与统一调度权无法按账面重建。'
                      '增长受来水波动（事实 14）、外送电价市场化（事实 7、1827）与扩机、抽蓄项目回报未验证（事实 8、1825）约束，'
                      '暂不计入增长价值。按 Greenwald 的顺序，以不增长的盈利能力价值作结论。',
             transmission='每股价值与隐含回报都按盈利能力价值计算；资产价值与含增长价值在总览里并列展示，用于交叉检验。',
             parameter='公司·主估值层',
             change_threshold='抽蓄项目按经营期定价法核定容量电价并投运、扩机增容落地且回报可验证时，可重新评估增长价值；'
                              '市场化电价持续下行使盈利能力下修时，重新审视盈利能力本身。',
             no_change_condition='单季来水、单季电价与单季利润波动。', moats=['M1', 'M2']),
        dict(code='J-GW-REV', title=f'收入基线：滚动四季度 {rev:.2f} 亿元（来水正常化）', status='已形成建议',
             fact_layer='事实 14（2026 年三季度偏枯，已核验）、7（定价方式与市场化比例）、1827（受电省份 2026 年长协电价）',
             judgment=f'以 TTM 2026Q3 营业收入 {rev:.2f} 亿元作为零增长运行基线（2023—2025 年 {annual(cid, "营业收入", "2023"):.2f}、'
                      f'{annual(cid, "营业收入", "2024"):.2f}、{annual(cid, "营业收入", "2025"):.2f} 亿元，三年均值 {rev_avg3:.2f} 亿元）。'
                      f'2026 年前三季度收入 {ytd_rev:.2f} 亿元、同比 {ytd_rev / ytd_rev_py - 1:+.1%}，主因三季度来水偏枯'
                      '（六站单季发电量同比约 −15%），属水文波动：既不把 2025 年丰水年资本化，也不把 2026Q3 偏枯永久化。'
                      '外送电价市场化电量占比约 40%，2026 年广东、江苏、浙江长协电价同比分别下降 19.72、68.26、67.54 元/兆瓦时，'
                      '价格端是结构性压力，已部分反映在 TTM 中。',
             transmission=f'收入每下降 5%（约 {rev * 0.05:.1f} 亿元），按 TTM 营业成本率 {cost / rev:.1%} 传导，税前经营利润减少约 '
                          f'{rev * 0.05 * (1 - cost / rev):.1f} 亿元，归母 E 减少约 {rev * 0.05 * (1 - cost / rev) * (1 - tax_rate) * attrib:.1f} 亿元，'
                          f'每股 EPV 约 −{rev * 0.05 * (1 - cost / rev) * (1 - tax_rate) * attrib / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·营业收入',
             change_threshold='年度发电量连续两年偏离 2,950—3,100 亿千瓦时，或市场化电量占比继续上升且年度平均售电价同比降幅超过 3%。',
             no_change_condition='单季来水与单季发电量波动。',
             counter_evidence='若 2027 年起受电省份长协电价继续下浮且市场化比例超过 50%，收入基线应下修。',
             moats=['M1', 'M2', 'M3', 'M4']),
        dict(code='J-GW-COST', title=f'经营成本费用：企业口径 TTM 五项合计 {op_cost:.2f} 亿元（不含财务费用）', status='已形成建议',
             fact_layer='事实 1821（成本结构与经营杠杆）',
             judgment=f'成本费用取 TTM 营业成本 {cost:.2f}、营业税金及附加 {tax_surcharge:.2f}、销售费用 {selling:.2f}、'
                      f'管理费用 {admin:.2f}、研发费用 {rnd:.2f} 亿元，合计 {op_cost:.2f} 亿元。财务费用 {finance:.2f} 亿元不进经营成本：'
                      f'企业口径下有息负债 {debt:,.2f} 亿元在资产负债桥扣除，利息由桥里的债务承担。'
                      '成本以折旧与人工为主、付现部分刚性（事实 1821），营业成本率的小幅变化对经营利润的放大倍数高。',
             transmission=f'营业成本率每上升 1 个百分点（约 {rev * 0.01:.1f} 亿元），归母 E 减少约 {rev * 0.01 * (1 - tax_rate) * attrib:.1f} 亿元，'
                          f'每股 EPV 约 −{rev * 0.01 * (1 - tax_rate) * attrib / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·营业成本、营业税金及附加、销售费用、管理费用、研发费用',
             change_threshold='年度营业成本率偏离 TTM 水平 2 个百分点以上，或税金及附加因税制变化显著变动。',
             no_change_condition='单季成本波动。', moats=['M2']),
        dict(code='J-GW-NONOP', title=f'营业外收支净额：TTM {nonop_in - nonop_out:+.2f} 亿元作税前扣减', status='已形成建议',
             judgment=f'营业外支出 {nonop_out:.2f} 亿元、营业外收入 {nonop_in:.2f} 亿元（TTM），净额 {nonop_in - nonop_out:+.2f} 亿元。'
                      '2021—2025 年营业外支出在 4.97—8.92 亿元之间，属经常性支出（捐赠、非流动资产处置损失等），在税前扣减而不是剔除。',
             transmission=f'营业外支出每 ±1 亿元，归母 E 约 ∓{(1 - tax_rate) * attrib:.2f} 亿元，每股 EPV 约 ∓{(1 - tax_rate) * attrib / 0.06 * k:.3f} 元。',
             parameter='调整后利润表·营业外收支净额',
             change_threshold='年度营业外支出超过 10 亿元或连续两年低于 3 亿元。',
             no_change_condition='单季波动。'),
        dict(code='J-GW-TAX', title=f'经营有效税率：{tax_rate:.2%}（剔除免税的投资收益与公允价值变动）', status='已形成建议',
             fact_layer='事实 1822（各公司税率与减半期）',
             judgment=f'用 TTM 口径计算的经营有效税率 {tax_rate:.2%}（2025 年 {tax_rate_2025:.2%}、'
                      f'2026 年前三季度 {ytd_tax_rate:.2%}）。集团法定税率 25%，川云公司（溪洛渡、向家坝）西部大开发 15%，'
                      '云川公司（乌东德、白鹤滩）报告期内减半 7.5%、乌东德 2026 年与白鹤滩 2027 年退出后按 15%（事实 1822）。'
                      f'权益法投资收益不缴税、公允价值变动多为未实现，不能直接用集团有效税率 {tax / pretax:.2%} 作为经营税率；'
                      '剔除投资收益与公允价值变动后的口径更接近经营业务的实际税负。税率还会随乌东德、白鹤滩退出减半期上行。'
                      f'口径规则：五家公司的经营有效税率统一取「TTM 与旧模型终值税率中较高者」，长江电力 max({tax_rate:.2%}, 19.35%)＝{tax_rate:.2%}；'
                      '太阳纸业 max(13.64%, 18%)＝18%；中国建筑 max(29.65%, 24%)＝29.65%；'
                      '小米集团 TTM 41.8% 因亏损分部没有税盾而失真，改取 2021—2025 年均值 27.21%（见各自 J-GW-TAX）。',
             transmission=f'税率每上升 1 个百分点，归母 E 减少约 {ebit * 0.01 * attrib:.1f} 亿元，每股 EPV 约 −{ebit * 0.01 * attrib / 0.06 * k:.2f} 元。',
             parameter='调整后利润表·所得税',
             change_threshold='云川公司减半期退出后年度有效税率偏离 20%—22% 区间，或税制变化。',
             no_change_condition='单季税率波动。',
             counter_evidence='若参股公司分红免税与递延所得税的影响大于预期，经营有效税率会低于 20%。'),
        dict(code='J-GW-MCAP', title=f'稳态配平：折旧摊销 {da:.2f} 亿元 ＝ 维持性资本开支 {da:.2f} 亿元', status='已形成建议',
             fact_layer='事实 5（折旧政策）、1823（三峡机组折旧到期时间表）',
             judgment=f'2025 年折旧摊销 {da:.2f} 亿元（年报口径；2023 年 192.13、2024 年 197.80）。现金流量表未入库折旧摊销明细，按年报披露值取值。'
                      '按 Greenwald 无增长稳态约束（真实经营折旧不能永续高于维持性资本开支），维持性资本开支取与折旧摊销相等，税后调整净额 0。'
                      '近端实际资本开支远低于折旧：2017—2021 年均约 31 亿元、2022 年 48.71 亿元（旧模型 J-CB2026 据此估 2026 年维持资本 55 亿元），'
                      '但同期还包含白鹤滩、乌东德尾工与抽蓄、扩机等扩张投入（2025 年资本开支 184.88 亿元），'
                      '这些扩张投入不能证明永续维持只需 55 亿元。三峡机组折旧 2021—2031 年陆续到期（事实 1823）会让折旧下行，'
                      '但旧模型 J-DA 已提示机组到期后仍需更新改造、利润释放不等额增加现金。',
             transmission=f'维持性资本开支每低于折旧摊销 1 亿元，归母 E 增加 {attrib:.3f} 亿元、每股 EPV 约 +{attrib / 0.06 * k:.3f} 元。'
                          f'若采纳旧模型 J-CB2026 的 55 亿元（低 {da - 55:.2f} 亿元），每股 EPV 约 +{(da - 55) * attrib / 0.06 * k:.1f} 元，'
                          f'至约 {epv_ps + (da - 55) * attrib / 0.06 * k:.1f} 元，隐含回报升至约 5.1%，仍低于 6% 门槛——'
                          '两种口径的结论方向一致（当前市价高于盈利能力价值）。',
             parameter='调整后利润表·经营性折旧与摊销、维持性资本开支',
             change_threshold='年报披露的资本开支结构中可归为维持性的部分连续两年低于折旧摊销的 50%，或公司披露机组更新改造计划。',
             no_change_condition='单季资本开支波动。',
             counter_evidence='大坝与水库的物理寿命远长于折旧年限，若能证明永续维持投入稳定在 55 亿元附近，盈利能力价值应上修约 9.5 元/股。'),
        dict(code='J-GW-MINOR', title=f'少数股东 {minority_rate:.2%}：经营部分乘 {attrib:.2%}，非经营部分在桥里扣', status='已形成建议',
             judgment=f'TTM 少数股东损益 {minority_pl:.2f} 亿元 ÷ 净利润 {net:.2f} 亿元 ＝ {minority_rate:.2%}。'
                      f'经营部分：调整后利润表最后扣 {minority_rate:.2%}，资产价值也乘 {attrib:.2%}；'
                      f'非经营部分：资产负债桥只扣少数股东在非经营净资产（现金与投资扣经营所需现金、有息负债，约 {nonop_net:,.2f} 亿元）中的份额，'
                      f'即 {minority_nonop:.2f} 亿元。账面少数股东权益 {bs["少数股东权益"]:.2f} 亿元不全额扣：其余部分在经营资产里，已被 {attrib:.2%} 扣过。',
             transmission=f'少数股东比例每 ±1 个百分点，每股 EPV 约 ∓{(nopat / 0.06 - nonop_net) * 0.01 * k:.2f} 元。',
             parameter='调整后利润表·少数股东；资产负债重估·少数股东权益',
             change_threshold='少数股东损益占比变化超过 1 个百分点（如抽蓄项目引入地方国资股东）。',
             no_change_condition='单季少数股东损益波动。'),
        dict(code='J-GW-OPCASH', title=f'经营所需现金 {OP_CASH:.0f} 亿元（从现金池划入经营资产）', status='已形成建议',
             judgment=f'TTM 付现经营成本约 {cash_cost:.0f} 亿元（营业成本 {cost:.2f} 减折旧摊销 {da:.2f} 加税金及附加、销售、管理、研发）'
                      f'÷ 12 ≈ {cash_cost / 12:.0f} 亿元/月，加枯水期现金收入波动的缓冲约 {OP_CASH - cash_cost / 12:.0f} 亿元。'
                      f'{AS_OF} 货币资金 {bs["货币资金"]:.2f} 亿元中 {OP_CASH:.0f} 亿元划入经营资产，其余 {bs["货币资金"] - OP_CASH:.2f} 亿元留在资产负债桥。',
             transmission='划入后经营资本与税后经营利润口径一致，ROIC 才可比；一增一减互相抵销，不改变资产价值总额。',
             parameter='资产负债重估·经营所需现金',
             change_threshold='月度付现成本或枯水期现金收入波动幅度明显变化。',
             no_change_condition='单季货币资金余额变化。'),
        dict(code='J-GW-AV', title='资产价值：调整后净资产口径（经营资本与对外持股均按账面）', status='已形成建议',
             fact_layer='事实 2（装机规模）、1820（主营构成）',
             judgment=f'全公司口径（经营负债拆不到业务，不分业务估）。{AS_OF} 经营资产账面 {op_assets:,.2f} 亿元、经营负债 {op_liabs:,.2f} 亿元，'
                      f'经营资本 {op_capital:,.2f} 亿元（其中商誉 {bs["商誉"]:.2f} 亿元不折价：金额很小且附着于已收购的电源资产）；'
                      f'划入经营所需现金 {OP_CASH:.0f} 亿元后 {op_capital + OP_CASH:,.2f} 亿元，乘归母比例 {attrib:.2%} 得 {av_total:,.2f} 亿元；'
                      f'资产负债桥为现金与投资 {cash_invest - OP_CASH:,.2f} − 有息负债 {debt:,.2f} − 少数股东非经营份额（{minority_nonop:.2f}）'
                      f'＝ {bridge:,.2f} 亿元。资产价值约 {av_total + bridge:,.0f} 亿元（每股约 {av_ps:.1f} 元），'
                      f'对应税后经营利润 ÷ 报表口径经营资本约 {nopat / op_capital:.1%} 的基准回报。',
             transmission='资产价值只用于第一层：与盈利能力价值比较时需考虑未入账的重建投入（坝址、库容与调度权不可按账面重建）；不进主估值。',
             parameter='公司·资产价值口径',
             change_threshold='大额资产处置、减值或商誉减值；对外持股的计量方式变化。',
             no_change_condition='单季资产账面价值波动。', moats=['M1']),
        dict(code='J-GW-INV', title=f'对外持股与金融资产按账面计价（合计 {cash_invest - bs["货币资金"]:,.2f} 亿元，未取得市价）', status='已形成建议',
             fact_layer='事实 1826（投资收益的作用）',
             judgment=f'长期股权投资 {bs["长期股权投资"]:.2f} 亿元（主要为国投电力、川投能源等受电区域综合能源平台与上游水电企业）、'
                      f'债权投资 {bs["债权投资"]:.2f} 亿元、其他权益工具投资 {bs["其他权益工具投资"]:.2f} 亿元、'
                      f'其他非流动金融资产 {bs["其他非流动金融资产"]:.2f} 亿元，按账面计入资产负债桥，不折价也不溢价。'
                      f'权益法投资收益 TTM {equity_income:.2f} 亿元不进经营利润（见不计入行）。'
                      '这部分账面值与市价的关系未入库（空白＝未知），是资产价值的主要不确定性。',
             transmission=f'对外持股每 ±10%（约 ±{(cash_invest - bs["货币资金"]) * 0.1:.1f} 亿元），资产价值每股约 '
                          f'±{(cash_invest - bs["货币资金"]) * 0.1 * k:.2f} 元；盈利能力价值不受影响（投资收益不进 EPV）。',
             parameter='资产负债重估·长期股权投资、债权投资、其他权益工具投资、其他非流动金融资产',
             change_threshold='取得参股公司持股比例与市价、分红的新披露，或发生重大处置与减值。',
             no_change_condition='权益法投资收益的单季波动。',
             counter_evidence='若参股公司市价持续高于账面，资产价值被低估；若发生减值，资产价值被高估。', moats=['M6']),
        dict(code='J-GW-GROW', title='增长：零增长（不计入增长价值）', status='已形成建议',
             fact_layer='事实 2（装机规模）、7（定价方式与市场化比例）、8（抽蓄与葛洲坝扩能）、1825（扩机增容空间）、1827（2026 年长协电价）',
             judgment='设 g＝0，不计入增长价值。①电量上限：装机 7,179.5 万千瓦，发电量 2023—2025 年 2,762.63、2,959.04、3,071.94 亿千瓦时，'
                      '扩机增容需单独投资且尚未投产；②价格端市场化比例约 40%，2026 年长协电价同比下降；'
                      '③抽蓄与葛洲坝扩能 2028 年起陆续投产，容量电价按经营期定价法核定资本金内部收益率 6.5%，约等于门槛回报，不创造超额价值。'
                      '旧模型基准永续增长 1%（J-TV）在新框架下不计入。',
             transmission='增长价值为 0；含增长价值＝盈利能力价值。若未来确认扩机与抽蓄的增量回报高于门槛，可按新增业务的 EPV 单独加计。',
             parameter='增长·g',
             change_threshold='扩机增容或抽蓄项目投运后新增电量与利润可验证，或市场化电价企稳、度电收入连续两年回升。',
             no_change_condition='单季发电量与单季电价波动。', moats=['M1', 'M2', 'M8']),
    ]

    company = dict(as_of=AS_OF, shares=SHARES, value_layer='盈利能力价值', av_basis='调整后净资产', repro_cost=None,
                   capital_basis='企业',
                   layer_reason='重资产但资产价值远低于盈利能力价值（坝址、库容与六库联调权无法按账面重建）；'
                                '增长受来水、电价市场化与扩机/抽蓄回报未验证约束，先以不增长的盈利能力价值作结论，增长只作参照。见 J-GW-LAYER。',
                   notes=f'Greenwald 三层估值，基准 {AS_OF}（2026Q3 合并报表），金额人民币亿元。'
                         f'企业口径：有息负债 {debt:,.2f} 亿元在资产负债桥。调整后利润表按滚动四季度取数，'
                         f'经营有效税率 {tax_rate:.2%}，少数股东 {minority_rate:.2%}，折旧摊销与维持性资本开支按 {da:.2f} 亿元配平。'
                         f'不计入增长价值。2025 年末旧模型口径（付现成本、派息率、债务偿还路径）保留在旧判断 J-* 中，不再驱动本模型。')
    biz = dict(code='B1', name='长江干流水电', sort=1,
               boundary='三峡、葛洲坝、溪洛渡、向家坝、乌东德、白鹤滩六座电站的发电与售电；对外持股（国投电力、川投能源等）不在这里，在资产负债桥按账面计。')

    supplement = """
DO $basis$
DECLARE co bigint;
BEGIN
  SELECT id INTO STRICT co FROM vi_company_base WHERE code = '600900.SH';
  INSERT INTO vi_lnk_judgment_qual_basis (judgment_id, fact_id, "createdAt", "updatedAt")
  SELECT j.id, f.id, now(), now()
  FROM (VALUES ('J-GW-LAYER','装机规模'),('J-GW-LAYER','六库联调增发'),
               ('J-GW-REV','2026 年三季度偏枯'),('J-GW-REV','各电站定价方式与市场化比例'),('J-GW-REV','受电省份 2026 年长协电价'),
               ('J-GW-COST','成本结构与经营杠杆'),
               ('J-GW-TAX','各公司税率与减半期'),
               ('J-GW-MCAP','折旧政策'),('J-GW-MCAP','三峡机组折旧到期时间表'),
               ('J-GW-AV','装机规模'),('J-GW-AV','主营构成（2025 年）'),
               ('J-GW-INV','投资收益的作用'),
               ('J-GW-GROW','装机规模'),('J-GW-GROW','各电站定价方式与市场化比例'),('J-GW-GROW','抽蓄与葛洲坝扩能'),
               ('J-GW-GROW','扩机增容空间'),('J-GW-GROW','受电省份 2026 年长协电价')) v(jcode, ftitle)
  JOIN vi_judgment_base j ON j.company_id = co AND j.code = v.jcode
  JOIN vi_fact_base f ON f.company_id = co AND f.title = v.ftitle
  ON CONFLICT DO NOTHING;
  INSERT INTO vi_lnk_judgment_quant_basis (judgment_id, metric_id, "createdAt", "updatedAt")
  SELECT j.id, m.id, now(), now()
  FROM (VALUES ('J-GW-REV','营业收入'),('J-GW-REV','发电量'),('J-GW-REV','实现售电价'),
               ('J-GW-COST','营业成本'),('J-GW-COST','财务费用'),
               ('J-GW-TAX','所得税'),('J-GW-TAX','利润总额'),('J-GW-TAX','投资收益'),
               ('J-GW-MCAP','折旧摊销'),('J-GW-MCAP','资本开支'),
               ('J-GW-MINOR','少数股东损益'),
               ('J-GW-OPCASH','货币资金'),
               ('J-GW-AV','归母净资产'),('J-GW-AV','带息负债'),
               ('J-GW-INV','投资收益'),('J-GW-INV','权益法投资收益'),('J-GW-INV','收到投资分红'),
               ('J-GW-GROW','发电量')) v(jcode, mname)
  JOIN vi_judgment_base j ON j.company_id = co AND j.code = v.jcode
  JOIN vi_metric_base m ON m.company_id = co AND m.name = v.mname
  ON CONFLICT DO NOTHING;
END $basis$;
"""
    return dict(company=company, businesses=[biz], judgments=judgments, bs_items=items, epv=epv, growth=growth,
                supplement=supplement)
