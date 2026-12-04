"""价值投资研究框架（vi_）：数据结构唯一定义。

一家公司 = 公司 + 商业模式（商业模式画布 9 项/产业链/竞争对手/竞争壁垒/风险分析/适配度）
          + 数据底稿（数：指标、数据、财务数据[季度三大报表]；话：定性事实；出处：数据来源）
          + 估值（Greenwald 三层：资产负债重估、调整后利润表、增长；假设依据）+ 研究维护（质量自检/待办/变更日志）。
所有表都带 company_id，同一套表、公式、页面可以同时研究多家公司。

字段类型：
  text 单行文本 · long 多行文本 · num 数值 · pct 比率（存小数，界面显示百分比）· int 整数 · year 年份
  date 日期 · ts 日期时间 · url 链接 · bool 是/否 · select 单选（options）
  m2o 多对一关联（存 <name>_id 外键） · m2m 多对多（关联表 vi_lnk_<table>_<name>）
金额单位约定：人民币亿元；股本：亿股；每股：元。行业专属的“业务量/单价”名称与单位写在公司表。
"""

PCT2 = {'step': '0.01'}   # 百分比显示两位小数
PCT1 = {'step': '0.1'}


def F(name, title, kind, desc='', **opt):
    return {'name': name, 'title': title, 'kind': kind, 'desc': desc, **opt}


def S(name, title, options, desc='', **opt):
    return F(name, title, 'select', desc, options=options, **opt)


def R(name, title, kind, target, desc='', **opt):
    return F(name, title, kind, desc, target=target, **opt)


COMPANY = R('company', '公司', 'm2o', 'company', '这条记录属于哪家公司')
# 商业模式画布（Osterwalder）9 项，按阅读顺序
CANVAS = ['客户细分', '价值主张', '渠道通路', '客户关系', '收入来源', '核心资源', '关键业务', '重要合作', '成本结构']

# 自动检查（论点与竞争壁垒共用）：从历史年度取指标，最近连续 N 年满足条件即“已触发”
CHECK_METRICS = ['业务量', '单价', '营业收入', '归母净利润', '派息率', '财务费用',
                 '业务量同比', '单价同比', '营业收入同比', '财务费用同比',
                 '毛利率', 'ROE', '经营现金流÷归母净利润', '资本开支÷经营现金流', '净负债', '净负债÷EBITDA']
CHECK_FIELDS = [
    S('check_metric', '自动检查·指标', CHECK_METRICS, '从历史年度取值；留空表示不做自动检查'),
    S('check_op', '自动检查·条件', ['<', '<=', '>', '>=']),
    F('check_threshold', '自动检查·阈值', 'num', '比率类填小数：-0.03 表示 -3%', p=4),
    F('check_years', '自动检查·连续年数', 'int', '最近连续几年都满足条件才算触发'),
]
CHECK_CALC = [
    F('check_latest_year', '最近年度', 'int'),
    F('check_latest_value', '最近值', 'num', p=4),
    F('check_result', '自动检查结果', 'text', '未设置 / 数据不足 / 未触发 / 已触发'),
]

