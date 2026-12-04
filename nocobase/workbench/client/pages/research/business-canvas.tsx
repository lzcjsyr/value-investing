import { useApiClient } from '@nocobase/app-client';
import { Alert, Empty, Skeleton } from 'antd';
import { ArrowUpRight, ChevronDown, Eye } from 'lucide-react';
import { useEffect, useMemo, useRef, useState } from 'react';
import { Link, useLocation } from 'react-router';
import { failure, list, type Row } from './model.js';
import type { ResearchBusiness } from './business-scope.js';
import { factLink, metricDisplayCode, metricLink, shortRefCode } from './reference-links.js';

const sections = [
  { id: 'value', title: '客户与价值', subtitle: '为谁创造什么价值', elements: ['客户细分', '价值主张', '客户关系'] },
  { id: 'delivery', title: '交付与资源', subtitle: '如何交付与支撑', elements: ['渠道通路', '核心资源', '关键业务', '重要合作'] },
  { id: 'economics', title: '收入与成本', subtitle: '钱怎么来与怎么花', elements: ['收入来源', '成本结构'] },
] as const;

type Tone = 'value' | 'delivery' | 'income' | 'cost';
type StreamLine = { name: string; description: string };

const INITIAL_METRICS = 8;

const str = (value: unknown) => typeof value === 'string' ? value.trim() : '';
const idStr = (value: unknown) => typeof value === 'string' || typeof value === 'number' ? String(value) : '';

function elementTone(element: string): Tone {
  if (element === '收入来源') return 'income';
  if (element === '成本结构') return 'cost';
  if (['客户细分', '价值主张', '客户关系'].includes(element)) return 'value';
  return 'delivery';
}

function sectionTitleFor(element: string): string {
  return sections.find((section) => (section.elements as readonly string[]).includes(element))?.title ?? '';
}

function parseStreams(content: string): StreamLine[] {
  return content
    .split('\n')
    .map((line) => line.trim())
    .filter(Boolean)
    .map((line) => {
      const separator = line.indexOf('：');
      if (separator > 0 && separator <= 24) {
        return { name: line.slice(0, separator).trim(), description: line.slice(separator + 1).trim() };
      }
      return { name: '', description: line };
    });
}

function formatMetricValue(value: unknown, unit: string): string {
  if (value === null || value === undefined || value === '') return '';
  const num = Number(value);
  if (!Number.isFinite(num)) return str(value);
  const formatted = num.toLocaleString('zh-CN', { maximumFractionDigits: 2 });
  if (!unit) return formatted;
  return unit === '%' ? `${formatted}%` : `${formatted} ${unit}`;
}

function verifyTone(status: string): 'verified' | 'pending' | 'neutral' {
  if (status === '已核验') return 'verified';
  if (status === '待核验') return 'pending';
  return 'neutral';
}

export function MetricReferences({ values, expanded, onToggle }: {
  values: Row[]; expanded: boolean; onToggle: () => void;
}) {
  const { pathname } = useLocation();
  const pageId = pathname.split('/').filter(Boolean).at(-1) ?? '';
  if (values.length === 0) return null;
  const visible = expanded ? values : values.slice(0, INITIAL_METRICS);
  const hiddenCount = values.length - visible.length;

  return <div className='research-canvas-section'>
    <div className='research-canvas-section-head'>
      <h4>依据指标</h4>
      <span className='research-canvas-count'>{values.length}</span>
    </div>
    <div className='research-canvas-metrics'>
      {visible.map((row) => {
        const name = str(row.name) || str(row.title);
        const code = metricDisplayCode(row);
        const unit = str(row.unit);
        const formattedValue = formatMetricValue(row.latest_value, unit);
        const periodMeta = [str(row.latest_period), str(row.display_basis)].filter(Boolean).join(' · ');
        const href = metricLink(pageId, row);
        const content = <>
          <div className='research-canvas-metric-top'>
            <div className='research-canvas-metric-name'>{name}</div>
            {(code || href) && <span className='research-canvas-metric-code' title={code || undefined}>
              {code && (row.company_id === null ? code : shortRefCode(code))}
              {href && <ArrowUpRight size={12} aria-hidden='true' />}
            </span>}
          </div>
          {(formattedValue || periodMeta) && <div className='research-canvas-metric-reading'>
            {formattedValue && <span className='research-canvas-metric-value'>{formattedValue}</span>}
            {periodMeta && <span className='research-canvas-metric-period'>{periodMeta}</span>}
          </div>}
        </>;
        return href
          ? <Link to={href} className='research-canvas-metric-card research-canvas-metric-link' key={String(row.id)}
              title={code ? `${code} · 查看指标明细` : '查看指标明细'}>{content}</Link>
          : <div className='research-canvas-metric-card' key={String(row.id)}>{content}</div>;
      })}
    </div>
    {values.length > INITIAL_METRICS && <button type='button' className='research-canvas-expand' onClick={onToggle}>
      {hiddenCount > 0 ? `展开全部 ${values.length} 项指标（还有 ${hiddenCount} 项）` : '收起部分指标'}
    </button>}
  </div>;
}

