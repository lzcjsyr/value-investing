import { useTranslation } from '@nocobase/i18n/client';
import { Alert, Card, Empty, Skeleton, Tag } from 'antd';
import { Plus } from 'lucide-react';
import { useId, useLayoutEffect, useMemo, useRef, useState, type CSSProperties } from 'react';
import { useLocation } from 'react-router';
import { Button } from '#components/ui/button';
import { FactReferences } from './evidence-references.js';
import type { ResearchBusiness } from './business-scope.js';
import {
  DetailHeading, QuickEdit, RecordFields, RecordTags, present, relationRows, useAnalysisRows, useOverviewFocus,
} from './analysis-overview.js';
import { catalog, failure, type Row, type TableBlock } from './model.js';
import { RecordDialog } from './record-table.js';

const roles = catalog.vi_competitor.fields.relation.options ?? [];
const threatRank: Record<string, number> = { 高: 3, 中: 2, 低: 1 };
const trendArrows: Record<string, string> = { 向好: '↑', 稳定: '→', 承压: '↓' };
const emptyRows: Row[] = [];
const companyAnchor = 'company';

function pathToCompany(node: Row, nodes: Map<string, Row>) {
  const path = [node];
  const visited = new Set([String(node.id)]);
  let next = nodes.get(String(node.parent_id));
  while (next && !visited.has(String(next.id))) {
    path.push(next);
    visited.add(String(next.id));
    next = nodes.get(String(next.parent_id));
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
    const id = String(row.id);
    const parent = path[1] ? String(path[1].id) : companyAnchor;
    edges.push(position === '上游' ? { from: id, to: parent } : { from: parent, to: id });
  }
  const lanes = [...layers.values()].sort((a, b) => position === '上游' ? b.depth - a.depth : a.depth - b.depth);
  return { lanes, edges };
}

