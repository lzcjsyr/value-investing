import { TestI18nProvider, createTestI18nRuntime } from '@nocobase/i18n/testing';
import { fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import type { ReactNode } from 'react';
import { Link, MemoryRouter, useLocation, useSearchParams } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import zhCN from '../../client/locales/zh-CN.js';
import { ChainOverview } from '../../client/pages/research/chain-overview.js';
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
const moat = { id: 8, code: 'M1', title: '调度能力', verdict: '真实壁垒' };
const risk = { id: 11, code: 'R1', title: '来水波动', probability: '高', impact: '中' };
const business = { id: 16, company_id: 1, code: 'B1', name: '长江干流水电',
  research_market: '外送受电省份电力市场', boundary: '六座梯级电站',
  competition_summary: '主要市场竞争情况', competition_facts: [fact], competition_metrics: [metric] };
const onBusinessSaved = vi.fn();

function renderOverview(id: string, element: ReactNode) {
  return render(<MemoryRouter initialEntries={[`/research/${id}`]}>{element}</MemoryRouter>, { wrapper: I18n });
}

function SwitchableChain() {
  const [params] = useSearchParams();
  return <ChainOverview business={params.get('business') === 'S4' ? { ...business, id: 90, code: 'S4' } : business} onBusinessSaved={onBusinessSaved} />;
}

describe('analysis overviews', () => {
  beforeEach(() => {
    request.mockReset();
    vi.stubGlobal('matchMedia', vi.fn(() => ({
      matches: false, addListener: vi.fn(), removeListener: vi.fn(),
      addEventListener: vi.fn(), removeEventListener: vi.fn(),
    })));
  });

  it('shows a wall’s evidence, automated check and deep link to its assumption, then saves using the table form', async () => {
    let row: Row = {
      ...moat, mechanism: '低成本联合调度', check_result: '已触发', check_metric: '毛利率',
      facts: [fact], basis_metrics: [metric], judgments: [judgment],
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
    expect(screen.getByText('已触发')).toBeTruthy();
    expect(screen.getByText('12.35%')).toBeTruthy();
    expect(screen.getByText('2026Q2')).toBeTruthy();
    expect(screen.getByText('已核验')).toBeTruthy();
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
        : [{ ...risk, judgments: [judgment], facts: [fact], metrics: [metric] }, { id: 12, code: 'R2', title: '待定级风险' }],
    }));
    renderOverview('w2d8w96z0fj', <RiskMatrix companyCode={companyCode} />);
    const matrix = await screen.findByRole('table');
    expect(within(matrix).getByRole('button', { name: /来水波动/ }).closest('td')?.dataset.severity).toBe('high');
    expect(await screen.findByText(/补充预警说明/)).toBeTruthy();
    expect(screen.getByRole('link', { name: /维持毛利率/ }).getAttribute('href')).toBe('/research/zy5j1sggleb?focus=7');
    expect(screen.getByRole('link', { name: /经营利润率/ })).toBeTruthy();
    fireEvent.click(screen.getByRole('button', { name: /待定级风险/ }));
    expect(screen.getByRole('heading', { name: '待定级风险' })).toBeTruthy();
  });

  it('opens a linked assumption and shows all decisions and relations in order', async () => {
    request.mockResolvedValue({
      data: [{ id: 6, code: 'J1', title: '其他假设', status: '研究规则' }, {
        ...judgment, fact_layer: '原始事实', judgment: '判断结论文本', parameter: '毛利率参数', transmission: '数学传导文本',
        change_threshold: '修改门槛文本', no_change_condition: '继续维持条件', counter_evidence: '反证文本',
        facts: [fact], basis_metrics: [metric], moats: [moat], metrics: [{ ...metric, id: 14, name: '跟踪现金流' }], risks: [risk],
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

  it('shows the automatic anchor, external participants and the independent competitive landscape', async () => {
    request.mockImplementation(async ({ path }) => ({ data: path.includes('/vi_value_chain/') ? [
      { id: 21, code: 'V2', participant: '设备供给', position: '上游供给', analysis: '设备供应有多种渠道' },
    ] : [{
      id: 55, name: '水电同业', relation: '标杆对标', scale_label: '装机', scale_value: 200, scale_unit: '万千瓦',
      gross_margin: 0.61, growth: 0, strategy: '区域经营', vs_us: '成本较低', threat: '高', trend: '稳定',
    }] }));
    renderOverview('i9r038m23ia', <ChainOverview business={business} onBusinessSaved={onBusinessSaved} />);
    const vertical = await screen.findByRole('region', { name: '纵向产业链' });
    expect(within(vertical).getByRole('heading', { name: '长江干流水电' })).toBeTruthy();
    expect(within(vertical).getByText('六座梯级电站')).toBeTruthy();
    expect(within(vertical).getByRole('button', { name: '设备供给' })).toBeTruthy();
    expect(screen.queryByRole('heading', { name: '五力' })).toBeNull();
    const horizontal = screen.getByRole('region', { name: '横向竞争格局' });
    expect(within(horizontal).getByText('主要市场竞争情况')).toBeTruthy();
    expect(within(horizontal).getByText('年度核验事实')).toBeTruthy();
    expect(within(horizontal).getByRole('heading', { name: '标杆对标' })).toBeTruthy();
    const peer = within(horizontal).getByRole('article', { name: '水电同业' });
    for (const text of ['装机 · 200 万千瓦', '61%', '0%', '区域经营', '成本较低']) {
      expect(within(peer).getByText(text)).toBeTruthy();
    }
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
      facts: [fact],
    }] });
    renderOverview('zy5j1sggleb', <JudgmentOverview companyCode={companyCode} />);
    const panel = await screen.findByRole('article');
    for (const [code, href] of [
      ['M1', '/research/eiabbix1ieb?focus=M1'], ['R2', '/research/w2d8w96z0fj?focus=R2'],
      ['J-01', '/research/zy5j1sggleb?focus=J-01'], ['V1', '/research/i9r038m23ia?focus=V1'],
      ['B1', '/research/n6cb72j4fxj?focus=B1'], ['F01', '/research/ioiw4turzjv?tab=facts&focus=600900.SH-F001'],
      ['600900.SH-F002', '/research/ioiw4turzjv?tab=facts&focus=600900.SH-F002'],
    ]) {
      expect(within(panel).getByRole('link', { name: code, exact: true }).getAttribute('href')).toBe(href);
    }
    expect(within(panel).queryByRole('link', { name: /M2|V2|R20|example.com/ })).toBeNull();
    expect(within(panel).getByText(/广义货币 M2，M2同比和普通编号 AM1、R20B、\/data\/V2、https:\/\/example.com\/V1\?ref=M1/)).toBeTruthy();
  });

  it('keeps the vertical selection when a horizontal competitor is edited', async () => {
    const nodes = [
      { id: 20, code: 'V1', participant: '供给深链节点', position: '上游供给', analysis: '成本条件见 M1。' },
      { id: 21, code: 'V2', participant: '下游设备节点', position: '下游客户' },
    ];
    const peers = [
      { id: 51, name: '低威胁样本', threat: '低', relation: '直接竞争' },
      { id: 52, name: '甲对手', ticker: '600123.SH', threat: '高', segment: '省内', scale_label: '装机', scale_value: 21,
        scale_unit: '吉瓦', gross_margin: 0.5, growth: 0, paying_rate: 0.07, price_point: '集体议价', as_of: '2026-12-04',
        vs_us: '电量波动较低', strategy: '参与区域竞价', relation: '直接竞争' },
      { id: 53, name: '未定级对手', relation: '替代品' },
    ];
    request.mockImplementation(async ({ path, json }) => {
      if (path === '/research/data/vi_competitor/save') {
        Object.assign(peers.find(({ id }) => id === json.id)!, json.values);
        return { data: { id: json.id } };
      }
      if (path === '/research/data/vi_value_chain/list') return { data: nodes };
      if (path === '/research/data/vi_competitor/list') return { data: peers };
      return { data: [] };
    });
    const competitorEditBlock = layout.pages.i9r038m23ia.tabs[1].rows.flat().flatMap(({ blocks }) => blocks)
      .find((block): block is TableBlock => block.type === 'table' && block.collection === 'vi_competitor')!;
    renderOverview('i9r038m23ia?focus=V1', <ChainOverview business={business} competitorEditBlock={competitorEditBlock} onBusinessSaved={onBusinessSaved} />);

    expect(await screen.findByRole('heading', { name: '供给深链节点' })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'M1' }).getAttribute('href')).toBe('/research/eiabbix1ieb?focus=M1');
    const comparison = await screen.findByRole('region', { name: '横向竞争格局' });
    const cards = within(comparison).getAllByRole('article');
    expect(cards.map((card) => within(card).getByRole('heading', { level: 4, name: card.getAttribute('aria-label') ?? '' }).textContent)).toEqual(['甲对手', '低威胁样本', '未定级对手']);
    expect(within(cards[0]).getByText('0%')).toBeTruthy();
    expect(within(cards[0]).getByText('7%')).toBeTruthy();
    const nodeOption = screen.getByRole('button', { name: '下游设备节点' });
    fireEvent.click(nodeOption);
    expect(await screen.findByRole('heading', { name: '下游设备节点' })).toBeTruthy();

    const lists = (table: string) => request.mock.calls.filter(([call]) => call.path === `/research/data/${table}/list`
      && call.json.filter.business_id === business.id);
    expect(lists('vi_competitor')[0]?.[0].json).toMatchObject({
      filter: { company_id: business.company_id, business_id: business.id },
      appends: ['facts', 'source'],
    });
    const initialChainReads = lists('vi_value_chain').length;
    const initialPeerReads = lists('vi_competitor').length;
    fireEvent.click(within(cards[0]).getByRole('button', { name: '编辑' }));
    const dialog = await screen.findByRole('dialog');
    fireEvent.change(within(dialog).getByRole('textbox', { name: '对手' }), { target: { value: '改名后的对手' } });
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    expect(await within(comparison).findByRole('heading', { name: '改名后的对手' })).toBeTruthy();
    expect(lists('vi_competitor')).toHaveLength(initialPeerReads + 1);
    expect(lists('vi_value_chain')).toHaveLength(initialChainReads);
    expect(screen.getByRole('heading', { name: '下游设备节点' })).toBeTruthy();
  });

  it('falls back to the new business node when the old focus cannot be found', async () => {
    request.mockImplementation(async ({ path, json }) => ({
      data: path.includes('/vi_value_chain/') ? [{
        id: json.filter.business_id, code: json.filter.business_id === business.id ? 'V1' : 'V5',
        participant: json.filter.business_id === business.id ? '旧业务节点' : '新业务节点', position: '上游供给',
      }] : [],
    }));
    renderOverview('i9r038m23ia?business=B1&focus=V1', <>
      <Link to="/research/i9r038m23ia?business=S4&focus=V1">保留编号并切换业务</Link>
      <SwitchableChain />
    </>);
    expect(await screen.findByRole('heading', { name: '旧业务节点' })).toBeTruthy();
    fireEvent.click(screen.getByRole('link', { name: '保留编号并切换业务' }));
    expect(await screen.findByRole('heading', { name: '新业务节点' })).toBeTruthy();
    expect(screen.queryByRole('heading', { name: '旧业务节点' })).toBeNull();
  });

});
