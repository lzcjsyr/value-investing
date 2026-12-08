import { Alert, Skeleton } from 'antd';
import { Eye } from 'lucide-react';
import { useMemo, useRef, useState } from 'react';
import { useLocation } from 'react-router';
import { catalog, failure, type Row, type TableBlock } from './model.js';
import type { ResearchBusiness } from './business-scope.js';
import { FactReferences, MetricReferences } from './evidence-references.js';
import { QuickEdit, relationRows, useAnalysisRows, useOverviewFocus } from './analysis-overview.js';
import { RecordDialog } from './record-table.js';
import { RichAnalysisText } from './rich-analysis-text.js';

const sections = [
  { id: 'operations', title: '客户与运营', elements: ['产品价值', '获客交付'] },
  { id: 'economics', title: '经济引擎', elements: ['盈利公式', '成本结构', '资本循环'] },
] as const;

const fallbackSection = { id: 'other', title: '其他要素', elements: [] as string[] };

type Tone = 'value' | 'delivery' | 'income' | 'cost';
type StreamLine = { name: string; description: string };

const str = (value: unknown) => typeof value === 'string' ? value.trim() : '';
const idStr = (value: unknown) => typeof value === 'string' || typeof value === 'number' ? String(value) : '';

const tones: Record<string, Tone> = {
  产品价值: 'value',
  获客交付: 'delivery',
  盈利公式: 'income',
  成本结构: 'cost',
  资本循环: 'cost',
};

const elementTone = (element: string) => tones[element] ?? 'value';

// 单一真相源：标准要素顺序与编号均来自 catalog（上游为 framework/spec.py 的 CANVAS）
const elementOptions = catalog.vi_biz_model?.fields?.element?.options ?? [];
const standardElements = elementOptions.map((option) => String(option.value));
const trendTitle = catalog.vi_biz_model?.fields?.trend?.title ?? '经营跟踪重点';

const defaultCode = (element: string) => {
  const index = elementOptions.findIndex((option) => String(option.value) === element);
  return index >= 0 ? `B${index + 1}` : '';
};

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
  const { pathname } = useLocation();
  const [adding, setAdding] = useState(false);

  const groups = useMemo(() => {
    const known = new Set<string>(sections.flatMap(({ elements }) => elements));
    const ordered = [...new Set([
      ...(standardElements.length ? standardElements : [...known]),
      ...items.map((item) => str(item.element)).filter(Boolean),
    ])];
    const grouped = sections.map((section) => ({
      ...section,
      elements: ordered.filter((element) => (section.elements as readonly string[]).includes(element)),
    }));
    const extra = ordered.filter((element) => !known.has(element));
    return [...grouped, ...(extra.length ? [{ ...fallbackSection, elements: extra }] : [])];
  }, [items]);

  const orderedElements = useMemo(() => groups.flatMap(({ elements }) => elements), [groups]);

  const detailElement = useMemo(() => {
    if (selected && orderedElements.includes(selected)) return selected;
    return orderedElements.find((element) => items.some((item) => str(item.element) === element))
      ?? orderedElements[0] ?? '';
  }, [items, orderedElements, selected]);

  const details = items.filter((item) => str(item.element) === detailElement);
  const detailTone = elementTone(detailElement);

  const selectElement = (element: string, shouldScrollMobile = true) => {
    setSelected(element);
    if (shouldScrollMobile && typeof window.matchMedia === 'function' && window.matchMedia('(max-width: 820px)').matches) {
      requestAnimationFrame(() => panelRef.current?.scrollIntoView({ behavior: 'smooth', block: 'nearest' }));
    }
  };

  return <div className='research-canvas-grid'>
      <div className='research-canvas-elements' role='navigation' aria-label='商业模式五要素'>
        {groups.map(({ id, title, elements }) => <section className='research-canvas-group' key={id} data-zone={id}>
            <div className='research-canvas-group-head'>
              <span className='research-canvas-zone-dot' data-tone={id === 'economics' ? 'income' : 'value'} aria-hidden='true' />
              <h3>{title}</h3>
            </div>
            <div className='research-canvas-group-list'>
              {elements.map((element) => {
                const rows = items.filter((row) => str(row.element) === element);
                const factCount = new Set(rows.flatMap((row) => relationRows(row.facts).map(({ id }) => id))).size;
                const metricCount = new Set(rows.flatMap((row) => relationRows(row.basis_metrics).map(({ id }) => id))).size;
                const tone = elementTone(element);
                const metaParts = [
                  factCount > 0 ? `${factCount} 事实` : '',
                  metricCount > 0 ? `${metricCount} 指标` : '',
                ].filter(Boolean);
                const rowTitle = rows.map((item) => str(item.title)).filter(Boolean).join(' · ');
                return <button type='button' key={element} className='research-canvas-row'
                  data-tone={tone}
                  data-empty={rows.length ? undefined : 'true'}
                  aria-pressed={detailElement === element}
                  aria-controls='research-canvas-detail'
                  onClick={() => selectElement(element)}>
                  <span className='research-canvas-tag' data-tone={tone} title={element}>{element}</span>
                  <strong className='research-canvas-row-title'>{rowTitle || (rows.length ? element : '待补充')}</strong>
                  {metaParts.length > 0 && <span className='research-canvas-row-meta'>
                    <span className='research-canvas-row-counts'>{metaParts.join(' · ')}</span>
                  </span>}
                </button>;
              })}
            </div>
          </section>)}
      </div>

      <section ref={panelRef} className='research-canvas-detail' id='research-canvas-detail'
        data-tone={detailTone} aria-label='画布要素详情' aria-live='polite'>
        <div className='research-canvas-detail-head'>
          <div className='research-canvas-detail-badges'>
            <span className='research-canvas-detail-pill' data-tone={detailTone}>{detailElement}</span>
          </div>
        </div>
        {details.length > 0
          ? details.map((detail) => <CanvasEntry key={idStr(detail.id)} detail={detail} editBlock={editBlock} refresh={refresh} />)
          : <div className='research-canvas-entry'>
              <p className='research-canvas-empty-hint'>该要素尚未录入，可在此直接补充。</p>
              {editBlock?.actions.add && <button type='button' className='research-canvas-add'
                onClick={() => setAdding(true)}>补充此要素</button>}
            </div>}
      </section>
      {adding && editBlock && <RecordDialog block={editBlock}
        dialog={{ mode: 'add', row: { element: detailElement, code: defaultCode(detailElement) } }}
        currentPageId={pathname.split('/').filter(Boolean).at(-1) ?? ''}
        onClose={() => setAdding(false)}
        onSaved={() => { setAdding(false); refresh(); }} />}
    </div>;
}

