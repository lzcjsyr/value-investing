import { useTranslation } from '@nocobase/i18n/client';
import { Select } from 'antd';
import { Radar, ShieldAlert, ShieldCheck, TrendingUp } from 'lucide-react';
import { useEffect } from 'react';
import { useSearchParams } from 'react-router';
import { catalog, type Row } from './model.js';
import { FactReferences, MetricReferences } from './evidence-references.js';
import { RichAnalysisText } from './rich-analysis-text.js';
import {
  AnalysisReferences, OverviewState, QuickEdit, present, relationRows, useAnalysisRows, useOverviewFocus,
  type OverviewProps,
} from './analysis-overview.js';

const verdicts = catalog.vi_moat.fields.verdict.options?.map(({ value }) => value) ?? [];

const str = (value: unknown) => typeof value === 'string' ? value.trim() : typeof value === 'number' ? String(value) : '';

type VerdictTone = 'strong' | 'narrow' | 'pending' | 'pseudo' | 'neutral';

function verdictTone(verdict: string): VerdictTone {
  if (verdict === '强壁垒') return 'strong';
  if (verdict === '窄壁垒') return 'narrow';
  if (verdict === '待验证') return 'pending';
  if (verdict === '伪壁垒') return 'pseudo';
  return 'neutral';
}

function moatTrendMeta(trend: string): { label: string; tone: 'positive' | 'neutral' | 'negative' } | null {
  if (trend === '增强') return { label: '↑ 增强', tone: 'positive' };
  if (trend === '稳定') return { label: '→ 稳定', tone: 'neutral' };
  if (trend === '削弱') return { label: '↓ 削弱', tone: 'negative' };
  return trend ? { label: trend, tone: 'neutral' } : null;
}

function keyedLines(items: string[]): Array<{ key: string; text: string }> {
  const seen = new Map<string, number>();
  return items.map((text) => {
    const count = (seen.get(text) ?? 0) + 1;
    seen.set(text, count);
    return { key: `${count}:${text.slice(0, 40)}`, text };
  });
}

function splitParagraphs(text: string): Array<{ key: string; text: string }> {
  return keyedLines(text.split(/\n{2,}/).map((part) => part.trim()).filter(Boolean));
}

