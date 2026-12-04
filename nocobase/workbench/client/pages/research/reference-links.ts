import { layout, type Row } from './model.js';

const sharedMetricPrefix = 'GLOBAL-';

export function metricDisplayCode(metric: Row): string {
  const code = typeof metric.code === 'string' ? metric.code.trim() : '';
  return code && metric.company_id === null && !code.startsWith(sharedMetricPrefix)
    ? sharedMetricPrefix + code
    : code;
}

// The public identifier includes ownership. Queries still use the stored metric code.
export function metricCodeFilter(keyword: string, exact = false): Row {
  const match = (code: string) => exact ? code : { $includes: code };
  const upper = keyword.toUpperCase();
  if (!exact && upper === 'GLOBAL') return { company_id: null, code: { $notEmpty: true } };
  if (!upper.startsWith(sharedMetricPrefix)) return { code: match(keyword) };
  const suffix = keyword.slice(sharedMetricPrefix.length);
  if (!exact && !suffix) return { company_id: null, code: { $notEmpty: true } };
  return { company_id: null, $or: [{ code: match(suffix) }, { code: match(keyword) }] };
}

type MenuNode = { id: string; title: string; items?: MenuNode[] };

function collectPages(items: readonly MenuNode[] | undefined, result: { id: string; title: string }[] = []) {
  for (const item of items ?? []) {
    if (item.items?.length) {
      collectPages(item.items, result);
    } else {
      result.push({ id: item.id, title: item.title });
    }
  }
  return result;
}

const pageSiblings = new Map<string, Map<string, string>>();

for (const group of layout.menu) {
  const pages = collectPages(group.items);
  const byTitle = new Map<string, string>();
  for (const page of pages) {
    if (!byTitle.has(page.title)) byTitle.set(page.title, page.id);
  }
  for (const page of pages) {
    pageSiblings.set(page.id, byTitle);
  }
}

export function companyPageId(currentPageId: string, title: '定性事实' | '定量指标'): string | undefined {
  return pageSiblings.get(currentPageId)?.get(title);
}

export function shortRefCode(code: string): string {
  const trimmed = code.trim();
  const unifiedMatch = trimmed.match(/-([SFDT]\d+)$/);
  if (unifiedMatch) return unifiedMatch[1];
  const metricMatch = trimmed.match(/^[0-9A-Z]+\.[A-Z]+\.(.+)$/);
  if (metricMatch) return metricMatch[1];
  return trimmed;
}

export function factLink(currentPageId: string, fact: Row): string | undefined {
  const pageId = companyPageId(currentPageId, '定性事实');
  const key = (typeof fact.code === 'string' && fact.code.trim()) || (fact.id != null ? String(fact.id) : '');
  if (!pageId || !key) return undefined;
  return `/research/${pageId}?tab=facts&focus=${encodeURIComponent(key)}`;
}

export function metricLink(currentPageId: string, metric: Row): string | undefined {
  const pageId = companyPageId(currentPageId, '定量指标');
  const key = metricDisplayCode(metric) || (metric.id != null ? String(metric.id) : '');
  if (!pageId || !key) return undefined;
  return `/research/${pageId}?focus=${encodeURIComponent(key)}`;
}
