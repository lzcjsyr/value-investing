import { catalog, layout, type Menu, type TableBlock } from './model.js';

type Location = { group: string; page: string; tab?: string };
type Entry = Location & { id: string; collection: string; block?: TableBlock };
type Method = 'association' | 'calculated' | 'display';
type Reference = { location: Location; fields: string; method: Method };
type Note = { purpose: string; storage: string; outgoing: Reference[]; incoming: Reference[]; remarks?: readonly string[]; detail?: Note };

const sourceRemarks = [
  '本表登记可追溯的外部出处。研究推导、内部判断和模型假设写在对应的研究记录里。',
  '分类为单选。可选财报、行情、公司公告、业绩交流、监管文件、行业资料和外部研究。发布方与资料名称分栏，资料名称使用正式文件名或网页标题。',
  '发布方填实际发布机构。例如，摩根大通研报的发布方写摩根大通。岗底斯等是取得渠道。当前不登记仅通过岗底斯取得且缺少原文的资料。',
  '每份公告独立登记。不同年份或季度的业绩公告各占一行，填实际发布日期和原文直链。',
  '腾讯音乐的行情和财报数据各用一条共用来源。行情详列对应交易日和可定位的原文。财报主表的发布日期填最新一期的披露日，说明里注明最近一份 20-F 的提交日。按报告期追溯具体文件，年度以经审计的 Form 20-F 为准，季度和中期以当期正式披露为准。',
  '核验情况写清已核对的范围和仍待核对的部分，例如核对过的报表科目或交易日。补录或转引的数据应注明取得渠道。',
] as const;

const entries: Entry[] = [];
const notes = new Map<string, Note>();
const key = (id: string, tab?: string, collection?: string) => JSON.stringify([id, tab, collection]);
const company = layout.menu.find((menu) => menu.title === '腾讯音乐')!;
const shared = layout.menu.filter((menu) => ['宏观数据', '框架与后台'].includes(menu.title));
const custom: Record<string, Record<string, [string, string, string]>> = {
  驾驶舱: { 驾驶舱: [
    'dashboard',
    '查看现价、三层每股价值、隐含年化回报、经营与财务趋势及质量自检。页底查看和维护价投适配度。',
    '适配度评分、理由与证据、反证写入 vi_fit_score_base，每家公司每个维度一行。估值与自检分别读取 vi_gw_value、vi_check。行情和历史图表读取公司、指标和财务数据视图。',
  ] },
  财务报表: { 财务报表: ['vi_fin_stmt', '按期间查看三大报表。关键数据和比率直接从报表科目计算。', 'vi_fin_stmt_base（报表原值，页面只读）'] },
  '① 资产价值': { 总览: ['asset_summary', '汇总经营资产与负债的账面值、重估值及第一层资产价值。', '无，汇总读取 vi_gw_value 和资产负债重估记录'] },
  '② 盈利能力': { 总览: ['earnings_summary', '并排查看历史财务数据与正常化利润表，追溯可持续收益和估值依据。', '无，汇总读取 vi_gw_unit、vi_gw_value 和调整后利润表'] },
  '③ 增长价值': {
    总览: ['growth_summary', '以第二层正常化收益为基期，展示收入、成本率、再投资、现金流与增长价值。', '预测参数存于 vi_growth_base，预测明细为实时计算'],
    '增长（编辑）': ['vi_growth', '按业务维护增长率、超额回报持续期、增量资本回报率和收入成本预测参数。', 'vi_growth_base（保存预测参数写回这里）'],
  },
  '④ 独立资产': { 总览: ['bridge_summary', '汇总现金、投资、有息负债和其他索取权，说明它们如何进入股权价值。', '无，汇总读取 vi_gw_value 和资产负债桥记录'] },
  '⑤ 股权价值': { 总览: ['equity_summary', '汇总三层每股价值、市场价格与隐含回报率，并列出独立资产及关键假设。', '无，主要读取只读视图 vi_gw_value、vi_gw_unit'] },
};

