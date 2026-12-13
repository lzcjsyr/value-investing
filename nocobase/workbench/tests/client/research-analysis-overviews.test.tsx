import { TestI18nProvider, createTestI18nRuntime } from '@nocobase/i18n/testing';
import { fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import type { ReactNode } from 'react';
import { Link, MemoryRouter, useLocation, useSearchParams } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import zhCN from '../../client/locales/zh-CN.js';
import { ChainOverview } from '../../client/pages/research/chain-overview.js';
import { GovernanceOverview } from '../../client/pages/research/governance-overview.js';
import { JudgmentOverview } from '../../client/pages/research/judgment-overview.js';
import { MoatOverview } from '../../client/pages/research/moat-overview.js';
import { RiskMatrix } from '../../client/pages/research/risk-matrix.js';
import { catalog, layout, type Row, type TableBlock } from '../../client/pages/research/model.js';

const request = vi.fn();
const api = { request };
vi.mock('@nocobase/app-client', () => ({ useApiClient: () => api }));

const runtime = await createTestI18nRuntime({
  locale: 'zh-CN', application: { namespace: '@nocobase/app-template-default', resources: zhCN },
});
const I18n = ({ children }: { children: ReactNode }) => <TestI18nProvider runtime={runtime}>{children}</TestI18nProvider>;
const companyCode = '600900.SH';
const fact = { id: 9, code: '600900.SH-F001', title: '年度核验事实', verify_status: '已核验', statement: '原文证据' };
const metric = { id: 10, code: '600900.SH-D001', name: '经营利润率', unit: '%', latest_value: 12.35, latest_period: '2026Q2' };
const judgment = { id: 7, code: 'J2', title: '维持毛利率', status: '已采纳' };
const moat = { id: 8, code: 'M1', title: '调度能力', verdict: '强壁垒' };
const risk = { id: 11, code: 'R1', title: '来水波动', probability: '高', impact: '中' };
const business = { id: 16, company_id: 1, code: 'B1', name: '长江干流水电',
  in_analysis: true, boundary: '六座梯级电站' };

function renderOverview(id: string, element: ReactNode) {
  return render(<MemoryRouter initialEntries={[`/research/${id}`]}>{element}</MemoryRouter>, { wrapper: I18n });
}

function SwitchableChain() {
  const [params] = useSearchParams();
  return <ChainOverview business={params.get('business') === 'S4' ? { ...business, id: 90, code: 'S4' } : business} />;
}

describe('analysis overviews', () => {
  beforeEach(() => {
    request.mockReset();
    vi.stubGlobal('matchMedia', vi.fn(() => ({
      matches: false, addListener: vi.fn(), removeListener: vi.fn(),
      addEventListener: vi.fn(), removeEventListener: vi.fn(),
    })));
  });

  it('shows a wall’s evidence, tracking metrics and deep link to its assumption, then saves using the table form', async () => {
    let row: Row = {
      ...moat, category: '成本优势', trend: '稳定', analysis: '低成本联合调度',
      financial_link: '毛利率领先同业', counter: '来水波动削弱成本优势', monitoring: '跟踪联合调度节水增发',
      qual_basis: [fact], quant_basis: [metric], metrics: [{ ...metric, id: 15, name: '联合调度增发' }],
      judgments: [judgment],
    };
    request.mockImplementation(async ({ path, json }) => {
      if (path.endsWith('/save')) {
        row = { ...row, ...json.values };
        return { data: { id: row.id } };
      }
      return { data: path.includes('/vi_moat/') ? [row] : [] };
    });
    const editBlock = layout.pages.eiabbix1ieb.tabs[1].rows[0][0].blocks[0] as TableBlock;
    renderOverview('eiabbix1ieb', <MoatOverview companyCode={companyCode} editBlock={editBlock} />);
    expect(await screen.findByText('低成本联合调度')).toBeTruthy();
    expect(screen.getByText('毛利率领先同业')).toBeTruthy();
    expect(screen.getByText('来水波动削弱成本优势')).toBeTruthy();
    expect(screen.getByText('跟踪联合调度节水增发')).toBeTruthy();
    expect(screen.getAllByText('12.35%')).toHaveLength(2);
    expect(screen.getAllByText('2026Q2')).toHaveLength(2);
    expect(screen.getByText('已核验')).toBeTruthy();
    // 定量依据与跟踪指标分列：同一指标同时挂在两侧时各渲染一次。
    const panel = screen.getByRole('article');
    expect(within(panel).getByRole('heading', { name: '定量依据' })).toBeTruthy();
    expect(within(panel).getByRole('heading', { name: '跟踪指标' })).toBeTruthy();
    expect(screen.getByRole('link', { name: /维持毛利率/ }).getAttribute('href')).toBe('/research/zy5j1sggleb?focus=7');

    fireEvent.click(screen.getByRole('button', { name: '编辑' }));
    const dialog = await screen.findByRole('dialog');
    await waitFor(() => expect(request).toHaveBeenCalledWith(expect.objectContaining({
      path: '/research/data/vi_metric/list', json: expect.objectContaining({ metricOptionsOnly: true }),
    })));
    const input = within(dialog).getByRole('textbox', { name: '壁垒' });
    fireEvent.change(input, { target: { value: '调度能力复核' } });
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    await waitFor(() => expect(request).toHaveBeenCalledWith(expect.objectContaining({
      path: '/research/data/vi_moat/save', json: { id: 8, values: { title: '调度能力复核' } },
    })));
    expect(await screen.findByRole('heading', { name: '调度能力复核' })).toBeTruthy();
    expect(screen.queryByRole('dialog')).toBeNull();
  });

  it.each(['M7', '28'])('opens deep-linked moat %s outside the current scope', async (target) => {
    const groupMoat = { ...moat, business_id: null };
    const scopedMoat = { id: 28, code: 'M7', title: '手机出货规模', verdict: '伪壁垒', business_id: 16 };
    request.mockImplementation(async ({ path }) => ({
      data: path.includes('/vi_business/') ? [business] : [groupMoat, scopedMoat],
    }));
    function Search() {
      return <output>{useLocation().search}</output>;
    }
    renderOverview(`eiabbix1ieb?moatScope=group&focus=${target}`, <>
      <MoatOverview companyCode={companyCode} />
      <Search />
    </>);
    expect(await screen.findByRole('heading', { name: '手机出货规模' })).toBeTruthy();
    await waitFor(() => expect(screen.getByText(`?focus=${target}`)).toBeTruthy());
    expect(screen.getByText('全部范围')).toBeTruthy();
    expect(screen.getByRole('button', { name: /调度能力/ })).toBeTruthy();
  });

  it('shows matrix cells, keeps incomplete risks visible and renders the company risk check', async () => {
    request.mockImplementation(async ({ path }) => ({
      data: path.includes('/vi_check/')
        ? [{ code: 'C19', result: '提示', detail: '补充预警说明' }]
        : [{ ...risk, analysis: '电量下降落到利润', counter: '六库联合调度', monitoring: '【预警信号】季度发电量偏离 5%',
             judgments: [judgment], qual_basis: [fact], quant_basis: [metric], metrics: [metric] },
          { id: 12, code: 'R2', title: '待定级风险' }],
    }));
    renderOverview('w2d8w96z0fj', <RiskMatrix companyCode={companyCode} />);
    const matrix = await screen.findByRole('table');
    expect(within(matrix).getByRole('button', { name: /来水波动/ }).closest('td')?.dataset.severity).toBe('high');
    expect(await screen.findByText(/补充预警说明/)).toBeTruthy();
    expect(screen.getByRole('link', { name: /维持毛利率/ }).getAttribute('href')).toBe('/research/zy5j1sggleb?focus=7');
    // 定量依据与预警指标分列：同一指标同时挂在两侧时各渲染一次。
    const panel = screen.getByRole('article');
    expect(within(panel).getByRole('heading', { name: '定量依据' })).toBeTruthy();
    expect(within(panel).getByRole('heading', { name: '预警指标' })).toBeTruthy();
    expect(within(panel).getAllByRole('link', { name: /经营利润率/ })).toHaveLength(2);
    fireEvent.click(screen.getByRole('button', { name: /待定级风险/ }));
    expect(screen.getByRole('heading', { name: '待定级风险' })).toBeTruthy();
  });

  it('opens a linked assumption and shows all decisions and relations in order', async () => {
    request.mockResolvedValue({
      data: [{ id: 6, code: 'J1', title: '其他假设', status: '研究规则' }, {
        ...judgment, fact_layer: '原始事实', judgment: '判断结论文本', parameter: '毛利率参数', transmission: '数学传导文本',
        change_threshold: '修改门槛文本', no_change_condition: '继续维持条件', counter_evidence: '反证文本',
        qual_basis: [fact], quant_basis: [metric], moats: [moat], metrics: [{ ...metric, id: 14, name: '跟踪现金流' }], risks: [risk],
      }],
    });
    renderOverview('zy5j1sggleb?focus=7', <JudgmentOverview companyCode={companyCode} />);
    const panel = await screen.findByRole('article');
    expect(within(panel).getByRole('heading', { name: judgment.title })).toBeTruthy();
    for (const section of ['原始事实', '判断结论文本', '毛利率参数', '数学传导文本', '修改门槛文本', '继续维持条件', '反证文本']) {
      expect(within(panel).getByText(section)).toBeTruthy();
    }
    expect(screen.getByRole('link', { name: /调度能力/ }).getAttribute('href')).toBe('/research/eiabbix1ieb?focus=8');
    expect(screen.getByRole('link', { name: /来水波动/ }).getAttribute('href')).toBe('/research/w2d8w96z0fj?focus=11');
    expect(screen.getByRole('link', { name: /跟踪现金流/ })).toBeTruthy();
    fireEvent.mouseDown(screen.getByRole('combobox', { name: '按假设状态筛选' }));
    fireEvent.click(await screen.findByText('研究规则', { selector: '.ant-select-item-option-content' }));
    expect(screen.getByRole('heading', { name: '其他假设' })).toBeTruthy();
    expect(screen.queryByRole('button', { name: /维持毛利率/ })).toBeNull();
  });

  it('draws branches, ordered trade layers and the matching node detail', async () => {
    const selfNode = { id: 28, name: '长江干流水电', participant: '六座梯级电站', position: '本环节', trend: '稳定' };
    const nodes = [
      selfNode,
      { id: 20, name: '云服务', participant: '云服务商', position: '上游', trend: '稳定' },
      { id: 21, name: 'AI 芯片', participant: 'AI 芯片供应商', position: '上游', parent_id: 20 },
      { id: 22, name: 'HBM', participant: 'HBM 供应商', position: '上游', parent_id: 21, trend: '承压',
        key_scale: '占成本 55%', analysis: '直接影响芯片交付', qual_basis: [fact], quant_basis: [metric] },
      { id: 23, name: '语料', participant: '语料版权方', position: '上游', trend: '向好' },
      { id: 24, name: '出口管制', position: '监管', parent_id: 21 },
      { id: 25, name: '应用生态', position: '互补方', trend: '向好' },
      { id: 26, name: '电网购电', participant: '直接购电方', position: '下游' },
      { id: 27, name: '受电市场', participant: '下游市场', position: '下游', parent_id: 26 },
    ];
    request.mockImplementation(async ({ path }) => ({ data: path.includes('/vi_value_chain/') ? nodes : [
      { id: 52, name: '高威胁样本', relation: '直接竞争', threat: '高', value_chain_id: selfNode.id, value_chain: selfNode },
    ] }));
    const { container } = renderOverview('i9r038m23ia', <ChainOverview business={business} />);
    const vertical = await screen.findByRole('region', { name: '纵向产业链' });
    expect(within(vertical).getAllByRole('region').map((region) => region.getAttribute('aria-label'))).toEqual([
      '监管规则', '上游 · 第 3 层', '上游 · 第 2 层', '上游 · 第 1 层', '下游 · 第 1 层', '下游 · 第 2 层', '互补生态',
    ]);
    const lane = within(vertical).getByRole('heading', { name: '本环节' });
    const anchor = lane.nextElementSibling?.querySelector<HTMLElement>('[data-map-node]') as HTMLElement;
    expect(anchor.dataset.mapNode).toBe('company');
    expect(anchor.dataset.selfStage).toBe('true');
    expect(within(anchor).getByText('长江干流水电')).toBeTruthy();
    expect(within(anchor).getByText('六座梯级电站')).toBeTruthy();
    expect(within(anchor).getByText('1 家企业')).toBeTruthy();
    // 没有有效 ?focus 时默认选中本环节，右侧即本环节结构分析
    expect(screen.getByRole('heading', { level: 2, name: '长江干流水电' })).toBeTruthy();
    expect(container.querySelector('.research-chain-overview dl')).toBeTruthy();
    expect(within(vertical).getByText('→ 作用：AI 芯片')).toBeTruthy();
    expect(container.querySelector('path[data-from="22"][data-to="21"]')).toBeTruthy();
    expect(container.querySelector('path[data-from="23"][data-to="company"]')).toBeTruthy();
    expect(request).toHaveBeenCalledWith(expect.objectContaining({
      path: '/research/data/vi_value_chain/list', json: expect.objectContaining({ sort: 'id', appends: ['qual_basis', 'quant_basis', 'parent'] }),
    }));
    const pressure = screen.getByRole('region', { name: '产业格局概览' });
    expect([...pressure.querySelectorAll('dt, dd')].map((node) => node.textContent))
      .toEqual(['承压环节', '1', '向好环节', '2', '高威胁企业', '1']);
    const node = within(vertical).getByRole('button', { name: /HBM/ });
    expect(node.dataset.trend).toBe('承压');
    expect(within(vertical).getByRole('button', { name: /语料/ }).dataset.trend).toBe('向好');
    expect(within(vertical).getByRole('button', { name: /云服务/ }).dataset.trend).toBe('稳定');
    expect(within(vertical).getByRole('button', { name: '出口管制' }).dataset.trend).toBe('');
    expect(within(node).getByText('↓承压')).toBeTruthy();
    fireEvent.click(node);
    expect(await screen.findByRole('heading', { level: 2, name: 'HBM' })).toBeTruthy();
    expect(container.querySelector('.research-chain-participant-line')?.textContent).toBe('HBM 供应商');
    expect(screen.getByText('上游 · HBM → AI 芯片 → 云服务 → 长江干流水电')).toBeTruthy();
    expect([...container.querySelectorAll('.research-chain-detail .ant-tag')].map((tag) => tag.textContent))
      .toEqual(['↓ 承压']);
    expect(container.querySelector('.research-chain-detail .research-chain-magnitude strong')?.textContent).toBe('占成本 55%');
    expect(screen.getByText('直接影响芯片交付')).toBeTruthy();
    expect(screen.getByText('年度核验事实')).toBeTruthy();
    fireEvent.click(within(vertical).getByRole('button', { name: '受电市场' }));
    expect(await screen.findByText('下游 · 长江干流水电 → 电网购电 → 受电市场')).toBeTruthy();
    expect(container.querySelector('path[data-from="26"][data-to="27"]')).toBeTruthy();
  });

  it('renders flat chains without missing layers and parses benchmark metrics without a threat tag', async () => {
    const selfNode = { id: 29, name: '长江干流水电', position: '本环节' };
    request.mockImplementation(async ({ path }) => ({ data: path.includes('/vi_value_chain/') ? [
      selfNode,
      { id: 21, name: '设备供给', position: '上游', analysis: '设备供应有多种渠道' },
    ] : [{
      id: 55, name: '水电同业', relation: '标杆对标', value_chain_id: selfNode.id, value_chain: selfNode,
      key_metrics: '装机：200 万千瓦\n毛利率: 61%\n增速：0%\n口径见年报',
      strategy: '区域经营', vs_us: '成本较低', qual_basis: [fact], quant_basis: [metric],
    }] }));
    renderOverview('i9r038m23ia', <ChainOverview business={business} />);
    const vertical = await screen.findByRole('region', { name: '纵向产业链' });
    expect(within(vertical).getAllByRole('region').map((region) => region.getAttribute('aria-label'))).toEqual(['上游']);
    expect(within(vertical).getByRole('button', { name: /长江干流水电/ })).toBeTruthy();
    expect(within(vertical).getByRole('button', { name: '设备供给' })).toBeTruthy();
    const horizontal = screen.getByRole('region', { name: '本环节 · 横向竞争与标杆对标' });
    expect(within(horizontal).getByRole('heading', { name: '标杆对标' })).toBeTruthy();
    const peer = within(horizontal).getByRole('article', { name: '水电同业' });
    const metrics = peer.querySelector('dl')!;
    expect([...metrics.querySelectorAll('dt')].map((node) => node.textContent)).toEqual(['装机', '毛利率', '增速']);
    expect([...metrics.querySelectorAll('dd')].map((node) => node.textContent)).toEqual(['200 万千瓦', '61%', '0%']);
    expect(within(peer).getByText('口径见年报')).toBeTruthy();
    expect(peer.querySelector('.ant-tag')).toBeNull();
    expect(within(peer).getByRole('heading', { name: '相对本公司的强项与弱项' })).toBeTruthy();
  });

  it('filters parent options by business and trade direction, preserves the initial parent and clears it on a trade direction change', async () => {
    const nodes: Row[] = [
      { id: 20, name: '本业务供给', position: '上游', business_id: business.id },
      { id: 21, name: '本业务客户', position: '下游', business_id: business.id },
      { id: 22, name: '本业务规则', position: '监管', business_id: business.id },
      { id: 30, name: '其他业务供给', position: '上游', business_id: 90 },
    ];
    request.mockImplementation(async ({ path, json }) => {
      if (path.endsWith('/save')) {
        const id = 31;
        const { parent, ...values } = json.values;
        const row = nodes.find((node) => node.id === json.id);
        if (row) Object.assign(row, values, { parent_id: parent });
        else nodes.push({ ...values, id, parent_id: parent });
        return { data: { id } };
      }
      if (!path.includes('/vi_value_chain/')) return { data: [] };
      if (!json.filter.$and) return { data: nodes.filter((row) => row.business_id === json.filter.business_id) };
      const conditions: Row[] = json.filter.$and;
      const scope = conditions.find((item) => 'business_id' in item)?.business_id;
      const excluded = (conditions.find((item) => 'id' in item)?.id as Row | undefined)?.$ne;
      const position = conditions.find((item) => 'position' in item)?.position;
      return { data: nodes.filter((row) => row.business_id === scope && row.id !== excluded && (!position || row.position === position)) };
    });
    const editBlock = layout.pages.i9r038m23ia.tabs[1].rows.flat().flatMap(({ blocks }) => blocks)
      .find((block): block is TableBlock => block.type === 'table' && block.collection === 'vi_value_chain')!;
    renderOverview('i9r038m23ia', <ChainOverview business={business} editBlock={editBlock} />);

    fireEvent.click(await screen.findByRole('button', { name: '新增节点' }));
    const dialog = await screen.findByRole('dialog');
    fireEvent.change(within(dialog).getByRole('textbox', { name: '环节名称' }), { target: { value: '二级供给' } });
    fireEvent.change(within(dialog).getByRole('textbox', { name: '参与方概况' }), { target: { value: '二级供应商' } });
    const optionSelector = '.ant-select-item-option-content';
    const open = (dialog: HTMLElement, label: string) => fireEvent.mouseDown(within(dialog).getByRole('combobox', { name: label }));
    const choose = async (dialog: HTMLElement, label: string, option: string) => {
      open(dialog, label);
      fireEvent.click(await screen.findByText(option, { selector: optionSelector }));
    };
    const expectParentRequest = (conditions: Row[]) => expect(request).toHaveBeenCalledWith(expect.objectContaining({
      path: '/research/data/vi_value_chain/list', json: expect.objectContaining({ filter: { $and: conditions } }),
    }));
    const scope = [{ company_id: 1 }, { business_id: 16 }];
    await choose(dialog, '方向', '监管');
    open(dialog, '衔接节点');
    await screen.findByText('[监管] 本业务规则', { selector: optionSelector });
    expect(screen.getByText('[上游] 本业务供给', { selector: optionSelector })).toBeTruthy();
    fireEvent.click(screen.getByText('[下游] 本业务客户', { selector: optionSelector }));
    expectParentRequest(scope);

    // 本环节是交易链中心：切到本环节时自动隐藏并清空衔接节点
    await choose(dialog, '方向', '本环节');
    expect(within(dialog).queryByRole('combobox', { name: '衔接节点' })).toBeNull();

    await choose(dialog, '方向', '上游');
    open(dialog, '衔接节点');
    const upstream = await screen.findByText('[上游] 本业务供给', { selector: optionSelector });
    expect(screen.queryByText('[下游] 本业务客户', { selector: optionSelector })).toBeNull();
    expect(screen.queryByText('[监管] 本业务规则', { selector: optionSelector })).toBeNull();
    expectParentRequest([...scope, { position: '上游' }]);
    fireEvent.click(upstream);
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    await waitFor(() => expect(request).toHaveBeenCalledWith(expect.objectContaining({
      path: '/research/data/vi_value_chain/save',
      json: expect.objectContaining({ values: expect.objectContaining({ company_id: 1, business_id: 16, parent: 20 }) }),
    })));
    expect(await screen.findByRole('heading', { name: '二级供给' })).toBeTruthy();
    expect(within(screen.getByRole('region', { name: '上游 · 第 2 层' })).getByRole('button', { name: '二级供给' })).toBeTruthy();

    fireEvent.click(screen.getByRole('button', { name: '编辑' }));
    const edit = await screen.findByRole('dialog');
    await waitFor(() => expect(within(edit).getByText('[上游] 本业务供给')).toBeTruthy());
    open(edit, '衔接节点');
    await screen.findByText('[上游] 本业务供给', { selector: optionSelector });
    expect(screen.queryByText('[上游] 二级供给 — 二级供应商', { selector: optionSelector })).toBeNull();
    expect(screen.queryByText('[上游] 其他业务供给', { selector: optionSelector })).toBeNull();
    expect(screen.queryByText('[下游] 本业务客户', { selector: optionSelector })).toBeNull();
    const editScope = [...scope, { id: { $ne: 31 } }];
    expectParentRequest([...editScope, { position: '上游' }]);

    await choose(edit, '方向', '下游');
    expect(within(edit).queryByText('[上游] 本业务供给')).toBeNull();
    open(edit, '衔接节点');
    await screen.findByText('[下游] 本业务客户', { selector: optionSelector });
    expect(screen.queryByText('[上游] 本业务供给', { selector: optionSelector })).toBeNull();
    expectParentRequest([...editScope, { position: '下游' }]);
    fireEvent.click(within(edit).getByRole('button', { name: /保\s*存/ }));
    await waitFor(() => expect(request).toHaveBeenCalledWith(expect.objectContaining({
      path: '/research/data/vi_value_chain/save', json: { id: 31, values: { position: '下游', parent: null } },
    })));
  });

  it('lists read-only valuation inputs and sends each asset to the tab selected by category', async () => {
    request.mockResolvedValue({ data: [{
      ...judgment,
      bs_items: [
        { id: 21, name: '经营固定资产', category: '经营资产', role: '资产负债桥' },
        { id: 22, name: null, line_item: '其他权益工具', category: '参照估值', role: '经营资本' },
      ],
      epvs: [{ id: 23, section: '收入', name: '外送电量' }],
      growths: [{ id: 24, growth: 0.04, ronic: 0.08, adv_years: 9 }],
    }] });
    renderOverview('zy5j1sggleb', <JudgmentOverview companyCode={companyCode} />);

    const usage = await screen.findByRole('region', { name: '已用于估值' });
    const links = [
      ['经营固定资产', '① 资产价值', '/research/sm1tgn05ey9'],
      ['其他权益工具', '④ 独立资产', '/research/a3rm065am2i'],
      ['收入 · 外送电量', '② 盈利能力', '/research/i80kezzo1ei'],
      ['增长率 4% · RONIC 8% · 优势期 9 年', '③ 增长价值', '/research/bp0ra8g9kzk'],
    ];
    for (const [name, layer, href] of links) {
      expect(within(usage).getByRole('link', { name }).getAttribute('href')).toBe(href);
      expect(within(usage).getByText(layer)).toBeTruthy();
    }
    const edit = layout.pages.zy5j1sggleb.tabs[1].rows[0][0].blocks[0] as TableBlock;
    for (const field of ['bs_items', 'epvs', 'growths']) {
      expect(catalog.vi_judgment.fields[field].relation?.readOnly).toBe(true);
      expect(edit.actions.edit).not.toContain(field);
    }
    expect(request).toHaveBeenCalledWith(expect.objectContaining({ json: expect.objectContaining({
      appends: expect.arrayContaining(['bs_items', 'epvs', 'growths']),
    }) }));
  });

  it('shows the missing valuation notice only for an adopted assumption', async () => {
    request.mockResolvedValue({ data: [{ ...judgment }, { id: 6, code: 'J3', title: '草案', status: '研究规则' }] });
    renderOverview('zy5j1sggleb', <JudgmentOverview companyCode={companyCode} />);
    expect(await screen.findByText('已采纳，但尚未在估值输入中引用')).toBeTruthy();
    fireEvent.click(screen.getByRole('button', { name: /草案/ }));
    expect(screen.queryByRole('region', { name: '已用于估值' })).toBeNull();
  });

  it('links explicit codes in analysis prose while leaving monetary aggregates, paths and URLs intact', async () => {
    request.mockResolvedValue({ data: [{
      ...judgment,
      judgment: '参见 M1、R2、J-01、V1、B1、F01、600900.SH-F002。广义货币 M2，M2同比和普通编号 AM1、R20B、/data/V2、https://example.com/V1?ref=M1、www.example.com/J-01。',
      qual_basis: [fact], quant_basis: [metric],
    }] });
    renderOverview('zy5j1sggleb', <JudgmentOverview companyCode={companyCode} />);
    const panel = await screen.findByRole('article');
    for (const [code, href] of [
      ['M1', '/research/eiabbix1ieb?focus=M1'], ['R2', '/research/w2d8w96z0fj?focus=R2'],
      ['J-01', '/research/zy5j1sggleb?focus=J-01'],
      ['B1', '/research/n6cb72j4fxj?focus=B1'], ['F01', '/research/ioiw4turzjv?tab=facts&focus=600900.SH-F001'],
      ['600900.SH-F002', '/research/ioiw4turzjv?tab=facts&focus=600900.SH-F002'],
    ]) {
      expect(within(panel).getByRole('link', { name: code, exact: true }).getAttribute('href')).toBe(href);
    }
    expect(within(panel).queryByRole('link', { name: /M2|V1|V2|R20|example.com/ })).toBeNull();
    expect(within(panel).getByText(/广义货币 M2，M2同比和普通编号 AM1、R20B、\/data\/V2、https:\/\/example.com\/V1\?ref=M1/)).toBeTruthy();
  });

  it('keeps the vertical selection when a linked key entity is edited', async () => {
    const nodes = [
      { id: 20, name: '供给深链节点', position: '上游', analysis: '成本条件见 M1。' },
      { id: 21, name: '下游设备节点', position: '下游' },
    ];
    const upstream = { id: 20, name: '供给深链节点', position: '上游' };
    const downstream = { id: 21, name: '下游设备节点', position: '下游' };
    const entities = [
      { id: 51, name: '低威胁样本', threat: '低', vs_us: '依存度低', strategy: '分散供货', value_chain_id: 20, value_chain: upstream },
      { id: 52, name: '甲企业', ticker: '600123.SH', threat: '高', segment: '省内', key_metrics: '装机（2026 年）：21 吉瓦\n毛利率（2026 年）：50%\n增速（2026 年）：0%\n付费率（2026 年）：7%\n价格（2026 年）：集体议价',
        vs_us: '电量波动较低', strategy: '参与区域竞价', value_chain_id: 20, value_chain: upstream },
      { id: 53, name: '下游未定级企业', value_chain_id: 21, value_chain: downstream },
    ];
    request.mockImplementation(async ({ path, json }) => {
      if (path === '/research/data/vi_entity/save') {
        Object.assign(entities.find(({ id }) => id === json.id)!, json.values);
        return { data: { id: json.id } };
      }
      if (path === '/research/data/vi_value_chain/list') return { data: nodes };
      if (path === '/research/data/vi_entity/list') return { data: entities };
      return { data: [] };
    });
    const entityEditBlock = layout.pages.i9r038m23ia.tabs[1].rows.flat().flatMap(({ blocks }) => blocks)
      .find((block): block is TableBlock => block.type === 'table' && block.collection === 'vi_entity')!;
    renderOverview('i9r038m23ia?focus=20', <ChainOverview business={business} entityEditBlock={entityEditBlock} />);

    expect(await screen.findByRole('heading', { name: '供给深链节点' })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'M1' }).getAttribute('href')).toBe('/research/eiabbix1ieb?focus=M1');
    const linked = await screen.findByRole('region', { name: '供给深链节点 · 关键企业' });
    const cards = within(linked).getAllByRole('article');
    expect(cards.map((card) => within(card).getByRole('heading', { level: 4, name: card.getAttribute('aria-label') ?? '' }).textContent)).toEqual(['甲企业', '低威胁样本']);
    expect(within(cards[0]).getByText('0%')).toBeTruthy();
    expect(within(cards[0]).getByText('7%')).toBeTruthy();
    expect(within(cards[0]).getByRole('heading', { name: '与本公司的依存与议价' })).toBeTruthy();
    expect(within(cards[0]).getByRole('heading', { name: '经营与战略动向' })).toBeTruthy();

    const lists = (table: string) => request.mock.calls.filter(([call]) => call.path === `/research/data/${table}/list`
      && call.json.filter.business_id === business.id);
    expect(lists('vi_entity')[0]?.[0].json).toMatchObject({
      filter: { company_id: business.company_id, business_id: business.id },
      appends: ['qual_basis', 'quant_basis', 'value_chain'],
    });
    fireEvent.click(screen.getByRole('button', { name: /下游设备节点/ }));
    expect(await screen.findByRole('heading', { name: '下游设备节点' })).toBeTruthy();
    const downstreamRegion = await screen.findByRole('region', { name: '下游设备节点 · 关键企业' });
    const initialChainReads = lists('vi_value_chain').length;
    const initialEntityReads = lists('vi_entity').length;
    fireEvent.click(within(downstreamRegion).getByRole('button', { name: '编辑' }));
    const dialog = await screen.findByRole('dialog');
    fireEvent.change(within(dialog).getByRole('textbox', { name: '名称' }), { target: { value: '改名后的企业' } });
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    expect(await within(downstreamRegion).findByRole('heading', { name: '改名后的企业' })).toBeTruthy();
    expect(lists('vi_entity')).toHaveLength(initialEntityReads + 1);
    expect(lists('vi_value_chain')).toHaveLength(initialChainReads);
    expect(screen.getByRole('heading', { name: '下游设备节点' })).toBeTruthy();
  });

  it('shows every key entity in stage order and switches the panel back to the self stage', async () => {
    const selfNode = { id: 23, name: '长江干流水电', participant: '六座梯级电站', position: '本环节' };
    const nodes = [
      selfNode,
      { id: 20, name: '云服务', participant: '云服务商', position: '上游' },
      { id: 21, name: '购电', participant: '电网购电', position: '下游' },
      { id: 22, name: '电价政策', position: '监管' },
    ];
    const entities = [
      { id: 61, name: '纵向上游企业', threat: '中', vs_us: '议价能力弱', strategy: '长协锁量', value_chain_id: 20, value_chain: { id: 20, name: '云服务', participant: '云服务商', position: '上游' } },
      { id: 62, name: '横向对标企业', threat: '高', trend: '上升', relation: '标杆对标', vs_us: '成本更低', strategy: '区域经营',
        value_chain_id: selfNode.id, value_chain: selfNode },
      { id: 63, name: '纵向下游企业', threat: '高', trend: '上升', vs_us: '依赖本公司电量', strategy: '扩大购电', value_chain_id: 21, value_chain: { id: 21, name: '购电', participant: '电网购电', position: '下游' } },
      { id: 64, name: '纵向监管方', threat: '低', vs_us: '决定电价机制', strategy: '政策调整', value_chain_id: 22, value_chain: { id: 22, name: '电价政策', position: '监管' } },
    ];
    request.mockImplementation(async ({ path }) => ({ data: path.includes('/vi_value_chain/') ? nodes : entities }));
    const { container } = renderOverview('i9r038m23ia', <ChainOverview business={business} />);

    const horizontal = await screen.findByRole('region', { name: '本环节 · 横向竞争与标杆对标' });
    const pressure = screen.getByRole('region', { name: '产业格局概览' });
    expect([...pressure.querySelectorAll('dt, dd')].map((item) => item.textContent))
      .toEqual(['承压环节', '0', '向好环节', '0', '高威胁企业', '2']);
    const overview = container.querySelector('.research-chain-overview dl')!;
    expect([...overview.querySelectorAll('dt, dd')].map((item) => item.textContent)).toEqual([
      '直接竞争', '0', '替代品', '0', '潜在进入者', '0', '标杆对标', '1', '本环节高威胁企业', '1', '本环节势头上升', '1',
    ]);
    expect(within(horizontal).getByRole('heading', { name: '标杆对标' })).toBeTruthy();
    expect(within(horizontal).getByRole('article', { name: '横向对标企业' })).toBeTruthy();
    expect(within(horizontal).queryByRole('article', { name: '纵向上游企业' })).toBeNull();
    expect(within(horizontal).getByRole('heading', { name: '相对本公司的强项与弱项' })).toBeTruthy();
    expect(within(container.querySelector('[data-map-node="company"]')!).getByText('1 家企业')).toBeTruthy();
    expect(within(screen.getByRole('button', { name: /云服务/ })).getByText('1 家企业')).toBeTruthy();

    fireEvent.click(screen.getByRole('button', { name: /云服务/ }));
    const node = await screen.findByRole('region', { name: '云服务 · 关键企业' });
    expect(node.querySelector('.research-competitor-group > h3')).toBeNull();
    expect(within(node).getByRole('article', { name: '纵向上游企业' })).toBeTruthy();
    expect(within(node).queryByRole('article', { name: '横向对标企业' })).toBeNull();
    expect(within(node).getByRole('heading', { name: '与本公司的依存与议价' })).toBeTruthy();

    fireEvent.click(screen.getByRole('radio', { name: '全部企业（4）' }));
    const all = await screen.findByRole('region', { name: '全部关键企业' });
    expect([...all.querySelectorAll('.research-competitor-group > h3')].map((heading) => heading.textContent))
      .toEqual(['标杆对标', '上游 · 云服务', '下游 · 购电', '监管 · 电价政策']);
    expect([...all.querySelectorAll('article')].map((card) => card.getAttribute('aria-label')))
      .toEqual(['横向对标企业', '纵向上游企业', '纵向下游企业', '纵向监管方']);

    fireEvent.click(within(screen.getByRole('region', { name: '纵向产业链' })).getByRole('button', { name: /长江干流水电/ }));
    expect(await screen.findByRole('heading', { level: 2, name: '长江干流水电' })).toBeTruthy();
    expect(container.querySelector('.research-chain-overview dl')).toBeTruthy();
    expect(screen.getByRole('region', { name: '全部关键企业' })).toBeTruthy();
  });

  it('falls back to the business overview when the old focus cannot be found', async () => {
    request.mockImplementation(async ({ path, json }) => ({
      data: path.includes('/vi_value_chain/') ? [{
        id: json.filter.business_id,
        name: json.filter.business_id === business.id ? '旧业务节点' : '新业务节点', position: '上游',
      }] : [],
    }));
    renderOverview('i9r038m23ia?business=B1&focus=16', <>
      <Link to='/research/i9r038m23ia?business=S4&focus=16'>保留焦点并切换业务</Link>
      <SwitchableChain />
    </>);
    expect(await screen.findByRole('heading', { name: '旧业务节点' })).toBeTruthy();
    fireEvent.click(screen.getByRole('link', { name: '保留焦点并切换业务' }));
    expect(await screen.findByRole('heading', { name: '本环节 · 竞争格局概览' })).toBeTruthy();
    expect(screen.queryByRole('heading', { name: '旧业务节点' })).toBeNull();
    expect(screen.getByRole('button', { name: /新业务节点/ })).toBeTruthy();
    fireEvent.click(screen.getByRole('button', { name: /新业务节点/ }));
    expect(await screen.findByRole('heading', { name: '新业务节点' })).toBeTruthy();
  });

  it('offers a one-click self-stage node for a business that has none', async () => {
    const nodes: Row[] = [];
    request.mockImplementation(async ({ path, json }) => {
      if (path.endsWith('/save')) {
        const { parent, ...values } = json.values;
        nodes.push({ ...values, id: 40, parent_id: parent });
        return { data: { id: 40 } };
      }
      if (!path.includes('/vi_value_chain/')) return { data: [] };
      return { data: nodes.filter((row) => row.business_id === json.filter.business_id) };
    });
    const editBlock = layout.pages.i9r038m23ia.tabs[1].rows.flat().flatMap(({ blocks }) => blocks)
      .find((block): block is TableBlock => block.type === 'table' && block.collection === 'vi_value_chain')!;
    renderOverview('i9r038m23ia', <ChainOverview business={business} editBlock={editBlock} />);

    expect(await screen.findByRole('heading', { name: '本环节 · 竞争格局概览' })).toBeTruthy();
    expect(screen.getByText('六座梯级电站')).toBeTruthy();
    fireEvent.click(screen.getByRole('button', { name: '补充本环节分析' }));
    const dialog = await screen.findByRole('dialog');
    expect((within(dialog).getByRole('textbox', { name: '环节名称' }) as HTMLInputElement).value).toBe('长江干流水电');
    // 方向已预填「本环节」，衔接节点随之隐藏
    expect(within(dialog).queryByRole('combobox', { name: '衔接节点' })).toBeNull();
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    await waitFor(() => expect(request).toHaveBeenCalledWith(expect.objectContaining({
      path: '/research/data/vi_value_chain/save',
      json: expect.objectContaining({ values: expect.objectContaining({
        company_id: 1, business_id: 16, position: '本环节', name: '长江干流水电', parent: null,
      }) }),
    })));
    expect(await screen.findByRole('heading', { level: 2, name: '长江干流水电' })).toBeTruthy();
  });


  it('lists the four governance elements in fixed order, flags missing evidence and saves through the table form', async () => {
    const rows: Row[] = [
      { id: 3, element: '资本配置', title: '分红与再投资纪律', analysis: '自由现金流优先偿债并按章程分红。', counter: '并购对价偏高。',
        qual_basis: [fact], quant_basis: [metric] },
      { id: 1, element: '股权治理', title: '控股股东与中小股东目标一致', analysis: '控股股东持股稳定，无同业竞争承诺。', counter: '关联交易占比待核。',
        qual_basis: [fact], quant_basis: [] },
      { id: 4, element: '披露财务', title: '口径连贯', analysis: '会计政策稳定。', counter: '',
        qual_basis: [], quant_basis: [] },
      { id: 2, element: '管理激励', title: '激励与业绩挂钩', analysis: '股权激励设 ROE 门槛。', counter: '摊薄待观察。',
        qual_basis: [], quant_basis: [metric] },
    ];
    request.mockImplementation(async ({ path, json }) => {
      if (path.endsWith('/save')) {
        Object.assign(rows.find(({ id }) => id === json.id)!, json.values);
        return { data: { id: json.id } };
      }
      return { data: path.includes('/vi_governance/') ? rows : [] };
    });
    const pageId = layout.menu.find((menu) => menu.title === '长江电力')!.items!
      .find((item) => item.title === '基本面分析')!.items!
      .find((item) => item.title === '治理与回报')!.id;
    const editBlock = layout.pages[pageId].tabs[1].rows[0][0].blocks[0] as TableBlock;
    const { container } = renderOverview(pageId, <GovernanceOverview companyCode={companyCode} editBlock={editBlock} />);

    expect(await screen.findByRole('heading', { level: 2, name: '控股股东与中小股东目标一致' })).toBeTruthy();
    expect(request).toHaveBeenCalledWith(expect.objectContaining({
      path: '/research/data/vi_governance/list',
      json: expect.objectContaining({ appends: ['qual_basis', 'quant_basis'], sort: 'id' }),
    }));
    // 固定四项顺序，不随数据返回顺序变化
    expect([...container.querySelectorAll('button.research-moat-item')].map((node) => node.getAttribute('aria-label'))).toEqual([
      '股权治理 · 控股股东与中小股东目标一致',
      '管理激励 · 激励与业绩挂钩',
      '资本配置 · 分红与再投资纪律',
      '披露财务 · 口径连贯',
    ]);
    expect([...container.querySelectorAll('button.research-moat-item .research-moat-item-foot')].map((node) => node.textContent))
      .toEqual(['1 条依据', '1 条依据', '2 条依据', '0 条依据']);
    const summary = screen.getByLabelText('治理与回报维护情况');
    expect(within(summary).getByText('已维护 4 / 4 项')).toBeTruthy();
    expect(within(summary).getByText('1 项缺少依据')).toBeTruthy();
    expect(screen.queryByText('待补录')).toBeNull();

    // 默认选中第一项，现状与隐患、依据引用同屏
    const panel = screen.getByRole('article');
    expect(within(panel).getByRole('heading', { level: 2, name: '控股股东与中小股东目标一致' })).toBeTruthy();
    expect(within(panel).getByText('控股股东持股稳定，无同业竞争承诺。')).toBeTruthy();
    expect(within(panel).getByText('关联交易占比待核。')).toBeTruthy();
    expect(within(panel).getByText('年度核验事实')).toBeTruthy();

    // 切到缺依据的一项：提示补挂依据，不渲染引用区
    fireEvent.click(screen.getByRole('button', { name: '披露财务 · 口径连贯' }));
    const empty = await screen.findByRole('article');
    expect(within(empty).getByRole('heading', { level: 2, name: '口径连贯' })).toBeTruthy();
    expect(within(empty).getByText('这一项还没有挂接定性或定量依据')).toBeTruthy();

    // 快捷编辑写回底表并刷新
    fireEvent.click(screen.getByRole('button', { name: '编辑' }));
    const dialog = await screen.findByRole('dialog');
    fireEvent.change(within(dialog).getByRole('textbox', { name: '要点' }), { target: { value: '口径连贯（已复核）' } });
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    await waitFor(() => expect(request).toHaveBeenCalledWith(expect.objectContaining({
      path: '/research/data/vi_governance/save',
      json: { id: 4, values: { title: '口径连贯（已复核）' } },
    })));
    expect(await screen.findByRole('heading', { level: 2, name: '口径连贯（已复核）' })).toBeTruthy();
    expect(screen.queryByRole('dialog')).toBeNull();
  });

  it('lists the elements that still need to be added and keeps them out of the detail panel', async () => {
    request.mockImplementation(async ({ path }) => ({
      data: path.includes('/vi_governance/') ? [
        { id: 1, element: '股权治理', title: '控股股东稳定', analysis: '持股稳定。', counter: '', qual_basis: [fact], quant_basis: [] },
      ] : [],
    }));
    const pageId = layout.menu.find((menu) => menu.title === '长江电力')!.items!
      .find((item) => item.title === '基本面分析')!.items!
      .find((item) => item.title === '治理与回报')!.id;
    const { container } = renderOverview(pageId, <GovernanceOverview companyCode={companyCode} />);

    expect(await screen.findByRole('heading', { level: 2, name: '控股股东稳定' })).toBeTruthy();
    expect(screen.getByText('已维护 1 / 4 项')).toBeTruthy();
    expect(screen.queryByText(/缺少依据/)).toBeNull();
    const pending = container.querySelector('section[data-tone="pending"]') as HTMLElement;
    expect(within(pending).getByRole('heading', { name: '待补录' })).toBeTruthy();
    expect([...pending.querySelectorAll('.research-moat-item')].map((node) => node.textContent))
      .toEqual(['管理激励', '资本配置', '披露财务']);
    expect([...container.querySelectorAll('button.research-moat-item')].map((node) => node.getAttribute('aria-label')))
      .toEqual(['股权治理 · 控股股东稳定']);
  });
});
