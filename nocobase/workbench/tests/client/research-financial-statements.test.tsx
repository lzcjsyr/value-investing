import * as antd from 'antd';
import React from 'react';
import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { financialStatementSeries, tencentStatementOrder } from '../../client/pages/research/financial-statement-series.js';

const wrappers = import.meta.glob(
  '../../client/pages/research/blocks/view-financial-statements-*.jsx',
  {
    eager: true,
    import: 'default',
  },
);

const quarterEnds: Record<string, string> = {
  Q1: '03-31',
  Q2: '06-30',
  Q3: '09-30',
  Q4: '12-31',
};
const row = (
  stmt: string,
  item: string,
  period: string,
  amount: number | null,
) => ({
  stmt,
  item,
  period,
  amount,
  currency: 'CNY',
  unit: '亿元',
  seq: 1,
  period_end: period.slice(0, 4) + '-' + quarterEnds[period.slice(4)],
});

describe('financial statement data', () => {
  it('uses reported year-end values, matching cumulative periods and balance-sheet values', () => {
    const { annual, ttm } = financialStatementSeries(
      [
        row('利润表', '营业收入', '2025Q2', 100),
        row('利润表', '营业收入', '2025Q4', 230),
        row('利润表', '营业收入', '2026Q2', 115),
        row('利润表', '营业收入', '2026Q3', 185),
        row('利润表', '营业成本', '2025Q4', -150),
        row('现金流量表', '经营活动现金流量净额', '2025Q4', 55),
        row('现金流量表', '购置物业厂房及设备', '2025Q4', -5),
        row('现金流量表', '购置无形资产', '2025Q4', -3),
        row('现金流量表', '购置无形资产', '2026Q3', null),
        row('现金流量表', '支付给母公司股东的股息', '2025Q4', -6),
        row('现金流量表', '回购普通股支付的款项', '2025Q4', -2),
        row('现金流量表', '支付给非控股股东的股息', '2025Q4', -9),
        row('资产负债表', '现金及现金等价物', '2026Q2', 30),
        row('资产负债表', '短期存款', '2026Q2', 11),
        row('资产负债表', '中长期存款', '2026Q2', 3),
      ],
      '01698.HK',
    );

    expect(annual.revenue['2025']).toBe(230);
    expect(annual.cost_of_sales['2025']).toBe(150);
    expect(annual.cfo['2025'] - annual.capex['2025']).toBe(47);
    expect(annual.dividend_total['2025']).toBe(8);
    expect(ttm.revenue).toMatchObject({ '2025Q4': 230, '2026Q2': 245 });
    expect(ttm.revenue['2026Q3']).toBeUndefined();
    expect(ttm.capex['2026Q3']).toBeUndefined();
    expect(ttm.cash['2026Q2']).toBe(44);
  });

  it('does not treat an aggregate cash-flow line as shareholder distributions', () => {
    const { annual } = financialStatementSeries(
      [row('现金流量表', '分配股利、利润或偿付利息所支付的现金', '2025Q4', 12)],
      '600900.SH',
    );
    expect(annual.dividend_total).toEqual({});
  });

  it('loads all five pages without any quantitative-indicator request', async () => {
    const renderPage = vi.fn();
    const request = vi.fn(async ({ url }: { url: string }) => {
      switch (url) {
        case 'vi_company:list':
          return { data: { data: [{ id: 17, currency: '人民币' }] } };
        case 'vi_fin_stmt:list':
          return { data: { data: [] } };
        default:
          throw new Error('Unexpected request ' + url);
      }
    });

    expect(Object.keys(wrappers)).toHaveLength(5);
    for (const run of Object.values(wrappers) as Array<
      (ctx: unknown) => Promise<void>
    >) {
      request.mockClear();
      renderPage.mockClear();
      await run({ request, render: renderPage, libs: { React, antd } });
      expect(request.mock.calls.map(([input]) => input.url)).toEqual([
        'vi_company:list',
        'vi_fin_stmt:list',
        'vi_fin_stmt:list',
        'vi_fin_stmt:list',
      ]);
      expect(renderPage).toHaveBeenCalledOnce();
    }
  });

  it('places historical debt and expense lines within their original statement sections', () => {
    const makeRows = (statement: string, period: string, items: string[]) =>
      items.map((item, index) => ({ ...row(statement, item, period, 1), seq: index + 1 }));
    const periods = ['2026Q3', '2025Q4'];
    const balance = '资产负债表';
    expect(tencentStatementOrder(balance, [
      ...makeRows(balance, '2026Q3', ['总权益', '长期借款', '非流动负债合计', '应付账款', '短期借款',
        '应交所得税', '流动负债合计', '总负债', '总权益及总负债']),
      ...makeRows(balance, '2025Q4', ['总权益', '非流动负债合计', '应付账款', '应付票据（流动）',
        '应交所得税', '流动负债合计', '总负债', '总权益及总负债']),
    ], periods)).toEqual([
      '总权益', '长期借款', '非流动负债合计', '应付账款', '短期借款', '应付票据（流动）',
      '应交所得税', '流动负债合计', '总负债', '总权益及总负债',
    ]);
    const income = '利润表';
    expect(tencentStatementOrder(income, [
      ...makeRows(income, '2026Q3', ['其他利得及损失净额', '经营利润', '税前利润']),
      ...makeRows(income, '2025Q4', ['其他利得及损失净额', '股份支付', '经营利润', '可回售股份公允价值变动', '税前利润']),
    ], periods)).toEqual(['其他利得及损失净额', '股份支付', '经营利润', '可回售股份公允价值变动', '税前利润']);
  });

  it('groups Tencent Music expense disclosures after the operating expense total', async () => {
    const run = wrappers[
      '../../client/pages/research/blocks/view-financial-statements-01698-hk.jsx'
    ] as (ctx: unknown) => Promise<void>;
    const income = [
      row('利润表', '经营费用合计', '2025Q4', -48.57),
      row('利润表', '利息收入', '2025Q4', 10.54),
      row('利润表', '服务成本（附注）', '2025Q4', 113.49),
      row('利润表', '其他经营成本费用（测算差额）', '2025Q4', 58.51),
    ].map((value, index) => ({ ...value, seq: index + 1 }));
    let page: React.ReactNode;
    await run({
      request: async ({ url, params }: { url: string; params: { filter: string } }) => {
        const filter = JSON.parse(params.filter);
        const data = url === 'vi_company:list' ? [{ id: 17, currency: '人民币' }]
          : filter.stmt.$eq === '利润表' ? income : [];
        return { data: { data } };
      },
      render(node: React.ReactNode) { page = node; },
      libs: { React, antd },
    });
    vi.stubGlobal('matchMedia', () => ({
      matches: false,
      addListener() {},
      removeListener() {},
    }));
    try {
      const { container } = render(page);
      expect(screen.queryByText('其中：营业成本与经营费用拆分')).not.toBeInTheDocument();
      fireEvent.click(screen.getByRole('radio', { name: '全部科目' }));
      const rows = Array.from(
        container.querySelectorAll('.vi-fs tbody tr[data-row-key] > td:first-child'),
        (cell) => cell.textContent,
      );
      expect(rows).toEqual([
        '经营费用合计', '其中：营业成本与经营费用拆分', '服务成本（附注）',
        '其他经营成本费用（测算差额）', '利息收入',
      ]);
    } finally {
      vi.unstubAllGlobals();
    }
  });

  it('shows the printed dash on a disclosed cash flow row with no amount', async () => {
    const run = wrappers[
      '../../client/pages/research/blocks/view-financial-statements-01698-hk.jsx'
    ] as (ctx: unknown) => Promise<void>;
    let page: React.ReactNode;
    await run({
      request: async ({ url, params }: { url: string; params: { filter: string } }) => ({
        data: { data: url === 'vi_company:list' ? [{ id: 17, currency: '人民币' }]
          : JSON.parse(params.filter).stmt.$eq === '现金流量表'
            ? [{ ...row('现金流量表', '发行可回售股份所得款项', '2020Q4', null), notes: '原报列示：—' }]
            : [] },
      }),
      render(node: React.ReactNode) { page = node; },
      libs: { React, antd },
    });
    vi.stubGlobal('matchMedia', () => ({ matches: false, addListener() {}, removeListener() {} }));
    try {
      render(page);
      fireEvent.click(screen.getByRole('radio', { name: '现金流量表' }));
      fireEvent.click(screen.getByRole('radio', { name: '全部科目' }));
      const detail = screen.getByRole('row', { name: /发行可回售股份所得款项/ });
      expect(detail.querySelector('td:last-child')?.textContent).toBe('—');
    } finally {
      vi.unstubAllGlobals();
    }
  });

  it('separates Tencent Music assets, equity and liabilities in both detail modes', async () => {
    const run = wrappers[
      '../../client/pages/research/blocks/view-financial-statements-01698-hk.jsx'
    ] as (ctx: unknown) => Promise<void>;
    const balance = [
      '商誉', '非流动资产合计', '存货', '流动资产合计', '总资产',
      '归属于母公司股东权益合计', '非控股权益', '总权益',
      '应付票据（非流动）', '非流动负债合计', '应付账款', '流动负债合计',
      '总负债', '总权益及总负债',
    ].map((item, seq) => ({ ...row('资产负债表', item, '2025Q4', 10), seq }));
    let page: React.ReactNode;
    await run({
      request: async ({ url, params }: { url: string; params: { filter: string } }) => {
        const filter = JSON.parse(params.filter);
        const data = url === 'vi_company:list' ? [{ id: 17, currency: '人民币' }]
          : filter.stmt.$eq === '资产负债表' ? balance : [];
        return { data: { data } };
      },
      render(node: React.ReactNode) { page = node; },
      libs: { React, antd },
    });
    vi.stubGlobal('matchMedia', () => ({
      matches: false,
      addListener() {},
      removeListener() {},
    }));
    try {
      const { container } = render(page);
      fireEvent.click(screen.getByRole('radio', { name: '资产负债表' }));
      const shownRows = () => Array.from(
        container.querySelectorAll('.vi-fs tbody tr[data-row-key] > td:first-child'),
        (cell) => cell.textContent,
      );
      const calculated = new Set(['流动比率', '资产负债率', '有息负债余额']);
      expect(shownRows().filter((item) => !calculated.has(item ?? ''))).toEqual([
        '资产', '非流动资产', '非流动资产合计', '流动资产', '流动资产合计', '总资产',
        '权益', '归属于母公司股东权益合计', '总权益',
        '负债', '非流动负债', '非流动负债合计', '流动负债', '流动负债合计', '总负债', '总权益及总负债',
      ]);
      fireEvent.click(screen.getByRole('radio', { name: '全部科目' }));
      const labelRows = shownRows();
      expect(labelRows.slice(0, 12)).toEqual([
        '资产', '非流动资产', '商誉', '非流动资产合计', '流动资产', '存货', '流动资产合计', '总资产',
        '权益', '归属于母公司股东权益合计', '非控股权益', '总权益',
      ]);
      expect(labelRows.slice(12, 17)).toEqual([
        '负债', '非流动负债', '应付票据（非流动）', '非流动负债合计', '流动负债',
      ]);
      expect(screen.getByRole('heading', { level: 3, name: '权益' })).toBeInTheDocument();
    } finally {
      vi.unstubAllGlobals();
    }
  });

  it('shows a reported revenue row and the summary calculated from that same row', async () => {
    const path =
      '../../client/pages/research/blocks/view-financial-statements-600900-sh.jsx';
    let page: React.ReactNode;
    const request = async ({
      url,
      params,
    }: {
      url: string;
      params: { filter: string };
    }) => {
      if (url === 'vi_company:list')
        return { data: { data: [{ id: 17, currency: '人民币' }] } };
      if (url === 'vi_fin_stmt:list') {
        const data =
          JSON.parse(params.filter).stmt.$eq === '利润表'
            ? [row('利润表', '营业收入', '2025Q4', 200)]
            : [];
        return { data: { data } };
      }
      throw new Error('Unexpected request ' + url);
    };
    const run = wrappers[path] as (ctx: unknown) => Promise<void>;
    await run({
      request,
      render(node: React.ReactNode) {
        page = node;
      },
      libs: { React, antd },
    });
    vi.stubGlobal('matchMedia', () => ({
      matches: false,
      addListener() {},
      removeListener() {},
    }));
    try {
      render(page);
      expect(
        screen.getByRole('cell', { name: '200.00', exact: true }),
      ).toBeInTheDocument();
      const summary = screen.getByText('200.0');
      const details = screen.getByText('报表明细', { exact: true });
      expect(summary.compareDocumentPosition(details)).toBe(
        Node.DOCUMENT_POSITION_FOLLOWING,
      );
    } finally {
      vi.unstubAllGlobals();
    }
  });
});
