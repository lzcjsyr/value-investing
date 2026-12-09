import { useTranslation } from '@nocobase/i18n/client';
import { ArrowUpRight, ChevronDown } from 'lucide-react';
import { useState } from 'react';
import { Link, useLocation } from 'react-router';
import type { Row } from './model.js';
import { factLink, metricDisplayCode, metricLink, shortRefCode } from './reference-links.js';

const INITIAL_METRICS = 8;
const str = (value: unknown) => typeof value === 'string' ? value.trim() : '';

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

export function MetricReferences({ values, title }: { values: Row[]; title?: string }) {
  const [expanded, setExpanded] = useState(false);
  const { t } = useTranslation();
  const { pathname } = useLocation();
  const pageId = pathname.split('/').filter(Boolean).at(-1) ?? '';
  if (values.length === 0) return null;
  const visible = expanded ? values : values.slice(0, INITIAL_METRICS);
  const hiddenCount = values.length - visible.length;

  return <div className='research-canvas-section'>
    <div className='research-canvas-section-head'>
      <h4>{title ?? t('researchAnalysis.quantBasis')}</h4>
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
    {values.length > INITIAL_METRICS && <button type='button' className='research-canvas-expand' aria-expanded={expanded} onClick={() => setExpanded(!expanded)}>
      {hiddenCount > 0 ? t('researchAnalysis.moreMetrics', { count: values.length, hidden: hiddenCount }) : t('researchAnalysis.fewerMetrics')}
    </button>}
  </div>;
}

export function FactReferences({ values }: { values: Row[] }) {
  const { t } = useTranslation();
  const { pathname } = useLocation();
  const pageId = pathname.split('/').filter(Boolean).at(-1) ?? '';
  if (values.length === 0) return null;

  return <div className='research-canvas-section'>
    <div className='research-canvas-section-head'>
      <h4>{t('researchAnalysis.qualBasis')}</h4>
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
