import { TestI18nProvider, createTestI18nRuntime } from '@nocobase/i18n/testing';
import type { ReactNode } from 'react';
import { fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { MemoryRouter, useLocation } from 'react-router';
import { BusinessCanvas } from '../../client/pages/research/business-canvas.js';
import { BusinessScopeHeader, useBusinessScope } from '../../client/pages/research/business-scope.js';

import zhCN from '../../client/locales/zh-CN.js';

const runtime = await createTestI18nRuntime({
  locale: 'zh-CN',
  application: { namespace: '@nocobase/app-template-default', resources: zhCN },
});
const I18n = ({ children }: { children: ReactNode }) => <TestI18nProvider runtime={runtime}>{children}</TestI18nProvider>;

const requestMock = vi.fn();
const apiClient = { request: requestMock };

vi.mock('@nocobase/app-client', () => ({
  useApiClient: () => apiClient,
}));

const xiaomiBusinesses = [
  {
    id: 35,
    company_id: 21,
    code: 'E1',
    in_analysis: true,
    sort: 0,
    name: '手机 × AIoT',
    boundary: '包括智能手机、IoT 与生活消费产品、互联网服务和本分部其他相关业务。',
  },
  {
    id: 4,
    company_id: 21,
    code: 'S4',
    in_analysis: true,
    sort: 4,
    name: '智能电动汽车',
    boundary: '汽车及相关服务，不含 AI、大模型、芯片与机器人。',
  },
  {
    id: 5,
    company_id: 21,
    code: 'S5',
    in_analysis: false,
    sort: 5,
    name: 'AI、芯片与机器人',
    boundary: 'AI 模型、自研芯片及机器人研发和商业化。',
  },
];

const manyMetrics = Array.from({ length: 10 }, (_, i) => ({
  id: 200 + i,
  code: `01810.HK-D${String(i + 1).padStart(3, '0')}`,
  name: `核心指标 ${i + 1}`,
  latest_value: i === 0 ? 42.75808 : 100 + i,
  unit: i === 0 ? '%' : '亿元',
  latest_period: '2026Q2',
  display_basis: '单季',
}));

const xiaomiItems = [
  {
    id: 359,
    business_id: 35,
    code: 'B1',
    element: '客户与产品价值',
    title: '硬件体验与跨设备协同',
    content: '手机靠价格、影像、性能和品牌分层竞争。',
    trend: '用复购、使用频率和实际变现检验协同。',
    facts: [
      {
        id: 1,
        code: '01810.HK-F001',
        title: '2026 年二季度出货与 ASP',
        period: '2026Q2',
        verify_status: '已核验',
        statement: '智能手机均价提升至 1,351 元。',
        notes: '2026-12-01 复核：仅供原事实页查看的核验备注。',
        as_of: '2026-06-30',
      },
    ],
    basis_metrics: manyMetrics,
  },
  {
    id: 362,
    business_id: 35,
    code: 'B3',
    element: '收入与盈利公式',
    title: '硬件销售与互联网变现',
    content: '智能手机：出货量 × 平均售价。\nIoT 与生活消费产品：按品类加总销售收入。',
    trend: '收入结构引用定量指标。',
    facts: [],
    basis_metrics: [
      { id: 137, name: '智能手机收入', latest_value: 421.19, unit: '亿元', latest_period: '2026Q2', display_basis: '单季' },
    ],
  },
  {
    id: 395,
    business_id: 4,
    code: 'B1',
    element: '客户与产品价值',
    title: '整车产品与智能体验',
    content: '整车性能、安全、设计和车内体验决定购车价值。',
    trend: '',
    facts: [],
    basis_metrics: [],
  },
  {
    id: 398,
    business_id: 4,
    code: 'B3',
    element: '收入与盈利公式',
    title: '整车交付与相关服务',
    content: '新能源汽车：交付量 × 均价。\n售后服务：车辆使用周期产生。',
    trend: '对账时引用新能源汽车收入。',
    facts: [],
    basis_metrics: [
      { id: 149, name: '汽车交付量', latest_value: 104199, unit: '辆', latest_period: '2026Q2', display_basis: '单季' },
    ],
  },
];

const analysis = { companyCode: '01810.HK', relatedPageId: '9bs71o36lbi' };

function CanvasPage() {
  const scope = useBusinessScope(analysis);
  const { search } = useLocation();
  return <>
    <BusinessScopeHeader id="7huo06w2xp0" config={analysis} scope={scope} />
    <output>{search}</output>
    {scope.business && <BusinessCanvas business={scope.business} />}
  </>;
}

describe('BusinessCanvas', () => {
  it('renders business context, formatted live metrics, expandable facts, revenue details, and preserves selection across businesses', async () => {
    sessionStorage.clear();
    requestMock.mockImplementation(async ({ path, json }: { path: string; json: { filter: { business_id: number } } }) => {
      if (path.includes('vi_business')) return { data: xiaomiBusinesses };
      if (path.includes('vi_biz_model')) return { data: xiaomiItems.filter(({ business_id }) => business_id === json.filter.business_id) };
      return { data: [] };
    });

    render(<MemoryRouter initialEntries={['/research/7huo06w2xp0']}><CanvasPage /></MemoryRouter>, { wrapper: I18n });

    await waitFor(() => {
      expect(screen.getByRole('heading', { name: '手机 × AIoT' })).toBeTruthy();
    });

    expect(screen.getByText(xiaomiBusinesses[0].boundary)).toBeTruthy();
    expect(screen.queryByText('经营资产与投入')).toBeNull();
    expect(screen.getByText('42.76%')).toBeTruthy();
    expect(screen.getByText('D001')).toBeTruthy();
    const firstMetricLink = screen.getByRole('link', { name: /核心指标 1/ });
    expect(firstMetricLink.getAttribute('href')).toBe('/research/bcyrxgiuem8?focus=01810.HK-D001');
    expect(screen.queryByText('核心指标 10')).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: /展开全部 10 项指标/ }));
    expect(screen.getByText('核心指标 10')).toBeTruthy();

    // Fact row contains short code, inline verifiable statement (without notes), and deep link to fact register
    expect(screen.getByText('F001')).toBeTruthy();
    expect(screen.getByText('2026 年二季度出货与 ASP')).toBeTruthy();
    expect(screen.getByText('智能手机均价提升至 1,351 元。')).toBeTruthy();
    expect(screen.queryByText(/仅供原事实页查看的核验备注/)).toBeNull();
    const factSourceLink = screen.getByRole('link', { name: /查看原事实与来源（01810\.HK-F001）/ });
    expect(factSourceLink.getAttribute('href')).toBe('/research/jc07xaq5ccg?tab=facts&focus=01810.HK-F001');

    // Does not duplicate revenue streams in a separate top strip
    expect(screen.queryByRole('region', { name: '收入驱动' })).toBeNull();

    // Selecting 盈利公式 (收入与盈利公式) renders structured stream descriptions inside the detail panel (not hidden)
    fireEvent.click(screen.getByRole('button', { name: /盈利公式/ }));
    const detail = screen.getByRole('region', { name: '画布要素详情' });
    expect(within(detail).getByText('收入与盈利公式')).toBeTruthy();
    expect(within(detail).getByRole('heading', { name: '硬件销售与互联网变现' })).toBeTruthy();
    expect(within(detail).getByText('出货量 × 平均售价。')).toBeTruthy();
    expect(within(detail).getByText('421.19 亿元')).toBeTruthy();

    // Switching to 智能电动汽车 keeps 收入与盈利公式 selected for side-by-side comparison
    fireEvent.click(screen.getByText('智能电动汽车'));
    await waitFor(() => expect(screen.getByRole('heading', { name: '智能电动汽车' })).toBeTruthy());
    const carDetail = screen.getByRole('region', { name: '画布要素详情' });
    expect(within(carDetail).getByRole('heading', { name: '整车交付与相关服务' })).toBeTruthy();
    expect(within(carDetail).getByText('104,199 辆')).toBeTruthy();
    expect(screen.queryByRole('link', { name: '产业与竞争' })).toBeNull();
    expect(screen.getByText('?business=S4')).toBeTruthy();
    expect(sessionStorage.getItem('research-business:01810.HK')).toBe('S4');
  });

  it('counts observed businesses, shows their boundaries on demand, and keeps them out of the switcher', async () => {
    sessionStorage.clear();
    requestMock.mockImplementation(async ({ path }: { path: string }) => ({
      data: path.endsWith('/vi_business/list') ? xiaomiBusinesses : [xiaomiItems[0]],
    }));

    render(<MemoryRouter initialEntries={['/research/7huo06w2xp0?business=S5']}><CanvasPage /></MemoryRouter>, { wrapper: I18n });

    expect(await screen.findByText('共拆分 3 块业务')).toBeTruthy();
    expect(await screen.findByRole('heading', { name: '手机 × AIoT' })).toBeTruthy();
    expect(await screen.findByText('?business=E1')).toBeTruthy();
    expect(screen.queryByRole('radio', { name: 'AI、芯片与机器人' })).toBeNull();
    expect(screen.queryByText(xiaomiBusinesses[2].boundary)).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: '暂不单独分析：AI、芯片与机器人' }));
    expect(await screen.findByText(xiaomiBusinesses[2].boundary)).toBeTruthy();
    const editor = screen.getByRole('link', { name: '维护业务范围' });
    expect(editor.getAttribute('href')).toBe('/research/7huo06w2xp0?tab=business');
    fireEvent.click(editor);
    await waitFor(() => expect(screen.getByText(/\?tab=business/)).toBeTruthy());
    expect(requestMock).toHaveBeenCalledWith({
      path: '/research/data/vi_business/list', method: 'POST',
      json: { filter: { company_id: { $eq: { companyCode: '01810.HK' } } }, sort: ['sort', 'id'], page: 1, pageSize: 100 },
    });
  });

  it('hides business switcher header for single-business companies', async () => {
    sessionStorage.clear();
    requestMock.mockImplementation(async ({ path }: { path: string }) => {
      if (path.includes('vi_business')) return { data: [xiaomiBusinesses[0]] };
      if (path.includes('vi_biz_model')) return { data: xiaomiItems.filter(({ business_id }) => business_id === 35) };
      return { data: [] };
    });

    render(<MemoryRouter><CanvasPage /></MemoryRouter>, { wrapper: I18n });

    await waitFor(() => {
      expect(screen.getByRole('heading', { name: '手机 × AIoT' })).toBeTruthy();
    });

    expect(screen.queryByText('业务')).toBeNull();
    expect(screen.queryByText(/共拆分/)).toBeNull();
    expect(screen.queryByRole('link', { name: '产业与竞争' })).toBeNull();
  });

  it('shows all records for an element when an older server returns duplicates', async () => {
    const first = xiaomiItems[0];
    requestMock.mockResolvedValue({ data: [
      first,
      { ...first, id: 499, code: 'B10', title: '单独补充的要点', content: '第二条说明', facts: [], basis_metrics: [] },
    ] });
    render(<MemoryRouter initialEntries={['/research/7huo06w2xp0']}>
      <BusinessCanvas business={xiaomiBusinesses[0]} />
    </MemoryRouter>, { wrapper: I18n });

    expect(await screen.findByRole('button', { name: /硬件体验与跨设备协同 · 单独补充的要点/ })).toBeTruthy();
    const panel = screen.getByRole('region', { name: '画布要素详情' });
    expect(within(panel).getByText('第二条说明')).toBeTruthy();
    expect(within(panel).getByText('手机靠价格、影像、性能和品牌分层竞争。')).toBeTruthy();
  });


  it.each(['B3', '362', '收入与盈利公式'])('selects a canvas entry from focus %s and renders references within revenue and follow-up text', async (focus) => {
    requestMock.mockResolvedValue({ data: [xiaomiItems[0], {
      ...xiaomiItems[1], content: '智能手机：见 V2。\nAIoT：参见 B1。', trend: '跟踪 R2。',
    }] });
    render(<MemoryRouter initialEntries={[`/research/7huo06w2xp0?focus=${encodeURIComponent(focus)}&business=E1`]}>
      <BusinessCanvas business={xiaomiBusinesses[0]} />
    </MemoryRouter>, { wrapper: I18n });

    const region = await screen.findByRole('region', { name: '画布要素详情' });
    expect(within(region).getByRole('heading', { name: '硬件销售与互联网变现' })).toBeTruthy();
    expect(within(region).getByRole('link', { name: 'V2' }).getAttribute('href')).toBe('/research/9bs71o36lbi?focus=V2&business=E1');
    expect(within(region).getByRole('link', { name: 'B1' }).getAttribute('href')).toBe('/research/7huo06w2xp0?focus=B1&business=E1');
    expect(within(region).getByRole('link', { name: 'R2' }).getAttribute('href')).toBe('/research/tmik34w2yp2?focus=R2');
    fireEvent.click(screen.getByRole('button', { name: /产品价值/ }));
    expect(within(region).getByRole('heading', { name: '硬件体验与跨设备协同' })).toBeTruthy();
  });

});
