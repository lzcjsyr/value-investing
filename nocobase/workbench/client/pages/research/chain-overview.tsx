import { useTranslation } from '@nocobase/i18n/client';
import { Alert, Card, Empty, Skeleton, Tag } from 'antd';
import { useRef } from 'react';
import { FactReferences, MetricReferences } from './evidence-references.js';
import type { ResearchBusiness } from './business-scope.js';
import {
  DetailHeading, QuickEdit, RecordFields, RecordTags, analysisPercent, present, relationRows, useAnalysisRows, useOverviewFocus,
} from './analysis-overview.js';
import { catalog, failure, type Row, type TableBlock } from './model.js';
import { RichAnalysisText } from './rich-analysis-text.js';

const chainPositions = ['上游供给', '渠道与流量', '下游客户'];
const ecosystemPositions = ['互补方', '监管'];
const roles = catalog.vi_competitor.fields.relation.options ?? [];
const threatRank: Record<string, number> = { 高: 3, 中: 2, 低: 1 };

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
  const { t, i18n } = useTranslation();
  const scale = present(peer.scale_value)
    ? [Number(peer.scale_value).toLocaleString(i18n.language, { maximumFractionDigits: 2 }), peer.scale_unit].filter(present).join(' ')
    : undefined;
  const measures = [
    [t('researchAnalysis.competitorSegment'), peer.segment],
    [t('researchAnalysis.competitorScale'), [peer.scale_label, scale].filter(present).join(' · ')],
    [t('researchAnalysis.competitorGrossMargin'), analysisPercent(peer.gross_margin, i18n.language)],
    [t('researchAnalysis.competitorGrowth'), analysisPercent(peer.growth, i18n.language)],
    [t('researchAnalysis.competitorPayingRate'), analysisPercent(peer.paying_rate, i18n.language)],
    [t('researchAnalysis.competitorPrice'), peer.price_point],
    [t('researchAnalysis.competitorAsOf'), peer.as_of],
  ].filter(([, value]) => present(value));
  return <article className="research-competitor-card" aria-label={String(peer.name)}>
    <div className="research-analysis-detail-heading">
      <div>
        <h4>{String(peer.name)}</h4>
        {present(peer.ticker) && <small className="research-analysis-muted">{String(peer.ticker)}</small>}
      </div>
      <QuickEdit block={editBlock} row={peer} onSaved={refresh} />
    </div>
    <RecordTags row={peer} fields={['threat', 'trend']} />
    {measures.length > 0 && <dl className="research-competitor-measures">
      {measures.map(([label, value]) => <div key={String(label)}>
        <dt>{String(label)}</dt><dd>{String(value)}</dd>
      </div>)}
    </dl>}
    <RecordFields collection="vi_competitor" row={peer} fields={['vs_us', 'strategy']} heading="h4" labels={{
      vs_us: t('researchAnalysis.competitorComparison'), strategy: t('researchAnalysis.competitorStrategy'),
    }} />
    <FactReferences values={relationRows(peer.facts)} />
    <SourceReference row={peer} />
  </article>;
}

function NodeDetail({ node, editBlock, refresh }: { node: Row; editBlock?: TableBlock; refresh: () => void }) {
  const { t } = useTranslation();
  return <Card className="research-chain-detail" size="small">
    <DetailHeading row={node} edit={<QuickEdit block={editBlock} row={node} onSaved={refresh} />} />
    <div className="research-analysis-tags">
      {present(node.power) && <Tag>{t('researchAnalysis.bargainingPower')} {String(node.power)}</Tag>}
      {present(node.trend) && <Tag>{t('researchAnalysis.nodeTrend')} {String(node.trend)}</Tag>}
      {present(node.effect) && <Tag>{String(node.effect)}</Tag>}
    </div>
    <RecordFields collection="vi_value_chain" row={node} fields={['role', 'profit_share', 'analysis', 'counter']} />
    <MetricReferences values={relationRows(node.basis_metrics)} />
    <FactReferences values={relationRows(node.facts)} />
    <SourceReference row={node} />
  </Card>;
}