TABLES = [
    # ------------------------------------------------------------------ 0 公司
    dict(code='company', title='公司', group='0 总览', title_field='name',
         role='研究的公司：股价取数、业务量口径与估值设置（截至日、股本、主估值层）。',
         desc='研究对象。业务量/单价的名称和单位用于历史年度与图表；资产价值口径和重建成本在「① 资产价值」维护，其余估值设置在「⑤ 股权价值」维护。',
         fields=[
             F('code', '证券代码', 'text', '如 600900.SH'),
             F('name', '公司名称', 'text'),
             F('exchange', '交易所', 'text'),
             F('industry', '行业', 'text'),
             F('currency', '记账币种', 'text', '金额统一为该币种亿元'),
             F('volume_label', '业务量名称', 'text', '收入驱动的“量”，如发电量、销量'),
             F('volume_unit', '业务量单位', 'text', '如 亿千瓦时'),
             F('price_label', '单价名称', 'text', '收入驱动的“价”，如综合电价'),
             F('price_unit', '单价单位', 'text', '如 元/千瓦时；业务量×单价应等于收入（亿元）'),
             R('price_metric', '股价指标', 'm2o', 'metric', '驾驶舱和估值结论读取的股价来自这个指标'),
             R('price_fx_metric', '股价汇率指标', 'm2o', 'metric',
               '股价币种与记账币种不同时填写（如港股、美股）：该指标的值＝1 单位股价币种折合多少记账币种；不填＝股价不换算'),
             R('macro_metrics', '订阅的宏观数据', 'm2m', 'metric',
               '除股价和折算汇率设置外，这家公司明确订阅的宏观数据；只能选宏观指标（所属公司为空）'),
             F('is_default', '驾驶舱默认展示', 'bool', '已不再使用：每家公司在自己的菜单下都有驾驶舱'),
             F('scope_breaks', '口径变化年份', 'text', '并表范围或披露口径变化的年份（如 2016、2023），历史年度里这些年与上一年不算同比'),
             F('pe_ttm', '市盈率TTM', 'num', '市场口径（A 股东方财富、港股百度股市通），由 tools/pe_pb.py 经 akshare 写入；驾驶舱顶部显示', p=2),
             F('pb', '市净率', 'num', '同上，市场口径的最新市净率', p=2),
             F('pe_pb_date', '市盈率/市净率日期', 'date', '上面两个数对应的交易日'),
             F('shares', '股本（亿股）', 'num', '估值用的普通股股数', p=4),
             F('as_of', '估值截至日', 'date', '资产负债重估取这一天的资产负债表；价值算到这一天，再按门槛滚到今天'),
             S('value_layer', '主估值层', ['资产价值', '盈利能力价值', '含增长价值'], '以哪一层作结论（每股价值、隐含回报）；另两层做交叉检验'),
             F('layer_reason', '主估值层依据', 'long', '为什么选这一层'),
             S('av_basis', '资产价值口径', ['调整后净资产', '重建成本', '不适用'],
               '第一层怎么估（全公司）：调整后净资产＝资产负债重估里经营资产与经营负债的重估合计；重建成本＝下面填的重建成本；不适用＝资产说明不了价值',
               default='调整后净资产'),
             F('repro_cost', '重建成本（亿元）', 'num', '资产价值口径为“重建成本”时用：今天重建同等竞争地位（全公司经营）要花多少', p=2),
             F('profile', '公司简介', 'long'),
             F('notes', '备注', 'long'),
         ],
         calc=[
             F('latest_price', '最新股价（元）', 'num', '股价指标最近一个有效观察值；填了汇率指标时已折成记账币种', p=2),
             F('latest_price_date', '最新股价日期', 'date'),
             F('latest_price_raw', '最新股价（原币）', 'num', '股价指标的原始值（未换算）', p=2),
             F('latest_fx', '折算汇率', 'num', '股价日或之前最近一个有效汇率；不需换算时为空', p=4),
             F('macro_used', '用到的宏观数据', 'long', '自动汇总：股价、折算汇率和订阅用到的宏观指标，括号里是用途'),
         ]),

    # ------------------------------------------------------------------ 1 商业模式分析
    # 阅读顺序：商业模式 → 产业链与五力 → 竞争对手 → 竞争壁垒 → 适配度 → 假设依据；数据底稿（数、话、出处、关注）是证据底座。
    # 每个观点只写一处：描述性的内容放商业模式、产业链、竞争对手、竞争壁垒；壁垒的持续性判断写在竞争壁垒；
    # 落到估值参数的放假设依据。其他地方按编号引用，不重复论证。
    dict(code='source', title='数据来源', group='2 数据底稿', title_field='title',
         role='所有数据和事实的出处。',
         desc='原始出处包括年报、公告、网页、数据库和 API。一个数据来源可支撑多条事实和逐期数据。',
         fields=[
             R('company', '公司', 'm2o', 'company', '留空表示通用来源（如方法论、宏观数据）'),
             F('code', '编号', 'text', '系统分配的永久编号，例如 01698.HK-S001 或 GLOBAL-S001'),
             S('classification', '分类', ['财报', '行情', '公司公告', '业绩交流', '监管文件', '行业资料', '外部研究'], '按资料用途选择一个分类'),
             F('title', '标题', 'text'),
             F('publisher', '发布方', 'text'),
             F('publish_date', '发布日期', 'date'),
             F('url', '链接', 'url'),
             S('verify_status', '核验状态', ['已读原文', '数值已核对', '待核验', '仅定位入口']),
             F('summary', '内容摘要', 'long'),
             F('notes', '备注', 'long', '可记录口径说明、数据局限、采集渠道或其他补充备注'),
         ]),

    dict(code='event', title='事项', group='2 数据底稿', title_field='name',
         role='一件事一行（并购、监管变化、竞争格局、资本运作等），短名称加简介；具体的可核验侧面是挂在它下面的定性事实。',
         desc='名称用短名词短语，不带数字；简介三五句讲清来龙去脉、关键条款和现状。每个侧面（日期、来源、核验状态各自独立）记在定性事实里，'
              '上层判断引用侧面；零散的一次性事实可以不挂事项。',
         fields=[
             COMPANY,
             F('name', '事项', 'text', '短名称，不带数字，如“喜马拉雅收购”'),
             S('status', '跟踪状态', ['跟踪中', '已结束']),
             F('occurred_at', '发生时间', 'text', '发生或持续的时间，如 2026、2018—2025'),
             F('summary', '简介', 'long', '三五句讲清来龙去脉、关键条款和现状；细节看下面的各个侧面'),
         ],
         calc=[
             F('fact_count', '侧面数', 'int', '挂在这个事项下的定性事实条数'),
             F('latest_as_of', '最近日期', 'date', '各侧面截至日期的最大值'),
         ]),

    dict(code='fact', title='定性事实', group='2 数据底稿', title_field='title',
         role='数字以外、会改变判断的事实：制度监管、合作授权、并购与资本运作、人事、诉讼、管理层表态、竞争对手动作，以及外部观点与估值参照。',
         desc='一条可核验的定性事实，通常是某个事项的一个侧面。按期重复的数字不放这里：它们在「指标／数据」里，'
              '上层判断用“依据指标”引用；一次性的数字（并购对价、回购额度）可以写进事实。',
         fields=[
             COMPANY,
             R('event', '所属事项', 'm2o', 'event', '这条事实是哪个事项的一个侧面；零散的一次性事实可以留空'),
             F('title', '侧面', 'text', '短名称，说明是事项的哪个侧面，如“交易对价与商誉”'),
             S('category', '类别', ['宏观', '经营', '财务', '治理与监管']),
             F('statement', '陈述', 'long', '写清这个侧面发生了什么、关键数字与出处'),
             F('occurred_at', '发生时间', 'text', '支持精确日期（2026-05-18）、季度/半年/年（2026Q3、2025H1、2025）或跨年区间（2018—2025）'),
             S('verify_status', '核验状态', ['已核验', '待核验', '建议值待核验']),
             R('source', '数据来源', 'm2o', 'source'),
             F('notes', '备注', 'long'),
         ]),

    dict(code='business', title='业务分部', group='1 商业模式', title_field='name',
         role='商业模式和估值共用的业务身份：一块能单独定价的业务一行。',
         desc='以公司披露的经营分部为准（有自己的客户、资本和费用）；共用用户、内容或费用的收入来源不拆成业务。'
              '估值上它是第二、三层的估值单元（一块业务一张调整后利润表）；口径开关在这里定。第一层资产价值按全公司估，不分业务。',
         fields=[COMPANY, F('code', '业务编号', 'text'), F('name', '业务名称', 'text'),
                 F('boundary', '业务边界', 'long'), F('asset_boundary', '经营资产与投入边界', 'long'), F('sort', '排序', 'int'),
                 S('capital_basis', '口径', ['企业', '股权'],
                   '企业＝利息前利润，有息负债在资产负债桥里扣；股权＝利息后利润，有息负债在资产负债重估里归为经营负债（银行、保险、地产开发等借钱就是生意本身）',
                   default='企业'),
                 F('research_market', '竞争市场', 'text', '填写后纳入商业模式和产业链与五力的业务切换')]),

    dict(code='biz_model', title='商业模式拆解', group='1 商业模式', title_field='title',
         role='用商业模式画布 9 项讲清公司怎么赚钱。',
         desc='商业模式画布 9 项，每块业务一项一行（B1—B9 按画布顺序）；所属业务留空表示集团整体或共性，不表示自动继承。投资者关心的内容放进画布：盈利公式的收入一侧、收入结构、单价、增长与周期写在“收入来源”；'
              '盈利公式的成本一侧、成本构成、单位利润、资本需求与现金循环写在“成本结构”。写事实与机制，并关联原始证据。',
         fields=[
             COMPANY,
             R('business', '所属业务', 'm2o', 'business', '留空＝集团整体或共性；业务与本记录必须属于同一公司'),
             F('code', '编号', 'text', 'B1—B9，按画布顺序；在公司和所属业务内唯一'),
             S('element', '要素', CANVAS,
               '客户细分：卖给谁｜价值主张：为什么买｜渠道通路：怎么触达和交付｜客户关系：怎么留住、合同与结算方式｜收入来源：收入公式（量×价）、结构、单价、增长与周期｜'
               '核心资源：不可或缺的资产与能力｜关键业务：公司自己做的事｜重要合作：控股股东、供应商、伙伴｜成本结构：成本构成、经营杠杆、单位利润、资本需求与现金循环'),
             F('title', '要点', 'text'),
             F('content', '说明', 'long'),
             F('trend', '变化与风险', 'long'),
             R('facts', '依据事实', 'm2m', 'fact'),
             R('basis_metrics', '依据指标', 'm2m', 'metric', '支撑这条判断的数（指标）；趋势和逐期数据在指标详情里看'),
         ]),

    dict(code='value_chain', title='产业链与五力', group='1 商业模式', title_field='participant',
         role='产业链上下游各方对公司的议价力强弱。',
         desc='上下游各环节是谁、拿走多少利润、对公司的议价力强弱；每行同时标注属于波特五力中的哪一种力量。同业、替代品、潜在进入者这几行只评估力量强弱，具体对手的规模与打法写在竞争对手表，并在“相关对手”里关联。',
         fields=[
             COMPANY,
             R('business', '所属业务', 'm2o', 'business'),
             F('code', '编号', 'text', 'V1 固定是本公司环节，其余各方从 V2 起编'),
             S('position', '环节', ['上游供给', '本公司环节', '下游客户', '渠道与流量', '互补方', '监管'],
               '只填写产业链或生态位置；纯竞争角色可留空，由五力归类表示'),
             F('participant', '参与者', 'text'),
             F('role', '提供或购买什么', 'long'),
             S('force', '五力归类', ['供应商议价能力', '买方议价能力', '新进入者威胁', '替代品威胁', '行业内竞争', '不适用']),
             S('power', '力量强弱', ['强', '中', '弱']),
             S('effect', '对公司', ['有利', '中性', '不利']),
             S('trend', '趋势', ['增强', '稳定', '减弱']),
             F('profit_share', '利润池或成本占比', 'text', '如 版权成本约占收入 45%—55%'),
             F('analysis', '分析', 'long'),
             F('counter', '反面证据', 'long'),
             R('facts', '依据事实', 'm2m', 'fact'),
             R('basis_metrics', '依据指标', 'm2m', 'metric', '支撑这条判断的数（指标）；趋势和逐期数据在指标详情里看'),
             R('competitors', '相关对手', 'm2m', 'competitor'),
         ]),

    dict(code='competitor', title='竞争对手', group='1 商业模式', title_field='name',
         role='具体竞争对手的规模、打法和威胁。',
         desc='直接对手、替代品、潜在进入者与海外对标。关键数字写明截至日期；第三方估算在来源里注明。',
         fields=[
             COMPANY,
             R('business', '所属业务', 'm2o', 'business'),
             F('name', '对手', 'text'),
             F('ticker', '证券代码', 'text', '未上市留空'),
             S('relation', '关系', ['直接竞争', '同业对标', '替代品', '潜在进入者', '海外对标', '上游', '下游与渠道'],
               '同业对标＝同行业、不直接抢客户的对照公司（如不同流域的水电）'),
             F('segment', '竞争领域', 'text'),
             F('scale_label', '规模指标', 'text', '如 月活'),
             F('scale_value', '规模数值', 'num', p=2),
             F('scale_unit', '规模单位', 'text'),
             F('paying_rate', '付费率或渗透率', 'pct', ui=PCT1),
             F('price_point', '价格', 'text', '如 会员 8 元/月'),
             F('gross_margin', '毛利率', 'pct', ui=PCT1),
             F('growth', '收入或用户增速', 'pct', ui=PCT1),
             F('as_of', '截至', 'date'),
             F('strategy', '打法', 'long'),
             F('vs_us', '相对本公司的强项与弱项', 'long'),
             S('threat', '威胁程度', ['高', '中', '低']),
             S('trend', '势头', ['上升', '稳定', '下降']),
             R('source', '数据来源', 'm2o', 'source'),
             R('facts', '依据事实', 'm2m', 'fact'),
         ]),

    dict(code='moat', title='竞争壁垒', group='1 商业模式', title_field='title',
         role='公司有哪些护城河，各靠什么机制成立。',
         desc='每一项候选壁垒：机制、财务体现、证据、反证、复制难度；看起来像壁垒其实不是的（伪壁垒）也要列出。在本表判断壁垒能否持续，记录检验条件；能量化时可设年度自动检查。',
         fields=[
             COMPANY,
             F('code', '编号', 'text', '如 M1'),
             F('title', '壁垒', 'text'),
             S('moat_type', '类型', ['成本优势', '品牌与定价权', '转换成本', '网络效应', '规模经济', '牌照与资源', '工艺与组织',
                                    '数据与算法', '生态与渠道']),
             S('verdict', '判定', ['真实壁垒', '局部优势', '伪壁垒', '待验证']),
             S('strength', '强度', ['强', '中', '弱', '无']),
             S('trend', '趋势', ['增强', '稳定', '削弱']),
             F('mechanism', '机制', 'long', '为什么能带来超额回报'),
             F('financial_link', '财务体现', 'long', '体现在哪个指标：更高 ROIC 或毛利率、更高留存、更低获客成本、更稳定的现金流'),
             F('evidence', '证据', 'long'),
             F('counter', '反证', 'long'),
             F('replication', '复制难度', 'long', '竞争者复制需要多少时间、资本、组织能力和客户验证'),
             F('threats', '削弱因素', 'long', '新技术、监管、竞争者行为'),
             F('review_conditions', '检验条件', 'long', '下一步要核对的证据及改变壁垒判定的条件'),
             *CHECK_FIELDS,
             R('facts', '依据事实', 'm2m', 'fact'),
             R('basis_metrics', '依据指标', 'm2m', 'metric', '支撑这条判断的数（指标）；趋势和逐期数据在指标详情里看'),
         ],
         calc=CHECK_CALC),

    dict(code='risk', title='风险分析', group='1 商业模式', title_field='title',
         role='可能让这笔投资亏钱的事件。',
         desc='会让这笔投资亏钱的不利事件：传导路径、可能性×冲击（自动定级）、量化影响、缓冲因素、在估值里怎么处理、预警信号与触发后应对。'
              '落到参数的关联假设依据，盯哪些数关联预警指标。',
         fields=[
             COMPANY,
             F('code', '编号', 'text', '如 R1'),
             F('title', '风险', 'text', '写成会发生的不利事件，如“连续枯水：年发电量两年以上低于 2,700 亿千瓦时”'),
             S('category', '类别', ['行业与竞争', '技术与替代', '经营与执行', '财务与资产质量', '政策与监管', '治理与资本配置', '宏观与环境', '估值与市场']),
             F('mechanism', '传导路径', 'long', '从事件到收入、利润、现金、估值的路径'),
             S('probability', '可能性', ['高', '中', '低'], '未来三年内发生的可能性'),
             S('impact', '冲击', ['高', '中', '低'], '发生后对每股价值的冲击：高＝超过 20%，中＝5%—20%，低＝5% 以内'),
             S('horizon', '时间窗口', ['1 年内', '1—3 年', '3 年以上']),
             S('trend', '趋势', ['上升', '稳定', '下降']),
             F('impact_estimate', '影响测算', 'long', '能量化的写数：对利润、现金或每股价值的影响'),
             F('mitigants', '缓冲因素', 'long', '什么能限制损失'),
             S('treatment', '估值处理', ['已计入估值输入', '体现在主估值层或门槛', '未计入估值'],
               '这项风险在估值里怎么体现；未计入的要在影响测算里说明为什么'),
             F('early_warning', '预警信号', 'long', '看什么、到什么程度算预警；能用数据看的，把指标关联到“预警指标”；没有指标的定性事项写成“持续跟踪：…”'),
             F('response', '触发后应对', 'long', '复核哪个风险判断或假设依据、要不要改参数（研究预警，不是交易指令）'),
             S('status', '状态', ['监控中', '已部分发生', '已发生', '已缓解', '已解除']),
             R('judgments', '估值对应的假设依据', 'm2m', 'judgment'),
             R('metrics', '预警指标', 'm2m', 'metric', '持续观察哪些事实指标以预警风险'),
             R('facts', '依据事实', 'm2m', 'fact'),
         ],
         calc=[
             S('level', '风险等级', ['重大', '重要', '一般'], '可能性×冲击（高 3、中 2、低 1）：乘积 6—9 重大，3—4 重要，1—2 一般'),
         ]),

    dict(code='fit_score', title='价投适配度', group='1 商业模式', title_field='dimension',
         role='按八个维度打分，看公司适不适合价值投资。',
         desc='长坡、厚雪、慢变、护城河、再投资、财务质量、治理配置、可估值性，各 0—5 分。总分 32—40 适合复利框架，22—31 合适，21 以下通常不符合价值投资标准。',
         fields=[
             COMPANY,
             S('dimension', '维度', ['长坡', '厚雪', '慢变', '护城河', '再投资', '财务质量', '治理配置', '可估值性']),
             F('score', '评分（0—5）', 'int'),
             F('rationale', '理由与证据', 'long'),
             F('counter', '反证', 'long'),
             F('sort', '排序', 'int'),
         ]),

    dict(code='judgment', title='假设依据', group='3 估值', title_field='title',
         role='每个估值参数为什么这样设。',
         desc='事实 → 判断 → 参数：解释证据如何影响估值参数、何时调整，以及什么情况下维持原假设。',
         fields=[
             COMPANY,
             F('code', '编号', 'text', '如 J-Q'),
             F('title', '判断主题', 'text'),
             F('fact_layer', '事实层', 'long', '需要观察到什么事实'),
             F('judgment', '判断', 'long'),
             F('transmission', '数学传导', 'long', '参数变化如何传到利润、现金和估值'),
             F('parameter', '影响参数', 'text'),
             F('change_threshold', '修改门槛', 'long'),
             F('no_change_condition', '不改模型的情况', 'long'),
             F('counter_evidence', '反证或替代解释', 'long'),
             S('status', '状态', ['研究规则', '已形成建议', '已采纳', '已否决']),
             R('facts', '依据事实', 'm2m', 'fact'),
             R('basis_metrics', '依据指标', 'm2m', 'metric', '支撑这条判断的数（指标）；趋势和逐期数据在指标详情里看'),
             R('moats', '依据壁垒', 'm2m', 'moat', '经营优势支撑估值假设时，关联对应壁垒'),
             R('metrics', '跟踪指标', 'm2m', 'metric', '验证这条假设要持续观察哪些事实指标'),
         ]),


    # ------------------------------------------------------------------ 2 数据
    dict(code='fin_stmt', title='财务报表', group='2 数据底稿', title_field='period',
         role='公司的季度三大报表原值。',
         desc='季度完整三大报表（资产负债表、利润表、现金流量表），一行＝公司×报表×报告期×科目，金额为报表原值折亿元。'
              '合并报表科目以这里为准，由 tools/fin_stmt.py 取数检验后入库，不手录'
              '（A 股用新浪财报，小米用东方财富，均经 akshare；腾讯音乐用 SEC 文件及公司业绩公告）。'
              '空白科目＝该期未披露。资产负债表是时点余额；利润表/现金流量表是年初至报告期末的累计数。',
         fields=[
            COMPANY,
            F('period', '报告期', 'text', '如 2025Q3；Q4 即年报口径'),
            F('period_end', '期末日期', 'date'),
            S('stmt', '报表', ['资产负债表', '利润表', '现金流量表']),
            F('item', '科目', 'text', '规范化后的报表科目名，用于跨期串联'),
            F('seq', '行次', 'int', '科目在报表内的顺序'),
            F('amount', '数值', 'num', '一般金额按亿元，每股数据按元/股', p=4),
            F('currency', '列报币种', 'text', 'ISO 币种代码，如 CNY、USD、HKD'),
            F('unit', '单位', 'text', '数值实际使用的单位，如 亿元、元/股；空表示待核对'),
            F('notes', '备注', 'long', '重点记录科目名称变更、措辞归并（如原报英文科目名）或分类调整等情况'),
         ]),
    dict(code='metric', title='指标', group='2 数据底稿', title_field='name',
         role='一家公司要看的每一个数（经营、财务、行情与环境），一个指标一行：从哪来、最新值、是否到期。',
         desc='每期的数在「数据」里，口径记在每期数据上。来源方式：自动采集、公司披露／年报／手工整理（在「数据」里录）、'
              '报表计算（按报表公式从三大报表实时算，不另存）。所属公司为空的是宏观数据。',
         fields=[
             F('code', '指标代码', 'text', '稳定的英文代码，如 600900.SH.PRICE'),
             F('name', '指标名称', 'text'),
             F('unit', '单位', 'text', '利率类直接存百分数值，如 1.65 表示 1.65%'),
             S('category', '类别', ['宏观', '经营', '财务'], '宏观包括行情、汇率和利率等；业务驱动选经营（合同额、合约销售额仍是业务）；收入/利润/现金及分部财务选财务。'),
             S('source_kind', '来源方式', ['自动采集', '公司披露', '年报', '手工整理', '报表计算'], '报表计算＝按“报表公式”从三大报表实时算出，不在「数据」里存数', default='自动采集'),
             S('display_basis', '展示口径', ['时点', '单季', '半年累计', '前三季度累计', '全年', '年初至今累计', '滚动四季度'], '最新值与趋势按这个口径取；每期数据自己的口径记在「数据」上。逐期数据的时点或时期类型须与展示口径一致', default='时点'),
             F('formula', '报表公式', 'text', '报表计算的指标填：科目相加减，如“应收账款 + 合同资产”；比率用“÷”，如“（营业收入 − 营业成本）÷ 营业收入”（结果为 %）。科目名与三大报表一致'),
             R('company', '所属公司', 'm2o', 'company', '留空＝宏观数据：不属于任何公司，各公司按需使用'),
             F('source_name', '取数说明', 'text', '指标的取数渠道、口径或脚本说明；每期具体文档出处挂在逐期数据的「数据来源」上'),
             F('frequency', '频率', 'text'),
             F('valid_min', '合理下限', 'num', '超出范围的观察标记为无效，不参与计算', p=4),
             F('valid_max', '合理上限', 'num', p=4),
             F('notes', '说明', 'long', '指标口径、计算逻辑或变更说明。财务指标不直接引用 vi_fin_stmt_base（按期展开且复合比率无单行），而是通过本表 formula 定义指标名片，新财报入库后自动重算，供商业模式、壁垒、假设等上层统一引用'),
         ],
         calc=[
             F('obs_count', '数据条数', 'int', '存的数加上报表算出的数，各口径合计'),
             F('latest_value', '最新值', 'num', '按展示口径取最新一期', p=4),
             F('latest_period', '最新统计时间', 'text'),
             F('latest_date', '最新对应日期', 'date'),
             F('trend', '趋势', 'long', '按展示口径最近 12 期的值（JSON：[[统计时间, 数值], …]，按时间先后），表格里画成小折线'),
             S('state', '状态', ['未记录', '待更新', '已更新'], '按频率推算：过了应更新日期还没有新数即“待更新”；不判断好坏'),
             F('next_due', '下次应更新', 'date'),
             F('scope', '归属', 'text', '宏观（所属公司为空）或公司'),
             F('used_by', '使用公司', 'long', '哪些公司用到这个指标、做什么用（自有、股价、汇率折算、订阅）'),
             F('used_by_codes', '使用公司代码', 'text', '筛选用：如 ,600900.SH,002078.SZ,'),
         ]),

    dict(code='observation', title='数据', group='2 数据底稿', title_field='obs_date',
         role='每个指标每一期的数：统计时间、口径、数值、同比、数据来源和说明。',
         desc='一行＝某个指标在某一期、某个口径下的一个数：自动采集的按天（股价、利率、水位），公司披露的按期（发电量、销量、新签合同额）。'
              '同一指标、同一口径、同一日期多次采集时取最后一次为“当前版本”；超出合理范围的为无效。报表计算的指标不在这里存数。'
              '出处只记一处：公司披露和历史补数关联“数据来源”，自动采集关联“原始采集记录”（只做解析与范围校验，不是财务核验）。',
         fields=[
             R('metric', '指标', 'm2o', 'metric'),
             F('obs_date', '对应日期', 'date', '精确到日：时期指标填这段时期的最后一天（2026Q2 → 2026-06-30）；时点指标填观察当天（股价、水位为交易日，期末余额为期末日）'),
             F('period', '统计时间', 'text', '时期指标写这段时期：2026Q2（第二季度）、2026H1（上半年）、2025（全年）、2026M07（7 月）；'
               '时点指标写时点所在的报告期：2026Q2＝二季度末、2026M07＝7 月末；日度数据可留空，以对应日期为准'),
             S('basis', '口径', ['时点', '单季', '半年累计', '前三季度累计', '全年', '年初至今累计', '滚动四季度'],
               '这一期数值覆盖的范围。时点指标只能用“时点”（某一天的值或期末余额）；时期指标用其余几种：单季、半年累计、前三季度累计、全年、'
               '年初至今累计（月度简报用）、滚动四季度（最近四个季度合计）', default='时点'),
             F('value', '数值', 'num', p=4),
             F('summary', '说明', 'long', '可记录单期数据的口径、来源细节或补充备注'),
             R('doc', '数据来源', 'm2o', 'source', '公司披露和历史补数关联数据来源'),
             R('raw_capture', '原始采集记录', 'm2o', 'raw_capture', '自动采集写入的观察会关联原始响应（采集时间见原始采集记录）'),
         ],
         calc=[
             F('unit', '单位', 'text', '指标的单位'),
             F('source_kind', '来源方式', 'text', '指标的来源方式'),
             F('is_current', '当前版本', 'bool', '同指标同日期最后一次采集'),
             F('is_valid', '有效', 'bool', '有数值且在指标合理范围内'),
         ]),

    # ------------------------------------------------------------------ 3 估值
    # ---------------------------------------------------- Greenwald 三层估值（2026-11-11，先用于腾讯音乐）
    # 输入表：资产负债重估（第一层＋资产负债桥，全公司口径）、调整后利润表与增长（第二、三层，按业务）；口径开关在业务分部（capital_basis）
    dict(code='bs_item', title='资产负债重估', group='3 估值', title_field='name',
         role='资产负债表逐科目归类与重估（全公司口径）：经营资产与经营负债＝经营资本（第一层），其余＝资产负债桥（独立资产与调整）。',
         desc='一行一个报表科目或一项报表外研究调整，不分业务（负债往往是全公司共用的）。重估＝账面×(1−折价)＋调整额；资产计正，负债与索取权计负。'
              '报表科目行的账面合计＝归母股东权益（G01）。',
         fields=[
             COMPANY,
             S('category', '类别', ['经营资产', '经营负债', '现金与投资', '参照估值', '有息负债', '其他索取权'],
               '经营资产、经营负债进第一层的经营资本；现金与投资、参照估值（不自己建模、按市价交易价账面计的业务或资产）、有息负债、其他索取权进资产负债桥。'
               '经营资产、现金与投资、参照估值计正，其余计负；股权口径的公司把有息负债归为经营负债'),
             F('line_item', '报表科目', 'text', '与「财务报表」资产负债表的科目名完全一致；留空＝报表外的研究项目'),
             F('name', '项目', 'text', '显示名称；留空＝报表科目'),
             F('haircut', '折价', 'pct', '对账面打的折扣：对外投资的持有折价与处置税费；商誉不计入资产价值填 100%', ui=PCT1),
             F('adjustment', '调整额（亿元）', 'num', '在“账面×(1−折价)”之上加减，与本行方向一致（负债行填正数＝负债更多）；研究项目的金额填这里', p=2),
             F('basis', '依据', 'long', '为什么这样归类、调整；金额推导写清'),
             F('sort', '排序', 'int'),
             R('judgments', '假设依据', 'm2m', 'judgment', '折价或调整额不为零时必须关联'),
         ],
         calc=[
             F('as_of', '截至日', 'date', '公司的估值截至日'),
             F('book', '账面金额（亿元）', 'num', '报表科目在截至日的金额；研究项目为 0；科目名在报表里找不到时为空', p=2),
             F('revalued', '重估金额（亿元）', 'num', '账面×(1−折价)＋调整额', p=2),
             F('book_signed', '账面计入值（亿元）', 'num', '带正负号', p=2),
             F('value_signed', '重估计入值（亿元）', 'num', '带正负号', p=2),
             F('role', '用途', 'text', '经营资本（经营资产、经营负债）或资产负债桥'),
         ]),

    dict(code='epv', title='调整后利润表', group='3 估值', title_field='name',
         role='第二层：每块业务一张调整后利润表，一行一个项目，从报表利润一路算到可持续现金收益 E。',
         desc='收入 − 成本费用 ＝ 报表经营利润；± 税前调整 ＝ 调整后经营利润；− 所得税 ＝ 税后经营利润；± 税后调整（折旧摊销、维持性资本开支）；'
              '− 少数股东 ＝ E；盈利能力价值＝E÷门槛。每行的报表公式给出历年数，正常化值按取值方式算。',
         fields=[
             COMPANY,
             R('business', '业务', 'm2o', 'business'),
             F('sort', '排序', 'int'),
             F('name', '项目', 'text'),
             S('section', '段落', ['收入', '成本费用', '税前调整', '所得税', '税后调整', '少数股东', '不计入'],
               '收入相加、成本费用相减得报表经营利润；税前调整、税后调整按方向加减；所得税、少数股东按比率；不计入＝只作对照（如利息收入、投资收益，它们在资产负债桥里单独计价）'),
             S('direction', '方向', ['加', '减'], '税前调整、税后调整用：加回还是扣除'),
             F('formula', '报表公式', 'text', '历年数从「财务报表」按公式算：科目相加减，如“营运支出”“购建固定资产 + 购建无形资产及其他资产”；'
               '同名科目在多张报表时写“现金流量表：科目”。留空＝没有历史数（研究调整）'),
             S('method', '取值方式', ['金额', '占收入比例', '最新年度', '滚动四季度', '历史平均', '历史平均占收入', '比率'],
               '正常化值怎么取：金额＝填数（亿元）；占收入比例＝比例×正常化收入；最新年度、滚动四季度＝报表公式的最近一年或最近四个季度；'
               '历史平均＝起止年份的平均金额；历史平均占收入＝起止年份占收入比例的平均×正常化收入（周期业务的正常化）；比率＝所得税、少数股东的比率'),
             F('value', '数值', 'num', '金额（亿元）或比例、比率（小数）', p=4),
             F('from_year', '起始年', 'year', '历史平均用'),
             F('to_year', '结束年', 'year', '历史平均用'),
             F('note', '说明', 'long'),
             R('judgments', '假设依据', 'm2m', 'judgment', '参与计算的行至少关联一条'),
         ],
         calc=[
             F('history', '历年数', 'long', 'JSON：[[年份, 金额], …]，全年口径；最后一项是最近四个季度（如 2026Q2）'),
             F('normalized', '正常化值（亿元）', 'num', '所得税、少数股东为按比率算出的金额', p=2),
             F('ratio', '占正常化收入', 'pct', ui=PCT1),
         ]),

    dict(code='growth', title='增长', group='3 估值', title_field='note',
         role='第三层输入：每块业务一行，增长与新增投资回报。',
         desc='优势年限内每年增长 g、再投入 g÷新增投资回报率 的收益，之后增长不再创造价值；新增投资回报率等于门槛时增长一分不值。'
              '不填或增长率为 0＝含增长价值等于盈利能力价值。',
         fields=[
             COMPANY,
             R('business', '业务', 'm2o', 'business'),
             F('growth', '增长率', 'pct', '优势期内每年的增长', ui=PCT2),
             F('ronic', '新增投资回报率', 'pct', '为增长新投入资本的税后回报；增长率不为 0 时必填', ui=PCT1),
             F('adv_years', '优势年限', 'int', '超额回报还能持续几年，之后增长不再创造价值；留空＝永续（要求增长率低于门槛）'),
             F('note', '说明', 'long'),
             F('revenue_plan', '分项收入预测', 'long', '各收入行的两段增速与集团预测参数（JSON）'),
             R('judgments', '假设依据', 'm2m', 'judgment', '每行至少关联一条'),
         ]),

    # ------------------------------------------------------------------ 4 研究维护
    dict(code='issue', title='待办清单', group='4 研究维护', title_field='title',
         role='做完即关的研究与工程待办：数据源、核验、模型缺口、待定的策略选择；不放对公司的判断。',
         desc='人工维护、做完即关的待办：数据源待接通、数值待核验、模型缺口、来源待核对，以及等你拍板的策略选择（如安全边际取哪一档）。'
              '壁垒的检验条件写在竞争壁垒，模型修改门槛写在假设依据；'
              '持续盯的数据在假设依据的「跟踪指标」和风险分析的「预警指标」，数据能自动判断的在“质量自检”。',
         fields=[
             COMPANY,
             F('code', '编号', 'text'),
             F('title', '待办', 'text', '写成要做的一件事或要补的一个缺口，不写成对公司的判断'),
             S('severity', '级别', ['关键', '一般', '策略', '数据源'], '关键＝影响估值结论；一般＝影响局部数字；策略＝等你拍板的交易纪律；数据源＝待接通或待补齐的数据'),
             F('impact', '影响范围', 'text'),
             F('done_condition', '完成条件', 'long'),
             S('status', '状态', ['待处理', '处理中', '已解决', '不处理']),
             F('progress', '进展', 'long'),
         ]),

    dict(code='change_log', title='变更日志', group='4 研究维护', title_field='title',
         role='每次改假设或数据的记录。',
         desc='每次修改假设或数据：旧值、新值、理由、依据、验证。',
         fields=[
             COMPANY,
             F('change_date', '日期', 'date'),
             F('title', '变更', 'text'),
             F('target', '对象', 'text'),
             F('old_value', '旧值', 'long'),
             F('new_value', '新值', 'long'),
             F('reason', '理由', 'long'),
             F('basis', '依据', 'long'),
             F('verification', '验证', 'long'),
         ]),

    # ------------------------------------------------------------------ 5 后台
    dict(code='setting', title='统一设置', group='0 总览', title_field='name',
         role='全部公司共用的研究参数（只有一行）。',
         desc='投资回报率要求（门槛）对五家公司一视同仁：三层估值、统一估值引擎、股息贴现都用它资本化收益、判断隐含回报够不够、算最高买入价。'
              '各公司不再单独设门槛。',
         fields=[
             F('name', '设置', 'text', '固定为“全局”'),
             F('hurdle', '投资回报率要求（门槛）', 'pct', '自己的机会成本：低于它的回报不值得买', ui=PCT1),
             F('note', '说明', 'long', '为什么定这个数、什么时候改'),
         ]),

    dict(code='collector', title='采集配置', group='5 后台', title_field='name',
         role='自动采集从哪里取数、写进哪个指标。',
         desc='自动采集的数据源：地址、解析器与参数、写入哪个指标。新增股票或水文站只需加一行配置。',
         fields=[
             F('name', '名称', 'text'),
             R('metric', '写入指标', 'm2o', 'metric'),
             F('url', '采集地址', 'url'),
             S('parser', '解析器', ['tencent_quote', 'tencent_fx', 'chinabond_curve', 'cjh_reservoir', 'sina_future'],
               'tencent_quote＝腾讯行情（A 股、港股）；tencent_fx＝腾讯外汇行情；chinabond_curve＝中债收益率曲线；cjh_reservoir＝长江水文网水情；sina_future＝新浪期货行情'),
             F('parser_param', '解析参数', 'text', '腾讯：股票代码如 sh600900、hk01698；腾讯外汇：货币对如 whHKDCNY；中债：期限如 10年；水文：站码:字段，如 60106980:z（z＝水位）；新浪期货：合约如 SP0（纸浆连续）'),
             F('enabled', '启用', 'bool'),
             F('max_lag_days', '允许观察滞后（天）', 'int'),
             F('last_selfcheck', '最近自检', 'ts'),
             F('selfcheck_result', '自检结果', 'text'),
             F('notes', '说明', 'long'),
         ],
         calc=[
             F('last_collected', '最近采集', 'ts'),
             F('last_obs_date', '最近观察日', 'date'),
             F('last_result', '最近运行结果', 'text'),
             F('health', '健康状态', 'text'),
             F('needs_alert', '需要处理', 'bool'),
         ]),

    dict(code='collect_run', title='采集运行', group='5 后台', title_field='label',
         role='每次手动触发采集的记录和结果。',
         desc='每按一次“立即采集”新增一行，触发“④ 手动采集”工作流跑完 采集→入库→自检；有公司时只采这家公司和通用指标，结果按本次的原始记录自动统计。',
         fields=[
             F('label', '运行', 'text', '例如：手动｜2026-10-21 23:50'),
             S('trigger_source', '发起方式', ['手动', '定时']),
             S('status', '状态', ['排队', '运行中', '完成']),
             R('company', '公司', 'm2o', 'company', '只采这家公司和通用指标（利率、汇率等）的数据源；留空＝全部公司。驾驶舱的按钮会自动填上'),
         ],
         calc=[
             F('requested_at', '发起时间', 'ts'),
             F('finished_at', '结束时间', 'ts'),
             F('seconds', '用时（秒）', 'int'),
             F('raw_count', '数据源数', 'int'),
             F('ingested', '新入库', 'int'),
             F('duplicates', '重复未入库', 'int', '已有同一天、同一数值的观察'),
             F('fetch_failed', '抓取失败', 'int', '连不上网站：网络、代理或网站拒绝'),
             F('invalid', '校验失败', 'int', '拿到了响应，但解析不出日期/数值或超出合理范围'),
             F('summary', '结果', 'text'),
         ]),
    dict(code='raw_capture', title='原始采集记录', group='5 后台', title_field='run_label',
         role='每次采集拿到的原始响应。',
         desc='每次采集保存完整原始响应；解析、校验、去重全部由 SQL 视图完成，可追溯。',
         fields=[
             R('collector', '采集配置', 'm2o', 'collector'),
             R('run', '采集运行', 'm2o', 'collect_run'),
             F('run_label', '运行标识', 'text'),
             F('collected_at', '采集时间', 'ts'),
             S('status', '处理状态', ['采集中', '待入库', '抓取失败', '已入库', '重复未入库', '校验失败']),
             F('fetch_result', '抓取结果（原文）', 'text', '采集工作流写入：HTTP 状态码，或连接错误原文'),
             F('raw_response', '原始响应', 'long'),
         ],
         calc=[
             F('fetch_ok', '抓取成功', 'bool', 'HTTP 2xx 且响应非空；迁移来的旧记录按是否有响应判断'),
             F('fetch_note', '抓取情况', 'text', '成功 / 网站返回错误 / 连接失败（网络、代理或网站拒绝）'),
             F('parsed_date', '解析日期', 'date'),
             F('parsed_value', '解析数值', 'num', p=4),
             F('is_valid', '校验通过', 'bool', '日期在采集日前 0—7 天，数值在指标合理范围内'),
             F('already_exists', '已有相同观察', 'bool'),
             F('decision', '入库判断', 'text'),
         ]),
]

