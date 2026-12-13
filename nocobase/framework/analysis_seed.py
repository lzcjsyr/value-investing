"""Analysis seed content and evidence routing for the five workbench companies."""
import re

from spec import CANVAS, GOVERNANCE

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

# 公司级「治理与资本配置」四项固定要素：股权治理、管理激励、资本配置、披露财务。
# 只记制度安排、历史兑现与隐患反证；已构成具体下行事件的另在风险分析立项，这里按编号引用、不重复展开。
# facts 是定性依据（vi_fact_base.title），metrics 是定量依据（vi_metric_base.code）。
GOVERNANCE_CONTENT = {
    '600900.SH': [
        dict(element='股权治理',
             title='三峡集团控股并增持，目标函数含政策与社会任务',
             analysis='控股股东三峡集团 2026 年 8 月累计增持 1.62 亿股、金额 44.99 亿元，超过计划下限。公司同时承担航运、防洪等社会功能，'
                      '属公共基础设施定位；少数股东损益与带息负债规模见依据指标。',
             counter='集团主导的资产注入、航运扩能等项目由关联方定价，中小股东缺少议价权；政策任务可能让公司承担额外开支。'
                     '关联交易或资产注入定价不利于中小股东的下行风险在风险分析 R7 立项。',
             facts=['控股股东增持'],
             metrics=['600900.SH-D009', '600900.SH-D018']),
        dict(element='管理激励',
             title='未见与股东回报挂钩的激励安排，管理层利益绑定待补录',
             analysis='现有底稿未记录管理层股权激励、持股或与股东回报挂钩的考核安排；控股股东以增持表达态度（事实：控股股东增持）。',
             counter='缺少可核验的激励与考核证据，无法判断管理层与中小股东利益是否对齐，这是本项的主要缺口。',
             facts=['控股股东增持'],
             metrics=[]),
        dict(element='资本配置',
             title='章程锁定七成派息，新增投资回报贴近管制上限',
             analysis='2026—2030 年每年现金分红不低于当年归母净利润的 70% 已写入公司章程，2021—2025 年实际派息率 70.6%、94.3%、73.7%、71.0%、70.9%。'
                      '经营现金流显著高于归母净利（2025 年折旧摊销 195.29 亿元、营运资本释放 12.11 亿元），资本开支主要投向扩机增容、抽蓄与航运扩能；'
                      '2026 年 7 月新发中期票据票面 2.05%/2.06%、超短期融资券 1.32%/1.34%，置换持续降费。',
             counter='抽蓄按两部制电价核定、资本金内部收益率 6.5%，葛洲坝航运扩能约 266 亿元、工期 91 个月，都是受管制的合理回报而非市场化超额回报；'
                     '对外投资以权益法为主，实际收到的分红约一半；折旧到期释放的利润不等于现金，仍需更新改造。'
                     '新增投资回报低于资本成本的下行风险在风险分析 R3 立项。',
             facts=['2026—2030 年分红承诺', '抽蓄与葛洲坝扩能', '扩机增容空间', '新发债务成本', '投资收益的作用', '2025 年现金流补充项',
                    '折旧政策', '所有者收益方法'],
             metrics=['600900.SH-D021', '600900.SH-D022', '600900.SH-D014', '600900.SH-D015', '600900.SH-D016', '600900.SH-D017',
                      '600900.SH-D018']),
        dict(element='披露财务',
             title='披露完整、口径可拆，但投资收益与非经常性收益影响利润可比性',
             analysis='财务报表与分电站经营数据披露完整，成本结构可拆（2024 年折旧约 38.6%、财务费用约 22.1%、规费约 7.2%），'
                      '各公司税率与减半期逐项披露；经营现金流与归母净利的差额可由折旧摊销、营运资本与减值解释。',
             counter='投资收益约占利润七分之一且以权益法为主，2025 年四季度有约 10 亿元非经常性收益；三峡机组折旧到期时间表按 18 年机器设备折旧年限推算，属估计值；'
                     '有效税率随减半期退出而上升。更新改造吞掉折旧释放现金的下行风险在风险分析 R6 立项。',
             facts=['2025 年现金流补充项', '投资收益的作用', '各公司税率与减半期', '三峡机组折旧到期时间表', '折旧政策', '成本结构与经营杠杆'],
             metrics=['600900.SH-D007', '600900.SH-D008', '600900.SH-D010', '600900.SH-D012', '600900.SH-D013', '600900.SH-D014']),
    ],
    '002078.SZ': [
        dict(element='股权治理',
             title='民营控股、项目按期投产，但第一大客户为关联方',
             analysis='民营控股，项目建设与投产执行稳定：2026 年颜店 14 万吨特种纸二期、70 万吨高档包装纸、60 万吨漂白化学浆先后投产。'
                      '2025 年前五大客户合计 21.87%，第一大客户 11.06% 为关联方，化学浆、化机浆主要卖给集团白卡纸业务。',
             counter='关联销售的定价与集团白卡纸业务的景气度直接相关，中小股东无法影响关联交易条款；现有底稿缺少对关联交易定价机制的独立核验。',
             facts=['第一大客户为关联方', '基地投产历程'],
             metrics=['002078.SZ-D001', '002078.SZ-D009']),
        dict(element='管理激励',
             title='2026 年限制性股票激励把管理层与扣非利润增长绑定',
             analysis='2026 年限制性股票激励计划以 2025 年扣非归母 31.92 亿元为基数，2026/2027/2028 年增长不低于 10%/20%/30%；'
                      '激励费用计入经常性损益，每月约 2000 多万元。',
             counter='考核门槛是"年化最低目标"，未与股东回报率或资本回报挂钩；扩张期可以靠新增产能做出扣非利润增长，而股东自由现金流仍近似为零；'
                     '激励费用计入经常性损益会压低可比利润。',
             facts=['股权激励考核', '经营现金流全部投入扩张'],
             metrics=['002078.SZ-D002', '002078.SZ-D015']),
        dict(element='资本配置',
             title='扩张期把经营现金流全部投进产能，派息率约四分之一',
             analysis='2019—2025 年累计经营现金流与累计资本开支基本相等，股东自由现金流近似为零。'
                      '2024—2026 年股东回报规划承诺每年现金分红不低于母公司可分配利润的 20%，实际派息率约四分之一，管理层称今明两年比例与每年两次的节奏不变。'
                      '资本开支指引约 50—60 亿元/年，南宁技改总投资不超过 50 亿元。',
             counter='带息负债一半以上是短期借款和一年内到期的长期借款（2025 年末约 55%），净负债与 EBITDA 之比在 2.5 倍上下，再融资依赖银行授信，'
                     '分红实际靠借款支付。扩张结束后是否提高派息率是本模型最大判断（J-PAYOUT），派息率未提高的下行风险在风险分析 R4 立项。',
             facts=['经营现金流全部投入扩张', '分红规划', '扩张结束后的现金用途', '资本开支指引', '南宁技改项目', '短期债务占比高'],
             metrics=['002078.SZ-D014', '002078.SZ-D015', '002078.SZ-D017', '002078.SZ-D018', '002078.SZ-D021', '002078.SZ-D022']),
        dict(element='披露财务',
             title='利润现金含量高、口径清楚，但税收优惠到期与销量披露口径影响可比性',
             analysis='经营现金流÷净利约 1.5—1.9 倍，会计口径清楚；分产品毛利率与销量按半年报披露；'
                      '有效税率随各基地税收优惠到期而上升（广西北海 2026 年起 15%、南宁 2029 年起 15%、老挝免利润税延至 2032 年）。',
             counter='多个税收优惠在 2026—2033 年陆续到期，有效税率上升会压低可比利润；半年报不披露产销量，销量口径依赖管理层交流；'
                     '造纸纳入碳考核后新增履约成本。',
             facts=['税收优惠到期时间表', '分产品毛利率（2026 年上半年）', '分产品销量（2026 年上半年）', '碳市场与产能审批'],
             metrics=['002078.SZ-D002', '002078.SZ-D007', '002078.SZ-D008', '002078.SZ-D014']),
    ],
    '601668.SH': [
        dict(element='股权治理',
             title='中建集团控股，上市以来第 8 次增持且无减持',
             analysis='中建集团 2026-07-20 公告 12 个月内增持 5—10 亿元并获增持专项贷款支持，截至 2026-09-02 持股 57.73%，上市以来第 8 次增持、无减持。',
             counter='央企目标函数兼顾稳增长与政策任务，与中小股东的回报诉求不完全一致；子公司层面的少数股东与永续债分走大量利润：'
                     '2025 年少数股东损益 144.9 亿元、占净利润 27.1%，少数股东权益 3,310 亿元，其中子公司永续债与可续期贷款约 608 亿元。'
                     '利润和回款未转为持续股东回报的下行风险在风险分析 R4 立项。',
             facts=['控股股东增持', '少数股东与永续债构成'],
             metrics=['601668.SH-D002', '601668.SH-D032', '601668.SH-D041']),
        dict(element='管理激励',
             title='未见与每股回报挂钩的激励安排，约束来自控股股东与市值管理',
             analysis='现有底稿未记录管理层股权激励或与每股回报挂钩的考核安排；控股股东增持与国资委推动市值管理是当前可核验的外部约束，'
                      '管理层对 2026 年度每股派息保持平稳的表述见分红政策事实。',
             counter='缺少可核验的激励与考核证据，无法判断管理层与中小股东利益是否对齐，这是本项的主要缺口。',
             facts=['控股股东增持', '分红政策'],
             metrics=['601668.SH-D027']),
        dict(element='资本配置',
             title='每股股息不降、派息率升至约 29%，可分配现金取决于回款与减值',
             analysis='每股现金分红 2021 年度以来缓慢上升，派息率从 2018 年约 18% 提高到 2025 年约 29%，上市以来累计分红约 1,040 亿元，'
                      '管理层称 2026 年度每股派息保持平稳。2025 年 PPP 投资回款 3,848 亿元、投资 3,386 亿元，收支比 113.6%；'
                      '化债台账内回收超 500 亿元，2026 年上半年清收政府逾期债权超 800 亿元。',
             counter='经营现金流只有归母净利的一到五成；投资活动净现金流出每年数百亿元，无形资产（主要是特许经营权）2020 年以来翻倍；'
                     '带息负债自 2018 年翻倍、资产负债率约 77%，接近国资委考核线；减值以风险房企与地产存货为主。'
                     '存量 PPP 回收周期拉长的下行风险在风险分析 R5 立项。',
             facts=['分红政策', 'PPP 存量', '化债回款', '经营现金流低于利润', '投资性现金流出', '融资成本与资产负债率', '减值构成', '2026 年减值指引'],
             metrics=['601668.SH-D016', '601668.SH-D017', '601668.SH-D020', '601668.SH-D027', '601668.SH-D028', '601668.SH-D037',
                      '601668.SH-D042']),
        dict(element='披露财务',
             title='口径清楚、分层披露完整，但应收、PPP 与地产存货的真实价值不透明',
             analysis='分业务毛利率、新签、减值构成与 PPP 存量按年报与公告披露，核心利润率可逐年核对；'
                      '少数股东与永续债的分层构成披露清楚（含母公司永续债 90 亿元）。',
             counter='应收账款＋合同资产 2023—2025 年增长约 70%，同期营业收入在下降；应收、PPP 与地产存货的真实价值不透明，减值是最大的估计误差；'
                     '少数股东与永续债多层分配使归母口径与合并口径差异大。',
             facts=['应收与合同资产增长', '减值构成', '少数股东与永续债构成', '核心利润率', '经营现金流低于利润'],
             metrics=['601668.SH-D016', '601668.SH-D017', '601668.SH-D018', '601668.SH-D019', '601668.SH-D032']),
    ],
    '01698.HK': [
        dict(element='股权治理',
             title='腾讯控股、不同投票权、开曼注册加协议控制',
             analysis='公司 2018 年 12 月在纽交所上市、2022 年 9 月以介绍方式在港交所交易，控股股东为腾讯控股，采用不同投票权架构并以协议控制境内运营实体。'
                      '监管层面：2021 年 7 月被责令解除独家音乐版权，2026 年 5 月收购喜马拉雅获附条件批准。',
             counter='不同投票权与协议控制结构下，中小股东对资本运作与关联交易缺少制衡；境内资金汇出受外汇管理与法定储备金限制，'
                     '截至 2025 年末未计入预扣税的未分派利润 172.47 亿元、未确认所得税负债 17.25 亿元；少数股东权益与损益见依据指标。',
             facts=['上市与资本运作历程', '解除独家版权', '反垄断附条件批准', '利润汇出的预提税与外汇限制'],
             metrics=['01698.HK-D018', '01698.HK-D023']),
        dict(element='管理激励',
             title='激励以股份结算为主，并购对价中含创始人保证股份',
             analysis='收购喜马拉雅的对价里包含以股份结算的创始人保证股份负债 3.24 亿元，另有少数股东卖出期权负债 4.48 亿元、投资应付款 4.10 亿元；'
                      '国际财务报告准则利润与经调整利润的差异主要来自股权激励、收购摊销与一次性收益。',
             counter='现有底稿未记录管理层股权激励的考核门槛与摊薄上限，无法判断激励是否与股东回报对齐；股份对价与期权负债会稀释中小股东。',
             facts=['交易对价与商誉'],
             metrics=['01698.HK-D007', '01698.HK-D008']),
        dict(element='资本配置',
             title='2026 年回购与分红加码，但靠境外发债衔接，回报政策尚未制度化',
             analysis='2025 年 3 月宣布 10 亿美元回购计划（2027 年 3 月到期），截至 2026-08-27 剩余约 5.44 亿美元；'
                      '2026 年 9 月发行 5 亿美元 5.050%（2031 年到期）与 5 亿美元 5.650%（2036 年到期）优先无抵押票据，净额约 9.92 亿美元，用于境外债务再融资和股份回购。'
                      '收购喜马拉雅总对价约 140 亿元，其中现金约 86 亿元；对外持有 Spotify、环球音乐、华纳音乐与 SM 娱乐等股权，'
                      '2025 年取得环球音乐约 2% 股权并确认视同处置收益 23.7 亿元。',
             counter='现金大部分在境内，而回购与分红在境外支付，需要境外融资衔接；没有正式的股东回报政策，历史股东回报率偏低；'
                     '喜马拉雅商誉约 92 亿元且不可税前扣除，回报尚未证明。利润和超额现金未按预期回到股东的下行风险在风险分析 R3 立项。',
             facts=['回购计划进展', '发行美元票据', '借款与对价、回购同期发生', '交易对价与商誉', '持股构成', '环球音乐股份实物分派'],
             metrics=['01698.HK-D013', '01698.HK-D014', '01698.HK-D015', '01698.HK-D031', '01698.HK-D034', '01698.HK-D035',
                      '01698.HK-D036', '01698.HK-D037']),
        dict(element='披露财务',
             title='轻资产、负营运资本，现金转化清晰，但 2026 年起停披季度经营指标',
             analysis='预收会员费与应付版权方构成负营运资本，经营现金流约等于经调整净利，资本开支很轻；'
                      '剔除商誉后经营性投入资本为负；授权期限与付费方式在 20-F 中披露（主要为 1—3 年非独家授权）。',
             counter='自 2026 年起停止披露季度在线音乐月活、付费用户和 ARPPU，只在年报披露年末付费用户总数；'
                     '2026 年起"订阅收入"改称"会员服务"并并入喜马拉雅长音频会员，与 2025 年及以前不完全可比。'
                     '停披之后内生增长难以按季跟踪，是估值跟踪上的实质缺口。',
             facts=['停披决定', '会员收入口径改变', '负营运资本释放现金', '剔除商誉后投入资本为负', '授权期限与付费方式'],
             metrics=['01698.HK-D008', '01698.HK-D009', '01698.HK-D010', '01698.HK-D011', '01698.HK-D028', '01698.HK-D029']),
    ],
    '01810.HK': [
        dict(element='股权治理',
             title='同股不同权、创始人主导，不派现金股息',
             analysis='2018 年 7 月在港交所上市并采用同股不同权架构，2025 年 3 月按每股 53.25 港元配售 8 亿股；公司不派现金股息，股东回报靠回购。'
                      '2026 年 6 月底在外约 257.09 亿股（A 类 44.44 亿股、B 类 213.42 亿股），9 月底在外约 257.53 亿股。',
             counter='同股不同权下资本配置高度依赖创始人个人判断，汽车、AI 与机器人同时投入；'
                     '9 月 B 类股因股权激励发股增加约 3,550 万股，抵消了部分回购。账面现金、投资和回购价值无法充分兑现的下行风险在风险分析 R5 立项。',
             facts=['上市与资本运作历程', '6 月末在外股份', '9 月末在外股份'],
             metrics=['01810.HK-D041', '01810.HK-D047', '01810.HK-D057']),
        dict(element='管理激励',
             title='股权激励规模可观，经调整净利润将其加回',
             analysis='以股份为基础的薪酬 2026 年上半年 23.21 亿元、二季度 9.10 亿元，2025 年汽车及 AI 分部股权激励 16 亿元；'
                      '上半年摊薄性受限制股份及购股权调整 7.03 亿股，经调整净利润加回了这部分费用。',
             counter='加回激励费用后经调整净利高于国际财务报告准则口径利润；现有底稿未记录激励的考核门槛与归属条件，无法判断是否与股东回报对齐；'
                     '持续发股会抵消回购对股本的缩减。',
             facts=['股权激励费用与摊薄', '9 月末在外股份'],
             metrics=['01810.HK-D021', '01810.HK-D022', '01810.HK-D046']),
        dict(element='资本配置',
             title='持续大额回购并注销，同时以配售和可换股债券融资',
             analysis='2025 年 3 月配售 8 亿股募资约 425 亿港元，同年回购约 1.5 亿股；2026 年 1 月首次公告不超过 25 亿港元的自动回购计划，'
                      '5 月 26 日采纳总额不超过 200 亿港元的新计划，2026 年 1 月 1 日至 8 月 13 日回购约 3.77 亿股 B 类股、约 116.66 亿港元，'
                      '截至 10 月 12 日约 4.10 亿股、125 亿港元。对外投资账面价值约 920 亿元，2026 年上半年按公允价值计入损益的变动 73.1 亿元。',
             counter='现金储备口径与资产负债表明细存在 81.7 亿元未说明差额；借款里有 2027 年到期的可换股债券（初始换股价 36.74 港元）；'
                     '合并产业基金中外部出资人份额形成投资者负债，2026 年 6 月末非流动部分 142.32 亿元；'
                     '印度税务与外汇调查导致约 35.36 亿元资金受限，案件仍在听证阶段。',
             facts=['2025 年配售与回购', '2026 年回购进展', '对外投资构成', '投资公允价值收益', '资本开支分部',
                    '现金类资产明细与口径差', '现金储备口径与可换股债券', '投资者负债', '资金冻结与案件进展'],
             metrics=['01810.HK-D024', '01810.HK-D025', '01810.HK-D026', '01810.HK-D050', '01810.HK-D052', '01810.HK-D053',
                      '01810.HK-D055']),
        dict(element='披露财务',
             title='分部与季度披露完整，但利润含大额投资公允价值收益与补贴',
             analysis='分业务毛利率、分部营业费用率与分部资本开支按季度披露；实际所得税率 2024—2025 年约 16%，'
                      '研发费用加计扣除使研发支出的实际抵税率高于法定税率。',
             counter='按公允价值计入损益之金融工具公允价值变动 2024 年 10.5、2025 年 133.1、2026 年上半年 73.1 亿元，经调整净利润剔除该部分；'
                     '其他收入以政府补贴为主，2026 年上半年 32.5 亿元；现金储备口径与报表明细的差额未说明；'
                     '2026 年上半年经营现金流明显低于利润（数值见依据指标）。',
             facts=['投资公允价值收益', '其他收入（补贴）', '实际税率', '现金类资产明细与口径差', '资本开支分部', '分部营业费用率（公司披露）'],
             metrics=['01810.HK-D021', '01810.HK-D024', '01810.HK-D045', '01810.HK-D046', '01810.HK-D052']),
    ],
}

