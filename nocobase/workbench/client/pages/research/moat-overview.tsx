import { useTranslation } from '@nocobase/i18n/client';
import { Select } from 'antd';
import { useEffect } from 'react';
import { useSearchParams } from 'react-router';
import { catalog, type Row } from './model.js';
import { FactReferences, MetricReferences } from './evidence-references.js';
import {
  AnalysisReferences, DetailHeading, OverviewOptions, OverviewState, QuickEdit, RecordFields, RecordTags,
  present, relationRows, useAnalysisRows, useOverviewFocus, type OverviewProps,
} from './analysis-overview.js';

const verdicts = catalog.vi_moat.fields.verdict.options?.map(({ value }) => value) ?? [];

export function MoatOverview({ companyCode, editBlock }: OverviewProps) {
  const { t } = useTranslation();
  const { rows, error, refresh } = useAnalysisRows('vi_moat', { companyCode });
  const { rows: businesses } = useAnalysisRows('vi_business', { companyCode });
  const focus = useOverviewFocus();
  const [params, setParams] = useSearchParams();
  const scope = params.get('moatScope') ?? 'all';
  const options = [
    { value: 'all', label: t('researchAnalysis.allMoatScopes') },
    { value: 'group', label: t('researchAnalysis.groupMoatScope') },
    ...(businesses ?? []).map((business) => ({ value: String(business.id), label: String(business.name) })),
  ];
  const rowScope = (row: Row) => row.business_id == null ? 'group' : String(row.business_id);
  const linked = rows?.find(focus.matches);
  const scopeConflictsWithFocus = Boolean(linked && scope !== 'all' && scope !== rowScope(linked));
  const appliedScope = scopeConflictsWithFocus ? 'all' : scope;
  const scoped = rows?.filter((row) => appliedScope === 'all' || rowScope(row) === appliedScope);
  const detail = linked ?? scoped?.[0];

  useEffect(() => {
    if (!scopeConflictsWithFocus) return;
    setParams((previous) => {
      const next = new URLSearchParams(previous);
      next.delete('moatScope');
      return next;
    }, { replace: true });
  }, [scopeConflictsWithFocus, setParams]);

  const scopeLabel = (row: Row) => row.business_id == null ? t('researchAnalysis.groupMoatScope')
    : String((row.business as Row | undefined)?.name ?? businesses?.find((b) => b.id === row.business_id)?.name ?? '');
  const selectScope = (value: string) => setParams((previous) => {
    const next = new URLSearchParams(previous);
    if (value === 'all') next.delete('moatScope');
    else next.set('moatScope', value);
    next.delete('focus');
    return next;
  }, { replace: true });
  const groups = [...verdicts, t('researchAnalysis.unclassified')];

  return <>
    <div className="research-business-choice">
      <span>{t('researchAnalysis.moatScope')}</span>
      <Select aria-label={t('researchAnalysis.moatScope')} options={options} value={appliedScope} onChange={selectScope} />
    </div>
    <OverviewState error={error} rows={scoped}>
    {scoped && detail && <div className="research-chain-grid research-analysis-grid">
      <div className="research-analysis-nav">
        {groups.map((verdict, index) => {
          const groupRows = scoped.filter((row) => index < verdicts.length ? row.verdict === verdict : !verdicts.includes(String(row.verdict)));
          return groupRows.length > 0 && <section key={verdict} className="research-chain-section">
            <h2>{verdict}</h2>
            <OverviewOptions rows={groupRows} current={detail} select={focus.select}
              meta={(row) => [scopeLabel(row), row.moat_type, row.strength, row.trend].filter(present).join(' · ')} />
          </section>;
        })}
      </div>
      <article key={String(detail.id)} className="research-analysis-panel">
        <DetailHeading row={detail} edit={<QuickEdit block={editBlock} row={detail} onSaved={refresh} />} />
        <RecordTags row={{ ...detail, scope: scopeLabel(detail) }} fields={['scope', 'verdict', 'moat_type', 'strength', 'trend']} />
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
    </OverviewState>
  </>;
}
