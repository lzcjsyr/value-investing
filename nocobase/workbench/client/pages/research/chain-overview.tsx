import { useTranslation } from '@nocobase/i18n/client';
import { Alert, Card, Empty, Segmented, Skeleton, Tag } from 'antd';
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

const roles = catalog.vi_entity.fields.relation.options ?? [];
const threatRank: Record<string, number> = { 高: 3, 中: 2, 低: 1 };
const trendArrows: Record<string, string> = { 向好: '↑', 稳定: '→', 承压: '↓' };
const chainPositions = ['上游', '下游', '监管', '互补方'];
const selfStage = '本环节';
const emptyRows: Row[] = [];
const companyAnchor = 'company';
const nodeKey = (value: unknown) => (typeof value === 'string' || typeof value === 'number' ? String(value) : '');
const isSelfStage = (row?: Row) => row?.position === selfStage;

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

function chainLabel(row: Row) {
  return [row.position, row.name].filter(present).map(String).join(' · ');
}

function EntityCard({ entity, editBlock, refresh }: { entity: Row; editBlock?: TableBlock; refresh: () => void }) {
  const { t } = useTranslation();
  const chain = entity.value_chain as Row | undefined;
  // 本环节的企业是横向对象：比较相对本公司的强弱；外部环节的企业看依存与议价
  const selfStageEntity = isSelfStage(chain);
  const measures: { label: string; value: string; index: number }[] = [];
  const notes: { line: string; index: number }[] = [];
  for (const [index, raw] of String(entity.key_metrics ?? '').split(/\r?\n/).entries()) {
    const line = raw.trim();
    if (!line) continue;
    const match = /^([^：:]+)[：:]\s*(.+)$/.exec(line);
    if (match) measures.push({ label: match[1].trim(), value: match[2].trim(), index });
    else notes.push({ line, index });
  }
  return <article className="research-competitor-card" aria-label={String(entity.name)}>
    <div className="research-analysis-detail-heading">
      <div>
        <h4>{String(entity.name)}</h4>
        {present(entity.ticker) && <small className="research-analysis-muted">{String(entity.ticker)}</small>}
      </div>
      <QuickEdit block={editBlock} row={entity} onSaved={refresh} />
    </div>
    <div className="research-competitor-meta">
      {!selfStageEntity && chain && <span>{chainLabel(chain)}</span>}
      {present(entity.segment) && <span>{String(entity.segment)}</span>}
      {present(entity.as_of) && <span>{t('researchAnalysis.competitorAsOf')} <time>{String(entity.as_of)}</time></span>}
    </div>
    <RecordTags row={entity} fields={['threat', 'trend']} />
    {measures.length > 0 && <dl className="research-competitor-measures" aria-label={t('researchAnalysis.keyMetrics')}>
      {measures.map(({ label, value, index }) => <div key={index}><dt>{label}</dt><dd>{value}</dd></div>)}
    </dl>}
    {notes.length > 0 && <div className="research-competitor-notes">{notes.map(({ line, index }) => <p key={index}>{line}</p>)}</div>}
    <RecordFields collection="vi_entity" row={entity} fields={['vs_us', 'strategy']} heading="h4" labels={{
      vs_us: t(selfStageEntity ? 'researchAnalysis.competitorComparison' : 'researchAnalysis.entityDependency'),
      strategy: t(selfStageEntity ? 'researchAnalysis.competitorStrategy' : 'researchAnalysis.entityStrategyVertical'),
    }} />
    <FactReferences values={relationRows(entity.facts)} />
    <SourceReference row={entity} />
  </article>;
}

function NodeDetail({ node, path, anchorName, editBlock, refresh }: {
  node: Row; path: Row[]; anchorName: string; editBlock?: TableBlock; refresh: () => void;
}) {
  const { t } = useTranslation();
  const trend = String(node.trend ?? '');
  const stages = path.map((row) => String(row.name));
  const breadcrumb = (node.position === '下游' ? [anchorName, ...stages.reverse()] : [...stages, anchorName]).join(' → ');
  return <Card className="research-chain-detail" size="small">
    <DetailHeading row={node} edit={<QuickEdit block={editBlock} row={node} onSaved={refresh} />} />
    {present(node.participant) && <p className="research-chain-participant-line">{String(node.participant)}</p>}
    <p className="research-chain-breadcrumb" aria-label={t('researchAnalysis.chainPath')}>
      {String(node.position)} · {breadcrumb}
    </p>
    <div className="research-analysis-tags">
      {trend && <Tag color={trend === '承压' ? 'red' : trend === '向好' ? 'green' : undefined}>{trendArrows[trend]} {trend}</Tag>}
    </div>
    {present(node.key_scale) && <div className="research-chain-magnitude">
      <span>{t('researchAnalysis.chainMagnitude')}</span>
      <strong>{String(node.key_scale)}</strong>
    </div>}
    <RecordFields collection="vi_value_chain" row={node} fields={['analysis']}
      labels={{ analysis: t('researchAnalysis.chainAnalysis') }} />
    <FactReferences values={relationRows(node.facts)} />
  </Card>;
}

