import { useTranslation } from '@nocobase/i18n/client';
import { Alert, Card, Empty, Skeleton, Tag } from 'antd';
import { useRef } from 'react';
import { FactReferences, MetricReferences } from './evidence-references.js';
import type { ResearchBusiness } from './business-scope.js';
import {
  DetailHeading, QuickEdit, RecordFields, RecordTags, analysisPercent, present, relationRows, useAnalysisRows, useOverviewFocus,
} from './analysis-overview.js';
import { failure, type Row, type TableBlock } from './model.js';
import { RichAnalysisText } from './rich-analysis-text.js';

const positions = ['上游供给', '本公司环节', '下游客户', '渠道与流量', '互补方', '监管'];
const forces = ['供应商议价能力', '买方议价能力', '行业内竞争', '新进入者威胁', '替代品威胁'];
const shortPosition: Record<string, string> = { 上游供给: '上游', 本公司环节: '本业务', 下游客户: '下游客户' };

const threatLevels = ['高', '中', '低'];
const threatRank = (value: unknown) => {
  const index = threatLevels.indexOf(String(value));
  return index < 0 ? 0 : threatLevels.length - index;
};
const sameRecord = (left: Row, right: Row) => left.id != null && right.id != null && String(left.id) === String(right.id);

function competitorValues(peer: Row, locale?: string): Row {
  const scale = present(peer.scale_value)
    ? [Number(peer.scale_value).toLocaleString(locale, { maximumFractionDigits: 2 }), peer.scale_unit].filter(present).join(' ')
    : undefined;
  return {
    ...peer,
    scale_value: [peer.scale_label, scale].filter(present).join(' · '),
    gross_margin: analysisPercent(peer.gross_margin, locale),
    growth: analysisPercent(peer.growth, locale),
    paying_rate: analysisPercent(peer.paying_rate, locale),
  };
}

function CompetitorDetail({ peer }: { peer: Row }) {
  const { i18n } = useTranslation();
  return <details className="research-analysis-related-peer">
    <summary>{String(peer.name)}</summary>
    <RecordTags row={peer} fields={['threat', 'trend', 'relation']} />
    <RecordFields collection="vi_competitor" row={competitorValues(peer, i18n.language)}
      fields={['ticker', 'segment', 'scale_value', 'gross_margin', 'growth', 'as_of', 'strategy', 'vs_us']} />
  </details>;
}

function CompetitorCard({ peer, nodes, detail, selectNode, editBlock, refresh }: {
  peer: Row; nodes: Row[]; detail?: Row; selectNode: (node: Row, reveal?: boolean) => void;
  editBlock?: TableBlock; refresh: () => void;
}) {
  const { t, i18n } = useTranslation();
  const values = competitorValues(peer, i18n.language);
  const measures = [
    [t('researchAnalysis.competitorSegment'), values.segment],
    [t('researchAnalysis.competitorScale'), values.scale_value],
    [t('researchAnalysis.competitorGrossMargin'), values.gross_margin],
    [t('researchAnalysis.competitorGrowth'), values.growth],
    [t('researchAnalysis.competitorPayingRate'), values.paying_rate],
    [t('researchAnalysis.competitorPrice'), values.price_point],
    [t('researchAnalysis.competitorAsOf'), values.as_of],
  ].filter(([, value]) => present(value));
  const peerNodes = relationRows(peer.value_chains);
  const links = nodes.filter((node) => peerNodes.some((linked) => sameRecord(node, linked)));
  return <article className="research-competitor-card" aria-label={String(peer.name)}>
    <div className="research-analysis-detail-heading">
      <div>
        <h3>{String(peer.name)}</h3>
        {present(peer.ticker) && <small className="research-analysis-muted">{String(peer.ticker)}</small>}
      </div>
      <QuickEdit block={editBlock} row={peer} onSaved={refresh} />
    </div>
    <RecordTags row={peer} fields={['relation', 'threat', 'trend']} />
    {measures.length > 0 && <dl className="research-competitor-measures">
      {measures.map(([label, value]) => <div key={String(label)}>
        <dt>{String(label)}</dt>
        <dd>{String(value)}</dd>
      </div>)}
    </dl>}
    <RecordFields collection="vi_competitor" row={peer} fields={['vs_us', 'strategy']} heading="h4" labels={{
      vs_us: t('researchAnalysis.competitorComparison'), strategy: t('researchAnalysis.competitorStrategy'),
    }} />
    {links.length > 0 ? <div className="research-chain-options research-competitor-nodes">
      {links.map((node) => <button type="button" key={String(node.id)} aria-controls="research-chain-node-detail"
        aria-pressed={Boolean(detail && sameRecord(node, detail))} onClick={() => selectNode(node, true)}>
        {[node.code, node.participant].filter(present).join(' · ')}
      </button>)}
    </div> : <small className="research-analysis-muted">{t('researchAnalysis.unlinkedCompetitor')}</small>}
  </article>;
}

