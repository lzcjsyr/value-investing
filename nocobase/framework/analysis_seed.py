"""Analysis seed content and evidence routing for the five workbench companies."""
import re

from spec import CANVAS

SCOPES = {
    '600900.SH': [('B1', '长江干流水电', '六座梯级电站的发电与售电。对外持股归资产负债桥。', True)],
    '002078.SZ': [('B1', '林浆纸一体化', '文化纸、包装纸、生活与特种纸、溶解浆与化机浆，覆盖山东、广西、老挝基地。', True)],
    '601668.SH': [('B1', '建筑与地产（合并）', '房建、基建、勘察设计和地产开发按集团合并研究。', True)],
    '01698.HK': [('B1', '在线音乐与音频娱乐平台', '覆盖 QQ 音乐、酷狗、酷我、全民 K 歌和喜马拉雅等。', True)],
    '01810.HK': [
        ('E1', '手机 × AIoT', '包括智能手机、IoT 与生活消费产品、互联网服务和本分部其他相关业务。', True),
        ('S4', '智能电动汽车', '汽车及相关服务，不含 AI、大模型、芯片与机器人。', True),
        ('S5', 'AI、芯片与机器人', 'AI 模型、自研芯片及机器人研发和商业化。', False),
    ],
}

# Reviewed operating descriptions. Each tuple is title, body and operating watch.
CANVASES = {
    ('600900.SH', 'B1'): [
        ('向电网交付清洁可调节电力', '直接客户为国家电网和南方电网，受电需求来自长三角、珠三角和华中等地区。梯级水电提供大规模电量以及调峰等调节能力。', '分开跟踪电量交易与调节服务。'),
        ('合同、联合调度与电力交付', '中长期合同锁定主要电量，按月结算。梯级联合调度减少弃水，大坝和机组检修维持可发电量，电量经特高压通道外送。', '跟踪计划和市场化电量、调度执行、机组利用和送出量。'),
        ('可售电量乘以实现售电价', '收入由可售电量 × 实现售电价驱动，境内水电占主要收入。来水、库水位和调度影响量，合同组合、送达电价和市场交易影响价。国际发配售电和相关服务分开对账。', '按可比电站范围跟踪入库流量、利用小时、售电量和实现售价。'),
        ('固定成本和度电利润', '运行环节无燃料支出，折旧、人员和维护等固定成本占比较高，税费有随收入变化的部分。2025 年度电收入约 0.28 元、度电归母净利约 0.112 元。折旧约 0.064 元/千瓦时。', '按可比口径跟踪度电成本、折旧及期间费用。'),
        ('重资产电站、扩张资本开支和现金留存', '六座大型电站构成主要经营资产，新增资本主要用于扩机、抽蓄和航运扩能。2025 年经营现金流 605.63 亿元、资本开支 184.88 亿元。用 J-CASH 从归母利润桥接可分配现金，区分不付现折旧、权益法收益与实际收回股息。', '区分维护与扩张开支，跟踪新项目资本投入、投产回报及融资现金流。'),
    ],
    ('002078.SZ', 'B1'): [
        ('纸箱、出版和纤维客户的用纸需求', '纸箱厂采购包装纸，出版与印刷企业采购文化纸，粘胶纤维厂采购溶解浆。纸张强度、质量一致性和交期影响客户选择，高端箱板和特种纸对性能要求更高。', '按纸种跟踪需求结构、产品组合和客户复购。'),
        ('直销、经销和连续生产交付', '通过直销及经销接单，主要面向内销。浆纸连续生产，按订单与规格组织供货，采购价格和订单报价按周期调整。', '按一致口径比较直销与经销的销量、毛利率和交付效率。'),
        ('按纸种和浆种拆销量与吨收入', '收入为各类浆纸销量 × 吨收入之和。包装纸需求主要随消费、出口和物流，文化纸随出版印刷用量变化。新产线的爬坡速度影响可售量，各纸种价格与产品组合决定综合吨收入。', '分别跟踪包装纸、文化纸、特种纸和浆的量价贡献。'),
        ('吨纸价差与吨利润', '吨纸收益来自纸价减木浆或纤维、能源、化工及物流成本。木浆原料占成本约 50%—60%。自制浆、热电联产和木片自给改变投入结构。2025 年约 929 万吨销量对应约 350 元吨归母净利。', '月度跟踪纸浆价差、自产浆比例、产能利用率及可比吨成本。'),
        ('产能投资与自由现金转化', '经营资产包括山东、广西的浆纸产线和老挝林浆基地。折旧使经营现金流高于利润，但 2019—2025 年累计经营现金流约 401 亿元，资本开支约 406 亿元。扩张期分别核算开支、融资和分红。', '跟踪基地建设与爬坡、存货、净负债及维护和扩张开支。'),
    ],
    ('601668.SH', 'B1'): [
        ('工程业主与购房者', '房建及基建面向政府、城投、开发商与工业能源等产业业主，交付设计、施工管理和项目成果。地产业务面向住宅及商业物业需求。', '跟踪新签项目的业主、行业和订单结构。'),
        ('招投标、分包组织和节点验收', '施工以招投标获客，签约后组织采购、专业分包和劳务，按项目进度验收和付款。地产通过拿地、开发、销售和交付完成履约。', '跟踪中标向开工转换、项目进度和节点回款。'),
        ('订单转化与交付结转', '施工收入由有效新签合同额、存量订单与转化率共同驱动，地产按可交付面积和结转均价确认收入。按房建、基建和地产区分增量来源与确认节奏。', '跟踪新签、在手合同、收入转化以及地产结转。'),
        ('每百元收入的成本与归母利润', '2025 年成本费用中分包约 37%、材料约 24%、劳务约 12%。每百元收入对应约 90.1 元营业成本、4.2 元销售管理研发费用，扣除税费、融资、减值和少数权益后约 1.9 元归母净利。', '按业务跟踪施工毛利、核心利润率和归母利润转化。'),
        ('施工先垫资、付款及资本占用', '业主按节点付款，质保金后付。每元收入对应的应收及合同资产由 2019 年约 0.21 元升至 2025 年约 0.48 元。购建长期资产约 260 亿元/年，营运资本是主要经营投入；地产与 PPP 投资也占用资金。', '跟踪 J-WC 所用应收与合同资产、应付款、回款与经营现金流口径。'),
    ],
    ('01698.HK', 'B1'): [
        ('从音乐订阅到粉丝消费', '听众分为免费用户、大众付费用户及超级会员。正版曲库、推荐、多端播放和粉丝权益驱动使用与订阅，广告主采购触达，演出与周边面向艺人粉丝。', '按会员层级和产品跟踪使用、续订及付费转化。'),
        ('分发、内容运营与多端留存', '通过应用商店、腾讯生态、手机及车机入口触达听众。推荐、歌单、收藏及会员权益支持留存；演出、商品与长音频采用相应的履约方式。', '跟踪获客成本、续订与付费墙，统一可比口径。'),
        ('会员、营销消费和社交娱乐的收入公式', '会员服务：付费用户 × 每付费用户收入，区分音乐与长音频并表贡献。\n营销及消费服务：广告由流量、填充率和价格驱动，演出与周边由销量和客单价驱动。\n社交娱乐及其他：虚拟礼物和互动服务取决于用户活跃、付费强度及分成。', '按披露分项对账，区分并表、涨价以及用户和权益结构变化。'),
        ('内容采购、分成与单位利润', '版权和自制内容是在线音乐的核心成本，保底与收入分成的组合决定采购成本对收入增量的敏感度。主播分成、演出履约、商品与渠道成本随业务组合变化。', '跟踪版权成本、毛利率及会员价量变化，区分业务组合效应。'),
        ('会员预收与内容结算形成现金循环', '现金回收受会员预收、版权与内容的结算周期、演出与商品垫资影响。资本需求按平台研发、内容投入与单独计价的投资区分。', '用经营现金流、应收预收和资本开支核对利润到自由现金流的转化。'),
    ],
    ('01810.HK', 'E1'): [
        ('手机、家庭设备与互联网服务客户', '手机覆盖入门到旗舰用户，IoT 面向家庭和个人设备场景。账户和系统连接跨设备体验，广告主、游戏用户等为互联网服务付费。', '跟踪复购、跨设备使用和实际商业化。'),
        ('新零售、电商和跨设备留存', '商城、第三方电商、自有门店和海外渠道承担硬件触达与交付。账户、澎湃 OS 和米家维系活跃，设备入口支持互联网服务触达。', '跟踪开店销售效率、渠道费用及设备用户活跃情况。'),
        ('硬件出货价量与服务变现', '智能手机：出货量 × 平均售价。\nIoT 与生活消费产品：各品类销量 × 平均价格。\n互联网服务：活跃用户与单用户变现，分别看广告和游戏。\n其他相关业务：按同一披露口径对账。', '分开跟踪出货量、价格、品类组合和单用户变现。'),
        ('硬件与服务毛利覆盖共享费用', '分别拆手机、IoT、互联网的毛利，观察器件、品类组合及渠道费用。分业务利润沿用 J-OPEX 的共享研发、销售及管理费用分摊。', '跟踪手机单机毛利、IoT 品类毛利及共享费用分摊。'),
        ('硬件备货、研发与渠道资本循环', '硬件采购、存货和付款条件决定营运资本，直营门店与研发需要持续投入。经设备入口产生的服务收入与硬件销售采用不同现金周期。\n\n共享品牌、新零售、账户和操作系统。经营投入包括硬件库存、采购、产品研发和渠道建设。', '跟踪库存周转、应付款及门店与研发投入。'),
    ],
    ('01810.HK', 'S4'): [
        ('轿车与 SUV 用户的出行需求', '面向性能、智能体验和家庭使用需求，整车安全、设计、价格及系统体验决定购买价值。', '按车型、价格带和使用场景跟踪订单构成。'),
        ('门店获客、汽车交付与售后', '通过汽车门店和线上入口获客，独立的交付和服务网络负责履约。质量管理、维修保养与软件更新覆盖车辆生命周期。', '跟踪订单转交付效率、交付周期和服务网络覆盖。'),
        ('整车交付乘以单车售价', '新能源汽车收入由交付量 × 平均售价驱动，价格取决于车型、配置和促销。售后与 AI 等在创新分部其他收入内，按公开口径对账。', '引用单独披露的新能源汽车收入，按车型跟踪量价。'),
        ('单车毛利和产能利用', '汽车售价扣除物料、制造和履约成本形成毛利，再覆盖研发、渠道与服务费用。分部披露毛利包含 AI 等创新业务，独立汽车利润参照 J-EV-SPLIT。', '按可比口径跟踪单车成本、产能利用和独立汽车利润。'),
        ('工厂投入、备货和供应商结算', '进入量产需要工厂、产线、研发与交付网络。产能利用、材料和整车库存、预付款及供应商结算影响营运资本和自由现金流。\n\n汽车工厂及生产设施的经营贡献包含在稳态盈利与期间现金流中，不再按账面固定资产加计；资本开支沿用原假设。', '分开跟踪工厂资本开支、存货和结算周期，观察新增资本的产出。'),
    ],
}

