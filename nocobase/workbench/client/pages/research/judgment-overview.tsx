import { useTranslation } from '@nocobase/i18n/client';
import { Empty, Select } from 'antd';
import {
  AlertTriangle, FileText, Layers, Scale, ShieldAlert, SlidersHorizontal, Target, TrendingUp,
} from 'lucide-react';
import { Link, useLocation } from 'react-router';
import { useState } from 'react';
import { catalog, type Row } from './model.js';
import { valuationLink, type ValuationPageTitle } from './reference-links.js';
import { FactReferences, MetricReferences } from './evidence-references.js';
import { RichAnalysisText } from './rich-analysis-text.js';
import {
  AnalysisReferences, OverviewState, QuickEdit, analysisPercent, present, relationRows,
  useAnalysisRows, useOverviewFocus, type OverviewProps,
} from './analysis-overview.js';

const statusOptions = catalog.vi_judgment.fields.status.options ?? [];

const valuationLabels = {
  '① 资产价值': 'researchAnalysis.assetValue',
  '② 盈利能力': 'researchAnalysis.earningPower',
  '③ 增长价值': 'researchAnalysis.growthValue',
  '④ 独立资产': 'researchAnalysis.independentAssets',
} as const satisfies Record<ValuationPageTitle, string>;

type StatusTone = 'strong' | 'narrow' | 'pending' | 'pseudo' | 'neutral';

const str = (value: unknown) => typeof value === 'string' ? value.trim() : typeof value === 'number' ? String(value) : '';

function statusTone(status: string): StatusTone {
  if (status === '已采纳') return 'strong';
  if (status === '已形成建议') return 'narrow';
  if (status === '研究规则') return 'pending';
  if (status === '已否决') return 'pseudo';
  return 'neutral';
}

function statusPillTone(status: string): 'positive' | 'info' | 'neutral' | 'negative' {
  if (status === '已采纳') return 'positive';
  if (status === '已形成建议') return 'info';
  if (status === '已否决') return 'negative';
  return 'neutral';
}

function keyedParagraphs(text: string): Array<{ key: string; text: string }> {
  const seen = new Map<string, number>();
  return text.split(/\n{2,}/).map((part) => part.trim()).filter(Boolean).map((item) => {
    const count = (seen.get(item) ?? 0) + 1;
    seen.set(item, count);
    return { key: `${count}:${item.slice(0, 40)}`, text: item };
  });
}

function assetValuationPage(category: unknown): ValuationPageTitle | undefined {
  // The valuation tabs scope asset rows by category, regardless of role.
  if (!present(category)) return undefined;
  return category === '经营资产' || category === '经营负债' ? '① 资产价值' : '④ 独立资产';
}

function valuationEntries(judgment: Row, t: ReturnType<typeof useTranslation>['t'], language: string) {
  return [
    ...relationRows(judgment.bs_items).map((row) => ({
      key: `bs:${str(row.id)}`,
      destination: assetValuationPage(row.category),
      summary: str(row.name) || str(row.line_item) || t('researchAnalysis.valuationItem', { id: str(row.id) }),
    })),
    ...relationRows(judgment.epvs).map((row) => ({
      key: `epv:${str(row.id)}`,
      destination: '② 盈利能力' as const,
      summary: [str(row.section), str(row.name)].filter(Boolean).join(' · ') || t('researchAnalysis.valuationItem', { id: str(row.id) }),
    })),
    ...relationRows(judgment.growths).map((row) => {
      const growth = analysisPercent(row.growth, language);
      const ronic = analysisPercent(row.ronic, language);
      const advantage = row.adv_years === null ? t('researchAnalysis.perpetualAdvantage')
        : present(row.adv_years) ? t('researchAnalysis.advantageYearsSummary', { years: str(row.adv_years) }) : '';
      return {
        key: `growth:${str(row.id)}`,
        destination: '③ 增长价值' as const,
        summary: [
          growth && t('researchAnalysis.growthRateSummary', { value: growth }),
          ronic && t('researchAnalysis.ronicSummary', { value: ronic }),
          advantage,
        ].filter(Boolean).join(' · ') || str(row.note) || t('researchAnalysis.valuationItem', { id: str(row.id) }),
      };
    }),
  ];
}