function register(menu: Menu, groups: string[], pilot: boolean) {
  if (menu.items) {
    for (const item of menu.items) register(item, [...groups, menu.title], pilot);
    return;
  }
  const page = layout.pages[menu.id];
  for (const tab of page.tabs) {
    const blocks = tab.rows.flatMap((row) => row.flatMap((column) => column.blocks));
    const tables = blocks.filter((item): item is TableBlock => item.type === 'table');
    for (const block of tables.length ? tables : [undefined]) {
      const bespoke = pilot || menu.title === '驾驶舱' ? custom[menu.title]?.[tab.title] : undefined;
      if (!block && !bespoke) continue;
      const entry: Entry = {
        id: menu.id, group: groups.join(' › '), page: menu.title,
        tab: page.tabs.length > 1 ? tab.title : undefined,
        collection: block?.collection ?? bespoke![0], block,
      };
      entries.push(entry);
      if (!pilot && entry.collection !== 'dashboard') continue;
      const firstLine = block?.description.split('\n')[0].replace(/^① 功能定位：/, '');
      let purpose = bespoke?.[1] ?? firstLine ?? '';
      if (entry.collection === 'vi_metric') purpose = '每行是一项指标。用「类别」筛选宏观、经营或财务；点「查看」可查逐期数值及已有的来源编号。';
      if (entry.collection === 'vi_source') purpose = '每个来源一行，可登记年报、公告、网页、数据库或 API，记录链接、发布方和核验状态，供事实和数据追溯出处。';
      if (entry.collection === 'vi_business') purpose = '每块业务一行，记录业务边界。勾选「纳入独立分析」后可在商业模式和产业与竞争中切换到该业务。';
      if (entry.collection === 'vi_biz_model') purpose = '按业务维护五项画布要素，每项一行。说明保留分析口径，依据指标链接可更新的定量证据。';
      if (entry.collection === 'vi_value_chain') purpose = '按业务维护本环节、上游、下游、监管和互补方。每块业务一条「本环节」作交易链中心，不设衔接节点。';
      if (entry.collection === 'vi_entity') purpose = '按业务维护关键企业，所属环节必填。挂「本环节」的横向对象必填关系，外部环节的关键企业关系留空。概览展示核心指标、相对强弱或依存关系和依据事实。';
      if (entry.collection === 'vi_judgment') purpose = '维护从事实依据到估值参数的完整决策链。概览可按状态筛选，并跳转到所引用的壁垒、风险和证据。';
      if (entry.collection === 'vi_fact') purpose = '每条可核验的定性事实一行，可挂到某个事项，也可独立记录。用「信息来源」追溯出处。';
      if (entry.collection === 'vi_company') purpose = tab.title === '资产价值口径（编辑）'
        ? '为腾讯音乐选择调整后净资产、重建成本或不适用，并设置重建成本。'
        : '维护腾讯音乐的估值日期、股本、主估值层、公司估值口径（企业／股权）及股价和汇率取数。';
      if (entry.collection === 'vi_bs_item') purpose = tab.title === '资产负债桥（编辑）'
        ? '逐项维护现金、投资、债务和其他索取权的分类、折价及调整，用于从经营价值过渡到股权价值。'
        : '逐项维护经营资产与经营负债的归类、折价及调整，用于计算第一层经营资本。';
      if (entry.collection === 'vi_epv') purpose = '按业务维护正常化利润表，一行一个科目，设置取值方法和假设依据，计算可持续收益。';
      const storage = bespoke?.[2] ?? (entry.collection === 'vi_check'
        ? '无，vi_check 是只读视图，由其他表算出'
        : entry.collection === 'vi_metric'
          ? 'vi_metric_base 保存指标定义，列表读取 vi_metric。支持编辑的行可在列表维护定义；支持补录的指标可在「查看」中写入 vi_observation_base。报表计算从 vi_fin_stmt_base 取数。'
          : entry.collection + '_base（' + (block?.actions.add ? '页面上新增、修改都写回这里' : '页面上的修改写回这里') + '）');
      const remarks = entry.collection === 'vi_metric' ? [
        '宏观包含股价、汇率和利率等外部数据。经营包括公司和关键企业的经营指标。',
        '财务只包含三项补充指标。非 IFRS 归母净利润取自公司披露，核心经营利润率按报表公式计算，经营浮存金按半年核对后录入。常用科目和比率见「财务报表」。',
      ]
        : entry.collection === 'vi_source' ? sourceRemarks
        : entry.collection === 'vi_fin_stmt' ? [
          '数据来源：年度 20-F，季度业绩公告及正式中期报表。',
          '资产负债表展示参照 2025 年 20-F 的 F-6 页，按「资产 → 权益 → 负债」分节，各节使用浅底加粗标题。资产和负债各用缩进小标题区分非流动与流动项目。',
          '年度与季度视图的「关键科目」和「全部科目」均保留分节标题，表尾列示「总权益及总负债」。',
        ]
        : entry.collection === 'dashboard' ? [
          '在页底点「编辑评分」选择维度，或展开维度后直接编辑。每维 0–5 分，0–2 分列为短板。展开维度可读理由与证据及反证。',
          '评满八项才显示总分和归类。32–40 分适合复利框架，仍需价格安全边际。22–31 分需明确更偏复利、现金流价值还是资产价值。0–21 分通常不符合价投标准。',
        ]
        : undefined;
      const note = { purpose, storage, outgoing: [], incoming: [], remarks };
      notes.set(key(entry.id, entry.tab, entry.collection), note);
      if (!notes.has(key(entry.id, entry.tab))) notes.set(key(entry.id, entry.tab), note);
    }
  }
}

