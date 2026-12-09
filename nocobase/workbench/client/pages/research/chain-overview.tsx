import { useTranslation } from '@nocobase/i18n/client';
import { Alert, Card, Empty, Segmented, Skeleton, Tag } from 'antd';
import { BarChart3, Compass, FileText, Plus, Scale } from 'lucide-react';
import { useId, useLayoutEffect, useMemo, useRef, useState, type CSSProperties } from 'react';
import { useLocation } from 'react-router';
import { Button } from '#components/ui/button';
import { FactReferences, MetricReferences } from './evidence-references.js';
import type { ResearchBusiness } from './business-scope.js';
import { RichAnalysisText } from './rich-analysis-text.js';
import {
  QuickEdit, present, relationRows, useAnalysisRows, useOverviewFocus,
} from './analysis-overview.js';
import { catalog, failure, type Row, type TableBlock } from './model.js';
import { RecordDialog } from './record-table.js';

const roles = catalog.vi_entity.fields.relation.options ?? [];
const threatRank: Record<string, number> = { 高: 3, 中: 2, 低: 1 };
const trendArrows: Record<string, string> = { 向好: '↑', 稳定: '→', 承压: '↓' };
const chainPositions = ['上游', '下游', '监管', '互补方'];
const selfStage = '本环节';
const emptyRows: Row[] = [];
const companyAnchor = 'company';
const str = (value: unknown) => (typeof value === 'string' ? value.trim() : typeof value === 'number' ? String(value) : '');
const nodeKey = (value: unknown) => (typeof value === 'string' || typeof value === 'number' ? String(value) : '');
const isSelfStage = (row?: Row) => row?.position === selfStage;

type KeyedText = { key: string; text: string };

function splitParagraphs(text: string): KeyedText[] {
  const seen = new Map<string, number>();
  return text.split(/\n{2,}/).map((part) => part.trim()).filter(Boolean).map((item) => {
    const count = (seen.get(item) ?? 0) + 1;
    seen.set(item, count);
    return { key: `${count}:${item.slice(0, 40)}`, text: item };
  });
}

function chainTrendTone(trend: string): 'positive' | 'negative' | 'neutral' {
  if (trend === '向好') return 'positive';
  if (trend === '承压') return 'negative';
  return 'neutral';
}

function threatTone(threat: string): 'high' | 'medium' | 'low' | 'neutral' {
  if (threat === '高') return 'high';
  if (threat === '中') return 'medium';
  if (threat === '低') return 'low';
  return 'neutral';
}

function entityTrendTone(trend: string): 'negative' | 'positive' | 'neutral' {
  if (trend === '上升') return 'negative';
  if (trend === '下降') return 'positive';
  return 'neutral';
}

function pathToCompany(node: Row, nodes: Map<string, Row>) {
  const path = [node];
  const visited = new Set([nodeKey(node.id)]);
  let next = nodes.get(nodeKey(node.parent_id));
  while (next && !visited.has(nodeKey(next.id))) {
    path.push(next);
    visited.add(nodeKey(next.id));
    next = nodes.get(nodeKey(next.parent_id));
  }
  return path;
}

type Lane = { position: string; depth: number; rows: Row[] };
type Edge = { from: string; to: string };

function tradeLanes(rows: Row[], nodes: Map<string, Row>, position: '上游' | '下游') {
  const layers = new Map<number, Lane>();
  const edges: Edge[] = [];
  for (const row of rows) {
    if (row.position !== position) continue;
    const path = pathToCompany(row, nodes);
    const depth = path.length;
    const layer = layers.get(depth) ?? { position, depth, rows: [] };
    layer.rows.push(row);
    layers.set(depth, layer);
    const id = nodeKey(row.id);
    const parent = path[1] ? nodeKey(path[1].id) : companyAnchor;
    edges.push(position === '上游' ? { from: id, to: parent } : { from: parent, to: id });
  }
  const lanes = [...layers.values()].sort((a, b) => position === '上游' ? b.depth - a.depth : a.depth - b.depth);
  return { lanes, edges };
}