function valuationLayersOf(judgment: Row): ValuationPageTitle[] {
  const seen = new Set<ValuationPageTitle>();
  for (const row of relationRows(judgment.bs_items)) {
    const dest = assetValuationPage(row.category);
    if (dest) seen.add(dest);
  }
  if (relationRows(judgment.epvs).length > 0) seen.add('② 盈利能力');
  if (relationRows(judgment.growths).length > 0) seen.add('③ 增长价值');
  return [...seen];
}

function isAdoptedUnlinked(row: Row): boolean {
  return row.status === '已采纳'
    && relationRows(row.bs_items).length + relationRows(row.epvs).length + relationRows(row.growths).length === 0;
}

function ValuationUsage({ judgment }: { judgment: Row }) {
  const { t, i18n } = useTranslation();
  const { pathname } = useLocation();
  const pageId = pathname.split('/').filter(Boolean).at(-1) ?? '';
  const entries = valuationEntries(judgment, t, i18n.language);

  if (!entries.length && judgment.status !== '已采纳') return null;
  return <section className='research-judgment-usage' data-empty={entries.length === 0 ? 'true' : undefined}
    aria-label={t('researchAnalysis.valuationUsage')}>
    <div className='research-judgment-usage-head'>
      {entries.length > 0 ? <Layers size={14} aria-hidden='true' /> : <AlertTriangle size={14} aria-hidden='true' />}
      <h3>{t('researchAnalysis.valuationUsage')}</h3>
    </div>
    {entries.length > 0 ? <ul className='research-valuation-references research-judgment-usage-list'>
      {entries.map(({ key, destination, summary }) => {
        const href = destination && valuationLink(pageId, destination);
        return <li key={key} className='research-judgment-usage-chip'>
          <span className='research-judgment-layer-tag'>
            {t(destination ? valuationLabels[destination] : 'researchAnalysis.unclassifiedAsset')}
          </span>
          {href ? <Link to={href} className='research-ref-link'>{summary}</Link> : <span>{summary}</span>}
        </li>;
      })}
    </ul> : <p className='research-judgment-usage-warn'>{t('researchAnalysis.adoptedWithoutValuation')}</p>}
  </section>;
}