MOAT_SCOPES = {
    '01810.HK': {'M1': 'E1', 'M5': 'S4', 'M6': 'E1', 'M7': 'E1'},
    '01698.HK': dict.fromkeys(('M1', 'M2', 'M3', 'M5', 'M6', 'M7', 'M9'), 'B1'),
}
CANVAS_FACTS = ((1, 2), (3, 4, 7), (5,), (9,), (6, 9))

# 关键企业已取消 as_of 列：期次直接写进 key_metrics 行内，规则与 2026-12-09b 迁移一致。
PERIOD_WORDS = ('一季度', '二季度', '三季度', '四季度', '上半年', '下半年', '全年', '年末', '月末', '年初')
HAS_PERIOD = re.compile(r'20[0-3][0-9]\s*[年\-/]|20[0-3][0-9]\s*[QH][1-4]|（\s*(19|20)[0-3][0-9]')
HAS_MONTH = re.compile(r'[0-9]{1,2}\s*月')


def period_label(as_of):
    """as_of → 行内期次标注：年末写「YYYY 年」，半年末写「YYYYH1」，其余写「YYYY-MM」。"""
    year = as_of[:4]
    if as_of.endswith('-12-31'):
        return f'{year} 年'
    if as_of.endswith('-06-30'):
        return f'{year}H1'
    return as_of[:7]