function TradeEdges({ edges }: { edges: Edge[] }) {
  const svgRef = useRef<SVGSVGElement>(null);
  const arrowId = useId();
  const [paths, setPaths] = useState<(Edge & { d: string })[]>([]);
  useLayoutEffect(() => {
    const graph = svgRef.current?.parentElement;
    if (!graph) return;
    const cards = [...graph.querySelectorAll<HTMLElement>('[data-map-node]')];
    const elements = new Map(cards.map((element) => [element.dataset.mapNode, element]));
    const draw = () => {
      const origin = graph.getBoundingClientRect();
      setPaths(edges.flatMap((edge) => {
        const from = elements.get(edge.from)?.getBoundingClientRect();
        const to = elements.get(edge.to)?.getBoundingClientRect();
        if (!from || !to) return [];
        const x1 = from.right - origin.left;
        const y1 = from.top + from.height / 2 - origin.top;
        const x2 = to.left - origin.left - 2;
        const y2 = to.top + to.height / 2 - origin.top;
        const mid = (x1 + x2) / 2;
        return [{ ...edge, d: `M ${x1} ${y1} C ${mid} ${y1}, ${mid} ${y2}, ${x2} ${y2}` }];
      }));
    };
    draw();
    if (typeof ResizeObserver === 'undefined') return;
    const observer = new ResizeObserver(draw);
    for (const element of [graph, ...cards]) observer.observe(element);
    return () => observer.disconnect();
  }, [edges]);

  return <svg ref={svgRef} className='research-chain-edges' aria-hidden='true'>
    <defs><marker id={arrowId} viewBox='0 0 8 8' refX='8' refY='4' markerWidth='6' markerHeight='6' orient='auto'>
      <path d='M1 1 L7 4 L1 7' />
    </marker></defs>
    {paths.map(({ from, to, d }) => <path key={`${from}:${to}`} data-from={from} data-to={to} d={d} markerEnd={`url(#${arrowId})`} />)}
  </svg>;
}

function chainLabel(row: Row) {
  return [row.position, row.name].filter(present).map(str).join(' · ');
}

