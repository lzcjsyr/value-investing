import { Alert, Empty, Skeleton } from 'antd';
import { Eye } from 'lucide-react';
import { useMemo, useRef, useState } from 'react';
import { failure, type Row, type TableBlock } from './model.js';
import type { ResearchBusiness } from './business-scope.js';
import { FactReferences, MetricReferences } from './evidence-references.js';
import { QuickEdit, relationRows, useAnalysisRows, useOverviewFocus } from './analysis-overview.js';
import { RichAnalysisText } from './rich-analysis-text.js';

const sections = [
  { id: 'value', title: '客户与价值', subtitle: '为谁创造什么价值', elements: ['客户细分', '价值主张', '客户关系'] },
  { id: 'delivery', title: '交付与资源', subtitle: '如何交付与支撑', elements: ['渠道通路', '核心资源', '关键业务', '重要合作'] },
  { id: 'economics', title: '收入与成本', subtitle: '钱怎么来与怎么花', elements: ['收入来源', '成本结构'] },
] as const;

type Tone = 'value' | 'delivery' | 'income' | 'cost';
type StreamLine = { name: string; description: string };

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

function CanvasDetail({ items, selected, setSelected, editBlock, refresh }: {
  items: Row[]; selected: string; setSelected: (element: string) => void; editBlock?: TableBlock; refresh: () => void;
}) {
  const panelRef = useRef<HTMLElement>(null);
  const detailElement = str((items.find((item) => item.element === selected)
    ?? items.find((item) => item.element === '价值主张')
    ?? items.find((item) => item.element === '收入来源')
    ?? items[0]).element);
  const details = items.filter((item) => str(item.element) === detailElement);
  const detailTone = elementTone(detailElement);
  const detailSection = sectionTitleFor(detailElement);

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
            const rows = items.filter((row) => row.element === element);
            return rows.length ? [{ element, rows }] : [];
          });
          if (groupItems.length === 0) return null;
          return <section className='research-canvas-group' key={id} data-zone={id}>
            <div className='research-canvas-group-head'>
              <span className='research-canvas-zone-dot' data-tone={id === 'economics' ? 'income' : id} aria-hidden='true' />
              <h3>{title}</h3>
              <span className='research-canvas-group-sub'>{subtitle}</span>
            </div>
            <div className='research-canvas-group-list'>
              {groupItems.map(({ element, rows }) => {
                const factCount = new Set(rows.flatMap((row) => relationRows(row.facts).map(({ id }) => id))).size;
                const metricCount = new Set(rows.flatMap((row) => relationRows(row.basis_metrics).map(({ id }) => id))).size;
                const hasTrend = rows.some((row) => Boolean(str(row.trend)));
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
                  <strong className='research-canvas-row-title'>{rows.map((item) => str(item.title)).filter(Boolean).join(' · ') || element}</strong>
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
        </div>
        {details.map((detail) => <CanvasEntry key={idStr(detail.id)} detail={detail} editBlock={editBlock} refresh={refresh} />)}
      </section>
    </div>;
}

function CanvasEntry({ detail, editBlock, refresh }: { detail: Row; editBlock?: TableBlock; refresh: () => void }) {
  const text = str(detail.content);
  const trend = str(detail.trend);
  const metrics = relationRows(detail.basis_metrics);
  const facts = relationRows(detail.facts);
  const incomeLines = detail.element === '收入来源' ? parseStreams(text) : [];
  return <div className='research-canvas-entry'>
    <div className='research-analysis-detail-heading'>
      <h3>{str(detail.title) || str(detail.element)}</h3>
      <div className='research-analysis-edit'>
        {detail.code != null && <span className='research-canvas-code'>{str(detail.code)}</span>}
        <QuickEdit block={editBlock} row={detail} onSaved={refresh} />
      </div>
    </div>
    {incomeLines.length > 1 ? <div className='research-canvas-detail-streams'>
      {incomeLines.map((stream, index) => (
        <div className='research-canvas-detail-stream' key={index}>
          {stream.name && <strong><RichAnalysisText text={stream.name} facts={facts} /></strong>}
          <span><RichAnalysisText text={stream.description} facts={facts} /></span>
        </div>
      ))}
    </div> : text ? <p className='research-canvas-body'><RichAnalysisText text={text} facts={facts} /></p> : null}
    {trend && <div className='research-canvas-observe'>
      <div className='research-canvas-observe-head'>
        <Eye size={14} aria-hidden='true' />
        <h4>跟踪重点</h4>
      </div>
      <p><RichAnalysisText text={trend} facts={facts} /></p>
    </div>}
    <MetricReferences values={metrics} />
    <FactReferences values={facts} />
    {!trend && !metrics.length && !facts.length && (
      <p className='research-canvas-empty-hint'>暂未关联跟踪重点、依据事实或指标，可切至「明细（编辑）」补充。</p>
    )}
  </div>;
}

export function BusinessCanvas({ business, editBlock }: { business: ResearchBusiness; editBlock?: TableBlock }) {
  const { rows: items, error, refresh } = useAnalysisRows('vi_biz_model', { companyId: business.company_id, businessId: business.id });
  const [selected, setSelected] = useState('价值主张');
  const focus = useOverviewFocus();
  const linked = items?.find(focus.matches) ?? items?.find((item) => item.element === focus.focus);
  const selectElement = (element: string) => {
    setSelected(element);
    if (focus.focus) focus.select();
  };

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
    <CanvasDetail items={items} selected={str(linked?.element) || selected} setSelected={selectElement} editBlock={editBlock} refresh={refresh} />
  </article>;
}