export function FactReferences({ values }: { values: Row[] }) {
  const { pathname } = useLocation();
  const pageId = pathname.split('/').filter(Boolean).at(-1) ?? '';
  if (values.length === 0) return null;

  return <div className='research-canvas-section'>
    <div className='research-canvas-section-head'>
      <h4>依据事实</h4>
      <span className='research-canvas-count'>{values.length}</span>
    </div>
    <div className='research-canvas-facts'>
      {values.map((row) => {
        const title = str(row.title) || str(row.name);
        const factNumber = str(row.code);
        const occurredAt = str(row.occurred_at) || str(row.period);
        const status = str(row.verify_status);
        const statement = str(row.statement);
        const tone = verifyTone(status);
        const href = factLink(pageId, row);

        const head = <>
          <span className='research-canvas-fact-dot' data-status={tone} aria-hidden='true' />
          {factNumber && <span className='research-canvas-fact-code' title={factNumber}>{shortRefCode(factNumber)}</span>}
          <span className='research-canvas-fact-title'>{title}</span>
          <span className='research-canvas-fact-meta'>
            {occurredAt && <span className='research-canvas-fact-period'>{occurredAt}</span>}
            {status && <span className='research-canvas-fact-status' data-status={tone}>{status}</span>}
            {statement && <ChevronDown className='research-canvas-fact-chevron' size={14} aria-hidden='true' />}
          </span>
        </>;

        if (!statement) {
          return href
            ? <Link to={href} className='research-canvas-fact research-canvas-fact-static research-canvas-fact-link' key={String(row.id)}>{head}</Link>
            : <div className='research-canvas-fact research-canvas-fact-static' key={String(row.id)}>{head}</div>;
        }
        return <details className='research-canvas-fact' key={String(row.id)}>
          <summary>{head}</summary>
          <div className='research-canvas-fact-body'>
            <p>{statement}</p>
            {(occurredAt || href) && <div className='research-canvas-fact-foot'>
              {occurredAt ? <span className='research-canvas-fact-date'>发生时间：{occurredAt}</span> : <span />}
              {href && <Link to={href} className='research-canvas-fact-source-link'>
                查看原事实与来源{factNumber ? `（${factNumber}）` : ''} →
              </Link>}
            </div>}
          </div>
        </details>;
      })}
    </div>
  </div>;
}

function CanvasDetail({ items, selected, setSelected }: {
  items: Row[]; selected: string; setSelected: (element: string) => void;
}) {
  const panelRef = useRef<HTMLElement>(null);
  const [expandedDetailId, setExpandedDetailId] = useState<string | null>(null);

  const income = items.find((item) => item.element === '收入来源');
  const detail = items.find((item) => item.element === selected) ?? items.find((item) => item.element === '价值主张') ?? income ?? items[0];
  const detailId = idStr(detail?.id);
  const metricsExpanded = expandedDetailId === detailId;
  const detailElement = str(detail?.element);
  const detailTone = elementTone(detailElement);
  const detailSection = sectionTitleFor(detailElement);
  const text = str(detail?.content);
  const trend = str(detail?.trend);
  const code = str(detail?.code);
  const facts = Array.isArray(detail?.facts) ? (detail.facts as Row[]) : [];
  const metrics = Array.isArray(detail?.basis_metrics) ? (detail.basis_metrics as Row[]) : [];
  const incomeLines = useMemo(() => parseStreams(str(income?.content)), [income?.content]);

  const selectElement = (element: string, shouldScrollMobile = true) => {
    setSelected(element);
    if (shouldScrollMobile && typeof window.matchMedia === 'function' && window.matchMedia('(max-width: 820px)').matches) {
      requestAnimationFrame(() => panelRef.current?.scrollIntoView({ behavior: 'smooth', block: 'nearest' }));
    }
  };

  return <div className='research-canvas-grid'>
      <div className='research-canvas-elements' role='navigation' aria-label='商业模式九要素'>
        {sections.map(({ id, title, subtitle, elements }) => {
          const groupItems = elements.flatMap((element) => {
            const item = items.find((row) => row.element === element);
            return item ? [{ element, item }] : [];
          });
          if (groupItems.length === 0) return null;
          return <section className='research-canvas-group' key={id} data-zone={id}>
            <div className='research-canvas-group-head'>
              <span className='research-canvas-zone-dot' data-tone={id === 'economics' ? 'income' : id} aria-hidden='true' />
              <h3>{title}</h3>
              <span className='research-canvas-group-sub'>{subtitle}</span>
            </div>
            <div className='research-canvas-group-list'>
              {groupItems.map(({ element, item }) => {
                const factCount = Array.isArray(item.facts) ? item.facts.length : 0;
                const metricCount = Array.isArray(item.basis_metrics) ? item.basis_metrics.length : 0;
                const hasTrend = Boolean(str(item.trend));
                const tone = elementTone(element);
                const metaParts = [
                  factCount > 0 ? `${factCount} 事实` : '',
                  metricCount > 0 ? `${metricCount} 指标` : '',
                ].filter(Boolean);
                return <button type='button' key={element} className='research-canvas-row'
                  data-tone={tone}
                  aria-pressed={detailElement === element}
                  aria-controls='research-canvas-detail'
                  onClick={() => selectElement(element)}>
                  <span className='research-canvas-tag' data-tone={tone}>{element}</span>
                  <strong className='research-canvas-row-title'>{str(item.title) || element}</strong>
                  <span className='research-canvas-row-meta'>
                    {hasTrend && <span className='research-canvas-watch-dot' title='含跟踪重点' aria-label='含跟踪重点' />}
                    {metaParts.length > 0 && <span className='research-canvas-row-counts'>{metaParts.join(' · ')}</span>}
                  </span>
                </button>;
              })}
            </div>
          </section>;
        })}
      </div>

      <section ref={panelRef} className='research-canvas-detail' id='research-canvas-detail'
        data-tone={detailTone} aria-label='画布要素详情' aria-live='polite'>
        <div className='research-canvas-detail-head'>
          <div className='research-canvas-detail-badges'>
            <span className='research-canvas-detail-pill' data-tone={detailTone}>{detailElement}</span>
            {detailSection && <span className='research-canvas-detail-group'>{detailSection}</span>}
          </div>
          {code && <span className='research-canvas-code'>{code}</span>}
        </div>
        <h3>{str(detail?.title) || detailElement}</h3>

        {detail === income && incomeLines.length > 1 ? (
          <div className='research-canvas-detail-streams'>
            {incomeLines.map((stream) => (
              <div className='research-canvas-detail-stream' key={`${stream.name}:${stream.description}`}>
                {stream.name && <strong>{stream.name}</strong>}
                <span>{stream.description}</span>
              </div>
            ))}
          </div>
        ) : text ? (
          <p className='research-canvas-body'>{text}</p>
        ) : null}

        {trend && <div className='research-canvas-observe'>
          <div className='research-canvas-observe-head'>
            <Eye size={14} aria-hidden='true' />
            <h4>跟踪重点</h4>
          </div>
          <p>{trend}</p>
        </div>}

        <MetricReferences values={metrics} expanded={metricsExpanded}
          onToggle={() => setExpandedDetailId((current) => current === detailId ? null : detailId)} />
        <FactReferences values={facts} />

        {!trend && metrics.length === 0 && facts.length === 0 && (
          <p className='research-canvas-empty-hint'>暂未关联跟踪重点、依据事实或指标，可切至「明细（编辑）」补充。</p>
        )}
      </section>
    </div>;
}