function EntityCard({ entity, editBlock, refresh }: { entity: Row; editBlock?: TableBlock; refresh: () => void }) {
  const { t } = useTranslation();
  const chain = entity.value_chain as Row | undefined;
  // 本环节的企业是横向对象：比较相对本公司的强弱；外部环节的企业看依存与议价
  const selfStageEntity = isSelfStage(chain);
  const threat = str(entity.threat);
  const trend = str(entity.trend);
  const facts = relationRows(entity.qual_basis);
  const metrics = relationRows(entity.quant_basis);
  const threatLabel = threat === '高' ? t('researchAnalysis.threatHigh')
    : threat === '中' ? t('researchAnalysis.threatMedium')
    : threat === '低' ? t('researchAnalysis.threatLow') : threat;
  const trendLabel = trend === '上升' ? t('researchAnalysis.entityTrendRising')
    : trend === '稳定' ? t('researchAnalysis.entityTrendStable')
    : trend === '下降' ? t('researchAnalysis.entityTrendFalling') : trend;

  const measures: { key: string; label: string; value: string }[] = [];
  const notes: { key: string; line: string }[] = [];
  const seenMeasure = new Map<string, number>();
  const seenNote = new Map<string, number>();
  for (const raw of str(entity.key_metrics).split(/\r?\n/)) {
    const line = raw.trim();
    if (!line) continue;
    const match = /^([^：:]+)[：:]\s*(.+)$/.exec(line);
    if (match) {
      const label = match[1].trim();
      const value = match[2].trim();
      const sig = `${label}:${value}`;
      const count = (seenMeasure.get(sig) ?? 0) + 1;
      seenMeasure.set(sig, count);
      measures.push({ key: `${count}:${sig}`, label, value });
    } else {
      const count = (seenNote.get(line) ?? 0) + 1;
      seenNote.set(line, count);
      notes.push({ key: `${count}:${line.slice(0, 32)}`, line });
    }
  }

  return <article className='research-competitor-card' data-threat={threatTone(threat)} aria-label={str(entity.name)}>
    <div className='research-competitor-head'>
      <div className='research-competitor-title-wrap'>
        <div className='research-competitor-title-row'>
          <h4>{str(entity.name)}</h4>
          {present(entity.ticker) && <span className='research-ref-code'>{str(entity.ticker)}</span>}
        </div>
        {(present(entity.segment) || (!selfStageEntity && chain)) && <div className='research-competitor-meta'>
          {!selfStageEntity && chain && <span className='research-meta-chip'>{chainLabel(chain)}</span>}
          {present(entity.segment) && <span>{str(entity.segment)}</span>}
        </div>}
      </div>
      <QuickEdit block={editBlock} row={entity} onSaved={refresh} />
    </div>

    {(threatLabel || trendLabel) && <div className='research-analysis-tags'>
      {threatLabel && <span className='research-verdict-badge research-threat-badge' data-tone={threatTone(threat)}>{threatLabel}</span>}
      {trendLabel && <span className='research-trend-pill' data-tone={entityTrendTone(trend)}>{trendLabel}</span>}
    </div>}

    {measures.length > 0 && <dl className='research-competitor-measures' aria-label={t('researchAnalysis.keyMetrics')}>
      {measures.map(({ key, label, value }) => <div key={key}><dt>{label}</dt><dd>{value}</dd></div>)}
    </dl>}
    {notes.length > 0 && <div className='research-competitor-notes'>
      {notes.map(({ key, line }) => <p key={key}>{line}</p>)}
    </div>}

    {present(entity.vs_us) && <section className='research-entity-block' data-kind='comparison'>
      <div className='research-entity-block-head'>
        <Scale size={13} aria-hidden='true' />
        <h4>{t(selfStageEntity ? 'researchAnalysis.competitorComparison' : 'researchAnalysis.entityDependency')}</h4>
      </div>
      <div className='research-entity-block-body'>
        {splitParagraphs(str(entity.vs_us)).map((para) => (
          <p key={para.key}><RichAnalysisText text={para.text} facts={facts} /></p>
        ))}
      </div>
    </section>}

    {present(entity.strategy) && <section className='research-entity-block' data-kind='strategy'>
      <div className='research-entity-block-head'>
        <Compass size={13} aria-hidden='true' />
        <h4>{t(selfStageEntity ? 'researchAnalysis.competitorStrategy' : 'researchAnalysis.entityStrategyVertical')}</h4>
      </div>
      <div className='research-entity-block-body'>
        {splitParagraphs(str(entity.strategy)).map((para) => (
          <p key={para.key}><RichAnalysisText text={para.text} facts={facts} /></p>
        ))}
      </div>
    </section>}

    <FactReferences values={facts} />
    <MetricReferences values={metrics} />
  </article>;
}

function NodeDetail({ node, path, anchorName, editBlock, refresh }: {
  node: Row; path: Row[]; anchorName: string; editBlock?: TableBlock; refresh: () => void;
}) {
  const { t } = useTranslation();
  const trend = str(node.trend);
  const facts = relationRows(node.qual_basis);
  const metrics = relationRows(node.quant_basis);
  const stages = path.map((row) => str(row.name));
  const breadcrumb = (node.position === '下游' ? [anchorName, ...stages.reverse()] : [...stages, anchorName]).join(' → ');
  return <Card className='research-chain-detail research-chain-detail-rich' data-trend={trend || '稳定'} size='small'>
    <header className='research-chain-detail-hero'>
      <div className='research-insight-hero-top'>
        <div className='research-insight-badges'>
          <span className='research-meta-chip' data-position={str(node.position)}>{str(node.position)}</span>
          {trend && <Tag className='research-trend-pill' data-tone={chainTrendTone(trend)}>{trendArrows[trend]} {trend}</Tag>}
        </div>
        <QuickEdit block={editBlock} row={node} onSaved={refresh} />
      </div>
      <h2>{str(node.name)}</h2>
      {present(node.participant) && <p className='research-chain-participant-line'>{str(node.participant)}</p>}
      <p className='research-chain-breadcrumb' aria-label={t('researchAnalysis.chainPath')}>
        {str(node.position)} · {breadcrumb}
      </p>
    </header>
    {present(node.key_scale) && <div className='research-chain-magnitude'>
      <div className='research-chain-magnitude-head'>
        <BarChart3 size={14} aria-hidden='true' />
        <span>{t('researchAnalysis.chainMagnitude')}</span>
      </div>
      <strong>{str(node.key_scale)}</strong>
    </div>}
    {present(node.analysis) && <section className='research-callout-card research-chain-analysis-card' data-variant='thesis'>
      <div className='research-callout-head'>
        <FileText size={14} aria-hidden='true' />
        <h3>{t('researchAnalysis.chainAnalysis')}</h3>
      </div>
      <div className='research-callout-body'>
        {splitParagraphs(str(node.analysis)).map((para) => (
          <p key={para.key}><RichAnalysisText text={para.text} facts={facts} /></p>
        ))}
      </div>
    </section>}
    <FactReferences values={facts} />
    <MetricReferences values={metrics} />
  </Card>;
}