export function JudgmentOverview({ companyCode, editBlock }: OverviewProps) {
  const { t } = useTranslation();
  const { rows, error, refresh } = useAnalysisRows('vi_judgment', { companyCode });
  const [status, setStatus] = useState('');
  const focus = useOverviewFocus();
  const linked = rows?.find(focus.matches);
  const appliedStatus = linked && linked.status !== status ? '' : status;
  const visible = rows?.filter((row) => !appliedStatus || row.status === appliedStatus);
  const detail = linked ?? visible?.[0];

  const unlinkedAdoptedCount = rows?.filter(isAdoptedUnlinked).length ?? 0;

  const detailStatus = detail ? str(detail.status) : '';
  const detailTone = statusTone(detailStatus);
  const detailFacts = detail ? relationRows(detail.qual_basis) : [];
  const detailMetrics = detail ? relationRows(detail.quant_basis) : [];
  const detailMoats = detail ? relationRows(detail.moats) : [];
  const detailRisks = detail ? relationRows(detail.risks) : [];
  const detailTracking = detail ? relationRows(detail.metrics) : [];
  const hasGuardrails = Boolean(
    detail && (present(detail.change_threshold) || present(detail.no_change_condition) || detailTracking.length > 0),
  );
  const hasCounterOrRisks = Boolean(detail && (present(detail.counter_evidence) || detailRisks.length > 0));
  const hasBasisLinks = detailMoats.length > 0 || detailFacts.length > 0 || detailMetrics.length > 0;

  return <>
    <div className='research-insight-toolbar'>
      <div className='research-business-choice'>
        <span>{t('researchAnalysis.judgmentStatus')}</span>
        <Select aria-label={t('researchAnalysis.judgmentStatus')} value={appliedStatus}
          options={[{ value: '', label: t('researchAnalysis.allStatuses') }, ...statusOptions]}
          onChange={(value) => { setStatus(value); focus.select(); }} />
      </div>
      {!!rows?.length && <div className='research-insight-summary' aria-label={t('researchAnalysis.judgmentSummaryLabel')}>
        {statusOptions.map(({ value, label }) => {
          const val = String(value);
          const count = rows.filter((row) => row.status === val).length;
          const active = appliedStatus === val;
          return <button type='button' key={val}
            className='research-insight-stat research-insight-stat-btn'
            data-tone={statusTone(val)}
            data-zero={count === 0 ? 'true' : undefined}
            aria-pressed={active}
            onClick={() => { setStatus(active ? '' : val); focus.select(); }}>
            <span className='research-insight-dot' aria-hidden='true' />
            <span>{label}</span>
            <strong>{count}</strong>
          </button>;
        })}
        {unlinkedAdoptedCount > 0 && <span className='research-insight-stat research-insight-alert' data-tone='negative'>
          <strong>{t('researchAnalysis.judgmentUnlinkedAdopted', { count: unlinkedAdoptedCount })}</strong>
        </span>}
      </div>}
    </div>
    <OverviewState error={error} rows={rows}>
      <div className='research-chain-grid research-analysis-grid research-insight-grid'>
        <div className='research-analysis-nav'>
          <section className='research-chain-section research-moat-group' data-tone='neutral'>
            <div className='research-moat-group-head'>
              <h2>{t('researchAnalysis.judgments')}</h2>
              <span className='research-canvas-count'>{visible?.length ?? 0}</span>
            </div>
            {visible?.length ? <div className='research-moat-list'>
              {visible.map((row) => {
                const code = str(row.code);
                const title = str(row.title);
                const rowStatus = str(row.status);
                const tone = statusTone(rowStatus);
                const layers = valuationLayersOf(row);
                const unlinked = isAdoptedUnlinked(row);
                const evidenceCount = relationRows(row.qual_basis).length + relationRows(row.quant_basis).length;
                return <button type='button' key={str(row.id)} className='research-moat-item' data-tone={tone}
                  aria-pressed={detail?.id === row.id}
                  aria-label={[code, title, rowStatus].filter(Boolean).join(' · ')}
                  onClick={() => focus.select(row)}>
                  <div className='research-moat-item-top'>
                    {code && <span className='research-ref-code'>{code}</span>}
                    {rowStatus && <span className='research-status-pill' data-tone={statusPillTone(rowStatus)}>{rowStatus}</span>}
                    {unlinked && <span className='research-unpriced-dot' title={t('researchAnalysis.adoptedWithoutValuation')} aria-hidden='true' />}
                  </div>
                  <span className='research-moat-item-title'>{title}</span>
                  <div className='research-moat-item-foot'>
                    <span className='research-judgment-nav-layers'>
                      {layers.length > 0 ? layers.join(' · ') : (unlinked ? t('researchAnalysis.judgmentNoValuationYet') : str(row.parameter))}
                    </span>
                    <span className='research-moat-item-count'>{t('researchAnalysis.judgmentEvidenceCount', { count: evidenceCount })}</span>
                  </div>
                </button>;
              })}
            </div> : <Empty description={t('researchAnalysis.emptyStatus')} />}
          </section>
        </div>

        {detail && <article key={str(detail.id)} className='research-analysis-panel research-insight-panel' data-tone={detailTone}>
          <header className='research-insight-hero' data-tone={detailTone}>
            <div className='research-insight-hero-top'>
              <div className='research-insight-badges'>
                {present(detail.code) && <span className='research-insight-code'>{str(detail.code)}</span>}
                {detailStatus && <span className='research-verdict-badge' data-tone={detailTone}>{detailStatus}</span>}
              </div>
              <QuickEdit block={editBlock} row={detail} onSaved={refresh} />
            </div>
            <h2>{str(detail.title)}</h2>
            {present(detail.parameter) && <div className='research-judgment-param-bar'>
              <span className='research-judgment-param-label'>
                <SlidersHorizontal size={13} aria-hidden='true' />
                {catalog.vi_judgment.fields.parameter.title}
              </span>
              <strong className='research-judgment-param-value'>
                <RichAnalysisText text={str(detail.parameter)} facts={detailFacts} />
              </strong>
            </div>}
            <ValuationUsage judgment={detail} />
          </header>

          {present(detail.judgment) && <section className='research-callout-card' data-variant='thesis'>
            <div className='research-callout-head'>
              <Target size={15} aria-hidden='true' />
              <h3>{catalog.vi_judgment.fields.judgment.title}</h3>
            </div>
            <div className='research-callout-body research-judgment-lead'>
              {keyedParagraphs(str(detail.judgment)).map((para) => (
                <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
              ))}
            </div>
          </section>}

          {present(detail.transmission) && <section className='research-callout-card' data-variant='financial'>
            <div className='research-callout-head'>
              <TrendingUp size={15} aria-hidden='true' />
              <h3>{catalog.vi_judgment.fields.transmission.title}</h3>
            </div>
            <div className='research-callout-body'>
              {keyedParagraphs(str(detail.transmission)).map((para) => (
                <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
              ))}
            </div>
          </section>}

          {hasGuardrails && <section className='research-callout-card' data-variant='warning'>
            <div className='research-callout-head'>
              <Scale size={15} aria-hidden='true' />
              <h3>{t('researchAnalysis.judgmentGuardrails')}</h3>
            </div>
            {(present(detail.change_threshold) || present(detail.no_change_condition)) && (
              <div className='research-monitoring-split research-judgment-guardrails'>
                {present(detail.change_threshold) && <div className='research-monitoring-box' data-kind='signal'>
                  <div className='research-monitoring-box-label'>{catalog.vi_judgment.fields.change_threshold.title}</div>
                  <div className='research-callout-body'>
                    {keyedParagraphs(str(detail.change_threshold)).map((para) => (
                      <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
                    ))}
                  </div>
                </div>}
                {present(detail.no_change_condition) && <div className='research-monitoring-box' data-kind='response'>
                  <div className='research-monitoring-box-label'>{catalog.vi_judgment.fields.no_change_condition.title}</div>
                  <div className='research-callout-body'>
                    {keyedParagraphs(str(detail.no_change_condition)).map((para) => (
                      <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
                    ))}
                  </div>
                </div>}
              </div>
            )}
            {detailTracking.length > 0 && <div className='research-callout-metrics'>
              <MetricReferences values={detailTracking} title={t('researchAnalysis.trackingMetrics')} />
            </div>}
          </section>}

          {hasCounterOrRisks && <section className='research-callout-card' data-variant='counter'>
            <div className='research-callout-head'>
              <ShieldAlert size={15} aria-hidden='true' />
              <h3>{catalog.vi_judgment.fields.counter_evidence.title}</h3>
            </div>
            {present(detail.counter_evidence) && <div className='research-callout-body'>
              {keyedParagraphs(str(detail.counter_evidence)).map((para) => (
                <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
              ))}
            </div>}
            {detailRisks.length > 0 && <div className='research-callout-metrics'>
              <AnalysisReferences title={t('researchAnalysis.relatedRisks')} destination='风险分析' values={detailRisks} />
            </div>}
          </section>}

          {present(detail.fact_layer) && <section className='research-callout-card' data-variant='fact'>
            <div className='research-callout-head'>
              <FileText size={15} aria-hidden='true' />
              <h3>{catalog.vi_judgment.fields.fact_layer.title}</h3>
            </div>
            <div className='research-callout-body'>
              {keyedParagraphs(str(detail.fact_layer)).map((para) => (
                <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
              ))}
            </div>
          </section>}

          {hasBasisLinks && <div className='research-insight-evidence'>
            <AnalysisReferences title={t('researchAnalysis.basisMoats')} destination='竞争壁垒' values={detailMoats} />
            <FactReferences values={detailFacts} />
            <MetricReferences values={detailMetrics} />
          </div>}
        </article>}
      </div>
    </OverviewState>
  </>;
}
