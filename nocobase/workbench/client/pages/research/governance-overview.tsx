import { useTranslation } from '@nocobase/i18n/client';
import {
  Coins, FileCheck2, Landmark, Plus, Scale, ShieldAlert, ShieldCheck, Users,
} from 'lucide-react';
import { useState } from 'react';
import { useLocation } from 'react-router';
import { catalog, type Row } from './model.js';
import { FactReferences, MetricReferences } from './evidence-references.js';
import { RecordDialog } from './record-table.js';
import { RichAnalysisText } from './rich-analysis-text.js';
import {
  OverviewState, QuickEdit, present, relationRows, useAnalysisRows, useOverviewFocus,
  type OverviewProps,
} from './analysis-overview.js';

const elements = catalog.vi_governance.fields.element.options?.map(({ value }) => value) ?? [];

const str = (value: unknown) => typeof value === 'string' ? value.trim() : typeof value === 'number' ? String(value) : '';

type ElementTone = 'narrow' | 'pending' | 'strong' | 'medium' | 'neutral';

const elementTones: Record<string, ElementTone> = {
  股权治理: 'narrow',
  管理激励: 'pending',
  资本配置: 'strong',
  披露财务: 'medium',
};

function toneOf(element: string): ElementTone {
  return elementTones[element] ?? 'neutral';
}