function SelfStageDetail({ node, business, selfEntities, editBlock, refresh }: {
  node: Row; business: ResearchBusiness; selfEntities: Row[]; editBlock?: TableBlock; refresh: () => void;
}) {
  const { t } = useTranslation();
  const trend = typeof node.trend === 'string' ? node.trend : '';
  const highThreat = selfEntities.filter((row) => row.threat === '高').length;
  const rising = selfEntities.filter((row) => row.trend === '上升').length;
  const showBusinessName = business.name && business.name !== String(node.name);
  return <Card className='research-chain-detail research-chain-overview' size='small'>
    <DetailHeading row={node} edit={<QuickEdit block={editBlock} row={node} onSaved={refresh} />} />
    {present(node.participant) && <p className='research-chain-participant-line'>{String(node.participant)}</p>}
    <div className='research-analysis-tags'>
      <Tag color='blue'>{t('researchAnalysis.companyAnchor')}</Tag>
      {trend && <Tag color={trend === '承压' ? 'red' : trend === '向好' ? 'green' : undefined}>{trendArrows[trend]} {trend}</Tag>}
    </div>
    {present(node.key_scale) && <div className='research-chain-magnitude'>
      <span>{t('researchAnalysis.chainMagnitude')}</span>
      <strong>{String(node.key_scale)}</strong>
    </div>}
    <RecordFields collection='vi_value_chain' row={node} fields={['analysis']}
      labels={{ analysis: t('researchAnalysis.selfStageAnalysis') }} />
    <FactReferences values={relationRows(node.facts)} />
    <section className='research-self-meta'>
      <div className='research-self-boundary'>
        <h4>{showBusinessName ? `${t('researchAnalysis.businessBoundary')} · ${business.name}` : t('researchAnalysis.businessBoundary')}</h4>
        <p>{business.boundary || t('researchAnalysis.businessBoundaryEmpty')}</p>
      </div>
      <dl>
        {roles.map(({ value, label }) => <div key={value}>
          <dt>{label}</dt><dd>{selfEntities.filter((row) => row.relation === value).length}</dd>
        </div>)}
        <div><dt>{t('researchAnalysis.companyHighThreat')}</dt><dd>{highThreat}</dd></div>
        <div><dt>{t('researchAnalysis.companyRisingEntities')}</dt><dd>{rising}</dd></div>
      </dl>
      <p className='research-self-hint'>{t('researchAnalysis.companyOverviewHint')}</p>
    </section>
  </Card>;
}