function parseMonitoring(text: string): { body: Array<{ key: string; text: string }>; baselines: Array<{ key: string; text: string }> } {
  const lines = text.split('\n');
  const baselines: string[] = [];
  const kept: string[] = [];
  for (const line of lines) {
    const trimmed = line.trim();
    if (trimmed.startsWith('原年度警戒线：')) baselines.push(trimmed.slice('原年度警戒线：'.length).trim());
    else kept.push(line);
  }
  return { body: splitParagraphs(kept.join('\n')), baselines: keyedLines(baselines) };
}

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
    ...(businesses ?? []).map((business) => ({ value: str(business.id), label: str(business.name) })),
  ];
  const rowScope = (row: Row) => row.business_id == null ? 'group' : str(row.business_id);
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

  const scopeLabel = (row: Row) => {
    if (row.business_id == null) return t('researchAnalysis.groupMoatScope');
    const related = (row.business as Row | undefined)?.name;
    const matched = businesses?.find((b) => b.id === row.business_id)?.name;
    return str(related ?? matched);
  };
  const selectScope = (value: string) => setParams((previous) => {
    const next = new URLSearchParams(previous);
    if (value === 'all') next.delete('moatScope');
    else next.set('moatScope', value);
    next.delete('focus');
    return next;
  }, { replace: true });
  const groups = [...verdicts, t('researchAnalysis.unclassified')];
  const weakeningCount = scoped?.filter((row) => row.trend === '削弱' && row.verdict !== '伪壁垒').length ?? 0;

  const detailVerdict = detail ? str(detail.verdict) : '';
  const detailTone = verdictTone(detailVerdict);
  const detailTrend = detail ? moatTrendMeta(str(detail.trend)) : null;
  const detailFacts = detail ? relationRows(detail.qual_basis) : [];
  const detailMetrics = detail ? relationRows(detail.quant_basis) : [];
  const detailTracking = detail ? relationRows(detail.metrics) : [];
  const detailJudgments = detail ? relationRows(detail.judgments) : [];
  const parsedMonitoring = detail && present(detail.monitoring) ? parseMonitoring(str(detail.monitoring)) : null;

  return <>
    <div className='research-insight-toolbar'>
      <div className='research-business-choice'>
        <span>{t('researchAnalysis.moatScope')}</span>
        <Select aria-label={t('researchAnalysis.moatScope')} options={options} value={appliedScope} onChange={selectScope} />
      </div>
      {!!scoped?.length && <div className='research-insight-summary' aria-label='壁垒分布统计'>
        {verdicts.map((verdict) => {
          const count = scoped.filter((row) => row.verdict === verdict).length;
          return <span key={verdict} className='research-insight-stat' data-tone={verdictTone(verdict)} data-zero={count === 0 ? 'true' : undefined}>
            <span className='research-insight-dot' aria-hidden='true' />
            <span>{verdict}</span>
            <strong>{count}</strong>
          </span>;
        })}
        {weakeningCount > 0 && <span className='research-insight-stat' data-tone='negative'>
          <strong>{t('researchAnalysis.moatWeakeningCount', { count: weakeningCount })}</strong>
        </span>}
      </div>}
    </div>
    <OverviewState error={error} rows={scoped}>
    {scoped && detail && <div className='research-chain-grid research-analysis-grid research-insight-grid'>
      <div className='research-analysis-nav'>
        {groups.map((verdict, index) => {
          const groupRows = scoped.filter((row) => index < verdicts.length ? row.verdict === verdict : !verdicts.includes(str(row.verdict)));
          const tone = index < verdicts.length ? verdictTone(verdict) : 'neutral';
          return groupRows.length > 0 && <section key={verdict} className='research-chain-section research-moat-group' data-tone={tone}>
            <div className='research-moat-group-head'>
              <span className='research-insight-dot' data-tone={tone} aria-hidden='true' />
              <h2>{verdict}</h2>
              <span className='research-canvas-count'>{groupRows.length}</span>
            </div>
            <div className='research-moat-list'>
              {groupRows.map((row) => {
                const code = str(row.code);
                const title = str(row.title);
                const trend = moatTrendMeta(str(row.trend));
                const meta = [scopeLabel(row), str(row.category)].filter(Boolean).join(' · ');
                const evidenceCount = relationRows(row.qual_basis).length + relationRows(row.quant_basis).length;
                return <button type='button' key={str(row.id)} className='research-moat-item' data-tone={tone}
                  aria-pressed={detail.id === row.id}
                  aria-label={[code, title, meta, str(row.trend)].filter(Boolean).join(' · ')}
                  onClick={() => focus.select(row)}>
                  <div className='research-moat-item-top'>
                    {code && <span className='research-ref-code'>{code}</span>}
                    {trend && <span className='research-trend-pill' data-tone={trend.tone}>{trend.label}</span>}
                  </div>
                  <span className='research-moat-item-title'>{title}</span>
                  {(meta || evidenceCount > 0) && <div className='research-moat-item-foot'>
                    <span>{meta}</span>
                    {evidenceCount > 0 && <span className='research-moat-item-count'>{evidenceCount} 依据</span>}
                  </div>}
                </button>;
              })}
            </div>
          </section>;
        })}
      </div>
      <article key={str(detail.id)} className='research-analysis-panel research-insight-panel' data-tone={detailTone}>
        <header className='research-insight-hero' data-tone={detailTone}>
          <div className='research-insight-hero-top'>
            <div className='research-insight-badges'>
              {present(detail.code) && <span className='research-insight-code'>{str(detail.code)}</span>}
              {detailVerdict && <span className='research-verdict-badge' data-tone={detailTone}>{detailVerdict}</span>}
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

        {present(detail.financial_link) && <section className='research-callout-card' data-variant='financial'>
          <div className='research-callout-head'>
            <TrendingUp size={15} aria-hidden='true' />
            <h3>{catalog.vi_moat.fields.financial_link.title}</h3>
          </div>
          <div className='research-callout-body'>
            {splitParagraphs(str(detail.financial_link)).map((para) => (
              <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
            ))}
          </div>
        </section>}

        {present(detail.analysis) && <section className='research-callout-card' data-variant='thesis'>
          <div className='research-callout-head'>
            <ShieldCheck size={15} aria-hidden='true' />
            <h3>{catalog.vi_moat.fields.analysis.title}</h3>
          </div>
          <div className='research-callout-body'>
            {splitParagraphs(str(detail.analysis)).map((para) => (
              <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
            ))}
          </div>
        </section>}

        {present(detail.counter) && <section className='research-callout-card' data-variant='counter'>
          <div className='research-callout-head'>
            <ShieldAlert size={15} aria-hidden='true' />
            <h3>{catalog.vi_moat.fields.counter.title}</h3>
          </div>
          <div className='research-callout-body'>
            {splitParagraphs(str(detail.counter)).map((para) => (
              <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
            ))}
          </div>
        </section>}

        {(parsedMonitoring || detailTracking.length > 0) && <section className='research-callout-card' data-variant='monitoring'>
          <div className='research-callout-head'>
            <Radar size={15} aria-hidden='true' />
            <h3>{catalog.vi_moat.fields.monitoring.title}</h3>
          </div>
          {parsedMonitoring && parsedMonitoring.body.length > 0 && <div className='research-callout-body'>
            {parsedMonitoring.body.map((para) => (
              <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
            ))}
          </div>}
          {parsedMonitoring && parsedMonitoring.baselines.length > 0 && <div className='research-baseline-list'>
            {parsedMonitoring.baselines.map((line) => (
              <span key={line.key} className='research-baseline-chip'>
                <strong>{t('researchAnalysis.moatBaselineHint')}</strong>
                <span>{line.text}</span>
              </span>
            ))}
          </div>}
          {detailTracking.length > 0 && <div className='research-callout-metrics'>
            <MetricReferences values={detailTracking} title={t('researchAnalysis.trackingMetrics')} />
          </div>}
        </section>}

        {(detailFacts.length > 0 || detailMetrics.length > 0 || detailJudgments.length > 0) && (
          <div className='research-insight-evidence'>
            <FactReferences values={detailFacts} />
            <MetricReferences values={detailMetrics} />
            <AnalysisReferences title={t('researchAnalysis.relatedJudgments')} destination='假设依据' values={detailJudgments} />
          </div>
        )}
      </article>
    </div>}
    </OverviewState>
  </>;
}