# 只读计算视图（没有输入表）
REPORTS = [
    dict(code='fin_history', title='历史年度', group='2 数据底稿', title_field='year',
         role='按年排好的关键财务与经营数字（只读，数值来自指标）。',
         desc='不存数的只读视图：由历史财务计算选取的年度值透视成“年份 × 字段”（期间数取全年、余额取年末，业务量换算成公司表的单位），'
              '年份为有数据的最近 12 年；跨“口径变化年份”不算同比。自动检查、驾驶舱图表读这里。',
         fields=[
             F('company_id', '公司ID', 'int'), F('year', '年度', 'year'),
             F('volume', '业务量', 'num', '单位见公司表（长江电力＝发电量，亿千瓦时）', p=2),
             F('revenue', '营业收入（亿元）', 'num', p=2),
             F('cost_of_sales', '营业成本（亿元）', 'num', '用于毛利率；含折旧等制造成本', p=2),
             F('pretax_profit', '利润总额（亿元）', 'num', p=2),
             F('income_tax', '所得税（亿元）', 'num', p=2),
             F('np_parent', '归母净利润（亿元）', 'num', p=2),
             F('minority_profit', '少数股东损益（亿元）', 'num', p=2),
             F('da', '折旧摊销（亿元）', 'num', '含使用权资产折旧（2019 年起）', p=2),
             F('finance_cost', '财务费用（亿元）', 'num', p=2),
             F('invest_income', '投资收益（亿元）', 'num', p=2),
             F('equity_income', '权益法投资收益（亿元）', 'num', '对联营合营企业的投资收益，非当期现金', p=2),
             F('cfo', '经营活动现金流（亿元）', 'num', p=2),
             F('capex', '资本开支（亿元）', 'num', '购建固定资产、无形资产和其他长期资产支付的现金', p=2),
             F('investee_cash_div', '收到投资分红（亿元）', 'num', '取得投资收益收到的现金', p=2),
             F('net_borrowing', '净借款（亿元）', 'num', '取得借款−偿还债务；负数＝净还债', p=2),
             F('interest_debt', '带息负债（期末，亿元）', 'num', p=2),
             F('cash', '货币资金（期末，亿元）', 'num', p=2),
             F('equity_parent', '归母净资产（期末，亿元）', 'num', '用于 ROE 与市净率', p=2),
             F('dividend_total', '现金分红总额（亿元）', 'num', '归属该年度的分红（含中期）', p=2),
             F('dps', '每股股息（元）', 'num', '归属该年度，含中期分红', p=4),
             F('price', '单价（收入÷业务量）', 'num', p=4),
             F('payout', '派息率', 'pct', '现金分红总额÷归母净利润', ui=PCT1),
             F('tax_rate', '所得税率', 'pct', '所得税÷利润总额', ui=PCT2),
             F('minority_share', '少数股东占比', 'pct', '少数股东损益÷净利润', ui=PCT2),
             F('burden', '综合负担率', 'pct', '1−归母净利润÷利润总额', ui=PCT2),
             F('fcf', '经营现金流−资本开支（亿元）', 'num', p=2),
             F('volume_yoy', '业务量同比', 'pct', ui=PCT1),
             F('price_yoy', '单价同比', 'pct', ui=PCT1),
             F('revenue_yoy', '营业收入同比', 'pct', ui=PCT1),
             F('np_yoy', '归母净利润同比', 'pct', ui=PCT1),
             F('finance_cost_yoy', '财务费用同比', 'pct', ui=PCT1),
             F('gross_margin', '毛利率', 'pct', '1−营业成本÷营业收入', ui=PCT1),
             F('roe', 'ROE', 'pct', '归母净利润÷平均归母净资产（上年末与本年末）', ui=PCT1),
             F('cfo_to_np', '经营现金流÷归母净利润', 'num', '利润的现金含量；长期低于 1 要警惕', p=2),
             F('capex_to_cfo', '资本开支÷经营现金流', 'num', '大于 1＝经营现金流不够投资，需要借钱或少分红', p=2),
             F('net_debt', '净负债（亿元）', 'num', '带息负债−货币资金', p=2),
             F('net_debt_to_ebitda', '净负债÷EBITDA', 'num', 'EBITDA 近似＝利润总额＋财务费用＋折旧摊销', p=2),
         ]),
    dict(code='metric_value', title='指标数值', group='2 数据底稿', title_field='period',
         role='每个指标每期每口径的数（录入的＋报表算的），指标详情的趋势图读这里。',
         desc='只读视图：「数据」里存的当前有效值，加上报表计算指标从三大报表实时算出的值；“取值”标明来源。',
         fields=[
             F('metric_id', '指标ID', 'int'), F('company_id', '公司ID', 'int'), F('period', '期间', 'text'), F('basis', '口径', 'text'),
             F('obs_date', '日期', 'date'), F('value', '数值', 'num', p=4), F('yoy', '同比', 'pct', ui=PCT2), F('unit', '单位', 'text'),
             F('origin', '取值', 'text', '录入或报表计算'), F('summary', '说明', 'long'), F('doc_id', '数据来源ID', 'int'), F('doc_title', '数据来源', 'text'),
         ]),
    dict(code='gw_unit', title='三层价值·业务', group='3 估值', title_field='business_name',
         role='每块经营业务的第二、三层价值（第一层按全公司算，在三层价值·结果里）。',
         desc='盈利能力价值＝E÷门槛；含增长价值＝优势期内增长、之后增长不再创造价值的现值；增长价值＝含增长价值−盈利能力价值。全部由输入算出，不存数。',
         fields=[
             F('company_id', '公司ID', 'int'),
             F('business_id', '业务ID', 'int'), F('business_code', '业务编号', 'text'), F('business_name', '业务', 'text'),
             F('business_sort', '业务排序', 'int'), F('capital_basis', '口径', 'text'),
             F('h', '门槛', 'pct', ui=PCT2), F('as_of', '截至日', 'date'),
             F('revenue', '正常化收入（亿元）', 'num', p=1), F('cost', '成本费用（亿元）', 'num', p=1),
             F('ebit_reported', '报表经营利润（亿元）', 'num', '收入 − 成本费用', p=1), F('pre_adj', '税前调整（亿元）', 'num', p=1),
             F('ebit', '调整后经营利润（亿元）', 'num', p=1), F('margin', '调整后经营利润率', 'pct', ui=PCT1),
             F('tax', '所得税（亿元）', 'num', p=1), F('nopat', '税后经营利润（亿元）', 'num', p=1), F('post_adj', '税后调整（亿元）', 'num', p=1),
             F('minority', '少数股东（亿元）', 'num', p=1), F('attrib', '归母比例', 'pct', ui=PCT1),
             F('earnings', '可持续现金收益 E（亿元，归母）', 'num', '(税后经营利润 ± 税后调整) − 少数股东', p=1),
             F('epv', '盈利能力价值（亿元）', 'num', p=1),
             F('full_value', '含增长价值（亿元）', 'num', p=1),
             F('growth_value', '增长价值（亿元）', 'num', '含增长价值−盈利能力价值', p=1),
             F('g', '增长率', 'pct', ui=PCT2), F('ronic', '新增投资回报率', 'pct', ui=PCT1), F('adv_years', '优势年限', 'int'),
             F('complete', '可输出价值', 'bool'), F('note', '说明', 'text'),
         ]),
    dict(code='gw_value', title='三层价值·结果', group='3 估值', title_field='company_name',
         role='Greenwald 三层估值的结论：每家公司一行。',
         desc='每一层的股权价值＝该层经营价值＋资产负债桥。经营资产与经营负债按全公司重估，其余科目归入资产负债桥。每股价值从截至日按门槛滚到今天；'
              '主估值层（公司的估值设置里选）给出结论与隐含回报：按今天市价买入、假设成立时的年化回报。',
         fields=[
             F('company_id', '公司ID', 'int'), F('company_name', '公司', 'text'),
             F('hurdle', '门槛', 'pct', ui=PCT2), F('as_of', '截至日', 'date'),
             F('shares', '股本（亿股）', 'num', p=4), F('bridge', '资产负债桥（亿元）', 'num', p=1),
             F('av_basis', '资产价值口径', 'text'), F('book_capital', '账面经营资本（亿元）', 'num', '经营资产与经营负债的账面计入值合计', p=1),
             F('adj_capital', '调整后经营资本（亿元）', 'num', '经营资产与经营负债的重估计入值合计', p=1),
             F('av_attrib', '归母比例（资产价值用）', 'pct', '1 − 少数股东占各业务（税后经营利润±税后调整）的比例', ui=PCT1),
             F('av_total', '资产价值合计（亿元）', 'num', p=1), F('epv_total', '盈利能力价值合计（亿元）', 'num', p=1),
             F('full_total', '含增长价值合计（亿元）', 'num', p=1),
             F('av_ps', '每股资产价值（元）', 'num', p=2), F('epv_ps', '每股盈利能力价值（元）', 'num', p=2),
             F('full_ps', '每股含增长价值（元）', 'num', p=2),
             F('value_layer', '主估值层', 'text'), F('value_ps', '每股价值·主估值层（元）', 'num', '也是门槛下的最高买入价', p=2),
             F('market_price', '市价（元，记账币种）', 'num', p=2), F('market_date', '市价日期', 'date'),
             F('irr_epv', '隐含回报·盈利能力', 'pct', '市价买入、盈利不增长时的年化回报', ui=PCT2),
             F('irr_full', '隐含回报·含增长', 'pct', ui=PCT2),
             F('implied_irr', '隐含回报·主估值层', 'pct', ui=PCT2),
             F('complete', '可输出价值', 'bool'), F('conclusion', '结论', 'long'),
         ]),
    dict(code='check', title='质量自检', group='4 研究维护', title_field='name',
         role='每家公司的质量自检：数据、壁垒、风险，以及三层估值（G01—G10）。',
         desc='每次打开实时计算。阻断＝算不出或算错；提示＝能算，但有判断需要你看；不适用＝这家公司不涉及。',
         fields=[
             F('company_id', '公司ID', 'int'), F('company_name', '公司', 'text'), F('code', '编号', 'text'),
             F('name', '检查项', 'text'), S('result', '结果', ['通过', '提示', '阻断']), F('detail', '说明', 'long'),
         ]),
]