function SelfStageDetail({ node, business, selfEntities, editBlock, refresh }: {
  node: Row; business: ResearchBusiness; selfEntities: Row[]; editBlock?: TableBlock; refresh: () => void;
}) {
  const { t } = useTranslation();
  const trend = str(node.trend);
  const facts = relationRows(node.qual_basis);
  const metrics = relationRows(node.quant_basis);
  const highThreat = selfEntities.filter((row) => row.threat === '高').length;
  const rising = selfEntities.filter((row) => row.trend === '上升').length;
  const showBusinessName = business.name && business.name !== str(node.name);
  return <Card className='research-chain-detail research-chain-detail-rich research-chain-overview' data-self='true' size='small'>
    <header className='research-chain-detail-hero'>
      <div className='research-insight-hero-top'>
        <div className='research-insight-badges'>
          <span className='research-verdict-badge' data-tone='narrow'>{t('researchAnalysis.companyAnchor')}</span>
          {trend && <span className='research-trend-pill' data-tone={chainTrendTone(trend)}>{trendArrows[trend]} {trend}</span>}
        </div>
        <QuickEdit block={editBlock} row={node} onSaved={refresh} />
      </div>
      <h2>{str(node.name)}</h2>
      {present(node.participant) && <p className='research-chain-participant-line'>{str(node.participant)}</p>}
    </header>
    {present(node.key_scale) && <div className='research-chain-magnitude'>
      <div className='research-chain-magnitude-head'>
        <BarChart3 size={14} aria-hidden='true' />
        <span>{t('researchAnalysis.chainMagnitude')}</span>
      </div>
      <strong>{str(node.key_scale)}</strong>
    </div>}
    {present(node.analysis) && <section className='research-callout-card research-chain-analysis-card' data-variant='thesis'>
      <div className='research-callout-head'>
        <FileText size={14} aria-hidden='true' />
        <h3>{t('researchAnalysis.selfStageAnalysis')}</h3>
      </div>
      <div className='research-callout-body'>
        {splitParagraphs(str(node.analysis)).map((para) => (
          <p key={para.key}><RichAnalysisText text={para.text} facts={facts} /></p>
        ))}
      </div>
    </section>}
    <FactReferences values={facts} />
    <MetricReferences values={metrics} />
    <section className='research-self-meta'>
      <div className='research-self-boundary'>
        <h4>{showBusinessName ? `${t('researchAnalysis.businessBoundary')} · ${business.name}` : t('researchAnalysis.businessBoundary')}</h4>
        <p>{business.boundary || t('researchAnalysis.businessBoundaryEmpty')}</p>
      </div>
      <dl>
        {roles.map(({ value, label }) => {
          const count = selfEntities.filter((row) => row.relation === value).length;
          return <div key={value} data-zero={count === 0 ? 'true' : undefined}>
            <dt>{label}</dt><dd>{count}</dd>
          </div>;
        })}
        <div data-tone={highThreat > 0 ? 'high' : undefined} data-zero={highThreat === 0 ? 'true' : undefined}>
          <dt>{t('researchAnalysis.companyHighThreat')}</dt><dd>{highThreat}</dd>
        </div>
        <div data-tone={rising > 0 ? 'medium' : undefined} data-zero={rising === 0 ? 'true' : undefined}>
          <dt>{t('researchAnalysis.companyRisingEntities')}</dt><dd>{rising}</dd>
        </div>
      </dl>
      <p className='research-self-hint'>{t('researchAnalysis.companyOverviewHint')}</p>
    </section>
  </Card>;
}