for (const item of company.items ?? []) register(item, [], true);
for (const other of layout.menu.filter((menu) => menu !== company)) {
  const dashboard = other.items?.find((item) => item.title === '驾驶舱');
  if (dashboard) register(dashboard, [], false);
}
for (const item of shared) register(item, [], false);

const by = (collection: string, tab?: string) => entries.filter((entry) => entry.collection === collection && (!tab || entry.tab === tab));
const only = (collection: string, tab?: string) => by(collection, tab)[0];
const noteFor = (entry: Entry) => notes.get(key(entry.id, entry.tab, entry.collection));
const locationOf = ({ group, page, tab }: Location): Location => ({ group, page, tab });

function link(from: Entry, to: Entry, fields: string, method: Method) {
  noteFor(from)?.outgoing.push({ location: locationOf(to), fields, method });
  noteFor(to)?.incoming.push({ location: locationOf(from), fields, method });
}

const companyMetric = by('vi_metric').find((entry) => entry.page === '定量指标')!;
const valuation = only('vi_company', '估值设置（编辑）');
const assetSettings = only('vi_company', '资产价值口径（编辑）');
const companyDirectory = by('vi_company').find((entry) => entry.group === '框架与后台')!;

// Displayed columns and fields accessible in 查看 or 编辑 are both documented.
// Company scope is supplied by the page and is not a selectable research reference.
for (const from of entries) {
  if (!from.block) continue;
  const { columns, actions } = from.block;
  const fields = new Set([...columns.map((column) => column.field), ...(actions.view ?? []), ...(actions.edit ?? []), ...(actions.add ?? [])]);
  for (const field of fields) {
    const config = field && catalog[from.collection].fields[field];
    if (!config || !config.relation || field === 'company') continue;
    const target = config.relation.target;
    const targets = target === 'vi_metric'
      ? (from.collection !== 'vi_company' && (from.group.startsWith('框架与后台') || from.group === '宏观数据')
        ? by(target) : [companyMetric])
      : target === 'vi_company' ? [companyDirectory] : by(target);
    for (const to of targets) link(from, to, config.title, 'association');
  }
}

function calculated(from: Entry, fields: string, ...targets: Entry[]) {
  for (const target of targets) link(from, target, fields, 'calculated');
}

const source = only('vi_source'), fact = only('vi_fact'), event = only('vi_event');
const judgment = only('vi_judgment'), moat = only('vi_moat'), risk = only('vi_risk');
const statements = only('vi_fin_stmt');
const epv = only('vi_epv'), growth = only('vi_growth'), business = only('vi_business');
const asset = only('vi_bs_item', '经营资产与负债（编辑）'), bridge = only('vi_bs_item', '资产负债桥（编辑）');
const assetSummary = only('asset_summary'), earningsSummary = only('earnings_summary'), growthSummary = only('growth_summary');
const bridgeSummary = only('bridge_summary'), equitySummary = only('equity_summary'), check = only('vi_check');
const setting = only('vi_setting'), dashboard = only('dashboard');
const observations = by('vi_observation'), collectors = by('vi_collector'), capture = only('vi_raw_capture'), run = only('vi_collect_run');

{
  const detail: Entry = { ...companyMetric, collection: 'vi_metric_value', tab: '点「查看」' };
  const note: Note = {
    purpose: '每行是一项指标在一个期间或时点、同一种统计口径下的数值。可核对同比和来源，支持录入的指标也可在这里补录。',
    storage: '手工录入和自动采集的逐期值存入 vi_observation_base，按公式计算的逐期值取自 vi_fin_stmt_base。两者汇入 vi_series，详情通过 vi_metric_value 读取。同一指标、同一期、同口径有录入记录时，以录入记录为准。',
    outgoing: [], incoming: [],
  };
  notes.set(key(detail.id, detail.tab), note);
  notes.set(key(detail.id, detail.tab, detail.collection), note);
  noteFor(companyMetric)!.detail = note;
  link(detail, source, '数据来源', 'display');
  calculated(detail, '统计时间、数值、同比', ...observations);
  calculated(detail, '报表计算值', statements);
  calculated(companyMetric, '最新值、最新统计时间、趋势、数据条数、状态', detail);
}

