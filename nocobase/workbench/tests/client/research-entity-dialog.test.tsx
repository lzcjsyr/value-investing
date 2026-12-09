import { TestI18nProvider, createTestI18nRuntime } from '@nocobase/i18n/testing';
import { fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import type { ReactNode } from 'react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import zhCN from '../../client/locales/zh-CN.js';
import { layout, type Row, type TableBlock } from '../../client/pages/research/model.js';
import { RecordDialog } from '../../client/pages/research/record-table.js';

const request = vi.fn();
const api = { request };
vi.mock('@nocobase/app-client', () => ({ useApiClient: () => api }));

const runtime = await createTestI18nRuntime({
  locale: 'zh-CN', application: { namespace: '@nocobase/app-template-default', resources: zhCN },
});
const I18n = ({ children }: { children: ReactNode }) => <TestI18nProvider runtime={runtime}>{children}</TestI18nProvider>;
const optionSelector = '.ant-select-item-option-content';
const selfNode: Row = { id: 23, name: '本业务环节', participant: '梯级电站', position: '本环节', business_id: 16 };
const nodes: Row[] = [
  selfNode,
  { id: 20, name: '云服务', participant: '云服务商', position: '上游', business_id: 16 },
  { id: 21, name: '购电', participant: '电网购电', position: '下游', business_id: 16 },
  { id: 30, name: '其他业务供给', position: '上游', business_id: 90 },
  { id: 31, name: '下游业务环节', position: '下游', business_id: 17 },
];
const businesses: Row[] = [{ id: 16, name: '本业务', company_id: 1 }, { id: 17, name: '下游业务', company_id: 1 }];

function entityBlock(): TableBlock {
  const block = layout.pages.i9r038m23ia.tabs[1].rows.flat().flatMap(({ blocks }) => blocks)
    .find((item): item is TableBlock => item.type === 'table' && item.collection === 'vi_entity')!;
  return { ...block, createValues: { company_id: 1, business_id: 16 } };
}

function renderDialog(block: TableBlock, dialog: { mode: 'add' | 'edit'; row?: Row }) {
  return render(<MemoryRouter initialEntries={['/research/i9r038m23ia']}>
    <RecordDialog block={block} dialog={dialog} currentPageId='i9r038m23ia' onClose={() => {}} onSaved={() => {}} />
  </MemoryRouter>, { wrapper: I18n });
}

const open = (dialog: HTMLElement, label: string) => fireEvent.mouseDown(within(dialog).getByRole('combobox', { name: label }));
const choose = async (dialog: HTMLElement, label: string, option: string) => {
  open(dialog, label);
  fireEvent.click(await screen.findByText(option, { selector: optionSelector }));
};
const saved = () => request.mock.calls.filter(([call]) => call.path === '/research/data/vi_entity/save');

describe('key entity dialog', () => {
  beforeEach(() => {
    request.mockReset();
    vi.stubGlobal('matchMedia', vi.fn(() => ({
      matches: false, addListener: vi.fn(), removeListener: vi.fn(),
      addEventListener: vi.fn(), removeEventListener: vi.fn(),
    })));
    request.mockImplementation(async ({ path, json }) => {
      if (path.endsWith('/save')) return { data: { id: json.id ?? 61 } };
      if (path.includes('/vi_business/')) return { data: businesses };
      if (!path.includes('/vi_value_chain/')) return { data: [] };
      // 弹窗按 id 查一次所选环节的方向
      if (json.filter?.id != null) return { data: nodes.filter((row) => row.id === json.filter.id) };
      const conditions: Row[] = json.filter.$and ?? [];
      const scope = conditions.find((item) => 'business_id' in item)?.business_id;
      const excluded = (conditions.find((item) => 'id' in item)?.id as Row | undefined)?.$ne;
      return { data: nodes.filter((row) => row.business_id === scope && row.id !== excluded) };
    });
  });

  it('keeps every chain node of the business selectable for an entity, including the one sharing its id', async () => {
    renderDialog(entityBlock(), { mode: 'edit', row: { id: 20, name: '同名企业', relation: '直接竞争', company_id: 1, business_id: 16 } });
    const dialog = await screen.findByRole('dialog');
    await waitFor(() => expect(request).toHaveBeenCalledWith(expect.objectContaining({
      path: '/research/data/vi_value_chain/list',
      json: expect.objectContaining({ filter: { $and: [{ company_id: 1 }, { business_id: 16 }] } }),
    })));
    open(dialog, '所属环节');
    expect(await screen.findByText('[上游] 云服务 — 云服务商', { selector: optionSelector })).toBeTruthy();
    expect(screen.getByText('[下游] 购电 — 电网购电', { selector: optionSelector })).toBeTruthy();
    expect(screen.getByText('[本环节] 本业务环节 — 梯级电站', { selector: optionSelector })).toBeTruthy();
    expect(screen.queryByText('[上游] 其他业务供给', { selector: optionSelector })).toBeNull();
  });

  it('hides the relation for an external stage and submits relation as null', async () => {
    renderDialog(entityBlock(), { mode: 'edit', row: { id: 61, name: '甲企业', relation: '直接竞争', company_id: 1, business_id: 16 } });
    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).queryByRole('combobox', { name: '关系' })).toBeNull();
    await choose(dialog, '所属环节', '[上游] 云服务 — 云服务商');
    await waitFor(() => expect(within(dialog).queryByRole('combobox', { name: '关系' })).toBeNull());
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    await waitFor(() => expect(saved()).toHaveLength(1));
    expect(saved()[0][0].json).toEqual({ id: 61, values: { value_chain: 20, relation: null } });
  });

  it('prefills the chain node from the selected node and keeps the relation out of an added record', async () => {
    renderDialog(entityBlock(), { mode: 'add', row: { value_chain_id: 20 } });
    const dialog = await screen.findByRole('dialog');
    await waitFor(() => expect(within(dialog).getByText('[上游] 云服务 — 云服务商')).toBeTruthy());
    expect(within(dialog).queryByRole('combobox', { name: '关系' })).toBeNull();
    fireEvent.change(within(dialog).getByRole('textbox', { name: '名称' }), { target: { value: '新企业' } });
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    await waitFor(() => expect(saved()).toHaveLength(1));
    expect(saved()[0][0].json.values).toMatchObject({
      name: '新企业', value_chain: 20, relation: null, company_id: 1, business_id: 16,
    });
  });

  it('requires the chain node first, then the relation for the self stage', async () => {
    renderDialog(entityBlock(), { mode: 'add' });
    const dialog = await screen.findByRole('dialog');
    fireEvent.change(within(dialog).getByRole('textbox', { name: '名称' }), { target: { value: '横向企业' } });
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    expect(await within(dialog).findByText('请填写所属环节')).toBeTruthy();
    expect(saved()).toHaveLength(0);
    await choose(dialog, '所属环节', '[本环节] 本业务环节 — 梯级电站');
    await waitFor(() => expect(within(dialog).getByRole('combobox', { name: '关系' })).toBeTruthy());
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    expect(await within(dialog).findByText('请填写关系')).toBeTruthy();
    expect(saved()).toHaveLength(0);
    await choose(dialog, '关系', '直接竞争');
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    await waitFor(() => expect(saved()).toHaveLength(1));
    expect(saved()[0][0].json.values).toMatchObject({ name: '横向企业', value_chain: 23, relation: '直接竞争' });
  });

  it('requires a relation for the self stage node passed in with the row', async () => {
    renderDialog(entityBlock(), { mode: 'add', row: { value_chain_id: selfNode.id, value_chain: selfNode } });
    const dialog = await screen.findByRole('dialog');
    // 传入环节对象时首帧即知方向，无需再查一次
    expect(within(dialog).getByRole('combobox', { name: '关系' })).toBeTruthy();
    fireEvent.change(within(dialog).getByRole('textbox', { name: '名称' }), { target: { value: '同业企业' } });
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    expect(await within(dialog).findByText('请填写关系')).toBeTruthy();
    expect(saved()).toHaveLength(0);
    await choose(dialog, '关系', '标杆对标');
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    await waitFor(() => expect(saved()).toHaveLength(1));
    expect(saved()[0][0].json.values).toMatchObject({
      name: '同业企业', value_chain: 23, relation: '标杆对标', company_id: 1, business_id: 16,
    });
  });

  it('resolves the stage direction of a node picked from the dropdown', async () => {
    renderDialog(entityBlock(), { mode: 'add', row: { value_chain_id: selfNode.id, value_chain: selfNode } });
    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByRole('combobox', { name: '关系' })).toBeTruthy();
    await choose(dialog, '所属环节', '[上游] 云服务 — 云服务商');
    await waitFor(() => expect(within(dialog).queryByRole('combobox', { name: '关系' })).toBeNull());
    fireEvent.change(within(dialog).getByRole('textbox', { name: '名称' }), { target: { value: '上游企业' } });
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    await waitFor(() => expect(saved()).toHaveLength(1));
    expect(saved()[0][0].json.values).toMatchObject({ name: '上游企业', value_chain: 20, relation: null });
  });

  it('clears the chain node when the business changes so the scoped foreign key cannot fail', async () => {
    renderDialog(entityBlock(), { mode: 'edit', row: { id: 61, name: '甲企业', value_chain_id: 20, company_id: 1, business_id: 16 } });
    const dialog = await screen.findByRole('dialog');
    await waitFor(() => expect(within(dialog).getByText('[上游] 云服务 — 云服务商')).toBeTruthy());
    await choose(dialog, '所属业务', '下游业务');
    await waitFor(() => expect(within(dialog).queryByText('[上游] 云服务 — 云服务商')).toBeNull());
    expect(within(dialog).queryByRole('combobox', { name: '关系' })).toBeNull();
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    expect(await within(dialog).findByText('请填写所属环节')).toBeTruthy();
    expect(saved()).toHaveLength(0);
    await choose(dialog, '所属环节', '[下游] 下游业务环节');
    await waitFor(() => expect(within(dialog).queryByRole('combobox', { name: '关系' })).toBeNull());
    fireEvent.click(within(dialog).getByRole('button', { name: /保\s*存/ }));
    await waitFor(() => expect(saved()).toHaveLength(1));
    expect(saved()[0][0].json).toEqual({ id: 61, values: { business: 17, value_chain: 31, relation: null } });
  });
});