function TradeEdges({ edges }: { edges: Edge[] }) {
  const svg = useRef<SVGSVGElement>(null);
  const arrow = useId();
  const [paths, setPaths] = useState<(Edge & { d: string })[]>([]);
  useLayoutEffect(() => {
    const graph = svg.current?.parentElement;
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

  return <svg ref={svg} className="research-chain-edges" aria-hidden="true">
    <defs><marker id={arrow} viewBox="0 0 8 8" refX="8" refY="4" markerWidth="6" markerHeight="6" orient="auto">
      <path d="M1 1 L7 4 L1 7" />
    </marker></defs>
    {paths.map(({ from, to, d }) => <path key={`${from}:${to}`} data-from={from} data-to={to} d={d} markerEnd={`url(#${arrow})`} />)}
  </svg>;
}

function SourceReference({ row }: { row: Row }) {
  const { t } = useTranslation();
  const source = row.source as Row | undefined;
  if (!source || !present(source.title)) return null;
  const url = typeof source.url === 'string' && /^https?:\/\//i.test(source.url) ? source.url : undefined;
  return <section className="research-analysis-field">
    <h4>{t('researchAnalysis.source')}</h4>
    <p>{url ? <a href={url} target="_blank" rel="noreferrer">{String(source.title)}</a> : String(source.title)}</p>
  </section>;
}

function CompetitorCard({ peer, editBlock, refresh }: { peer: Row; editBlock?: TableBlock; refresh: () => void }) {
  const { t } = useTranslation();
  const measures: { label: string; value: string; index: number }[] = [];
  const notes: { line: string; index: number }[] = [];
  for (const [index, raw] of String(peer.key_metrics ?? '').split(/\r?\n/).entries()) {
    const line = raw.trim();
    if (!line) continue;
    const match = /^([^：:]+)[：:]\s*(.+)$/.exec(line);
    if (match) measures.push({ label: match[1].trim(), value: match[2].trim(), index });
    else notes.push({ line, index });
  }
  return <article className="research-competitor-card" aria-label={String(peer.name)}>
    <div className="research-analysis-detail-heading">
      <div>
        <h4>{String(peer.name)}</h4>
        {present(peer.ticker) && <small className="research-analysis-muted">{String(peer.ticker)}</small>}
      </div>
      <QuickEdit block={editBlock} row={peer} onSaved={refresh} />
    </div>
    <div className="research-competitor-meta">
      {present(peer.segment) && <span>{String(peer.segment)}</span>}
      {present(peer.as_of) && <span>{t('researchAnalysis.competitorAsOf')} <time>{String(peer.as_of)}</time></span>}
    </div>
    <RecordTags row={peer} fields={['threat', 'trend']} />
    {measures.length > 0 && <dl className="research-competitor-measures" aria-label={t('researchAnalysis.keyMetrics')}>
      {measures.map(({ label, value, index }) => <div key={index}><dt>{label}</dt><dd>{value}</dd></div>)}
    </dl>}
    {notes.length > 0 && <div className="research-competitor-notes">{notes.map(({ line, index }) => <p key={index}>{line}</p>)}</div>}
    <RecordFields collection="vi_competitor" row={peer} fields={['vs_us', 'strategy']} heading="h4" labels={{
      vs_us: t('researchAnalysis.competitorComparison'), strategy: t('researchAnalysis.competitorStrategy'),
    }} />
    <FactReferences values={relationRows(peer.facts)} />
    <SourceReference row={peer} />
  </article>;
}

function NodeDetail({ node, path, editBlock, refresh }: { node: Row; path: Row[]; editBlock?: TableBlock; refresh: () => void }) {
  const { t } = useTranslation();
  const trend = String(node.trend ?? '');
  const stages = path.map((row) => String(row.stage || row.participant));
  const company = t('researchAnalysis.companyAnchor');
  const breadcrumb = (node.position === '下游' ? [company, ...stages.reverse()] : [...stages, company]).join(' → ');
  return <Card className="research-chain-detail" size="small">
    <DetailHeading row={node} edit={<QuickEdit block={editBlock} row={node} onSaved={refresh} />} />
    <p className="research-chain-breadcrumb" aria-label={t('researchAnalysis.chainPath')}>
      {String(node.position)} · {breadcrumb}
    </p>
    <div className="research-analysis-tags">
      {trend && <Tag color={trend === '承压' ? 'red' : trend === '向好' ? 'green' : undefined}>{trendArrows[trend]} {trend}</Tag>}
    </div>
    {present(node.profit_share) && <div className="research-chain-magnitude">
      <span>{t('researchAnalysis.chainMagnitude')}</span>
      <strong>{String(node.profit_share)}</strong>
    </div>}
    <RecordFields collection="vi_value_chain" row={node} fields={['analysis']}
      labels={{ analysis: t('researchAnalysis.chainAnalysis') }} />
    {present(node.counter) && <div className="research-chain-counter">
      <RecordFields collection="vi_value_chain" row={node} fields={['counter']}
        labels={{ counter: t('researchAnalysis.chainCounter') }} />
    </div>}
    <FactReferences values={relationRows(node.facts)} />
  </Card>;
}

function AddNode({ block, business, onAdded }: {
  block?: TableBlock; business: ResearchBusiness; onAdded: (id?: number) => void;
}) {
  const { t } = useTranslation();
  const { pathname } = useLocation();
  const [open, setOpen] = useState(false);
  if (!block?.actions.add) return null;
  const editor = { ...block, createValues: { ...block.createValues, company_id: business.company_id, business_id: business.id } };
  return <>
    <Button type="button" size="sm" variant="outline" onClick={() => setOpen(true)}>
      <Plus aria-hidden="true" />{t('researchAnalysis.addChainNode')}
    </Button>
    {open && <RecordDialog block={editor} dialog={{ mode: 'add' }}
      currentPageId={pathname.split('/').filter(Boolean).at(-1) ?? ''}
      onClose={() => setOpen(false)} onSaved={(id) => { setOpen(false); onAdded(id); }} />}
  </>;
}

export function ChainOverview({ business, editBlock, competitorEditBlock }: {
  business: ResearchBusiness;
  editBlock?: TableBlock;
  competitorEditBlock?: TableBlock;
}) {
  const { t, i18n } = useTranslation();
  const scope = { companyId: business.company_id, businessId: business.id };
  const chain = useAnalysisRows('vi_value_chain', scope);
  const competitors = useAnalysisRows('vi_competitor', scope);
  const focus = useOverviewFocus();
  const detailRef = useRef<HTMLDivElement>(null);
  const rows = chain.rows ?? emptyRows;
  const map = useMemo(() => {
    const nodes = new Map(rows.map((row) => [String(row.id), row]));
    const upstream = tradeLanes(rows, nodes, '上游');
    const downstream = tradeLanes(rows, nodes, '下游');
    return { nodes, upstream: upstream.lanes, downstream: downstream.lanes, edges: [...upstream.edges, ...downstream.edges] };
  }, [rows]);
  const detail = rows.find((row) => String(row.id) === focus.focus) ?? rows.find((row) => !present(row.parent_id)) ?? rows[0];
  const peers = [...(competitors.rows ?? [])].sort((left, right) =>
    (threatRank[String(right.threat)] ?? 0) - (threatRank[String(left.threat)] ?? 0)
    || String(left.name).localeCompare(String(right.name), i18n.language),
  );
  const chainWidth = (map.upstream.length + map.downstream.length + 1) * 7.1;
  const selectNode = (row: Row) => {
    focus.select(row);
    if (window.matchMedia?.('(max-width: 900px)').matches) {
      requestAnimationFrame(() => detailRef.current?.scrollIntoView?.({ block: 'start' }));
    }
  };
  const renderNode = (row: Row, external = false) => {
    const name = String(row.participant);
    const trend = String(row.trend ?? '');
    const parent = map.nodes.get(String(row.parent_id));
    const target = parent?.stage ?? parent?.participant;
    return <button type="button" className="research-chain-node" key={String(row.id)}
      data-map-node={external ? undefined : String(row.id)} data-trend={trend}
      aria-label={[name, row.trend, row.profit_share].filter(present).join(' · ')}
      aria-controls="research-chain-node-detail" aria-pressed={row.id === detail?.id} onClick={() => selectNode(row)}>
      {present(row.stage) && <small className="research-chain-stage">{String(row.stage)}</small>}
      <span className="research-chain-participant" title={name}>{name}</span>
      {(trend || present(row.profit_share)) && <span className="research-chain-signals">
        {trend && <small className="research-chain-trend">{trendArrows[trend]}{trend}</small>}
        {present(row.profit_share) && <small className="research-chain-node-amount" title={String(row.profit_share)}>{String(row.profit_share)}</small>}
      </span>}
      {parent && (external || present(row.parent_id)) && <small
        className={external ? 'research-chain-target' : 'research-chain-target research-chain-mobile-target'}>
        {t(external ? 'researchAnalysis.chainActsOn' : 'researchAnalysis.chainConnectsTo', { name: String(target) })}
      </small>}
    </button>;
  };

  const renderExternal = (position: string, label: string) => {
    const group = rows.filter((row) => row.position === position);
    if (!group.length) return null;
    return <section className="research-chain-external" aria-label={label}>
      <h3>{label}</h3>
      <div>{group.map((row) => renderNode(row, true))}</div>
    </section>;
  };
  const renderLane = ({ position, depth, rows }: Lane) => {
    const direction = t(position === '上游' ? 'researchAnalysis.chainUpstream' : 'researchAnalysis.chainDownstream');
    const label = (position === '上游' ? map.upstream : map.downstream).length > 1
      ? t('researchAnalysis.chainDepth', { direction, depth })
      : direction;
    return <section className="research-chain-lane" key={`${position}:${depth}`} aria-label={label}>
      <h3>{label}</h3>
      <div>{rows.map((row) => renderNode(row))}</div>
    </section>;
  };

  return <div className="research-chain">
    {chain.rows && competitors.rows && <section className="research-chain-pressure" aria-labelledby="research-chain-pressure-title">
      <h2 id="research-chain-pressure-title">{t('researchAnalysis.externalPressure')}</h2>
      <dl>
        <div><dt>{t('researchAnalysis.pressuredNodes')}</dt><dd>{rows.filter((row) => row.trend === '承压').length}</dd></div>
        <div data-trend="向好"><dt>{t('researchAnalysis.improvingNodes')}</dt><dd>{rows.filter((row) => row.trend === '向好').length}</dd></div>
        <div><dt>{t('researchAnalysis.highThreatPeers')}</dt><dd>{peers.filter((row) => row.threat === '高').length}</dd></div>
      </dl>
    </section>}
    {chain.error ? <Alert type="error" showIcon message={t('researchAnalysis.loadFailed')} description={failure(chain.error)} />
      : !chain.rows ? <Skeleton active paragraph={{ rows: 5 }} />
      : <div className="research-chain-grid">
        <section className="research-chain-section" aria-labelledby="research-chain-map">
          <div className="research-chain-heading">
            <h2 id="research-chain-map">{t('researchAnalysis.verticalChain')}</h2>
            <AddNode key={business.id} block={editBlock} business={business} onAdded={(id) => {
              if (id != null) focus.select({ id });
              chain.refresh();
            }} />
          </div>
          {renderExternal('监管', t('researchAnalysis.chainRules'))}
          <div className="research-chain-scroll">
            <div className="research-chain-lanes" style={{ '--chain-minimum-width': `${chainWidth}rem` } as CSSProperties}>
              {map.edges.length > 0 && <TradeEdges edges={map.edges} />}
              {map.upstream.map(renderLane)}
              <div className="research-chain-lane">
                <h3>{t('researchAnalysis.companyAnchor')}</h3>
                <div className="research-chain-anchor" data-map-node={companyAnchor}>
                  <h4>{business.name}</h4>
                </div>
              </div>
              {map.downstream.map(renderLane)}
            </div>
          </div>
          {renderExternal('互补方', t('researchAnalysis.chainEcosystem'))}
        </section>
        <div id="research-chain-node-detail" ref={detailRef}>
          {detail ? <NodeDetail key={String(detail.id)} node={detail} path={pathToCompany(detail, map.nodes)}
            editBlock={editBlock} refresh={chain.refresh} />
            : <Empty description={t('researchAnalysis.noParticipants')} />}
        </div>
      </div>}
    <section className="research-chain-section research-competitor-section" aria-labelledby="research-chain-peers">
      <h2 id="research-chain-peers">{t('researchAnalysis.horizontalCompetition')}</h2>
      {competitors.error ? <Alert type="error" showIcon message={t('researchAnalysis.loadFailed')} description={failure(competitors.error)} />
        : !competitors.rows ? <Skeleton active paragraph={{ rows: 4 }} />
        : peers.length === 0 ? <Empty description={t('researchAnalysis.noCompetitors')} />
        : roles.map(({ value, label }) => {
          const group = peers.filter((peer) => peer.relation === value);
          return group.length > 0 && <section className="research-competitor-group" key={value}>
            <h3>{label}</h3>
            <div className="research-competitor-grid">
              {group.map((peer) => <CompetitorCard key={String(peer.id)} peer={peer} editBlock={competitorEditBlock} refresh={competitors.refresh} />)}
            </div>
          </section>;
        })}
    </section>
  </div>;
}