# 业务唯一约束（防止同一年两行假设、同一代码两家公司等逻辑错误）
UNIQUE = {
    'company': ['code'], 'metric': ['code'], 'setting': ['name'], 'fin_stmt': ['company_id', 'stmt', 'period_end', 'item'],
    'event': ['company_id', 'name'],
    'judgment': ['company_id', 'code'], 'business': ['company_id', 'code'],
    'growth': ['business_id'],
    'biz_model': ['company_id', 'business_id', 'code'], 'value_chain': ['company_id', 'code'],
    'competitor': ['company_id', 'name'], 'moat': ['company_id', 'code'],
    'fit_score': ['company_id', 'dimension'], 'risk': ['company_id', 'code'],
}

PG_TYPE = {'text': 'text', 'long': 'text', 'num': 'double precision', 'pct': 'double precision', 'int': 'integer',
           'year': 'integer', 'date': 'date', 'ts': 'timestamptz', 'url': 'text', 'bool': 'boolean', 'select': 'text'}
NB_INTERFACE = {'text': 'input', 'long': 'textarea', 'num': 'number', 'pct': 'percent', 'int': 'integer',
                'year': 'integer', 'date': 'dateOnly', 'ts': 'datetime', 'url': 'url', 'bool': 'checkbox', 'select': 'select'}