for _company, _rows in GOVERNANCE_CONTENT.items():
    assert [r['element'] for r in _rows] == GOVERNANCE, f'{_company} 治理四项要素顺序需与 spec.GOVERNANCE 一致'

# 主估值层依据（vi_company_base.layer_reason）：原有结论保留，估计误差与跟踪难点在这里承接（原「可估值性」维度里
# 没有在别处覆盖的部分）。迁移与种子共用下面两条，路径 A（在线库迁移）与路径 B（空库重建）结果一致。
LAYER_REASON_BASE = {
    '01698.HK': '轻资产平台，资产价值说明不了价值；增长取决于超额回报能维持多久（J-GROW-N）与新增投入能赚多少（J-GROW-R），两者尚未定论，先以不增长的盈利能力价值作结论，增长只作参照。见 J-LAYER。',
}
LAYER_REASON_NOTES = {
    '600900.SH': '价值集中在盈利能力层：正常化盈利取决于长期电价（J-P）、来水与发电量（J-Q）与折旧退坡（J-DA），门槛回报率（J-R）直接决定盈利能力价值的折算；增长层要看抽水蓄能（M8）能否形成高于门槛的回报，目前仍待验证；年度利润随来水波动，单年数字参考价值有限。',
    '002078.SZ': '价值主要来自盈利能力层与增长层：纸价周期让单年利润波动大，正常化经营利润率（J-NORM）取哪一段周期最关键；增长层取决于新增产能的 RONIC 能否高于门槛、优势期能维持多久，扩张期资本开支（J-CAPEX）结束后能否兑现；销量（J-Q）与综合吨收入（J-P）是主要跟踪变量。',
    '601668.SH': '应收、PPP、地产存货的真实价值不透明（PB 0.37 倍的原因），减值是最大的估计误差（J-IMP）。',
    '01698.HK': '停止披露季度经营指标；增长路径区间很宽；价值对股东回报率极其敏感。',
    '01810.HK': 'AI 与自研芯片仍属待验证壁垒（M8），公司不披露汽车与 AI 的成本拆分（J-EV-SPLIT），缺少可验证的正常化盈利，这部分只能计入增长层或独立资产，估值区间因此很宽；分部估值把不确定性拆开，手机、AIoT 与互联网各自的正常化盈利与增长层假设是主要跟踪变量。',
}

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


