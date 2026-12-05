import { fireEvent, render, screen, within } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { DataStructureView } from '../../client/pages/research/data-structure.js';
import { parseDataStructure } from '../../client/pages/research/data-structure-parser.js';
import layoutJson from '../../client/pages/research/layout.json';

function getDataStructureContent(): string {
  const layout = layoutJson as {
    menu: { title: string; items?: { id: string; title: string }[] }[];
    pages: Record<string, { tabs: { rows: { blocks: { type: string; content?: string }[] }[][] }[] }>;
  };
  const group = layout.menu.find((item) => item.title === '框架与后台');
  const entry = group?.items?.find((item) => item.title === '数据结构');
  const page = entry ? layout.pages[entry.id] : undefined;
  const block = page?.tabs[0]?.rows[0]?.[0]?.blocks[0];
  if (!block || block.type !== 'markdown' || !block.content) {
    throw new Error('layout.json 中未找到「数据结构」Markdown 区块');
  }
  return block.content;
}

describe('DataStructureView', () => {
  const realContent = getDataStructureContent();

  it('parses all tables, stats, mappings, flow steps, and review groups from layout.json', () => {
    const parsed = parseDataStructure(realContent);
    expect(parsed).not.toBeNull();
    expect(parsed?.stats.businessTables).toBe(24);
    expect(parsed?.stats.supportTables).toBe(3);
    expect(parsed?.stats.linkTables).toBe(18);
    expect(parsed?.stats.views).toBe(46);
    expect(parsed?.stats.matViews).toBe(2);
    expect(parsed?.tables).toHaveLength(27);

    const company = parsed?.tables.find((t) => t.name === 'vi_company_base');
    expect(company?.fields.length).toBeGreaterThan(20);
    expect(company?.relations).toHaveLength(1);
    const valueLayer = company?.fields.find((f) => f.key === 'value_layer');
    expect(valueLayer?.options).toEqual(['资产价值', '盈利能力价值', '含增长价值']);
    const priceMetric = company?.fields.find((f) => f.key === 'price_metric_id');
    expect(priceMetric?.kind).toBe('fk');
    expect(priceMetric?.relationTitle).toBe('指标定义');

    const capitalBasis = company?.fields.find((field) => field.key === 'capital_basis');
    expect(capitalBasis?.options).toEqual(['企业', '股权']);
    const business = parsed?.tables.find(({ name }) => name === 'vi_business_base');
    expect(business?.fields.map(({ key }) => key).sort())
      .toEqual(['boundary', 'code', 'company_id', 'created_at', 'id', 'in_analysis', 'name', 'sort', 'updated_at']);
    expect(business?.relations).toHaveLength(0);

    const canvas = parsed?.tables.find(({ name }) => name === 'vi_biz_model_base');
    expect(canvas?.fields).toHaveLength(10);
    expect(canvas?.fields.some(({ key }) => key === 'metric')).toBe(false);
    const position = parsed?.tables.find(({ name }) => name === 'vi_value_chain_base')?.fields.find(({ key }) => key === 'position');
    expect(position?.options).toEqual(['上游供给', '渠道与流量', '下游客户', '互补方', '监管']);

    expect(parsed?.mappingSections.length).toBe(2);
    expect(parsed?.flowSteps.length).toBe(4);
    expect(parsed?.reviewGroups.length).toBe(2);
    expect(parsed?.tableToPages['vi_bs_item_base']).toContain('① 资产价值、④ 独立资产');
  });

  it('supports searching fields, toggling system columns, and jumping across tabs and relations', () => {
    render(<DataStructureView content={realContent} />);

    // Overview stats visible
    expect(screen.getByText('数据库结构总览')).toBeInTheDocument();
    expect(screen.getByText('业务基础表')).toBeInTheDocument();

    // Search by field name
    const searchInput = screen.getByLabelText('搜索表或字段');
    fireEvent.change(searchInput, { target: { value: 'classification' } });

    const sidebar = screen.getByLabelText('数据表目录');
    expect(within(sidebar).getByText('vi_source_base')).toBeInTheDocument();
    expect(within(sidebar).getByText('命中 1 列')).toBeInTheDocument();
    expect(screen.getAllByText('classification').length).toBeGreaterThan(0);

    // Toggle only matched fields
    const onlyMatchedSwitch = screen.getByLabelText('仅看命中字段');
    expect(screen.getByText('publisher')).toBeInTheDocument();
    fireEvent.click(onlyMatchedSwitch);
    expect(screen.queryByText('publisher')).not.toBeInTheDocument();
    fireEvent.click(onlyMatchedSwitch);

    // Toggle hide system fields
    const hideSwitch = screen.getByLabelText('隐藏系统字段');
    expect(screen.getByText('created_at')).toBeInTheDocument();
    fireEvent.click(hideSwitch);
    expect(screen.queryByText('created_at')).not.toBeInTheDocument();

    // Switch to 页面对应 and jump to vi_fact_base by clicking code chip
    fireEvent.click(screen.getByText('页面对应'));
    expect(screen.getByText('各公司页面')).toBeInTheDocument();
    const factLink = screen.getAllByRole('button', { name: 'vi_fact_base' })[0];
    fireEvent.click(factLink);

    // Should navigate back to tables tab with vi_fact_base selected
    expect(screen.getByRole('heading', { level: 3, name: '定性事实' })).toBeInTheDocument();

    // Switch to 数据流向 and 简化建议
    fireEvent.click(screen.getByText('数据流向'));
    expect(screen.getByText('股权价值及检查')).toBeInTheDocument();

    fireEvent.click(screen.getByText('简化建议'));
    expect(screen.getByText('哪些表值得复核')).toBeInTheDocument();
    expect(screen.getByText('优先退役')).toBeInTheDocument();
  });

  it('falls back to plain markdown when content does not match data structure format', () => {
    render(<DataStructureView content={'## 普通文档\n\n这是一段普通说明。'} />);
    expect(screen.getByRole('heading', { level: 2, name: '普通文档' })).toBeInTheDocument();
    expect(screen.getByText('这是一段普通说明。')).toBeInTheDocument();
  });
});
