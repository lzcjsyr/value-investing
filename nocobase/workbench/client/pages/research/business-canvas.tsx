import { Alert, Skeleton } from 'antd';
import { Eye, Layers, Sparkles } from 'lucide-react';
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
type StreamLine = { key: string; name: string; description: string };
type KeyedParagraph = { key: string; text: string };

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
  const seen = new Map<string, number>();
  return content
    .split('\n')
    .map((line) => line.trim())
    .filter(Boolean)
    .map((line) => {
      const separator = line.indexOf('：');
      const name = separator > 0 && separator <= 24 ? line.slice(0, separator).trim() : '';
      const description = name ? line.slice(separator + 1).trim() : line;
      const sig = `${name}：${description}`;
      const count = (seen.get(sig) ?? 0) + 1;
      seen.set(sig, count);
      return { key: `${count}:${sig.slice(0, 48)}`, name, description };
    });
}

function splitParagraphs(content: string): KeyedParagraph[] {
  const seen = new Map<string, number>();
  return content
    .split(/\n{2,}/)
    .map((part) => part.trim())
    .filter(Boolean)
    .map((text) => {
      const count = (seen.get(text) ?? 0) + 1;
      seen.set(text, count);
      return { key: `${count}:${text.slice(0, 40)}`, text };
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
  const detailGroup = groups.find(({ elements }) => elements.includes(detailElement))?.title;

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
              <span className='research-canvas-count'>{elements.filter((el) => items.some((row) => str(row.element) === el)).length}/{elements.length}</span>
            </div>
            <div className='research-canvas-group-list'>
              {elements.map((element) => {
                const rows = items.filter((row) => str(row.element) === element);
                const factCount = new Set(rows.flatMap((row) => relationRows(row.qual_basis).map(({ id: fid }) => fid))).size;
                const metricCount = new Set(rows.flatMap((row) => relationRows(row.quant_basis).map(({ id: mid }) => mid))).size;
                const tone = elementTone(element);
                const code = rows.map((item) => str(item.code)).find(Boolean) || defaultCode(element);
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
                  <div className='research-canvas-row-lead'>
                    {code && <span className='research-canvas-row-code'>{code}</span>}
                    <span className='research-canvas-tag' data-tone={tone} title={element}>{element}</span>
                  </div>
                  <div className='research-canvas-row-main'>
                    <strong className='research-canvas-row-title'>{rowTitle || (rows.length ? element : '待补充')}</strong>
                    {metaParts.length > 0 && <span className='research-canvas-row-counts'>{metaParts.join(' · ')}</span>}
                  </div>
                </button>;
              })}
            </div>
          </section>)}
      </div>

      <section ref={panelRef} className='research-canvas-detail' id='research-canvas-detail'
        data-tone={detailTone} aria-label='画布要素详情' aria-live='polite'>
        {details.length > 0
          ? details.map((detail) => (
              <CanvasEntry key={idStr(detail.id)} detail={detail} element={detailElement}
                group={detailGroup} tone={detailTone} editBlock={editBlock} refresh={refresh} />
            ))
          : <div className='research-canvas-entry'>
              <div className='research-canvas-detail-head'>
                <div className='research-canvas-detail-badges'>
                  <span className='research-canvas-detail-pill' data-tone={detailTone}>{detailElement}</span>
                  {detailGroup && <span className='research-canvas-detail-group'>{detailGroup}</span>}
                </div>
              </div>
              <div className='research-canvas-empty-card'>
                <p className='research-canvas-empty-hint'>该要素尚未录入，可在此直接补充。</p>
                {editBlock?.actions.add && <button type='button' className='research-canvas-add'
                  onClick={() => setAdding(true)}>补充此要素</button>}
              </div>
            </div>}
      </section>
      {adding && editBlock && <RecordDialog block={editBlock}
        dialog={{ mode: 'add', row: { element: detailElement, code: defaultCode(detailElement) } }}
        currentPageId={pathname.split('/').filter(Boolean).at(-1) ?? ''}
        onClose={() => setAdding(false)}
        onSaved={() => { setAdding(false); refresh(); }} />}
    </div>;
}

