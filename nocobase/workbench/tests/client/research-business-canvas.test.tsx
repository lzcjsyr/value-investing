import { fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { MemoryRouter, useLocation } from 'react-router';
import { BusinessCanvas } from '../../client/pages/research/business-canvas.js';
import { BusinessScopeHeader, useBusinessScope } from '../../client/pages/research/business-scope.js';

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
    research_market: '智能手机市场',
    sort: 0,
    name: '手机 × AIoT',
    boundary: '包括智能手机、IoT 与生活消费产品、互联网服务和本分部其他相关业务。',
    asset_boundary: '共享品牌、新零售、账户和操作系统。',
  },
  {
    id: 4,
    company_id: 21,
    code: 'S4',
    research_market: '中国智能电动汽车',
    sort: 4,
    name: '智能电动汽车',
    boundary: '汽车及相关服务，不含 AI、大模型、芯片与机器人。',
    asset_boundary: '汽车工厂及生产设施的经营贡献包含在稳态盈利中。',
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
    code: 'B2',
    element: '价值主张',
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
    code: 'B5',
    element: '收入来源',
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
    code: 'B2',
    element: '价值主张',
    title: '整车产品与智能体验',
    content: '整车性能、安全、设计和车内体验决定购车价值。',
    trend: '',
    facts: [],
    basis_metrics: [],
  },
  {
    id: 398,
    business_id: 4,
    code: 'B5',
    element: '收入来源',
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

    render(<MemoryRouter initialEntries={['/research/7huo06w2xp0']}><CanvasPage /></MemoryRouter>);

    await waitFor(() => {
      expect(screen.getByRole('heading', { name: '手机 × AIoT' })).toBeTruthy();
    });

    // Shows asset boundary and formatted live metrics with collapse toggle after 8 items
    expect(screen.getByText('共享品牌、新零售、账户和操作系统。')).toBeTruthy();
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

    // Selecting 收入来源 renders structured stream descriptions inside the detail panel (not hidden)
    fireEvent.click(screen.getByRole('button', { name: /收入来源/ }));
    const detail = screen.getByRole('region', { name: '画布要素详情' });
    expect(within(detail).getByRole('heading', { name: '硬件销售与互联网变现' })).toBeTruthy();
    expect(within(detail).getByText('出货量 × 平均售价。')).toBeTruthy();
    expect(within(detail).getByText('421.19 亿元')).toBeTruthy();

    // Switching to 智能电动汽车 keeps 收入来源 selected for side-by-side comparison
    fireEvent.click(screen.getByText('智能电动汽车'));
    await waitFor(() => expect(screen.getByRole('heading', { name: '智能电动汽车' })).toBeTruthy());
    const carDetail = screen.getByRole('region', { name: '画布要素详情' });
    expect(within(carDetail).getByRole('heading', { name: '整车交付与相关服务' })).toBeTruthy();
    expect(within(carDetail).getByText('104,199 辆')).toBeTruthy();
    expect(screen.queryByRole('link', { name: '产业链与五力' })).toBeNull();
    expect(screen.getByText('?business=S4')).toBeTruthy();
    expect(sessionStorage.getItem('research-business:01810.HK')).toBe('S4');
  });

  it('hides business switcher header for single-business companies', async () => {
    sessionStorage.clear();
    requestMock.mockImplementation(async ({ path }: { path: string }) => {
      if (path.includes('vi_business')) return { data: [xiaomiBusinesses[0]] };
      if (path.includes('vi_biz_model')) return { data: xiaomiItems.filter(({ business_id }) => business_id === 35) };
      return { data: [] };
    });

    render(<MemoryRouter><CanvasPage /></MemoryRouter>);

    await waitFor(() => {
      expect(screen.getByRole('heading', { name: '手机 × AIoT' })).toBeTruthy();
    });

    expect(screen.queryByText('业务')).toBeNull();
    expect(screen.queryByRole('link', { name: '产业链与五力' })).toBeNull();
  });
});