# 公式读取的表（外键之外），对照 sql/02_calc.sql；外键关系从 fields 自动取，不写在这里
READS = {
    'moat': ['fin_history'],          # 自动检查（vi_check_eval → vi_fin_metric）
    'fin_history': ['metric', 'observation', 'fin_stmt'], 'metric_value': ['metric', 'observation', 'fin_stmt', 'source'],
    'bs_item': ['fin_stmt'], 'epv': ['fin_stmt'],
    'gw_unit': ['epv', 'growth', 'bs_item'],
    'gw_value': ['gw_unit', 'bs_item', 'setting'],
    'check': ['moat', 'risk', 'fit_score', 'metric', 'observation', 'collector', 'gw_unit', 'gw_value', 'fin_stmt'],
}


def refs():
    """表之间的引用：外键（m2o/m2m，公司除外，各表都按公司归属）＋公式读取（READS）。返回 {表: [它引用的表]}，按表定义顺序。"""
    order = [t['code'] for t in TABLES + REPORTS]
    out = {c: set(READS.get(c, ())) for c in order}
    for t in TABLES + REPORTS:
        out[t['code']] |= {f['target'] for f in t['fields'] if f['kind'] in ('m2o', 'm2m') and f['target'] != 'company'}
    return {c: sorted(out[c] - {c}, key=order.index) for c in order}