function MissingSelfStage({ business, block, onAdded }: {
  business: ResearchBusiness; block?: TableBlock; onAdded: (id?: number) => void;
}) {
  const { t } = useTranslation();
  return <Card className='research-chain-detail research-chain-detail-rich research-chain-overview' data-self='true' size='small'>
    <div className='research-analysis-detail-heading'>
      <div><h2>{t('researchAnalysis.companyOverview')}</h2></div>
    </div>
    <div className='research-chain-magnitude'>
      <span>{t('researchAnalysis.businessLabel')}</span>
      <strong>{business.name}</strong>
    </div>
    <div className='research-chain-magnitude'>
      <span>{t('researchAnalysis.businessBoundary')}</span>
      <strong>{business.boundary || t('researchAnalysis.businessBoundaryEmpty')}</strong>
    </div>
    <AddNode block={block} business={business} label={t('researchAnalysis.addSelfStage')}
      prefill={{ position: selfStage, name: business.name }} onAdded={onAdded} />
    <p>{t('researchAnalysis.missingSelfStageHint')}</p>
  </Card>;
}

function AddNode({ block, business, onAdded, prefill, label }: {
  block?: TableBlock; business: ResearchBusiness; onAdded: (id?: number) => void; prefill?: Row; label?: string;
}) {
  const { t } = useTranslation();
  const { pathname } = useLocation();
  const [open, setOpen] = useState(false);
  if (!block?.actions.add) return null;
  const editor = { ...block, createValues: { ...block.createValues, company_id: business.company_id, business_id: business.id } };
  return <>
    <Button type='button' size='sm' variant='outline' onClick={() => setOpen(true)}>
      <Plus aria-hidden='true' />{label ?? t('researchAnalysis.addChainNode')}
    </Button>
    {open && <RecordDialog block={editor} dialog={{ mode: 'add', row: prefill }}
      currentPageId={pathname.split('/').filter(Boolean).at(-1) ?? ''}
      onClose={() => setOpen(false)} onSaved={(id) => { setOpen(false); onAdded(id); }} />}
  </>;
}

function AddEntity({ block, business, detail, onAdded }: {
  block?: TableBlock; business: ResearchBusiness; detail?: Row; onAdded: () => void;
}) {
  const { t } = useTranslation();
  const { pathname } = useLocation();
  const [open, setOpen] = useState(false);
  if (!block?.actions.add) return null;
  const editor = { ...block, createValues: { ...block.createValues, company_id: business.company_id, business_id: business.id } };
  // 选中任意环节（含本环节）时预填所属环节：带上环节对象，弹窗首帧即知道该环节的方向
  const row: Row = detail ? { value_chain_id: detail.id, value_chain: detail } : {};
  return <>
    <Button type='button' size='sm' variant='outline' onClick={() => setOpen(true)}>
      <Plus aria-hidden='true' />{t('researchAnalysis.addEntity')}
    </Button>
    {open && <RecordDialog block={editor} dialog={{ mode: 'add', row }}
      currentPageId={pathname.split('/').filter(Boolean).at(-1) ?? ''}
      onClose={() => setOpen(false)} onSaved={() => { setOpen(false); onAdded(); }} />}
  </>;
}

