import type { ReactNode } from 'react';
import type { ApiClient } from '@nocobase/app-client';
import layoutJson from './layout.json';
import catalogJson from '../../../server/research/catalog.json';
import type { Field, Row } from '../../../server/research/data.js';

export type { Field, Row };
export type Menu = { id: string; title: string; icon?: string; items?: Menu[] };
export type Block =
  | { type: 'businessCanvas'; companyCode: string }
  | { type: 'chainOverview' }
  | { type: 'moatOverview' | 'riskMatrix' | 'judgmentOverview'; companyCode: string }
  | { type: 'governanceOverview'; companyCode: string }
  | { type: 'script'; script: string }
  | { type: 'chart'; id: string; title?: string; script: string }
  | { type: 'markdown'; content: string }
  | TableBlock;
export type TableBlock = {
  type: 'table';
  collection: string;
  description: string;
  fold?: string;
  createValues?: Row;
  columns: { field?: string; width?: number; script?: string; title?: string }[];
  scope?: Row;
  filters?: { field: string; defaultValue?: string; options?: { value: string; label: string; values: string[] }[] }[];
  viewOnly?: { field: string; value: string };
  sort: { field: string; direction: string }[];
  actions: { view?: string[]; add?: string[]; edit?: string[]; delete?: boolean; bulkDelete?: boolean };
  detail?: string;
  detailCompanyCode?: string;
};
export type Page = {
  id: string;
  title: string;
  documentTitle: string;
  businessEditorId?: string;
  businessAnalysis?: { companyCode: string; relatedPageId: string };
  tabs: { title: string; rows: { span: number; blocks: Block[] }[][] }[];
};

export const layout = layoutJson as unknown as { menu: Menu[]; pages: Record<string, Page> };
export const catalog = catalogJson as Record<string, { title: string; label: string; fields: Record<string, Field>; writable: string[]; required: string[] }>;

export const list = (api: ApiClient, name: string, input: Row = {}) =>
  api.request<{ data: Row[]; total?: number }>({ path: `/research/data/${name}/list`, method: 'POST', json: input });
export const save = (api: ApiClient, name: string, values: Row, id?: unknown) =>
  api.request<{ data: { id: number } }>({ path: `/research/data/${name}/save`, method: 'POST', json: { values, id } });
export const remove = (api: ApiClient, name: string, ids: unknown[]) =>
  api.request({ path: `/research/data/${name}/delete`, method: 'POST', json: { ids } });

export const failure = (error: unknown) => error instanceof Error ? error.message : String(error);
export type ScriptContext = {
  libs?: Record<string, unknown>;
  data?: { objects: Row[] };
  pagePrefix?: string;
  render?: (node: ReactNode) => void;
  request?: (input: { url: string; params?: Row; data?: Row }) => Promise<unknown>;
  getVar?: (path: string) => Promise<unknown>;
  makeResource?: (type: string) => unknown;
};
