import { expect, it } from 'vitest';
import { layout, type TableBlock } from '../../client/pages/research/model.js';

it('keeps fact filters and metric source fields consistent across company pages', () => {
  const pages = Object.values(layout.pages);
  const facts = pages.filter((page) => page.title === '定性事实');
  const metrics = pages.filter((page) => page.title === '定量指标');
  expect(facts).toHaveLength(5);
  expect(metrics).toHaveLength(5);
  for (const page of facts) {
    const [events, allFacts] = page.tabs.map((tab) => tab.rows[0][0].blocks[0] as TableBlock);
    expect(events.filters?.[0].options?.map((option) => option.value)).toEqual(['跟踪中', '已结束']);
    expect(allFacts.filters?.map((filter) => filter.field)).toEqual(['category', 'verify_status']);
    expect(allFacts.columns.map((column) => column.field)).toEqual([
      'code', 'event', 'title', 'category', 'occurred_at', 'statement', 'verify_status', 'source',
    ]);
  }
  for (const page of metrics) {
    const table = page.tabs[0].rows[0][0].blocks[0] as TableBlock;
    expect(table.columns.map((column) => column.field ?? column.title)).toEqual([
      'code', 'name', '趋势', 'category', 'display_basis', 'latest_period', 'latest_value',
      'unit', 'obs_count', 'state',
    ]);
    for (const fields of [table.actions.view, table.actions.edit]) {
      expect(fields).toEqual(expect.arrayContaining(['source_kind', 'source_name']));
    }
  }
});
