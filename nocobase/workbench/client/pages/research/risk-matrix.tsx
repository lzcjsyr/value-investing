import { useApiClient } from '@nocobase/app-client';
import { useTranslation } from '@nocobase/i18n/client';
import { useEffect, useRef, useState } from 'react';
import { list, type Row } from './model.js';
import { FactReferences, MetricReferences } from './evidence-references.js';
import {
  AnalysisReferences, DetailHeading, OverviewOptions, OverviewState, QuickEdit, RecordFields, RecordTags,
  companyFilter, relationRows, useAnalysisRows, useOverviewFocus, type OverviewProps,
} from './analysis-overview.js';

const levels = ['低', '中', '高'];
const score = (row: Row) => (levels.indexOf(String(row.probability)) + 1) * (levels.indexOf(String(row.impact)) + 1);

function RiskCheck({ companyCode, revision }: { companyCode: string; revision: number }) {
  const api = useApiClient();
  const { t } = useTranslation();
  const [state, setState] = useState<{ companyCode: string; row?: Row; failed?: boolean }>();
  useEffect(() => {
    let active = true;
    void list(api, 'vi_check', { filter: { ...companyFilter(companyCode), code: 'C19' }, pageSize: 1 }).then(
      ({ data }) => { if (active) setState({ companyCode, row: data[0] }); },
      () => { if (active) setState({ companyCode, failed: true }); },
    );
    return () => { active = false; };
  }, [api, companyCode, revision]);
  const current = state?.companyCode === companyCode ? state : undefined;
  if (!current) return null;
  return <section className="research-analysis-field">
    <h3>{t('researchAnalysis.riskCheck')}</h3>
    <p>{current.row ? [current.row.result, current.row.detail].filter(Boolean).join(' · ')
      : t(current.failed ? 'researchAnalysis.loadFailed' : 'researchAnalysis.unconfigured')}</p>
  </section>;
}

export function RiskMatrix({ companyCode, editBlock }: OverviewProps) {
  const { t } = useTranslation();
  const { rows, error, revision, refresh } = useAnalysisRows('vi_risk', { companyCode });
  const focus = useOverviewFocus();
  const panelRef = useRef<HTMLElement>(null);
  const select = (row: Row) => {
    focus.select(row);
    if (window.matchMedia?.('(max-width: 600px)').matches) {
      requestAnimationFrame(() => panelRef.current?.scrollIntoView({ block: 'start' }));
    }
  };
  const ordered = rows && [...rows].sort((a, b) => score(b) - score(a));
  const detail = ordered?.find(focus.matches) ?? ordered?.[0];
  const unclassified = ordered?.filter((row) => score(row) === 0);

  return <OverviewState error={error} rows={ordered}>
    {ordered && detail && <div className="research-chain-grid research-analysis-grid">
      <div className="research-analysis-nav">
        <section className="research-chain-section">
          <h2>{t('researchAnalysis.riskMatrix')}</h2>
          <table className="research-risk-grid">
            <thead><tr>
              <th>{t('researchAnalysis.riskAxes')}</th>
              {levels.map((level) => <th scope="col" key={level}>{level}</th>)}
            </tr></thead>
            <tbody>{[...levels].reverse().map((probability) => <tr key={probability}>
              <th scope="row">{probability}</th>
              {levels.map((impact) => {
                const cell = ordered.filter((row) => row.probability === probability && row.impact === impact);
                const cellScore = (levels.indexOf(probability) + 1) * (levels.indexOf(impact) + 1);
                return <td key={impact} data-severity={cellScore >= 6 ? 'high' : cellScore >= 3 ? 'medium' : 'low'}>
                  <OverviewOptions rows={cell} current={detail} select={select} />
                </td>;
              })}
            </tr>)}</tbody>
          </table>
        </section>
        {!!unclassified?.length && <section className="research-chain-section">
          <h2>{t('researchAnalysis.unclassified')}</h2>
          <OverviewOptions rows={unclassified} current={detail} select={select} />
        </section>}
      </div>
      <article key={String(detail.id)} ref={panelRef} className="research-analysis-panel">
        <DetailHeading row={detail} edit={<QuickEdit block={editBlock} row={detail} onSaved={refresh} />} />
        <RecordTags row={detail} fields={['level', 'category', 'status', 'horizon', 'trend']} />
        <div className="research-analysis-check">
          <RecordFields collection="vi_risk" row={detail} fields={['probability', 'impact']} />
        </div>
        <RecordFields collection="vi_risk" row={detail}
          fields={['mechanism', 'impact_estimate', 'mitigants', 'treatment', 'early_warning', 'response']} />
        <FactReferences values={relationRows(detail.facts)} />
        <MetricReferences values={relationRows(detail.metrics)} title={t('researchAnalysis.warningMetrics')} />
        <AnalysisReferences title={t('researchAnalysis.relatedJudgments')} destination="假设依据" values={relationRows(detail.judgments)} />
        <RiskCheck companyCode={companyCode} revision={revision} />
      </article>
    </div>}
  </OverviewState>;
}