def role_line(t):
    """一句话定位：这张表是什么；引用【谁】；被【谁】引用。页面区块说明栏显示这句。"""
    r, titles = refs(), {x['code']: x['title'] for x in TABLES + REPORTS}
    by = [c for c in r if t['code'] in r[c]]
    mark = lambda cs: ''.join(f'【{titles[c]}】' for c in cs)
    line = t['role'].rstrip('。')
    if r[t['code']]:
        line += '；引用' + mark(r[t['code']])
    if t['code'] == 'company':
        line += '；各表都按公司归属'
    elif by:
        line += '；被' + mark(by) + '引用'
    return line + '。'


def purpose(t):
    """数据库注释与集合描述：一句话定位（role_line）＋详细说明（desc）。"""
    return role_line(t) + t['desc']


def all_tables():
    return {t['code']: t for t in TABLES}


def scalar_fields(t):
    return [f for f in t['fields'] if f['kind'] not in ('m2o', 'm2m')]


def m2o_fields(t):
    return [f for f in t['fields'] if f['kind'] == 'm2o']


# 文档与说明栏里这三张底层表直接写表名（定位一看名字就清楚，不再多一层中文名）；页面菜单、表单标签仍用中文
CODE_FIRST = ('metric', 'observation', 'event', 'fact')


def doc_name(code):
    """文档、说明栏里怎么称呼一张表：底层三张写表名，其余写中文名。"""
    if code in CODE_FIRST:
        return f'vi_{code}_base'
    return {x['code']: x['title'] for x in TABLES + REPORTS}[code]


def m2m_fields(t):
    return [f for f in t['fields'] if f['kind'] == 'm2m']


def lnk_table(t, f):
    return f"vi_lnk_{t['code']}_{f['name']}"
