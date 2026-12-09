import { useApiClient } from '@nocobase/app-client';
import { useTranslation } from '@nocobase/i18n/client';
import { AlertTriangle, BellRing, CheckCircle2, Clock, Info, Shield, ShieldAlert } from 'lucide-react';
import { useEffect, useRef, useState } from 'react';
import { catalog, list, type Row } from './model.js';
import { FactReferences, MetricReferences } from './evidence-references.js';
import { RichAnalysisText } from './rich-analysis-text.js';
import {
  AnalysisReferences, OverviewOptions, OverviewState, QuickEdit, companyFilter, present, relationRows,
  useAnalysisRows, useOverviewFocus, type OverviewProps,
} from './analysis-overview.js';

const levels = ['低', '中', '高'];
const score = (row: Row) => (levels.indexOf(str(row.probability)) + 1) * (levels.indexOf(str(row.impact)) + 1);
const str = (value: unknown) => typeof value === 'string' ? value.trim() : typeof value === 'number' ? String(value) : '';

type SeverityTone = 'high' | 'medium' | 'low' | 'neutral';

function riskLevel(row: Row): string {
  if (present(row.level)) return str(row.level);
  const s = score(row);
  if (s >= 6) return '重大';
  if (s >= 3) return '重要';
  if (s >= 1) return '一般';
  return '';
}

function severityTone(level: string): SeverityTone {
  if (level === '重大' || level === '高') return 'high';
  if (level === '重要' || level === '中') return 'medium';
  if (level === '一般' || level === '低') return 'low';
  return 'neutral';
}

function riskTrendMeta(trend: string): { label: string; tone: 'negative' | 'neutral' | 'positive' } | null {
  if (trend === '上升') return { label: '↑ 上升', tone: 'negative' };
  if (trend === '稳定') return { label: '→ 稳定', tone: 'neutral' };
  if (trend === '下降') return { label: '↓ 下降', tone: 'positive' };
  return trend ? { label: trend, tone: 'neutral' } : null;
}

function statusTone(status: string): 'negative' | 'info' | 'positive' | 'neutral' {
  if (status === '已发生' || status === '已部分发生') return 'negative';
  if (status === '监控中') return 'info';
  if (status === '已缓解' || status === '已解除') return 'positive';
  return 'neutral';
}

function treatmentTone(treatment: string): 'priced' | 'layer' | 'unpriced' | 'missing' {
  if (treatment === '已计入估值输入') return 'priced';
  if (treatment === '体现在主估值层或门槛') return 'layer';
  if (treatment === '未计入估值') return 'unpriced';
  return 'missing';
}

function isUnpricedMajor(row: Row): boolean {
  const lvl = riskLevel(row);
  const treat = str(row.treatment);
  return lvl === '重大' && (!treat || treat === '未计入估值');
}

type KeyedText = { key: string; text: string };

function splitParagraphs(text: string): KeyedText[] {
  const seen = new Map<string, number>();
  return text.split(/\n{2,}/).map((part) => part.trim()).filter(Boolean).map((item) => {
    const count = (seen.get(item) ?? 0) + 1;
    seen.set(item, count);
    return { key: `${count}:${item.slice(0, 40)}`, text: item };
  });
}

function parseRiskAnalysis(text: string): { body: KeyedText[]; horizon: string } {
  let horizon = '';
  const cleaned = text.replace(/\[时间窗口：([^\]]+)\]/g, (_, value: string) => {
    horizon = value.trim();
    return '';
  });
  return { body: splitParagraphs(cleaned), horizon };
}