function MissingSelfStage({ business, block, onAdded }: {
  business: ResearchBusiness; block?: TableBlock; onAdded: (id?: number) => void;
}) {
  const { t } = useTranslation();
  return <Card className='research-chain-detail research-chain-overview' size='small'>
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
    <Button type="button" size="sm" variant="outline" onClick={() => setOpen(true)}>
      <Plus aria-hidden="true" />{label ?? t('researchAnalysis.addChainNode')}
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
    <Button type="button" size="sm" variant="outline" onClick={() => setOpen(true)}>
      <Plus aria-hidden="true" />{t('researchAnalysis.addEntity')}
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
    const nodes = new Map(rows.map((row) => [String(row.id), row]));
    const upstream = tradeLanes(rows, nodes, '上游');
    const downstream = tradeLanes(rows, nodes, '下游');
    return { nodes, upstream: upstream.lanes, downstream: downstream.lanes, edges: [...upstream.edges, ...downstream.edges] };
  }, [rows]);
  // 「本环节」是交易链的中心锚点：没有有效 ?focus 时默认选中它
  const selfNode = useMemo(() => rows.find(isSelfStage), [rows]);
  const detail = rows.find((row) => String(row.id) === focus.focus) ?? selfNode;
  const selfSelected = Boolean(selfNode && detail?.id === selfNode.id);
  const byThreat = (left: Row, right: Row) =>
    (threatRank[String(right.threat)] ?? 0) - (threatRank[String(left.threat)] ?? 0)
    || String(left.name).localeCompare(String(right.name), i18n.language);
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
  const highThreat = entityRows.filter((row) => row.threat === '高').length;
  const selectNode = (row: Row) => {
    focus.select(row);
    if (window.matchMedia?.('(max-width: 900px)').matches) {
      // 窄屏下选中节点后把右侧详情滚进视口；按 id 定位，不在渲染期读取 ref
      requestAnimationFrame(() => document.getElementById('research-chain-node-detail')?.scrollIntoView?.({ block: 'start' }));
    }
  };
  const renderNode = (row: Row, external = false, mapKey?: string) => {
    const name = String(row.name);
    const participant = present(row.participant) ? String(row.participant) : '';
    const trend = String(row.trend ?? '');
    const parent = map.nodes.get(String(row.parent_id));
    const target = parent?.name;
    const count = countsByNode.get(String(row.id)) ?? 0;
    const badge = count > 0 ? t('researchAnalysis.entityBadge', { count }) : '';
    return <button type="button" className="research-chain-node" key={String(row.id)}
      data-map-node={mapKey ?? (external ? undefined : String(row.id))}
      data-self-stage={isSelfStage(row) ? 'true' : undefined} data-trend={trend}
      aria-label={[name, row.trend, row.key_scale, badge].filter(present).join(' · ')}
      aria-controls="research-chain-node-detail" aria-pressed={row.id === detail?.id} onClick={() => selectNode(row)}>
      <span className="research-chain-name" title={name}>{name}</span>
      {participant && <small className="research-chain-participant">{participant}</small>}
      {(trend || present(row.key_scale)) && <span className="research-chain-signals">
        {trend && <small className="research-chain-trend">{trendArrows[trend]}{trend}</small>}
        {present(row.key_scale) && <small className="research-chain-node-amount" title={String(row.key_scale)}>{String(row.key_scale)}</small>}
      </span>}
      {badge && <small className="research-chain-badge">{badge}</small>}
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
  const renderLane = ({ position, depth, rows: laneRows }: Lane) => {
    const direction = t(position === '上游' ? 'researchAnalysis.chainUpstream' : 'researchAnalysis.chainDownstream');
    const label = (position === '上游' ? map.upstream : map.downstream).length > 1
      ? t('researchAnalysis.chainDepth', { direction, depth })
      : direction;
    return <section className="research-chain-lane" key={`${position}:${depth}`} aria-label={label}>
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
    : detail ? (selfSelected ? t('researchAnalysis.entitySectionCompany') : t('researchAnalysis.entitySectionNode', { name: String(detail.name) }))
      : t('researchAnalysis.entitySectionCompany');

  return <div className="research-chain">
    {chain.rows && entities.rows && <section className="research-chain-pressure" aria-labelledby="research-chain-pressure-title">
      <h2 id="research-chain-pressure-title">{t('researchAnalysis.externalPressure')}</h2>
      <dl>
        <div><dt>{t('researchAnalysis.pressuredNodes')}</dt><dd>{rows.filter((row) => row.trend === '承压').length}</dd></div>
        <div data-trend="向好"><dt>{t('researchAnalysis.improvingNodes')}</dt><dd>{rows.filter((row) => row.trend === '向好').length}</dd></div>
        <div><dt>{t('researchAnalysis.highThreatPeers')}</dt><dd>{highThreat}</dd></div>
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
                <div>
                  {selfNode ? renderNode(selfNode, false, companyAnchor)
                    : <button type="button" className="research-chain-anchor" data-map-node={companyAnchor}
                      aria-controls="research-chain-node-detail" aria-pressed={!detail}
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
        <div id="research-chain-node-detail">
          {detail && !selfSelected ? <NodeDetail key={String(detail.id)} node={detail} path={pathToCompany(detail, map.nodes)}
            anchorName={selfNode ? String(selfNode.name) : t('researchAnalysis.companyAnchor')}
            editBlock={editBlock} refresh={chain.refresh} />
            : selfNode ? <SelfStageDetail key={`self:${String(selfNode.id)}`} node={selfNode} business={business}
              selfEntities={horizontal} editBlock={editBlock} refresh={chain.refresh} />
              : <MissingSelfStage business={business} block={editBlock} onAdded={(id) => {
                if (id != null) focus.select({ id });
                chain.refresh();
              }} />}
        </div>
      </div>}
    <section className="research-chain-section research-competitor-section" aria-labelledby="research-chain-entities">
      <div className="research-chain-heading">
        <h2 id="research-chain-entities">{entityTitle}</h2>
        <div className="research-entity-actions">
          <Segmented aria-label={t('researchAnalysis.entityViewScope')}
            options={[
              { label: t('researchAnalysis.entityScopeCurrent'), value: 'current' },
              { label: t('researchAnalysis.entityScopeAll', { count: entityRows.length }), value: 'all' },
            ]}
            value={showAll ? 'all' : 'current'} onChange={(value) => setShowAll(value === 'all')} />
          <AddEntity key={`${business.id}:${detail ? String(detail.id) : companyAnchor}:${showAll}`}
            block={entityEditBlock} business={business} detail={showAll ? undefined : detail}
            onAdded={entities.refresh} />
        </div>
      </div>
      {entities.error ? <Alert type="error" showIcon message={t('researchAnalysis.loadFailed')} description={failure(entities.error)} />
        : !entities.rows ? <Skeleton active paragraph={{ rows: 4 }} />
        : entityGroups.length === 0 ? <Empty description={t(detail ? 'researchAnalysis.noNodeEntities' : 'researchAnalysis.noCompetitors')} />
        : entityGroups.map((group) => <section className="research-competitor-group" key={group.key}>
          {group.label && <h3>{group.label}</h3>}
          <div className="research-competitor-grid">
            {group.rows.map((entity) => <EntityCard key={String(entity.id)} entity={entity}
              editBlock={entityEditBlock} refresh={entities.refresh} />)}
          </div>
        </section>)}
    </section>
  </div>;
}