function CanvasEntry({ detail, element, group, tone, editBlock, refresh }: {
  detail: Row; element: string; group?: string; tone: Tone; editBlock?: TableBlock; refresh: () => void;
}) {
  const text = str(detail.content);
  const trend = str(detail.trend);
  const metrics = relationRows(detail.quant_basis);
  const facts = relationRows(detail.qual_basis);
  const streamLines = parseStreams(text);
  const structured = streamLines.length > 1 && streamLines.every((line) => line.name !== '');
  const code = str(detail.code);
  return <div className='research-canvas-entry'>
    <header className='research-canvas-entry-hero'>
      <div className='research-canvas-detail-head'>
        <div className='research-canvas-detail-badges'>
          {code && <span className='research-insight-code'>{code}</span>}
          <span className='research-canvas-detail-pill' data-tone={tone}>{element}</span>
          {group && <span className='research-canvas-detail-group'>{group}</span>}
        </div>
        <div className='research-analysis-edit'>
          <QuickEdit block={editBlock} row={detail} onSaved={refresh} />
        </div>
      </div>
      <h3>{str(detail.title) || str(detail.element)}</h3>
    </header>
    {structured ? <div className='research-canvas-detail-streams' data-tone={tone}>
      {streamLines.map((stream) => (
        <div className='research-canvas-detail-stream' data-tone={tone} key={stream.key}>
          {stream.name && <strong><RichAnalysisText text={stream.name} facts={facts} /></strong>}
          <span><RichAnalysisText text={stream.description} facts={facts} /></span>
        </div>
      ))}
    </div> : text ? <div className='research-canvas-body-card' data-tone={tone}>
      <div className='research-canvas-body-head'>
        <Layers size={14} aria-hidden='true' />
        <span>要素拆解</span>
      </div>
      <div className='research-canvas-body'>
        {splitParagraphs(text).map((para) => (
          <p key={para.key}><RichAnalysisText text={para.text} facts={facts} /></p>
        ))}
      </div>
    </div> : null}
    {trend && <div className='research-canvas-observe'>
      <div className='research-canvas-observe-head'>
        <Eye size={14} aria-hidden='true' />
        <h4>{trendTitle}</h4>
      </div>
      <div className='research-canvas-observe-body'>
        {splitParagraphs(trend).map((para) => (
          <p key={para.key}><RichAnalysisText text={para.text} facts={facts} /></p>
        ))}
      </div>
    </div>}
    <MetricReferences values={metrics} />
    <FactReferences values={facts} />
    {!trend && !metrics.length && !facts.length && (
      <p className='research-canvas-empty-hint'>暂未关联{trendTitle}、定性依据或定量依据，可点击右上角「编辑」补充。</p>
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
    if (!items) return { facts: 0, metrics: 0, filled: 0, total: standardElements.length || 5 };
    const factIds = new Set<string>();
    const metricIds = new Set<string>();
    const elementsPresent = new Set<string>();
    for (const item of items) {
      const el = str(item.element);
      if (el) elementsPresent.add(el);
      if (Array.isArray(item.qual_basis)) {
        for (const f of item.qual_basis as Row[]) factIds.add(idStr(f.id));
      }
      if (Array.isArray(item.quant_basis)) {
        for (const m of item.quant_basis as Row[]) metricIds.add(idStr(m.id));
      }
    }
    const total = standardElements.length || 5;
    const filled = standardElements.length
      ? standardElements.filter((el) => elementsPresent.has(el)).length
      : elementsPresent.size;
    return { facts: factIds.size, metrics: metricIds.size, filled, total };
  }, [items]);

  if (error) return <Alert type='error' showIcon message='商业模式画布读取失败' description={failure(error)} />;
  if (!items) return <Skeleton active paragraph={{ rows: 8 }} />;

  const boundary = str(business.boundary);
  const complete = summary.filled >= summary.total;

  return <article className='research-canvas'>
    <header className='research-canvas-hero'>
      <div className='research-canvas-hero-top'>
        <div className='research-canvas-hero-heading'>
          <h2>{str(business.name)}</h2>
        </div>
        <div className='research-canvas-hero-stats' aria-label='画布证据统计'>
          <span className='research-insight-stat' data-tone={complete ? 'strong' : 'medium'}>
            <Sparkles size={12} aria-hidden='true' />
            <span>{summary.filled}/{summary.total} 要素</span>
          </span>
          {summary.facts > 0 && <span className='research-insight-stat' data-tone='narrow'>
            <strong>{summary.facts}</strong> 条事实
          </span>}
          {summary.metrics > 0 && <span className='research-insight-stat' data-tone='strong'>
            <strong>{summary.metrics}</strong> 项指标
          </span>}
        </div>
      </div>
      {boundary && <p className='research-canvas-boundary'>{boundary}</p>}
    </header>
    <CanvasDetail items={items} selected={str(linked?.element) || selected} setSelected={selectElement} editBlock={editBlock} refresh={refresh} />
  </article>;
}