export function ChainOverview({ business, editBlock, competitorEditBlock, businessEditBlock, onBusinessSaved }: {
  business: ResearchBusiness;
  editBlock?: TableBlock;
  competitorEditBlock?: TableBlock;
  businessEditBlock?: TableBlock;
  onBusinessSaved: () => void;
}) {
  const { t, i18n } = useTranslation();
  const scope = { companyId: business.company_id, businessId: business.id };
  const chain = useAnalysisRows('vi_value_chain', scope);
  const competitors = useAnalysisRows('vi_competitor', scope);
  const focus = useOverviewFocus();
  const detailRef = useRef<HTMLDivElement>(null);
  const rows = chain.rows ?? [];
  const detail = rows.find(focus.matches) ?? rows[0];
  const peers = [...(competitors.rows ?? [])].sort((left, right) =>
    (threatRank[String(right.threat)] ?? 0) - (threatRank[String(left.threat)] ?? 0)
    || String(left.name).localeCompare(String(right.name), i18n.language),
  );
  const summaryFacts = relationRows(business.competition_facts);

  const renderPosition = (position: string) => {
    const nodes = rows.filter((row) => row.position === position);
    return <div key={position}>
      <h3>{position}</h3>
      <div className="research-chain-options">
        {nodes.map((row) => <button type="button" key={String(row.id)}
          aria-controls="research-chain-node-detail" aria-pressed={row.id === detail?.id}
          onClick={() => {
            focus.select(row);
            if (window.matchMedia?.('(max-width: 900px)').matches) {
              requestAnimationFrame(() => detailRef.current?.scrollIntoView?.({ block: 'start' }));
            }
          }}>{String(row.participant)}</button>)}
        {nodes.length === 0 && <small>{t('researchAnalysis.noParticipants')}</small>}
      </div>
    </div>;
  };

  return <div className="research-chain">
    <p className="research-chain-market"><span>{t('researchAnalysis.market')}</span> {business.research_market}</p>
    {chain.error ? <Alert type="error" showIcon message={t('researchAnalysis.loadFailed')} description={failure(chain.error)} />
      : !chain.rows ? <Skeleton active paragraph={{ rows: 5 }} />
      : <div className="research-chain-grid">
        <section className="research-chain-section" aria-labelledby="research-chain-map">
          <h2 id="research-chain-map">{t('researchAnalysis.verticalChain')}</h2>
          <div className="research-chain-lanes">
            {renderPosition(chainPositions[0])}
            <div className="research-chain-anchor">
              <h3>{business.name}</h3>
              {present(business.boundary) && <p>{String(business.boundary)}</p>}
            </div>
            {chainPositions.slice(1).map(renderPosition)}
          </div>
          <div className="research-chain-ecosystem">{ecosystemPositions.map(renderPosition)}</div>
        </section>
        <div id="research-chain-node-detail" ref={detailRef}>
          {detail ? <NodeDetail key={String(detail.id)} node={detail} editBlock={editBlock} refresh={chain.refresh} />
            : <Empty description={t('researchAnalysis.empty')} />}
        </div>
      </div>}
    <section className="research-chain-section research-competitor-section" aria-labelledby="research-chain-peers">
      <h2 id="research-chain-peers">{t('researchAnalysis.horizontalCompetition')}</h2>
      <div className="research-analysis-detail-heading">
        <h3>{t('researchAnalysis.competitionSummary')}</h3>
        <QuickEdit block={businessEditBlock} row={business} onSaved={onBusinessSaved} />
      </div>
      {present(business.competition_summary)
        ? <p className="research-competition-summary"><RichAnalysisText text={String(business.competition_summary)} facts={summaryFacts} /></p>
        : <small className="research-analysis-muted">{t('researchAnalysis.noCompetitionSummary')}</small>}
      <MetricReferences values={relationRows(business.competition_metrics)} />
      <FactReferences values={summaryFacts} />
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