function parseRiskMonitoring(text: string): { signals: KeyedText[]; response: KeyedText[]; plain: KeyedText[] } {
  const signalIdx = text.indexOf('【预警信号】');
  const responseIdx = text.indexOf('【触发后应对】');
  if (signalIdx === -1 && responseIdx === -1) {
    return { signals: [], response: [], plain: splitParagraphs(text) };
  }
  let signalPart = '';
  let responsePart = '';
  if (signalIdx !== -1 && responseIdx !== -1) {
    if (signalIdx < responseIdx) {
      signalPart = text.slice(signalIdx + '【预警信号】'.length, responseIdx);
      responsePart = text.slice(responseIdx + '【触发后应对】'.length);
    } else {
      responsePart = text.slice(responseIdx + '【触发后应对】'.length, signalIdx);
      signalPart = text.slice(signalIdx + '【预警信号】'.length);
    }
  } else if (signalIdx !== -1) {
    signalPart = text.slice(signalIdx + '【预警信号】'.length);
  } else {
    responsePart = text.slice(responseIdx + '【触发后应对】'.length);
  }
  return {
    signals: splitParagraphs(signalPart),
    response: splitParagraphs(responsePart),
    plain: [],
  };
}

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
  const result = str(current.row?.result);
  const tone = current.failed || result === '阻断' ? 'danger' : result === '通过' ? 'pass' : 'warn';
  const Icon = tone === 'pass' ? CheckCircle2 : tone === 'danger' ? ShieldAlert : Info;
  return <section className='research-check-banner' data-tone={tone}>
    <div className='research-check-banner-head'>
      <Icon size={15} aria-hidden='true' />
      <h3>{t('researchAnalysis.riskCheck')}</h3>
      {result && <span className='research-check-badge' data-tone={tone}>{result}</span>}
    </div>
    <p>{current.row ? [current.row.result, current.row.detail].filter(Boolean).join(' · ')
      : t(current.failed ? 'researchAnalysis.loadFailed' : 'researchAnalysis.unconfigured')}</p>
  </section>;
}

