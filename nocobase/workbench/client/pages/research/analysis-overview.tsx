import { useApiClient } from '@nocobase/app-client';
import { useTranslation } from '@nocobase/i18n/client';
import { Alert, Empty, Skeleton, Tag } from 'antd';
import { useEffect, useState, type ReactNode } from 'react';
import { Link, useLocation, useSearchParams } from 'react-router';
import { Button } from '#components/ui/button';
import { catalog, failure, list, type Row, type TableBlock } from './model.js';
import { RecordDialog } from './record-table.js';
import { RichAnalysisText } from './rich-analysis-text.js';
import { analysisLink, type AnalysisPageTitle } from './reference-links.js';

const appendsByCollection = {
  vi_business: [],
  vi_biz_model: ['qual_basis', 'quant_basis'],
  vi_value_chain: ['qual_basis', 'quant_basis', 'parent'],
  vi_entity: ['qual_basis', 'quant_basis', 'value_chain'],
  vi_moat: ['qual_basis', 'quant_basis', 'metrics', 'judgments', 'business'],
  vi_governance: ['qual_basis', 'quant_basis'],
  vi_risk: ['judgments', 'metrics', 'qual_basis', 'quant_basis', 'business'],
  vi_judgment: ['qual_basis', 'quant_basis', 'metrics', 'moats', 'risks', 'bs_items', 'epvs', 'growths'],
};

export type OverviewProps = { companyCode: string; editBlock?: TableBlock };

export const relationRows = (value: unknown): Row[] => Array.isArray(value) ? value as Row[] : [];
export const present = (value: unknown) => value != null && String(value).trim() !== '' && value !== '—';
export function analysisPercent(value: unknown, locale?: string) {
  return present(value) && Number.isFinite(Number(value))
    ? Number(value).toLocaleString(locale, { style: 'percent', maximumFractionDigits: 2 })
    : '';
}

export const companyFilter = (companyCode: string) => ({ company_id: { $eq: { companyCode } } });

export function useAnalysisRows(collection: keyof typeof appendsByCollection, scope: {
  companyCode?: string; companyId?: string | number; businessId?: string | number;
}) {
  const api = useApiClient();
  const { companyCode, companyId, businessId } = scope;
  const [revision, setRevision] = useState(0);
  const [state, setState] = useState<{ key: string; rows?: Row[]; error?: unknown }>();
  const key = `${collection}:${companyCode ?? companyId}:${businessId ?? ''}`;
  useEffect(() => {
    let active = true;
    async function load() {
      const filter = {
        ...(companyCode ? companyFilter(companyCode) : { company_id: companyId }),
        ...(businessId == null ? {} : { business_id: businessId }),
      };
      const pageSize = 200;
      const sort = collection === 'vi_value_chain' ? 'id' : collection === 'vi_entity' ? 'name' : collection === 'vi_governance' ? 'id' : 'code';
      const input = { filter, appends: appendsByCollection[collection], sort, pageSize };
      const first = await list(api, collection, { ...input, count: true });
      const rows = [...first.data];
      for (let page = 2; active && rows.length < (first.total ?? 0); page++) {
        const next = await list(api, collection, { ...input, page });
        if (!next.data.length) break;
        rows.push(...next.data);
      }
      return sort === 'code'
        ? rows.sort((a, b) => String(a.code ?? '').localeCompare(String(b.code ?? ''), 'zh-CN', { numeric: true }))
        : rows;
    }
    void load().then((rows) => {
      if (active) setState({ key, rows });
    }, (error: unknown) => {
      if (active) setState({ key, error });
    });
    return () => { active = false; };
  }, [api, businessId, collection, companyCode, companyId, key, revision]);
  const current = state?.key === key ? state : undefined;
  return { rows: current?.rows, error: current?.error, revision, refresh: () => setRevision((value) => value + 1) };
}

export function useOverviewFocus() {
  const [params, setParams] = useSearchParams();
  const focus = params.get('focus')?.trim();
  return {
    focus,
    matches: (row: Row) => Boolean(focus && ((row.id != null && String(row.id) === focus) || row.code === focus)),
    select: (row?: Row) => setParams((previous) => {
      const next = new URLSearchParams(previous);
      if (row) next.set('focus', String(row.id));
      else next.delete('focus');
      return next;
    }, { replace: true }),
  };
}