export function ChainOverview({ business, editBlock, entityEditBlock }: {
  business: ResearchBusiness;
  editBlock?: TableBlock;
  entityEditBlock?: TableBlock;
}) {
  const { t, i18n } = useTranslation();
  const scope = { companyId: business.company_id, businessId: business.id };
  const chain = useAnalysisRows('vi_value_chain', scope);
  const entities = useAnalysisRows('vi_entity', scope);
  const focus = useOverviewFocus();
  const [showAll, setShowAll] = useState(false);
  const rows = chain.rows ?? emptyRows;
  const entityRows = entities.rows ?? emptyRows;
  const map = useMemo(() => {
    const nodes = new Map(rows.map((row) => [nodeKey(row.id), row]));
    const upstream = tradeLanes(rows, nodes, '上游');
    const downstream = tradeLanes(rows, nodes, '下游');
    return { nodes, upstream: upstream.lanes, downstream: downstream.lanes, edges: [...upstream.edges, ...downstream.edges] };
  }, [rows]);
  // 「本环节」是交易链的中心锚点：没有有效 ?focus 时默认选中它
  const selfNode = useMemo(() => rows.find(isSelfStage), [rows]);
  const detail = rows.find((row) => nodeKey(row.id) === focus.focus) ?? selfNode;
  const selfSelected = Boolean(selfNode && detail?.id === selfNode.id);
  const byThreat = (left: Row, right: Row) =>
    (threatRank[str(right.threat)] ?? 0) - (threatRank[str(left.threat)] ?? 0)
    || str(left.name).localeCompare(str(right.name), i18n.language);
  const horizontal = useMemo(() => entityRows.filter((row) => selfNode
    ? nodeKey(row.value_chain_id) === nodeKey(selfNode.id)
    : isSelfStage(row.value_chain as Row | undefined)), [entityRows, selfNode]);
  const countsByNode = useMemo(() => {
    const counts = new Map<string, number>();
    for (const row of entityRows) {
      const key = nodeKey(row.value_chain_id);
      if (!key) continue;
      counts.set(key, (counts.get(key) ?? 0) + 1);
    }
    return counts;
  }, [entityRows]);
  const chainWidth = (map.upstream.length + map.downstream.length + 1) * 7.1;
  const pressuredCount = rows.filter((row) => row.trend === '承压').length;
  const improvingCount = rows.filter((row) => row.trend === '向好').length;
  const highThreat = entityRows.filter((row) => row.threat === '高').length;
  const selectNode = (row: Row) => {
    focus.select(row);
    if (window.matchMedia?.('(max-width: 900px)').matches) {
      // 窄屏下选中节点后把右侧详情滚进视口；按 id 定位，不在渲染期读取 ref
      requestAnimationFrame(() => document.getElementById('research-chain-node-detail')?.scrollIntoView?.({ block: 'start' }));
    }
  };
  const renderNode = (row: Row, external = false, mapKey?: string) => {
    const name = str(row.name);
    const participant = present(row.participant) ? str(row.participant) : '';
    const trend = str(row.trend);
    const parent = map.nodes.get(nodeKey(row.parent_id));
    const target = parent ? str(parent.name) : '';
    const count = countsByNode.get(nodeKey(row.id)) ?? 0;
    const badge = count > 0 ? t('researchAnalysis.entityBadge', { count }) : '';
    return <button type='button' className='research-chain-node' key={nodeKey(row.id)}
      data-map-node={mapKey ?? (external ? undefined : nodeKey(row.id))}
      data-self-stage={isSelfStage(row) ? 'true' : undefined} data-trend={trend}
      aria-label={[name, row.trend, row.key_scale, badge].filter(present).join(' · ')}
      aria-controls='research-chain-node-detail' aria-pressed={row.id === detail?.id} onClick={() => selectNode(row)}>
      <span className='research-chain-name' title={name}>{name}</span>
      {participant && <small className='research-chain-participant' title={participant}>{participant}</small>}
      {(trend || present(row.key_scale)) && <span className='research-chain-signals'>
        {trend && <small className='research-chain-trend' data-trend={trend}>{trendArrows[trend]}{trend}</small>}
        {present(row.key_scale) && <small className='research-chain-node-amount' title={str(row.key_scale)}>{str(row.key_scale)}</small>}
      </span>}
      {badge && <small className='research-chain-badge'>{badge}</small>}
      {parent && (external || present(row.parent_id)) && <small
        className={external ? 'research-chain-target' : 'research-chain-target research-chain-mobile-target'}>
        {t(external ? 'researchAnalysis.chainActsOn' : 'researchAnalysis.chainConnectsTo', { name: target })}
      </small>}
    </button>;
  };

  const renderExternal = (position: string, label: string) => {
    const group = rows.filter((row) => row.position === position);
    if (!group.length) return null;
    return <section className='research-chain-external' data-kind={position === '监管' ? 'rule' : 'ecosystem'} aria-label={label}>
      <h3>{label}</h3>
      <div>{group.map((row) => renderNode(row, true))}</div>
    </section>;
  };
  const renderLane = ({ position, depth, rows: laneRows }: Lane) => {
    const direction = t(position === '上游' ? 'researchAnalysis.chainUpstream' : 'researchAnalysis.chainDownstream');
    const label = (position === '上游' ? map.upstream : map.downstream).length > 1
      ? t('researchAnalysis.chainDepth', { direction, depth })
      : direction;
    return <section className='research-chain-lane' key={`${position}:${depth}`} aria-label={label}>
      <h3>{label}</h3>
      <div>{laneRows.map((row) => renderNode(row))}</div>
    </section>;
  };

  const entityGroups: { key: string; label?: string; rows: Row[] }[] = [];
  const pushRelationGroups = () => {
    for (const { value, label } of roles) {
      const group = horizontal.filter((row) => row.relation === value).sort(byThreat);
      if (group.length) entityGroups.push({ key: `relation:${value}`, label, rows: group });
    }
  };
  if (showAll) {
    pushRelationGroups();
    const linked = new Set<string>();
    for (const position of chainPositions) {
      for (const node of rows.filter((row) => row.position === position)) {
        const group = entityRows.filter((row) => nodeKey(row.value_chain_id) === nodeKey(node.id)).sort(byThreat);
        if (!group.length) continue;
        linked.add(nodeKey(node.id));
        entityGroups.push({ key: `node:${nodeKey(node.id)}`, label: chainLabel(node), rows: group });
      }
    }
    const orphans = entityRows
      .filter((row) => !linked.has(nodeKey(row.value_chain_id)) && !horizontal.includes(row))
      .sort(byThreat);
    if (orphans.length) entityGroups.push({ key: 'other', label: t('researchAnalysis.otherChainGroup'), rows: orphans });
  } else if (selfSelected) {
    pushRelationGroups();
  } else if (detail) {
    const group = entityRows.filter((row) => nodeKey(row.value_chain_id) === nodeKey(detail.id)).sort(byThreat);
    if (group.length) entityGroups.push({ key: `node:${nodeKey(detail.id)}`, rows: group });
  }
  const entityTitle = showAll
    ? t('researchAnalysis.entitySectionAll')
    : detail ? (selfSelected ? t('researchAnalysis.entitySectionCompany') : t('researchAnalysis.entitySectionNode', { name: str(detail.name) }))
      : t('researchAnalysis.entitySectionCompany');

  return <div className='research-chain'>
    {chain.rows && entities.rows && <section className='research-chain-pressure' aria-labelledby='research-chain-pressure-title'>
      <h2 id='research-chain-pressure-title'>{t('researchAnalysis.externalPressure')}</h2>
      <dl>
        <div data-zero={pressuredCount === 0 ? 'true' : undefined}><dt>{t('researchAnalysis.pressuredNodes')}</dt><dd>{pressuredCount}</dd></div>
        <div data-trend='向好' data-zero={improvingCount === 0 ? 'true' : undefined}><dt>{t('researchAnalysis.improvingNodes')}</dt><dd>{improvingCount}</dd></div>
        <div data-kind='threat' data-zero={highThreat === 0 ? 'true' : undefined}><dt>{t('researchAnalysis.highThreatPeers')}</dt><dd>{highThreat}</dd></div>
      </dl>
    </section>}
    {chain.error ? <Alert type='error' showIcon message={t('researchAnalysis.loadFailed')} description={failure(chain.error)} />
      : !chain.rows ? <Skeleton active paragraph={{ rows: 5 }} />
      : <div className='research-chain-grid'>
        <section className='research-chain-section research-chain-map-card' aria-labelledby='research-chain-map'>
          <div className='research-chain-heading'>
            <h2 id='research-chain-map'>{t('researchAnalysis.verticalChain')}</h2>
            <AddNode key={business.id} block={editBlock} business={business} onAdded={(id) => {
              if (id != null) focus.select({ id });
              chain.refresh();
            }} />
          </div>
          {renderExternal('监管', t('researchAnalysis.chainRules'))}
          <div className='research-chain-scroll'>
            <div className='research-chain-lanes' style={{ '--chain-minimum-width': `${chainWidth}rem` } as CSSProperties}>
              {map.edges.length > 0 && <TradeEdges edges={map.edges} />}
              {map.upstream.map(renderLane)}
              <div className='research-chain-lane'>
                <h3>{t('researchAnalysis.companyAnchor')}</h3>
                <div>
                  {selfNode ? renderNode(selfNode, false, companyAnchor)
                    : <button type='button' className='research-chain-anchor' data-map-node={companyAnchor}
                      aria-controls='research-chain-node-detail' aria-pressed={!detail}
                      aria-label={business.name} onClick={() => focus.select()}>
                      <h4>{business.name}</h4>
                    </button>}
                </div>
              </div>
              {map.downstream.map(renderLane)}
            </div>
          </div>
          {renderExternal('互补方', t('researchAnalysis.chainEcosystem'))}
        </section>
        <div id='research-chain-node-detail'>
          {detail && !selfSelected ? <NodeDetail key={nodeKey(detail.id)} node={detail} path={pathToCompany(detail, map.nodes)}
            anchorName={selfNode ? str(selfNode.name) : t('researchAnalysis.companyAnchor')}
            editBlock={editBlock} refresh={chain.refresh} />
            : selfNode ? <SelfStageDetail key={`self:${nodeKey(selfNode.id)}`} node={selfNode} business={business}
              selfEntities={horizontal} editBlock={editBlock} refresh={chain.refresh} />
              : <MissingSelfStage business={business} block={editBlock} onAdded={(id) => {
                if (id != null) focus.select({ id });
                chain.refresh();
              }} />}
        </div>
      </div>}
    <section className='research-chain-section research-competitor-section' aria-labelledby='research-chain-entities'>
      <div className='research-chain-heading'>
        <h2 id='research-chain-entities'>{entityTitle}</h2>
        <div className='research-entity-actions'>
          <Segmented aria-label={t('researchAnalysis.entityViewScope')}
            options={[
              { label: t('researchAnalysis.entityScopeCurrent'), value: 'current' },
              { label: t('researchAnalysis.entityScopeAll', { count: entityRows.length }), value: 'all' },
            ]}
            value={showAll ? 'all' : 'current'} onChange={(value) => setShowAll(value === 'all')} />
          <AddEntity key={`${business.id}:${detail ? nodeKey(detail.id) : companyAnchor}:${showAll}`}
            block={entityEditBlock} business={business} detail={showAll ? undefined : detail}
            onAdded={entities.refresh} />
        </div>
      </div>
      {entities.error ? <Alert type='error' showIcon message={t('researchAnalysis.loadFailed')} description={failure(entities.error)} />
        : !entities.rows ? <Skeleton active paragraph={{ rows: 4 }} />
        : entityGroups.length === 0 ? <Empty description={t(detail ? 'researchAnalysis.noNodeEntities' : 'researchAnalysis.noCompetitors')} />
        : entityGroups.map((group) => <section className='research-competitor-group' key={group.key}>
          {group.label && <h3>{group.label}</h3>}
          <div className='research-competitor-grid'>
            {group.rows.map((entity) => <EntityCard key={nodeKey(entity.id)} entity={entity}
              editBlock={entityEditBlock} refresh={entities.refresh} />)}
          </div>
        </section>)}
    </section>
  </div>;
}
