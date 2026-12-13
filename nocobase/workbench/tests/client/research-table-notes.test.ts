import { describe, expect, it } from 'vitest';
import { catalog, layout, type Menu } from '../../client/pages/research/model.js';
import { tableNote } from '../../client/pages/research/table-notes-data.js';

const companies = layout.menu.filter((menu) => menu.items?.some((item) => item.title === '驾驶舱'));
const pilot = companies.find((menu) => menu.title === '腾讯音乐')!;

function pages(menu: Menu): Menu[] {
  return menu.items ? menu.items.flatMap(pages) : [menu];
}

function find(page: string, tab?: string) {
  return tableNote(pages(pilot).find((item) => item.title === page)!.id, tab)!;
}

describe('Tencent Music table notes', () => {
  it('covers every record table and the custom financial and valuation tables', () => {
    let count = 0;
    for (const item of pages(pilot)) {
      for (const tab of layout.pages[item.id].tabs) {
        const blocks = tab.rows.flatMap((row) => row.flatMap((column) => column.blocks));
        const tableCount = blocks.filter((block) => block.type === 'table').length;
        const isCustomTable = ['财务报表', '驾驶舱'].includes(item.title) || ['总览', '增长（编辑）'].includes(tab.title) && blocks.some((block) => block.type === 'script');
        if (!tableCount && !isCustomTable) continue;
        if (tableCount > 1) {
          for (const block of blocks) {
            if (block.type === 'table') expect(tableNote(item.id, tab.title, block.collection)?.storage).toContain(block.collection + '_base');
          }
        }
        const note = tableNote(item.id, tab.title);
        expect(note?.purpose).toBeTruthy();
        expect(note?.storage).toMatch(/vi_\w+/);
        expect(note?.incoming).toBeInstanceOf(Array);
        expect(note?.outgoing).toBeInstanceOf(Array);
        count++;
      }
    }
    expect(count).toBe(26);
    for (const company of companies.filter((menu) => menu !== pilot)) {
      for (const page of pages(company)) {
        for (const tab of layout.pages[page.id].tabs) {
          if (page.title !== '驾驶舱') expect(tableNote(page.id, tab.title)).toBeUndefined();
        }
      }
    }
  });

  it('documents the governance page and C15 on every company', () => {
    for (const company of companies) {
      const items = pages(company);
      expect(items.some(({ title }) => title === '价投适配度')).toBe(false);
      const dashboard = items.find(({ title }) => title === '驾驶舱')!;
      const blocks = layout.pages[dashboard.id].tabs[0].rows.flat().flatMap(({ blocks }) => blocks);
      expect(blocks.some(({ type }) => type === 'fitScore')).toBe(false);
      expect(blocks.some((block) => block.type === 'chart' && block.title?.includes('适配度'))).toBe(false);

      const analysis = company.items?.find(({ title }) => title === '基本面分析')?.items ?? [];
      expect(analysis.map(({ title }) => title)).toEqual(['商业模式', '产业与竞争', '竞争壁垒', '治理与回报', '风险分析']);
      const valuation = company.items?.find(({ title }) => title === '预测与估值')?.items ?? [];
      expect(valuation.map(({ title }) => title)).toEqual(['假设依据', '① 资产价值', '② 盈利能力', '③ 增长价值', '④ 独立资产', '⑤ 股权价值']);
      const page = layout.pages[items.find(({ title }) => title === '治理与回报')!.id];
      expect(page.tabs.map(({ title }) => title)).toEqual(['概览', '明细（编辑）']);
      expect(page.tabs[0].rows[0][0].blocks.map(({ type }) => type)).toEqual(['governanceOverview']);
      const table = page.tabs[1].rows.flat().flatMap(({ blocks }) => blocks)
        .find((block) => block.type === 'table')!;
      expect(table.collection).toBe('vi_governance');
      expect(table.columns.map(({ field }) => field)).toEqual(['element', 'title', 'analysis', 'counter']);
      expect(table.actions.edit).toEqual(['element', 'title', 'analysis', 'counter', 'company', 'qual_basis', 'quant_basis']);
      expect(table.actions.view).toEqual(['element', 'title', 'analysis', 'counter', 'company', 'qual_basis', 'quant_basis', 'updated_at']);
      expect(table.actions.add?.every((field) => field in catalog.vi_governance.fields)).toBe(true);
      expect(catalog.vi_governance.fields.element.options?.map(({ value }) => value)).toEqual([
        '股权治理', '管理激励', '资本配置', '披露财务',
      ]);
    }
    expect(catalog.vi_fit_score).toBeUndefined();
    const note = find('治理与回报', '明细（编辑）');
    expect(note.storage).toContain('vi_governance_base');
    expect(note.outgoing.map(({ fields }) => fields)).toEqual(expect.arrayContaining(['定性依据', '定量依据']));
    expect(note.incoming).toContainEqual({
      location: { group: '复核与维护', page: '质量自检', tab: undefined },
      fields: 'C15 治理与回报',
      method: 'calculated',
    });
    expect(find('驾驶舱').incoming).toEqual([]);
    expect(find('驾驶舱').remarks?.join(' ')).toMatch(/C15.*治理与回报/);
  });

  it('uses the information source page on every company menu', () => {
    expect(companies).toHaveLength(5);
    for (const company of companies) {
      const group = company.items?.find((item) => item.title === '资料与事实');
      const source = group?.items?.find((item) => item.title === '信息来源');
      expect(source).toBeDefined();
      expect(layout.pages[source!.id].title).toBe('信息来源');
      expect(layout.pages[source!.id].documentTitle).toBe(company.title + ' · 信息来源');
    }
    expect(catalog.vi_source.title).toBe('数据来源');
    expect(catalog.vi_fact.fields.source.title).toBe('数据来源');
    // 第一层分析表不再直连信息来源：关键企业的 source 已移除，溯源统一走依据。
    expect(catalog.vi_entity.fields.source).toBeUndefined();
    expect(catalog.vi_observation.fields.doc.title).toBe('数据来源');
    expect(catalog.vi_metric_value.fields.doc_title.title).toBe('数据来源');
  });

  it('keeps both industry editors aligned across all five companies', () => {
    expect(catalog.vi_value_chain.required).toEqual(['position', 'name']);
    expect(catalog.vi_value_chain.fields.parent.relation).toMatchObject({
      target: 'vi_value_chain', foreignKey: 'parent_id', label: 'name',
    });
    expect(catalog.vi_entity.required).toEqual(['name', 'value_chain_id']);
    expect(catalog.vi_entity.fields.key_metrics.kind).toBe('textarea');
    expect(catalog.vi_entity.fields.value_chain.relation).toMatchObject({
      target: 'vi_value_chain', foreignKey: 'value_chain_id', label: 'name',
    });
    for (const company of companies) {
      const page = pages(company).find(({ title }) => title === '产业与竞争')!;
      const tab = layout.pages[page.id].tabs.find(({ title }) => title === '明细（编辑）')!;
      const tables = tab.rows.flat().flatMap(({ blocks }) => blocks).filter((block) => block.type === 'table');
      expect(tables).toHaveLength(2);
      const [chain, peers] = tables;
      const chainColumns = ['position', 'name', 'participant', 'parent', 'trend', 'key_scale'];
      const chainFields = [...chainColumns, 'analysis', 'qual_basis', 'quant_basis'];
      expect(chain.columns.map(({ field }) => field)).toEqual(chainColumns);
      expect(chain.actions.add).toEqual(chainFields);
      expect(chain.actions.edit).toEqual([...chainFields, 'business']);
      expect(chain.actions.view).toEqual([...chainFields, 'business', 'company', 'updated_at']);
      expect(peers.columns.map(({ field }) => field)).toEqual(['name', 'value_chain', 'relation', 'segment', 'threat', 'trend']);
      for (const mode of ['add', 'edit', 'view'] as const) {
        expect(peers.actions[mode]).toEqual(expect.arrayContaining(['ticker', 'value_chain', 'relation', 'key_metrics', 'strategy', 'vs_us', 'qual_basis', 'quant_basis']));
        for (const table of tables) {
          expect(table.actions[mode]?.every((field) => field in catalog[table.collection].fields)).toBe(true);
        }
      }
    }
  });

  it('uses a single business editor under analysis for every company', () => {
    expect(catalog.vi_business.title).toBe('业务划分');
    for (const company of companies) {
      const business = pages(company).filter(({ id }) => {
        const blocks = layout.pages[id].tabs.flatMap(({ rows }) =>
          rows.flat().flatMap(({ blocks }) => blocks),
        );
        return blocks.some(
          (block) =>
            block.type === 'table' && block.collection === 'vi_business',
        );
      });
      const analysis = company.items?.find(
        ({ title }) => title === '基本面分析',
      )?.items;
      expect(business.map((page) => page.title)).toEqual(['商业模式']);
      expect(analysis?.some((item) => item.title === '业务划分')).toBe(false);
      const canvas = layout.pages[business[0].id];
      expect(canvas.tabs[0].rows[0][0].blocks[0].type).toBe('businessCanvas');
      const businessTable = canvas.tabs[1].rows.flat().flatMap(({ blocks }) => blocks)
        .find((block) => block.type === 'table' && block.collection === 'vi_business');
      expect(businessTable?.fold).toBe('业务范围');
      const businessFields = ['code', 'name', 'boundary', 'in_analysis', 'sort'];
      expect(businessTable?.columns.map(({ field }) => field)).toEqual(businessFields);
      expect(businessTable?.actions.add).toEqual(businessFields);
      expect(businessTable?.actions.edit).toEqual(businessFields);
      const equity = layout.pages[pages(company).find(({ title }) => title === '⑤ 股权价值')!.id];
      const settings = equity.tabs.find(({ title }) => title === '估值设置（编辑）')!.rows.flat().flatMap(({ blocks }) => blocks)
        .find((block) => block.type === 'table' && block.collection === 'vi_company');
      expect(settings?.actions.edit).toContain('capital_basis');
      const chain = layout.pages[analysis!.find(({ title }) => title === '产业与竞争')!.id];
      expect(chain.tabs.map(({ title }) => title)).toEqual(['概览', '明细（编辑）']);
      expect(chain.tabs[0].rows[0][0].blocks[0].type).toBe('chainOverview');
      expect(chain.tabs[1].rows.flat().flatMap(({ blocks }) => blocks).map((block) => block.type === 'table' && block.fold))
        .toEqual(['产业链', '关键企业']);
    }
    const location = { group: '基本面分析', page: '商业模式', tab: '明细（编辑）' };
    expect(find('商业模式', '明细（编辑）').outgoing).toContainEqual({
      fields: '所属业务',
      method: 'association',
      location,
    });
    expect(find('② 盈利能力', '调整后利润表（编辑）').outgoing).toContainEqual({
      fields: '业务',
      method: 'association',
      location,
    });
  });

  it('opens all five fundamental modules and the valuation assumption hub with current blocks', () => {
    for (const company of companies) {
      const analysis = company.items?.find(({ title }) => title === '基本面分析')?.items ?? [];
      const valuation = company.items?.find(({ title }) => title === '预测与估值')?.items ?? [];
      expect(analysis.map(({ id }) => layout.pages[id].tabs[0].rows[0][0].blocks[0].type)).toEqual([
        'businessCanvas', 'chainOverview', 'moatOverview', 'governanceOverview', 'riskMatrix',
      ]);
      expect(layout.pages[valuation[0].id].tabs[0].rows[0][0].blocks[0].type).toBe('judgmentOverview');
      const allPages = [...analysis, ...valuation];
      const editBlock = (pageTitle: string) => layout.pages[allPages.find(({ title }) => title === pageTitle)!.id]
        .tabs[1].rows[0][0].blocks.find((block) => block.type === 'table')!;
      expect(editBlock('竞争壁垒').actions.view).toEqual(expect.arrayContaining(['judgments', 'metrics', 'qual_basis', 'quant_basis']));
      expect(editBlock('风险分析').actions.view).toEqual(expect.arrayContaining(['judgments', 'metrics', 'qual_basis', 'quant_basis']));
      expect(editBlock('治理与回报').actions.view).toEqual(expect.arrayContaining(['qual_basis', 'quant_basis']));
      expect(editBlock('假设依据').actions.view).toEqual(expect.arrayContaining(['qual_basis', 'quant_basis', 'metrics', 'risks']));
      expect(editBlock('假设依据').actions.edit).toContain('risks');
      expect(editBlock('商业模式').actions.view).not.toContain('metric');
    }
  });

  it('uses the simplified source register layout across every company', () => {
    const { fields } = catalog.vi_source;
    expect(fields.classification.options?.map(({ value }) => value)).toEqual([
      '财报', '行情', '公司公告', '业绩交流', '监管文件', '行业资料', '外部研究',
    ]);
    for (const retired of ['source_type', 'reliability', 'source_category', 'material_type', 'reliability_grade', 'retrieved_on']) {
      expect(fields[retired]).toBeUndefined();
    }
    const sourceFields = ['title', 'classification', 'publisher', 'publish_date', 'verify_status', 'summary', 'notes', 'url'];
    for (const company of companies) {
      const sourcePage = pages(company).find(({ title }) => title === '信息来源')!;
      const table = layout.pages[sourcePage.id].tabs
        .flatMap(({ rows }) => rows.flat().flatMap(({ blocks }) => blocks))
        .find((block) => block.type === 'table')!;
      const order = table.columns.map(({ field }) => field);
      expect(order).toEqual(['code', ...sourceFields]);
      expect(table.filters?.map(({ field }) => field)).toEqual(['classification', 'verify_status']);
      expect(table.actions.view).toContain('code');
      for (const action of [table.actions.add, table.actions.view, table.actions.edit]) {
        expect(action).toEqual(expect.arrayContaining(sourceFields));
      }
      expect(table.actions.add).toContain('company');
    }
  });

  it('keeps both shared data entry points and omits tabs hidden on single-tab pages', () => {
    expect(find('信息来源').outgoing).toEqual([]);
    expect(find('信息来源').incoming.filter((ref) => ref.method === 'association').map(({ location }) => location)).toEqual([
      { group: '资料与事实', page: '定性事实', tab: '全部事实' },
      { group: '宏观数据', page: '高频数据', tab: undefined },
      { group: '框架与后台 › 采集', page: '数据（全部指标）', tab: undefined },
    ]);
  });

  it('documents the four indicator detail tables and their source document column', () => {
    for (const tab of ['定期经营', '高频经营', '财务指标', '宏观与市场']) {
      const detail = find('定量指标', tab).detail;
      expect(detail?.storage).toContain('vi_observation_base');
      expect(detail?.outgoing).toContainEqual({
        fields: '数据来源', method: 'display',
        location: { group: '资料与事实', page: '信息来源', tab: undefined },
      });
      expect(find('信息来源').incoming).toContainEqual({
        fields: '数据来源', method: 'display',
        location: { group: '资料与事实', page: '定量指标', tab: '点「查看」' },
      });
    }
  });

  it('shows the financial statement source as a remark', () => {
    expect(find('财务报表').remarks).toEqual([
      '数据来源：年度 20-F，季度业绩公告及正式中期报表。',
      expect.stringContaining('资产 → 权益 → 负债'),
      expect.stringContaining('总权益及总负债'),
    ]);
    expect(find('财务报表').outgoing).toEqual([]);
    expect(find('定量指标', '财务指标').outgoing).toContainEqual({
      fields: '报表公式指标的最新值、最新统计时间、趋势、数据条数、状态',
      method: 'calculated',
      location: { group: '资料与事实', page: '财务报表', tab: undefined },
    });

  });

  it('uses the wall record for business tests and valuation evidence', () => {
    expect(catalog.vi_moat.fields.monitoring.title).toBe('检验与跟踪');
    expect(catalog.vi_judgment.fields.moats.relation?.target).toBe('vi_moat');
    expect(find('假设依据', '明细（编辑）').outgoing).toContainEqual({
      fields: '依据壁垒',
      method: 'association',
      location: { group: '基本面分析', page: '竞争壁垒', tab: '明细（编辑）' },
    });
    expect(layout.menu.flatMap(pages).some(({ title }) => title === '核心论点')).toBe(false);
    expect(catalog.vi_thesis).toBeUndefined();
  });

  it('keeps analyst references on the analysis side of the fact boundary', () => {
    const analysis = new Set(['vi_biz_model', 'vi_value_chain', 'vi_entity', 'vi_moat', 'vi_risk', 'vi_governance', 'vi_judgment']);
    for (const collection of ['vi_source', 'vi_business', 'vi_event', 'vi_fact', 'vi_metric', 'vi_observation', 'vi_fin_stmt', 'vi_fin_history', 'vi_metric_value']) {
      for (const field of Object.values(catalog[collection].fields)) {
        expect(analysis.has(field.relation?.target ?? '')).toBe(false);
      }
    }
    for (const field of ['tracked_by', 'tracked_codes']) {
      expect(catalog.vi_metric.fields[field]).toBeUndefined();
    }
    expect(catalog.vi_judgment.fields.metrics.relation?.target).toBe('vi_metric');
    expect(catalog.vi_risk.fields.metrics.relation?.target).toBe('vi_metric');
    expect(catalog.vi_moat.fields.metrics.relation?.target).toBe('vi_metric');
    expect(catalog.vi_moat.fields.metrics.relation?.through).toBe('vi_lnk_moat_metrics');
    expect(catalog.vi_judgment.fields.qual_basis.relation?.target).toBe('vi_fact');
    expect(catalog.vi_judgment.fields.quant_basis.relation?.target).toBe('vi_metric');
    for (const table of ['vi_biz_model', 'vi_value_chain', 'vi_entity', 'vi_moat', 'vi_risk', 'vi_governance', 'vi_judgment']) {
      expect(catalog[table].fields.qual_basis.relation?.through).toBe(`vi_lnk_${table.slice(3)}_qual_basis`);
      expect(catalog[table].fields.quant_basis.relation?.through).toBe(`vi_lnk_${table.slice(3)}_quant_basis`);
    }
    expect(catalog.vi_entity.fields.as_of).toBeUndefined();
    expect(catalog.vi_entity.fields.source).toBeUndefined();

    for (const tab of ['定期经营', '高频经营', '财务指标', '宏观与市场']) {
      const note = find('定量指标', tab);
      expect(note.outgoing.some(({ location }) => location.group === '基本面分析')).toBe(false);
      expect(note.incoming.map(({ fields }) => fields)).toEqual(expect.arrayContaining(['跟踪指标', '预警指标']));
    }
  });

  it('distinguishes the fact association from the reverse event rollup', () => {
    const event = find('定性事实', '事项');
    const fact = find('定性事实', '全部事实');
    expect(event.storage).toContain('vi_event_base');
    expect(event.outgoing).toEqual([{
      fields: '侧面数、最近日期', method: 'calculated',
      location: { group: '资料与事实', page: '定性事实', tab: '全部事实' },
    }]);
    expect(event.incoming).toEqual([{
      fields: '所属事项', method: 'association',
      location: { group: '资料与事实', page: '定性事实', tab: '全部事实' },
    }]);
    expect(fact.incoming).toContainEqual({ ...event.outgoing[0], location: { group: '资料与事实', page: '定性事实', tab: '事项' } });
    expect(fact.outgoing).toContainEqual({ ...event.incoming[0], location: { group: '资料与事实', page: '定性事实', tab: '事项' } });
  });
});
