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
    expect(parsed?.stats.linkTables).toBe(23);
    expect(parsed?.stats.views).toBe(44);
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
    const element = canvas?.fields.find(({ key }) => key === 'element');
    expect(element?.options).toEqual([
      '产品价值', '获客交付', '盈利公式', '成本结构', '资本循环',
    ]);
    const chain = parsed?.tables.find(({ name }) => name === 'vi_value_chain_base');
    expect(chain?.fields.find(({ key }) => key === 'position')?.options).toEqual(['上游', '本环节', '下游', '监管', '互补方']);
    expect(chain?.fields.find(({ key }) => key === 'trend')?.options).toEqual(['向好', '稳定', '承压']);
    expect(chain?.fields.find(({ key }) => key === 'parent_id')?.relationTitle).toBe('纵向产业链');
    expect(chain?.relations.map(({ label }) => label)).toEqual(['定性依据', '定量依据']);
    const entity = parsed?.tables.find(({ name }) => name === 'vi_entity_base');
    expect(entity?.fields.find(({ key }) => key === 'key_metrics')?.label).toBe('核心指标');
    expect(entity?.fields.find(({ key }) => key === 'relation')?.label).toBe('关系');
    expect(entity?.fields.find(({ key }) => key === 'value_chain_id')?.relationTitle).toBe('纵向产业链');
    // 关键企业已删除 as_of 与 source_id：期次写在 key_metrics 行内，溯源统一走依据。
    expect(entity?.fields.find(({ key }) => key === 'as_of')).toBeUndefined();
    expect(entity?.fields.find(({ key }) => key === 'source_id')).toBeUndefined();
    expect(entity?.relations.map(({ label }) => label)).toEqual(['定性依据', '定量依据']);

    const governance = parsed?.tables.find(({ name }) => name === 'vi_governance_base');
    expect(governance?.fields.find(({ key }) => key === 'element')?.options).toEqual([
      '股权治理', '管理激励', '资本配置', '披露财务',
    ]);
    expect(governance?.fields.find(({ key }) => key === 'element')?.required).toBe(true);
    expect(governance?.relations.map(({ label }) => label)).toEqual(['定性依据', '定量依据']);
    expect(parsed?.tables.some(({ name }) => name === 'vi_fit_score_base')).toBe(false);

    expect(parsed?.mappingSections.length).toBe(2);
    expect(parsed?.flowSteps.length).toBe(4);
    expect(parsed?.reviewGroups.length).toBe(2);
    expect(parsed?.tableToPages['vi_bs_item_base']).toContain('① 资产价值、④ 独立资产');
  });

  it('renders 获客交付 as one option and still accepts legacy separators', () => {
    render(<DataStructureView content={realContent} />);
    fireEvent.change(screen.getByLabelText('搜索表或字段'), { target: { value: 'vi_biz_model_base' } });
    const row = screen.getByText('element', { exact: true }).closest('tr')!;
    expect(within(row).getByText('获客交付', { exact: true })).toBeInTheDocument();
    expect(within(row).queryByText('获客', { exact: true })).not.toBeInTheDocument();
    expect(within(row).queryByText('交付', { exact: true })).not.toBeInTheDocument();

    const legacy = realContent.replace('可选值为企业｜股权', '可选值为企业、股权');
    const company = parseDataStructure(legacy)?.tables.find(({ name }) => name === 'vi_company_base');
    expect(company?.fields.find(({ key }) => key === 'capital_basis')?.options).toEqual(['企业', '股权']);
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

  it('annotates every field with a readable data type and required flag', () => {
    const parsed = parseDataStructure(realContent);
    const fields = parsed?.tables.flatMap((table) => table.fields) ?? [];
    expect(fields.length).toBeGreaterThan(0);

    const rawPgTypeFragments = ['varchar', 'character', 'timestamp', 'numeric', 'bigint', 'jsonb'];
    for (const field of fields) {
      expect(field.dataType).not.toBe('');
      for (const fragment of rawPgTypeFragments) {
        expect(field.dataType.toLowerCase()).not.toContain(fragment);
      }
    }

    const find = (table: string, key: string) =>
      parsed?.tables.find(({ name }) => name === table)?.fields.find((field) => field.key === key);

    expect(find('vi_company_base', 'code')?.dataType).toBe('单行文本');
    expect(find('vi_company_base', 'profile')?.dataType).toBe('多行文本');
    expect(find('vi_company_base', 'is_default')?.dataType).toBe('布尔值');
    expect(find('vi_company_base', 'as_of')?.dataType).toBe('日期');
    expect(find('vi_company_base', 'pe_ttm')?.dataType).toBe('数字');
    expect(find('vi_company_base', 'price_metric_id')?.dataType).toBe('关联');
    expect(find('vi_company_base', 'created_at')?.dataType).toBe('日期时间');
    expect(find('vi_setting_base', 'hurdle')?.dataType).toBe('比率');
    expect(find('vi_growth_base', 'revenue_plan')?.dataType).toBe('JSON');

    const capitalBasis = find('vi_company_base', 'capital_basis');
    expect(capitalBasis?.dataType).toBe('单选');
    expect(capitalBasis?.required).toBe(true);

    const id = find('vi_company_base', 'id');
    expect(id?.dataType).toBe('整数');
    expect(id?.required).toBe(true);
  });

  it('still parses legacy two-column field tables', () => {
    const legacy = realContent
      .replace('| 字段 | 类型 | 必填 | 用途 |\n|---|---|---|---|', '| 字段 | 用途 |\n|---|---|')
      .replace(
        '| `code` | 单行文本 | — | 证券代码。登记交易所后缀的证券标识，如 600900.SH |',
        '| `code` | 证券代码。登记交易所后缀的证券标识，如 600900.SH |',
      );
    expect(legacy).not.toBe(realContent);
    const field = parseDataStructure(legacy)
      ?.tables.find(({ name }) => name === 'vi_company_base')
      ?.fields.find(({ key }) => key === 'code');
    expect(field?.dataType).toBe('');
    expect(field?.required).toBe(false);
    expect(field?.label).toBe('证券代码');
  });

  it('renders the type column, required badges, and searches by type or required', () => {
    render(<DataStructureView content={realContent} />);
    expect(screen.getByRole('columnheader', { name: '类型' })).toBeInTheDocument();

    const searchInput = screen.getByLabelText('搜索表或字段');
    const sidebar = screen.getByLabelText('数据表目录');
    const selectTable = (name: string) => fireEvent.click(within(sidebar).getByText(name));
    const rowOf = (key: string) =>
      within(screen.getByRole('table')).getByText(key, { exact: true }).closest('tr')!;

    fireEvent.change(searchInput, { target: { value: '布尔值' } });
    selectTable('vi_company_base');
    expect(within(rowOf('is_default')).getByText('布尔值', { exact: true })).toBeInTheDocument();

    fireEvent.change(searchInput, { target: { value: 'JSON' } });
    selectTable('vi_growth_base');
    expect(within(rowOf('revenue_plan')).getByText('JSON', { exact: true })).toBeInTheDocument();

    fireEvent.change(searchInput, { target: { value: '必填' } });
    selectTable('vi_company_base');
    expect(within(rowOf('capital_basis')).getByText('必填', { exact: true })).toBeInTheDocument();

    // 主键自身非空，不再重复展示「必填」
    const idRow = rowOf('id');
    expect(within(idRow).getByText('PK', { exact: true })).toBeInTheDocument();
    expect(within(idRow).queryByText('必填', { exact: true })).not.toBeInTheDocument();
  });
});