def annotate_metrics(key_metrics, as_of):
    """key_metrics 每行补期次；整段已带年份或 as_of 为空时原样返回。"""
    if not key_metrics or not as_of or HAS_PERIOD.search(key_metrics):
        return key_metrics
    lines = []
    for line in key_metrics.split('\n'):
        if not line.strip():
            lines.append(line)
            continue
        # 行内已有期次词或月份时只补年份，避免与原有口径冲突。
        label = f'{as_of[:4]} 年' if any(word in line for word in PERIOD_WORDS) or HAS_MONTH.search(line) else period_label(as_of)
        lines.append(line.replace('：', f'（{label}）：', 1) if '：' in line else f'{line}（{label}）')
    return '\n'.join(lines)


def statements(company, co, lit, canvas, chain, peers, internal_chain_facts):
    """Emit scoped canvas, vertical nodes and horizontal peers with evidence."""
    def values(rows):
        return ',\n'.join('(' + ', '.join(lit(x) for x in row) + ')' for row in rows)

    def relation(values_sql, columns):
        return f'(VALUES\n{values_sql}) AS v({columns})'

    scopes = values((*scope, i) for i, scope in enumerate(SCOPES[company]))
    out = [f"""INSERT INTO vi_business_base (company_id,code,name,boundary,in_analysis,sort)
SELECT {co},v.* FROM {relation(scopes, 'code,name,boundary,in_analysis,sort')}
ON CONFLICT (company_id,code) DO NOTHING;"""]
    rows = values((scope, f'B{i}', CANVAS[i-1], *content) for (code, scope), entries in CANVASES.items()
                  if code == company for i, content in enumerate(entries, 1))
    out.append(f"""INSERT INTO vi_biz_model_base (company_id,business_id,code,element,title,content,trend)
SELECT {co},b.id,v.code,v.element,v.title,v.content,v.trend
FROM {relation(rows, 'business,code,element,title,content,trend')}
JOIN vi_business_base b ON b.company_id={co} AND b.code=v.business;""")
    single = company != '01810.HK'

    node_fields = 'position,name,participant,trend,key_scale,analysis'
    rows = values((scope, position, name, participant, trend, share, analysis)
                  for scope, position, name, participant, _, trend, share, analysis, _ in chain)
    out.append(f"""INSERT INTO vi_value_chain_base (company_id,business_id,{node_fields})
SELECT {co},b.id,{','.join('v.'+field for field in node_fields.split(','))}
FROM {relation(rows, f'business,{node_fields}')}
JOIN vi_business_base b ON b.company_id={co} AND b.code=v.business;""")

    edges = values((scope, participant, parent) for scope, _, _, participant, parent, *_ in chain if parent)
    if edges:
        out.append(f"""UPDATE vi_value_chain_base child SET parent_id=parent.id
FROM {relation(edges, 'business,participant,parent')}
JOIN vi_business_base b ON b.company_id={co} AND b.code=v.business
JOIN vi_value_chain_base parent ON parent.business_id=b.id AND parent.company_id=b.company_id AND parent.participant=v.parent
WHERE child.company_id=b.company_id AND child.business_id=b.id AND child.participant=v.participant;""")

    # peers 仍按旧形状传入（业务, 名称, 代码, 关系, 领域, 核心指标, 截至, 打法, 强弱, 威胁, 势头, 来源, 事实）：
    # as_of 期次并入 key_metrics 行内，来源改由定性依据中转。
    rows = values((peer[0], peer[1], peer[2], peer[3], peer[4], annotate_metrics(peer[5], peer[6]),
                   peer[7], peer[8], peer[9], peer[10]) for peer in peers)
    fields = 'name,ticker,relation,segment,key_metrics,strategy,vs_us,threat,trend'
    select_fields = ','.join('v.'+field for field in fields.split(','))
    out.append(f"""INSERT INTO vi_entity_base (company_id,business_id,{fields})
SELECT {co},b.id,{select_fields}
FROM {relation(rows, f'business,{fields}')}
JOIN vi_business_base b ON b.company_id={co} AND b.code=v.business;""")

    def fact_links(table, key, pairs):
        rows = values(sorted(set(pairs)))
        if not rows:
            return
        out.append(f"""INSERT INTO vi_lnk_{table}_qual_basis ({table}_id,fact_id)
SELECT x.id,f.id FROM {relation(rows, 'business,key,title')}
JOIN vi_business_base b ON b.company_id={co} AND b.code=v.business
JOIN vi_{table}_base x ON x.company_id={co} AND x.{key}=v.key AND x.business_id=b.id
JOIN vi_fact_base f ON f.company_id={co} AND f.title=v.title ON CONFLICT DO NOTHING;""")

    for code, scope in CANVASES:
        if code != company:
            continue
        fact_links('biz_model', 'code', ((scope, f'B{i}', f) for i, parts in enumerate(CANVAS_FACTS, 1)
                   for b in canvas if int(b[0][1:]) in parts for f in b[6]
                   if single or (scope == 'S4') == any(word in f for word in ('汽车','整车','单车','新势力','分部转亏'))))
    node_facts = [(node[0], node[3], fact) for node in chain for fact in node[-1]]
    for scope in sorted({node[0] for node in chain}):
        partner = next((node for node in chain if node[0] == scope and node[1] == '上游'), None)
        if partner:
            node_facts.extend((scope, partner[3], f) for b in canvas if b[0] == 'B8' for f in b[6]
                              if single or (scope == 'S4') == any(word in f for word in ('汽车','整车','电池','单车')))
    fact_links('biz_model', 'code', ((scope, 'B2', f) for scope, facts in internal_chain_facts for f in facts))
    fact_links('value_chain', 'participant', node_facts)
    fact_links('entity', 'name', ((peer[0], peer[1], f) for peer in peers for f in peer[-1]))
    return out