function CanvasEntry({ detail, editBlock, refresh }: { detail: Row; editBlock?: TableBlock; refresh: () => void }) {
  const text = str(detail.content);
  const trend = str(detail.trend);
  const metrics = relationRows(detail.basis_metrics);
  const facts = relationRows(detail.facts);
  const streamLines = parseStreams(text);
  const structured = streamLines.length > 1 && streamLines.every((line) => line.name !== '');
  return <div className='research-canvas-entry'>
    <div className='research-analysis-detail-heading'>
      <h3>{str(detail.title) || str(detail.element)}</h3>
      <div className='research-analysis-edit'>
        {detail.code != null && <span className='research-canvas-code'>{str(detail.code)}</span>}
        <QuickEdit block={editBlock} row={detail} onSaved={refresh} />
      </div>
    </div>
    {structured ? <div className='research-canvas-detail-streams'>
      {streamLines.map((stream) => (
        <div className='research-canvas-detail-stream' key={`${stream.name}：${stream.description}`}>
          {stream.name && <strong><RichAnalysisText text={stream.name} facts={facts} /></strong>}
          <span><RichAnalysisText text={stream.description} facts={facts} /></span>
        </div>
      ))}
    </div> : text ? <p className='research-canvas-body'><RichAnalysisText text={text} facts={facts} /></p> : null}
    {trend && <div className='research-canvas-observe'>
      <div className='research-canvas-observe-head'>
        <Eye size={14} aria-hidden='true' />
        <h4>{trendTitle}</h4>
      </div>
      <p><RichAnalysisText text={trend} facts={facts} /></p>
    </div>}
    <MetricReferences values={metrics} />
    <FactReferences values={facts} />
    {!trend && !metrics.length && !facts.length && (
      <p className='research-canvas-empty-hint'>暂未关联{trendTitle}、依据事实或指标，可点击右上角「编辑」补充。</p>
    )}
  </div>;
}

export function BusinessCanvas({ business, editBlock }: { business: ResearchBusiness; editBlock?: TableBlock }) {
  const { rows: items, error, refresh } = useAnalysisRows('vi_biz_model', { companyId: business.company_id, businessId: business.id });
  const [selected, setSelected] = useState('');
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

  const boundary = str(business.boundary);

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
    </header>
    <CanvasDetail items={items} selected={str(linked?.element) || selected} setSelected={selectElement} editBlock={editBlock} refresh={refresh} />
  </article>;
}
