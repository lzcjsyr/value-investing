import { useTranslation } from '@nocobase/i18n/client';
import { catalog } from './model.js';
import { FactReferences, MetricReferences } from './evidence-references.js';
import {
  AnalysisReferences, DetailHeading, OverviewOptions, OverviewState, QuickEdit, RecordFields, RecordTags,
  present, relationRows, useAnalysisRows, useOverviewFocus, type OverviewProps,
} from './analysis-overview.js';

const verdicts = catalog.vi_moat.fields.verdict.options?.map(({ value }) => value) ?? [];

export function MoatOverview({ companyCode, editBlock }: OverviewProps) {
  const { t } = useTranslation();
  const { rows, error, refresh } = useAnalysisRows('vi_moat', { companyCode });
  const focus = useOverviewFocus();
  const detail = rows?.find(focus.matches) ?? rows?.[0];
  const groups = [...verdicts, t('researchAnalysis.unclassified')];

  return <OverviewState error={error} rows={rows}>
    {rows && detail && <div className="research-chain-grid research-analysis-grid">
      <div className="research-analysis-nav">
        {groups.map((verdict, index) => {
          const groupRows = rows.filter((row) => index < verdicts.length ? row.verdict === verdict : !verdicts.includes(String(row.verdict)));
          return groupRows.length > 0 && <section key={verdict} className="research-chain-section">
            <h2>{verdict}</h2>
            <OverviewOptions rows={groupRows} current={detail} select={focus.select}
              meta={(row) => [row.moat_type, row.strength, row.trend].filter(present).join(' · ')} />
          </section>;
        })}
      </div>
      <article key={String(detail.id)} className="research-analysis-panel">
        <DetailHeading row={detail} edit={<QuickEdit block={editBlock} row={detail} onSaved={refresh} />} />
        <RecordTags row={detail} fields={['verdict', 'moat_type', 'strength', 'trend']} />
        <RecordFields collection="vi_moat" row={detail}
          fields={['mechanism', 'financial_link', 'evidence', 'counter', 'replication', 'threats', 'review_conditions']} />
        <FactReferences values={relationRows(detail.facts)} />
        <MetricReferences values={relationRows(detail.basis_metrics)} />
        <AnalysisReferences title={t('researchAnalysis.relatedJudgments')} destination="假设依据" values={relationRows(detail.judgments)} />
        <section className="research-analysis-field">
          <h3>{t('researchAnalysis.autoCheck')}</h3>
          <p>{String(detail.check_result ?? t('researchAnalysis.unconfigured'))}</p>
          {present(detail.check_metric) && <div className="research-analysis-check">
            <RecordFields collection="vi_moat" row={detail}
              fields={['check_metric', 'check_op', 'check_threshold', 'check_years', 'check_latest_year', 'check_latest_value']} />
          </div>}
        </section>
      </article>
    </div>}
  </OverviewState>;
}
