import { useTranslation } from '@nocobase/i18n/client';
import { Empty, Select, Tag } from 'antd';
import { Link, useLocation } from 'react-router';
import { useState } from 'react';
import { catalog, type Row } from './model.js';
import { valuationLink, type ValuationPageTitle } from './reference-links.js';
import { FactReferences, MetricReferences } from './evidence-references.js';
import {
  AnalysisReferences, DetailHeading, OverviewOptions, OverviewState, QuickEdit, RecordFields, RecordTags,
  analysisPercent, present, relationRows, useAnalysisRows, useOverviewFocus, type OverviewProps,
} from './analysis-overview.js';

const statusOptions = catalog.vi_judgment.fields.status.options ?? [];

const valuationLabels = {
  '① 资产价值': 'researchAnalysis.assetValue',
  '② 盈利能力': 'researchAnalysis.earningPower',
  '③ 增长价值': 'researchAnalysis.growthValue',
  '④ 独立资产': 'researchAnalysis.independentAssets',
} as const satisfies Record<ValuationPageTitle, string>;

function assetValuationPage(category: unknown): ValuationPageTitle | undefined {
  // The valuation tabs scope asset rows by category, regardless of role.
  if (!present(category)) return undefined;
  return category === '经营资产' || category === '经营负债' ? '① 资产价值' : '④ 独立资产';
}

function ValuationUsage({ judgment }: { judgment: Row }) {
  const { t, i18n } = useTranslation();
  const { pathname } = useLocation();
  const pageId = pathname.split('/').filter(Boolean).at(-1) ?? '';
  const entries: { key: string; destination?: ValuationPageTitle; summary: string }[] = [
    ...relationRows(judgment.bs_items).map((row) => ({
      key: `bs:${row.id}`,
      destination: assetValuationPage(row.category),
      summary: String([row.name, row.line_item].find(present) ?? t('researchAnalysis.valuationItem', { id: row.id })),
    })),
    ...relationRows(judgment.epvs).map((row) => ({
      key: `epv:${row.id}`,
      destination: '② 盈利能力' as const,
      summary: [row.section, row.name].filter(present).join(' · ') || t('researchAnalysis.valuationItem', { id: row.id }),
    })),
    ...relationRows(judgment.growths).map((row) => {
      const growth = analysisPercent(row.growth, i18n.language);
      const ronic = analysisPercent(row.ronic, i18n.language);
      const advantage = row.adv_years === null ? t('researchAnalysis.perpetualAdvantage')
        : present(row.adv_years) ? t('researchAnalysis.advantageYearsSummary', { years: row.adv_years }) : '';
      return {
        key: `growth:${row.id}`,
        destination: '③ 增长价值' as const,
        summary: [
          growth && t('researchAnalysis.growthRateSummary', { value: growth }),
          ronic && t('researchAnalysis.ronicSummary', { value: ronic }),
          advantage,
        ].filter(Boolean).join(' · ') || String(row.note || t('researchAnalysis.valuationItem', { id: row.id })),
      };
    }),
  ];

  if (!entries.length && judgment.status !== '已采纳') return null;
  return <section className="research-analysis-field" aria-label={t('researchAnalysis.valuationUsage')}>
    <h3>{t('researchAnalysis.valuationUsage')}</h3>
    {entries.length > 0 ? <ul className="research-valuation-references">
      {entries.map(({ key, destination, summary }) => {
        const href = destination && valuationLink(pageId, destination);
        return <li key={key}>
          <Tag>{t(destination ? valuationLabels[destination] : 'researchAnalysis.unclassifiedAsset')}</Tag>
          {href ? <Link to={href} className="research-ref-link">{summary}</Link> : <span>{summary}</span>}
        </li>;
      })}
    </ul> : <p className="research-analysis-muted">{t('researchAnalysis.adoptedWithoutValuation')}</p>}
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

  return <OverviewState error={error} rows={rows}>
    <div className="research-chain-grid research-analysis-grid">
      <section className="research-chain-section research-analysis-nav">
        <div className="research-analysis-detail-heading">
          <h2>{t('researchAnalysis.judgments')}</h2>
          <Select aria-label={t('researchAnalysis.judgmentStatus')} value={appliedStatus}
            options={[{ value: '', label: t('researchAnalysis.allStatuses') }, ...statusOptions]}
            onChange={(value) => { setStatus(value); focus.select(); }} />
        </div>
        {visible?.length ? <OverviewOptions rows={visible} current={detail} select={focus.select}
          meta={(row) => String(row.status ?? '')} /> : <Empty description={t('researchAnalysis.emptyStatus')} />}
      </section>
      {detail && <article key={String(detail.id)} className="research-analysis-panel">
        <DetailHeading row={detail} edit={<QuickEdit block={editBlock} row={detail} onSaved={refresh} />} />
        <RecordTags row={detail} fields={['status']} />
        <RecordFields collection="vi_judgment" row={detail} fields={['fact_layer']} />
        <FactReferences values={relationRows(detail.qual_basis)} />
        <MetricReferences values={relationRows(detail.quant_basis)} />
        <AnalysisReferences title={t('researchAnalysis.basisMoats')} destination="竞争壁垒" values={relationRows(detail.moats)} />
        <RecordFields collection="vi_judgment" row={detail}
          fields={['judgment', 'parameter', 'transmission', 'change_threshold', 'no_change_condition', 'counter_evidence']} />
        <MetricReferences values={relationRows(detail.metrics)} title={t('researchAnalysis.trackingMetrics')} />
        <AnalysisReferences title={t('researchAnalysis.relatedRisks')} destination="风险分析" values={relationRows(detail.risks)} />
        <ValuationUsage judgment={detail} />
      </article>}
    </div>
  </OverviewState>;
}