export function OverviewState({ error, rows, children }: { error?: unknown; rows?: Row[]; children: ReactNode }) {
  const { t } = useTranslation();
  if (error) return <Alert type="error" showIcon message={t('researchAnalysis.loadFailed')} description={failure(error)} />;
  if (!rows) return <Skeleton active paragraph={{ rows: 5 }} />;
  if (!rows.length) return <Empty description={t('researchAnalysis.empty')} />;
  return children;
}

export function QuickEdit({ block, row, onSaved }: { block?: TableBlock; row: Row; onSaved: () => void }) {
  const { t } = useTranslation();
  const [open, setOpen] = useState(false);
  const { pathname } = useLocation();
  if (!block?.actions.edit || row.id == null || (block.viewOnly && row[block.viewOnly.field] === block.viewOnly.value)) return null;
  return <>
    <Button type="button" size="sm" variant="outline" onClick={() => setOpen(true)}>{t('researchAnalysis.edit')}</Button>
    {open && <RecordDialog block={block} dialog={{ mode: 'edit', row }}
      currentPageId={pathname.split('/').filter(Boolean).at(-1) ?? ''}
      onClose={() => setOpen(false)} onSaved={() => { setOpen(false); onSaved(); }} />}
  </>;
}

export function DetailHeading({ row, edit }: { row: Row; edit: ReactNode }) {
  return <div className="research-analysis-detail-heading">
    <div>
      {present(row.code) && <div className="research-chain-node-meta">{String(row.code)}</div>}
      <h2>{String(row.title ?? row.name ?? row.participant ?? '')}</h2>
    </div>
    {edit}
  </div>;
}

export function RecordFields({ collection, row, fields, labels, heading: Heading = 'h3' }: {
  collection: string; row: Row; fields: string[]; labels?: Record<string, string>; heading?: 'h3' | 'h4';
}) {
  return fields.filter((name) => present(row[name])).map((name) => (
    <section className="research-analysis-field" key={name}>
      <Heading>{labels?.[name] ?? catalog[collection].fields[name].title}</Heading>
      <p><RichAnalysisText text={String(row[name])} facts={relationRows(row.facts)} /></p>
    </section>
  ));
}

export function RecordTags({ row, fields }: { row: Row; fields: string[] }) {
  return <div className="research-analysis-tags">
    {fields.filter((name) => present(row[name])).map((name) => <Tag key={name}>{String(row[name])}</Tag>)}
  </div>;
}

export function AnalysisReferences({ title, destination, values }: { title: string; destination: AnalysisPageTitle; values: Row[] }) {
  const { pathname } = useLocation();
  const pageId = pathname.split('/').filter(Boolean).at(-1) ?? '';
  if (!values.length) return null;
  return <section className="research-analysis-field">
    <h3>{title}</h3>
    <ul className="research-analysis-references">
      {values.map((row) => {
        const href = analysisLink(pageId, destination, row);
        const label = [row.code, row.title ?? row.name].filter(present).join(' · ');
        return <li key={String(row.id)}>{href ? <Link className="research-ref-link" to={href}>{label}</Link> : label}</li>;
      })}
    </ul>
  </section>;
}

export function OverviewOptions({ rows, current, select, meta }: {
  rows: Row[]; current?: Row; select: (row: Row) => void; meta?: (row: Row) => string;
}) {
  return <div className="research-analysis-options research-chain-options">
    {rows.map((row) => {
      const title = String(row.title ?? row.name ?? row.participant ?? '');
      const code = present(row.code) ? String(row.code) : '';
      const detail = meta?.(row);
      return <button type="button" key={String(row.id)} aria-pressed={current?.id === row.id}
        aria-label={[code, title, detail].filter(Boolean).join(' · ')} title={title} onClick={() => select(row)}>
        {code && <small className="research-analysis-option-code">{code}</small>}
        <span className="research-analysis-option-title">{title}</span>
        {detail && <small>{detail}</small>}
      </button>;
    })}
  </div>;
}