function NodeDetail({ node, editBlock, refresh }: { node: Row; editBlock?: TableBlock; refresh: () => void }) {
  const sections = [
    ['交易内容', node.role],
    ['关键数据', node.profit_share],
    ['分析', node.analysis],
    ['反面证据', node.counter],
  ].filter(([, value]) => typeof value === 'string' && value.trim() && value.trim() !== '—');
  const metrics = relationRows(node.basis_metrics);
  const facts = relationRows(node.facts);
  const peers = relationRows(node.competitors);

  return <Card className="research-chain-detail" size="small">
    <DetailHeading row={node} edit={<QuickEdit block={editBlock} row={node} onSaved={refresh} />} />
    {present(node.position) && <div className="research-chain-node-meta">{String(node.position)}</div>}
    <div>
      {node.force && node.force !== '不适用' ? <Tag>{String(node.force)}</Tag> : null}
      {node.power ? <Tag>强度 {String(node.power)}</Tag> : null}
      {node.trend ? <Tag>趋势 {String(node.trend)}</Tag> : null}
      {node.effect && node.effect !== '中性' ? <Tag>{String(node.effect)}</Tag> : null}
    </div>
    {sections.map(([title, value]) => <section key={String(title)}>
      <h3>{String(title)}</h3>
      <p><RichAnalysisText text={String(value)} facts={facts} /></p>
    </section>)}
    {peers.length > 0 && <section>
      <h3>相关对手</h3>
      <div>{peers.map((peer) => <CompetitorDetail peer={peer} key={String(peer.id)} />)}</div>
    </section>}
    <MetricReferences values={metrics} />
    <FactReferences values={facts} />
  </Card>;
}

export function ChainOverview({ business, editBlock, competitorEditBlock }: {
  business: ResearchBusiness; editBlock?: TableBlock; competitorEditBlock?: TableBlock;
}) {
  const { t, i18n } = useTranslation();
  const scope = { companyId: business.company_id, businessId: business.id };
  const chain = useAnalysisRows('vi_value_chain', scope);
  const competitors = useAnalysisRows('vi_competitor', scope);
  const focus = useOverviewFocus();
  const detailRef = useRef<HTMLDivElement>(null);

  const rows = chain.rows ?? [];
  const otherNodes = rows.filter((row) => !positions.includes(String(row.position)) && !forces.includes(String(row.force)));
  const detail = rows.find(focus.matches) ?? rows.find((row) => row.position === '本公司环节') ?? rows[0];
  const peers = competitors.rows && [...competitors.rows].sort((left, right) =>
    threatRank(right.threat) - threatRank(left.threat)
    || String(left.name ?? '').localeCompare(String(right.name ?? ''), i18n.language),
  );

  const refreshCompetitor = () => {
    competitors.refresh();
    chain.refresh();
  };
  const selectNode = (row: Row, reveal = false) => {
    focus.select(row);
    if (reveal || window.matchMedia?.('(max-width: 900px)').matches) {
      requestAnimationFrame(() => detailRef.current?.scrollIntoView?.({ block: 'start' }));
    }
  };
  const nodeButtons = (nodes: Row[]) => nodes.map((row) => <button type="button" key={String(row.id)}
    aria-pressed={Boolean(detail && sameRecord(row, detail))} onClick={() => selectNode(row)}>
    {String(row.participant)}
  </button>);

  return <div className="research-chain">
    <p className="research-chain-market"><span>竞争市场</span> {business.research_market}</p>
    {chain.error ? <Alert type="error" showIcon message="产业链读取失败" description={failure(chain.error)} />
      : !chain.rows ? <Skeleton active paragraph={{ rows: 5 }} />
      : !detail ? <Empty description="可在「明细（编辑）」添加该业务的产业链与五力记录" />
      : <div className="research-chain-grid">
        <div>
          <section className="research-chain-section" aria-labelledby="research-chain-map">
            <h2 id="research-chain-map">产业链</h2>
            <div className="research-chain-lanes">
              {positions.map((position) => {
                const nodes = rows.filter((row) => row.position === position);
                if (!nodes.length && !shortPosition[position]) return null;
                return <div key={position}>
                  <h3>{shortPosition[position] ?? position}</h3>
                  <div className="research-chain-options">{nodes.length ? nodeButtons(nodes) : <small>待补充</small>}</div>
                </div>;
              })}
            </div>
          </section>
          <section className="research-chain-section" aria-labelledby="research-chain-forces">
            <h2 id="research-chain-forces">五力</h2>
            <div className="research-chain-forces">
              {forces.map((force) => {
                const nodes = rows.filter((row) => row.force === force);
                return <div key={force}>
                  <h3>{force}</h3>
                  <div className="research-chain-options">{nodes.length ? nodeButtons(nodes) : <small>待核验</small>}</div>
                </div>;
              })}
            </div>
          </section>
          {otherNodes.length > 0 && <section className="research-chain-section">
            <h2>{t('researchAnalysis.otherNodes')}</h2>
            <div className="research-chain-options">{nodeButtons(otherNodes)}</div>
          </section>}
        </div>
        <div id="research-chain-node-detail" ref={detailRef}>
          <NodeDetail key={String(detail.id)} node={detail} editBlock={editBlock} refresh={chain.refresh} />
        </div>
      </div>}
    <section className="research-chain-section research-competitor-section" aria-labelledby="research-main-competitors">
      <h2 id="research-main-competitors">{t('researchAnalysis.mainCompetitors')}</h2>
      {competitors.error ? <Alert type="error" showIcon message={t('researchAnalysis.competitorsLoadFailed')} description={failure(competitors.error)} />
        : !peers ? <Skeleton active paragraph={{ rows: 2 }} />
        : peers.length === 0 ? <p className="research-analysis-muted">{t('researchAnalysis.noCompetitors')}</p>
        : <div className="research-competitor-grid">
          {peers.map((peer) => <CompetitorCard key={String(peer.id)} peer={peer} nodes={rows} detail={detail}
            selectNode={selectNode} editBlock={competitorEditBlock} refresh={refreshCompetitor} />)}
        </div>}
    </section>
  </div>;
}