def governance_statements(company, co, lit):
    """公司级治理与资本配置四项：按固定要素顺序写入，并挂接定性依据与定量依据。"""
    rows = GOVERNANCE_CONTENT[company]

    def relation(pairs, columns):
        values = ',\n'.join('(' + ', '.join(lit(x) for x in pair) + ')' for pair in pairs)
        return f'(VALUES\n{values}) AS v({columns})'

    out = [f"""INSERT INTO vi_governance_base (company_id,element,title,analysis,counter)
SELECT {co},v.* FROM {relation([(r['element'], r['title'], r['analysis'], r['counter']) for r in rows], 'element,title,analysis,counter')}
ON CONFLICT (company_id,element) DO NOTHING;"""]
    facts = sorted({(r['element'], f) for r in rows for f in r['facts']})
    if facts:
        out.append(f"""INSERT INTO vi_lnk_governance_qual_basis (governance_id,fact_id)
SELECT g.id,f.id FROM {relation(facts, 'element,title')}
JOIN vi_governance_base g ON g.company_id={co} AND g.element=v.element
JOIN vi_fact_base f ON f.company_id={co} AND f.title=v.title ON CONFLICT DO NOTHING;""")
    metrics = sorted({(r['element'], m) for r in rows for m in r['metrics']})
    if metrics:
        out.append(f"""INSERT INTO vi_lnk_governance_quant_basis (governance_id,metric_id)
SELECT g.id,m.id FROM {relation(metrics, 'element,code')}
JOIN vi_governance_base g ON g.company_id={co} AND g.element=v.element
JOIN vi_metric_base m ON m.company_id={co} AND m.code=v.code ON CONFLICT DO NOTHING;""")
    return out


def layer_reason_text(company):
    """主估值层依据的完整表述：原有结论在前，估计误差与跟踪难点在后。"""
    base, note = LAYER_REASON_BASE.get(company), LAYER_REASON_NOTES[company]
    appended = '估计误差与跟踪难点：' + note
    return f'{base}\n{appended}' if base else appended


def layer_reason_statement(company, co, lit):
    """主估值层依据：直接写成规范表述，重复执行得到同一结果，旧模型残影不会残留。"""
    return [f"UPDATE vi_company_base SET layer_reason = {lit(layer_reason_text(company))}\nWHERE id = {co};"]