export function RiskMatrix({ companyCode, editBlock }: OverviewProps) {
  const { t } = useTranslation();
  const { rows, error, revision, refresh } = useAnalysisRows('vi_risk', { companyCode });
  const { rows: businesses } = useAnalysisRows('vi_business', { companyCode });
  const focus = useOverviewFocus();
  const panelRef = useRef<HTMLElement>(null);
  const scopeLabel = (row: Row) => {
    if (row.business_id == null) return t('researchAnalysis.groupRiskScope');
    const related = (row.business as Row | undefined)?.name;
    const matched = businesses?.find((b) => b.id === row.business_id)?.name;
    return str(related ?? matched);
  };
  const select = (row: Row) => {
    focus.select(row);
    if (window.matchMedia?.('(max-width: 600px)').matches) {
      requestAnimationFrame(() => panelRef.current?.scrollIntoView({ block: 'start' }));
    }
  };
  const ordered = rows && [...rows].sort((a, b) => score(b) - score(a));
  const detail = ordered?.find(focus.matches) ?? ordered?.[0];
  const unclassified = ordered?.filter((row) => score(row) === 0);

  const majorCount = ordered?.filter((row) => riskLevel(row) === '重大').length ?? 0;
  const importantCount = ordered?.filter((row) => riskLevel(row) === '重要').length ?? 0;
  const normalCount = ordered?.filter((row) => riskLevel(row) === '一般').length ?? 0;
  const unpricedMajorCount = ordered?.filter(isUnpricedMajor).length ?? 0;
  const risingCount = ordered?.filter((row) => row.trend === '上升').length ?? 0;

  const detailLevel = detail ? riskLevel(detail) : '';
  const detailTone = severityTone(detailLevel);
  const detailTrend = detail ? riskTrendMeta(str(detail.trend)) : null;
  const detailStatus = detail ? str(detail.status) : '';
  const detailTreatment = detail ? str(detail.treatment) : '';
  const detailFacts = detail ? relationRows(detail.qual_basis) : [];
  const detailMetrics = detail ? relationRows(detail.quant_basis) : [];
  const detailWarnings = detail ? relationRows(detail.metrics) : [];
  const detailJudgments = detail ? relationRows(detail.judgments) : [];
  const parsedAnalysis = detail && present(detail.analysis) ? parseRiskAnalysis(str(detail.analysis)) : null;
  const parsedMonitoring = detail && present(detail.monitoring) ? parseRiskMonitoring(str(detail.monitoring)) : null;

  return <OverviewState error={error} rows={ordered}>
    {ordered && detail && <div className='research-risk-layout'>
      <div className='research-insight-toolbar'>
        <div className='research-insight-summary' aria-label='风险分布统计'>
          <span className='research-insight-stat' data-tone='high' data-zero={majorCount === 0 ? 'true' : undefined}>
            <span className='research-insight-dot' aria-hidden='true' />
            <span>{t('researchAnalysis.riskMajor')}</span>
            <strong>{majorCount}</strong>
          </span>
          <span className='research-insight-stat' data-tone='medium' data-zero={importantCount === 0 ? 'true' : undefined}>
            <span className='research-insight-dot' aria-hidden='true' />
            <span>{t('researchAnalysis.riskImportant')}</span>
            <strong>{importantCount}</strong>
          </span>
          <span className='research-insight-stat' data-tone='low' data-zero={normalCount === 0 ? 'true' : undefined}>
            <span className='research-insight-dot' aria-hidden='true' />
            <span>{t('researchAnalysis.riskNormal')}</span>
            <strong>{normalCount}</strong>
          </span>
          {majorCount > 0 && (unpricedMajorCount > 0
            ? <span className='research-insight-stat research-insight-alert' data-tone='negative'>
                <span>{t('researchAnalysis.riskUnpricedMajor')}</span>
                <strong>{unpricedMajorCount}</strong>
              </span>
            : <span className='research-insight-stat' data-tone='strong'>
                <span>{t('researchAnalysis.riskAllMajorPriced')}</span>
              </span>)}
          {risingCount > 0 && <span className='research-insight-stat' data-tone='negative'>
            <strong>{t('researchAnalysis.riskRisingCount', { count: risingCount })}</strong>
          </span>}
        </div>
      </div>

      <RiskCheck companyCode={companyCode} revision={revision} />

      <div className='research-chain-grid research-analysis-grid research-insight-grid'>
        <div className='research-analysis-nav'>
          <section className='research-chain-section research-risk-matrix-card'>
            <div className='research-risk-matrix-head'>
              <h2>{t('researchAnalysis.riskMatrix')}</h2>
              <span className='research-risk-legend'>
                <span className='research-unpriced-dot' aria-hidden='true' />
                {t('researchAnalysis.riskMatrixLegendUnpriced')}
              </span>
            </div>
            <table className='research-risk-grid'>
              <thead><tr>
                <th>{t('researchAnalysis.riskAxes')}</th>
                {levels.map((level) => <th scope='col' key={level}>{level}</th>)}
              </tr></thead>
              <tbody>{[...levels].reverse().map((probability) => <tr key={probability}>
                <th scope='row'>{probability}</th>
                {levels.map((impact) => {
                  const cell = ordered.filter((row) => row.probability === probability && row.impact === impact);
                  const cellScore = (levels.indexOf(probability) + 1) * (levels.indexOf(impact) + 1);
                  const severity = cellScore >= 6 ? 'high' : cellScore >= 3 ? 'medium' : 'low';
                  const heat = cellScore === 9 ? 'critical' : severity;
                  return <td key={impact} data-severity={severity} data-heat={heat}>
                    <div className='research-analysis-options research-chain-options research-risk-cell-list'>
                      {cell.map((row) => {
                        const code = str(row.code);
                        const title = str(row.title);
                        const unpriced = isUnpricedMajor(row);
                        return <button type='button' key={str(row.id)}
                          aria-pressed={detail.id === row.id}
                          aria-label={[code, title].filter(Boolean).join(' · ')}
                          title={title} onClick={() => select(row)}>
                          <div className='research-risk-chip-top'>
                            {code && <small className='research-analysis-option-code'>{code}</small>}
                            {unpriced && <span className='research-unpriced-dot' title={t('researchAnalysis.riskUnpricedMajor')} aria-hidden='true' />}
                          </div>
                          <span className='research-analysis-option-title'>{title}</span>
                        </button>;
                      })}
                    </div>
                  </td>;
                })}
              </tr>)}</tbody>
            </table>
          </section>
          {!!unclassified?.length && <section className='research-chain-section'>
            <h2>{t('researchAnalysis.unclassified')}</h2>
            <OverviewOptions rows={unclassified} current={detail} select={select} />
          </section>}
        </div>

        <article key={str(detail.id)} ref={panelRef} className='research-analysis-panel research-insight-panel' data-tone={detailTone}>
          <header className='research-insight-hero' data-tone={detailTone}>
            <div className='research-insight-hero-top'>
              <div className='research-insight-badges'>
                {present(detail.code) && <span className='research-insight-code'>{str(detail.code)}</span>}
                {detailLevel && <span className='research-verdict-badge' data-tone={detailTone}>{detailLevel}</span>}
                {detailStatus && <span className='research-status-pill' data-tone={statusTone(detailStatus)}>{detailStatus}</span>}
                {detailTrend && <span className='research-trend-pill' data-tone={detailTrend.tone}>{detailTrend.label}</span>}
              </div>
              <QuickEdit block={editBlock} row={detail} onSaved={refresh} />
            </div>
            <h2>{str(detail.title)}</h2>
            <div className='research-insight-meta-row'>
              <span className='research-meta-chip'>{scopeLabel(detail)}</span>
              {present(detail.category) && <span className='research-meta-chip'>{str(detail.category)}</span>}
            </div>
          </header>

          <div className='research-risk-gauges'>
            <div className='research-risk-gauge' data-tone={severityTone(str(detail.probability))}>
              <span className='research-risk-gauge-label'>{catalog.vi_risk.fields.probability.title}</span>
              <strong className='research-risk-gauge-value'>{present(detail.probability) ? str(detail.probability) : '—'}</strong>
            </div>
            <div className='research-risk-gauge' data-tone={severityTone(str(detail.impact))}>
              <span className='research-risk-gauge-label'>{catalog.vi_risk.fields.impact.title}</span>
              <strong className='research-risk-gauge-value'>{present(detail.impact) ? str(detail.impact) : '—'}</strong>
            </div>
            <div className='research-risk-gauge research-risk-gauge-wide' data-treatment={treatmentTone(detailTreatment)}>
              <span className='research-risk-gauge-label'>{catalog.vi_risk.fields.treatment.title}</span>
              <strong className='research-risk-gauge-value'>{detailTreatment || t('researchAnalysis.riskTreatmentEmpty')}</strong>
            </div>
          </div>

          {parsedAnalysis && (parsedAnalysis.body.length > 0 || parsedAnalysis.horizon) && (
            <section className='research-callout-card' data-variant='impact'>
              <div className='research-callout-head'>
                <AlertTriangle size={15} aria-hidden='true' />
                <h3>{catalog.vi_risk.fields.analysis.title}</h3>
                {parsedAnalysis.horizon && <span className='research-horizon-chip'>
                  <Clock size={12} aria-hidden='true' />
                  {t('researchAnalysis.riskHorizonTag')}：{parsedAnalysis.horizon}
                </span>}
              </div>
              <div className='research-callout-body'>
                {parsedAnalysis.body.map((para) => (
                  <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
                ))}
              </div>
            </section>
          )}

          {present(detail.counter) && <section className='research-callout-card' data-variant='buffer'>
            <div className='research-callout-head'>
              <Shield size={15} aria-hidden='true' />
              <h3>{catalog.vi_risk.fields.counter.title}</h3>
            </div>
            <div className='research-callout-body'>
              {splitParagraphs(str(detail.counter)).map((para) => (
                <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
              ))}
            </div>
          </section>}

          {(parsedMonitoring || detailWarnings.length > 0) && <section className='research-callout-card' data-variant='warning'>
            <div className='research-callout-head'>
              <BellRing size={15} aria-hidden='true' />
              <h3>{catalog.vi_risk.fields.monitoring.title}</h3>
            </div>
            {parsedMonitoring && parsedMonitoring.plain.length > 0 && <div className='research-callout-body'>
              {parsedMonitoring.plain.map((para) => (
                <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
              ))}
            </div>}
            {parsedMonitoring && (parsedMonitoring.signals.length > 0 || parsedMonitoring.response.length > 0) && (
              <div className='research-monitoring-split'>
                {parsedMonitoring.signals.length > 0 && <div className='research-monitoring-box' data-kind='signal'>
                  <div className='research-monitoring-box-label'>{t('researchAnalysis.riskSignalSection')}</div>
                  <div className='research-callout-body'>
                    {parsedMonitoring.signals.map((para) => (
                      <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
                    ))}
                  </div>
                </div>}
                {parsedMonitoring.response.length > 0 && <div className='research-monitoring-box' data-kind='response'>
                  <div className='research-monitoring-box-label'>{t('researchAnalysis.riskResponseSection')}</div>
                  <div className='research-callout-body'>
                    {parsedMonitoring.response.map((para) => (
                      <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
                    ))}
                  </div>
                </div>}
              </div>
            )}
            {detailWarnings.length > 0 && <div className='research-callout-metrics'>
              <MetricReferences values={detailWarnings} title={t('researchAnalysis.warningMetrics')} />
            </div>}
          </section>}

          {(detailJudgments.length > 0 || detailFacts.length > 0 || detailMetrics.length > 0) && (
            <div className='research-insight-evidence'>
              <AnalysisReferences title={t('researchAnalysis.relatedJudgments')} destination='假设依据' values={detailJudgments} />
              <FactReferences values={detailFacts} />
              <MetricReferences values={detailMetrics} />
            </div>
          )}
        </article>
      </div>
    </div>}
  </OverviewState>;
}