calculated(event, '侧面数、最近日期', fact);
calculated(moat, '最近年度、最近值、自动检查结果', companyMetric);
calculated(valuation, '最新股价（元）、最新股价（原币）、最新股价日期、折算汇率', companyMetric, ...by('vi_observation'));
calculated(valuation, '用到的宏观数据', companyMetric);
for (const metric of by('vi_metric')) {
  if (metric !== companyMetric) calculated(metric, '最新值、最新统计时间、趋势、数据条数、状态', ...observations);
  if (metric === companyMetric) calculated(metric, '报表公式指标的最新值、最新统计时间、趋势、数据条数、状态', statements);
  calculated(metric, '使用公司', companyDirectory);
}
for (const observation of observations) calculated(observation, '单位、来源方式', companyMetric);
for (const collector of collectors) {
  calculated(collector, '最近采集、最近运行结果、健康状态', capture);
  calculated(collector, '最近观察日、健康状态', ...observations);
}
calculated(run, '数据源数、新入库、结果', capture);
calculated(capture, '解析日期、解析数值、入库判断', ...collectors);
calculated(capture, '入库判断', ...observations, companyMetric);
for (const entry of [asset, bridge]) {
  calculated(entry, '截至日、账面金额（亿元）、账面计入值（亿元）、重估金额（亿元）、重估计入值（亿元）', valuation);
  calculated(entry, '账面金额（亿元）、账面计入值（亿元）、重估金额（亿元）、重估计入值（亿元）', statements);
}
calculated(epv, '历史值、正常化值（亿元）、占正常化收入', statements);
link(growth, business, '业务', 'association');
link(growth, judgment, '假设依据', 'association');

calculated(assetSummary, '经营资本、资产价值', asset, assetSettings, earningsSummary);
link(assetSummary, statements, '报表账面值', 'display');
link(earningsSummary, statements, '历史利润表与现金流量表', 'display');
calculated(earningsSummary, '正常化利润、可持续收益、盈利能力价值', epv, business, setting);
link(earningsSummary, judgment, '测算依据', 'display');
link(earningsSummary, moat, '依据壁垒', 'display');
calculated(earningsSummary, '资本回报水平', asset);
link(earningsSummary, moat, '壁垒依据', 'display');
link(earningsSummary, risk, '相关风险', 'display');
for (const entry of [growth, growthSummary]) {
  calculated(entry, '第二层基期、预测现金流、增长净贡献', epv, earningsSummary, setting);
}
link(growthSummary, growth, '预测参数', 'display');
link(growthSummary, judgment, '估值依据', 'display');
link(growth, judgment, '依据摘要', 'display');
calculated(bridgeSummary, '独立资产与调整合计', bridge, statements);
link(bridgeSummary, judgment, '调整依据', 'display');
link(bridgeSummary, risk, '相关风险', 'display');
calculated(equitySummary, '分层股权价值、每股价值', assetSummary, earningsSummary, growthSummary, bridgeSummary, valuation);
calculated(equitySummary, '市场价格、隐含回报率', valuation, companyMetric, setting);
link(equitySummary, judgment, '关键假设', 'display');
link(equitySummary, risk, '风险', 'display');

calculated(check, '结果、说明（股价新鲜度）', valuation);
calculated(check, '结果、说明（采集健康与数据有效性）', ...collectors, ...observations, companyMetric);
calculated(check, '结果、说明（壁垒与风险）', moat, risk);
calculated(check, 'C15 价值投资适配度', dashboard);
calculated(check, '结果、说明（三层估值）', asset, bridge, statements, epv, growth, business, judgment, setting, assetSettings);
link(dashboard, equitySummary, '三层每股价值、隐含回报率', 'display');
link(dashboard, valuation, '市场价格、估值截至日、主估值层', 'display');
link(dashboard, companyMetric, '经营、行情及宏观指标走势', 'display');
link(dashboard, statements, '财务历史走势', 'display');
for (const entry of [dashboard, assetSummary, earningsSummary, growthSummary, growth, bridgeSummary, equitySummary]) {
  link(entry, check, '质量自检结果', 'display');
}

for (const otherDashboard of by('dashboard').filter((entry) => entry !== dashboard)) {
  const note = noteFor(otherDashboard)!;
  note.outgoing = [...noteFor(dashboard)!.outgoing];
  note.incoming = [...noteFor(dashboard)!.incoming];
}

const factNote = noteFor(fact)!;
factNote.purpose += ' 在「事项」中点「查看」，还能按时间线读该事项的事实。';

export function tableNote(id: string, tab?: string, collection?: string) {
  return notes.get(key(id, layout.pages[id]?.tabs.length > 1 ? tab : undefined, collection));
}