export function BusinessCanvas({ business }: { business: ResearchBusiness }) {
  const api = useApiClient();
  const [state, setState] = useState<{ businessId?: ResearchBusiness['id']; items?: Row[]; error?: unknown }>({});
  const [selected, setSelected] = useState('价值主张');
  const businessId = business.id;

  useEffect(() => {
    let active = true;
    void list(api, 'vi_biz_model', {
      filter: { company_id: business.company_id, business_id: businessId },
      appends: ['facts', 'basis_metrics'],
      pageSize: 100,
    }).then(({ data }) => {
      if (active) setState({ businessId, items: data });
    }, (error: unknown) => { if (active) setState({ businessId, error }); });
    return () => { active = false; };
  }, [api, business.company_id, businessId]);

  const current = state.businessId === businessId ? state : undefined;
  const items = current?.items;
  const error = current?.error;

  const summary = useMemo(() => {
    if (!items) return { facts: 0, metrics: 0 };
    const factIds = new Set<string>();
    const metricIds = new Set<string>();
    for (const item of items) {
      if (Array.isArray(item.facts)) {
        for (const f of item.facts as Row[]) factIds.add(String(f.id));
      }
      if (Array.isArray(item.basis_metrics)) {
        for (const m of item.basis_metrics as Row[]) metricIds.add(String(m.id));
      }
    }
    return { facts: factIds.size, metrics: metricIds.size };
  }, [items]);

  if (error) return <Alert type='error' showIcon message='商业模式画布读取失败' description={failure(error)} />;
  if (!items) return <Skeleton active paragraph={{ rows: 8 }} />;
  if (!items.length) return <Empty description='可在明细中添加该业务的画布要素' />;

  const boundary = str(business.boundary);
  const assetBoundary = str(business.asset_boundary);

  return <article className='research-canvas'>
    <header className='research-canvas-hero'>
      <div className='research-canvas-hero-top'>
        <div className='research-canvas-hero-heading'>
          <h2>{str(business.name)}</h2>
          {(summary.facts > 0 || summary.metrics > 0) && <div className='research-canvas-hero-stats' aria-label='画布证据统计'>
            {summary.facts > 0 && <span>{summary.facts} 条事实</span>}
            {summary.metrics > 0 && <span>{summary.metrics} 项指标</span>}
          </div>}
        </div>

      </div>
      {boundary && <p className='research-canvas-boundary'>{boundary}</p>}
      {assetBoundary && <div className='research-canvas-asset-boundary'>
        <span>经营资产与投入</span>
        <p>{assetBoundary}</p>
      </div>}
    </header>
    <CanvasDetail items={items} selected={selected} setSelected={setSelected} />
  </article>;
}