# Seed these associations after the company has created its indicator definitions.
CAPITAL_METRIC_COMPANIES = {'002078.SZ', '01698.HK', '600900.SH', '601668.SH'}


def metric_statements(company, co, lit):
    keys = {
        ('01810.HK', 'E1', 'B3'): ('D004','D005','D006','D012','D015','D023'),
        ('01810.HK', 'E1', 'B4'): ('D008','D009','D010','D011'),
        ('01810.HK', 'S4', 'B3'): ('D016','D017'),
        ('01810.HK', 'S4', 'B4'): ('D014','D018'),
        ('01698.HK', 'B1', 'B3'): ('D003','D004','D005'),
        ('01698.HK', 'B1', 'B4'): ('D006','D040'),
    }
    values = [(scope, slot, '-'+code, '.'+code)
              for (ticker, scope, slot), codes in keys.items() if ticker == company for code in codes]
    out = []
    if values:
        rows = ', '.join('(' + ', '.join(map(lit, row)) + ')' for row in values)
        out.append(f"""INSERT INTO vi_lnk_biz_model_quant_basis (biz_model_id,metric_id)
SELECT x.id,m.id FROM (VALUES {rows}) v(scope,slot,canonical,legacy)
JOIN vi_business_base b ON b.company_id={co} AND b.code=v.scope
JOIN vi_biz_model_base x ON x.business_id=b.id AND x.code=v.slot
JOIN vi_company_base c ON c.id=b.company_id
JOIN vi_metric_base m ON m.company_id=b.company_id AND m.code IN (c.code||v.canonical,c.code||v.legacy)
ON CONFLICT DO NOTHING;""")
    if company in CAPITAL_METRIC_COMPANIES:
        out.append(f"""INSERT INTO vi_lnk_biz_model_quant_basis (biz_model_id,metric_id)
SELECT x.id,m.id FROM vi_biz_model_base x JOIN vi_metric_base m ON m.company_id=x.company_id
WHERE x.company_id={co} AND x.code='B5' AND m.name IN ('经营活动现金流量净额','资本开支')
ON CONFLICT DO NOTHING;""")
    return out


def moat_scope(company, co, code):
    scope = MOAT_SCOPES.get(company, {}).get(code)
    return f"(SELECT id FROM vi_business_base WHERE company_id={co} AND code='{scope}')" if scope else 'NULL'