function GovernanceIcon({ element, size }: { element: string; size: number }) {
  if (element === '股权治理') return <Landmark size={size} aria-hidden='true' />;
  if (element === '管理激励') return <Users size={size} aria-hidden='true' />;
  if (element === '资本配置') return <Coins size={size} aria-hidden='true' />;
  if (element === '披露财务') return <FileCheck2 size={size} aria-hidden='true' />;
  return <Scale size={size} aria-hidden='true' />;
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

const elementOrder = (row: Row) => {
  const index = elements.indexOf(str(row.element));
  return index < 0 ? elements.length : index;
};

export function GovernanceOverview({ companyCode, editBlock }: OverviewProps) {
  const { t } = useTranslation();
  const { pathname } = useLocation();
  const { rows, error, refresh } = useAnalysisRows('vi_governance', { companyCode });
  const focus = useOverviewFocus();
  const [addingElement, setAddingElement] = useState<string | null>(null);

  const ordered = rows ? [...rows].sort((a, b) => elementOrder(a) - elementOrder(b)) : undefined;
  const linked = ordered?.find(focus.matches);
  const detail = linked ?? ordered?.[0];
  const detailElement = detail ? str(detail.element) : '';
  const detailTone = toneOf(detailElement);
  const detailFacts = detail ? relationRows(detail.qual_basis) : [];
  const detailMetrics = detail ? relationRows(detail.quant_basis) : [];
  const missing = ordered ? elements.filter((element) => !ordered.some((row) => str(row.element) === element)) : [];
  const withoutEvidence = ordered?.filter((row) => relationRows(row.qual_basis).length + relationRows(row.quant_basis).length === 0) ?? [];
  const canAdd = Boolean(editBlock?.actions.add);

  return <>
    {!!ordered?.length && <div className='research-insight-toolbar'>
      <div className='research-insight-summary' aria-label={t('governance.summaryLabel')}>
        <span className='research-insight-stat' data-tone={missing.length ? 'pending' : 'strong'}>
          <span className='research-insight-dot' aria-hidden='true' />
          <span>{t('governance.progress', { maintained: ordered.length, total: elements.length })}</span>
        </span>
        {withoutEvidence.length > 0 && <span className='research-insight-stat research-insight-alert' data-tone='negative'>
          <strong>{t('governance.withoutEvidence', { count: withoutEvidence.length })}</strong>
        </span>}
      </div>
    </div>}
    <OverviewState error={error} rows={ordered}>
      {ordered && detail && <div className='research-chain-grid research-analysis-grid research-insight-grid'>
        <div className='research-analysis-nav'>
          <section className='research-chain-section research-moat-group' data-tone='neutral'>
            <div className='research-moat-group-head'>
              <h2>{catalog.vi_governance.title}</h2>
              <span className='research-canvas-count'>{ordered.length}</span>
            </div>
            <div className='research-moat-list'>
              {ordered.map((row) => {
                const element = str(row.element);
                const title = str(row.title);
                const tone = toneOf(element);
                const evidenceCount = relationRows(row.qual_basis).length + relationRows(row.quant_basis).length;
                return <button type='button' key={str(row.id)} className='research-moat-item' data-tone={tone}
                  aria-pressed={detail.id === row.id}
                  aria-label={[element, title].filter(Boolean).join(' · ')}
                  onClick={() => focus.select(row)}>
                  <div className='research-moat-item-top'>
                    <span className='research-governance-tag' data-tone={tone}>
                      <GovernanceIcon element={element} size={12} />
                      {element}
                    </span>
                    {evidenceCount === 0 && <span className='research-unpriced-dot' title={t('governance.noEvidence')} aria-hidden='true' />}
                  </div>
                  <span className='research-moat-item-title'>{title}</span>
                  <div className='research-moat-item-foot'>
                    <span>{t('governance.evidenceCount', { count: evidenceCount })}</span>
                  </div>
                </button>;
              })}
            </div>
          </section>
          {missing.length > 0 && <section className='research-chain-section research-moat-group' data-tone='pending'>
            <div className='research-moat-group-head'>
              <h2>{t('governance.missing')}</h2>
              <span className='research-canvas-count'>{missing.length}</span>
            </div>
            <div className='research-moat-list'>
              {missing.map((element) => (canAdd ? (
                <button type='button' key={element} className='research-moat-item research-governance-missing-btn' data-tone='pending'
                  aria-label={t('governance.addMissing', { element })}
                  onClick={() => setAddingElement(element)}>
                  <span className='research-moat-item-title'>{element}</span>
                  <Plus size={14} aria-hidden='true' />
                </button>
              ) : (
                <div key={element} className='research-moat-item' data-tone='pending'>
                  <span className='research-moat-item-title'>{element}</span>
                </div>
              )))}
            </div>
          </section>}
        </div>
        <article key={str(detail.id)} className='research-analysis-panel research-insight-panel' data-tone={detailTone}>
          <header className='research-insight-hero' data-tone={detailTone}>
            <div className='research-insight-hero-top'>
              <div className='research-insight-badges'>
                <span className='research-verdict-badge research-governance-hero-badge' data-tone={detailTone}>
                  <GovernanceIcon element={detailElement} size={13} />
                  {detailElement}
                </span>
                <span className='research-status-pill' data-tone={detailFacts.length + detailMetrics.length > 0 ? 'positive' : 'negative'}>
                  {t('governance.evidenceCount', { count: detailFacts.length + detailMetrics.length })}
                </span>
              </div>
              <QuickEdit block={editBlock} row={detail} onSaved={refresh} />
            </div>
            <h2>{str(detail.title)}</h2>
          </header>

          {present(detail.analysis) && <section className='research-callout-card' data-variant='thesis'>
            <div className='research-callout-head'>
              <ShieldCheck size={15} aria-hidden='true' />
              <h3>{catalog.vi_governance.fields.analysis.title}</h3>
            </div>
            <div className='research-callout-body research-judgment-lead'>
              {splitParagraphs(str(detail.analysis)).map((para) => (
                <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
              ))}
            </div>
          </section>}

          {present(detail.counter) && <section className='research-callout-card' data-variant='counter'>
            <div className='research-callout-head'>
              <ShieldAlert size={15} aria-hidden='true' />
              <h3>{catalog.vi_governance.fields.counter.title}</h3>
            </div>
            <div className='research-callout-body'>
              {splitParagraphs(str(detail.counter)).map((para) => (
                <p key={para.key}><RichAnalysisText text={para.text} facts={detailFacts} /></p>
              ))}
            </div>
          </section>}

          {(detailFacts.length > 0 || detailMetrics.length > 0) && (
            <div className='research-insight-evidence'>
              <FactReferences values={detailFacts} />
              <MetricReferences values={detailMetrics} />
            </div>
          )}
          {detailFacts.length === 0 && detailMetrics.length === 0 && <section className='research-callout-card' data-variant='warning'>
            <div className='research-callout-head'>
              <Scale size={15} aria-hidden='true' />
              <h3>{t('governance.noEvidence')}</h3>
            </div>
          </section>}
        </article>
      </div>}
    </OverviewState>
    {addingElement && editBlock && <RecordDialog block={editBlock}
      dialog={{ mode: 'add', row: { element: addingElement } }}
      currentPageId={pathname.split('/').filter(Boolean).at(-1) ?? ''}
      onClose={() => setAddingElement(null)}
      onSaved={() => { setAddingElement(null); refresh(); }} />}
  </>;
}
