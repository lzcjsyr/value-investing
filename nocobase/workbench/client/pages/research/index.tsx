import { Alert, ConfigProvider, Segmented, Tabs, theme } from 'antd';
import zhCN from 'antd/locale/zh_CN';
import { useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react';
import { Link, useLocation } from 'react-router';
import ReactMarkdown from 'react-markdown';
import remarkGfm from 'remark-gfm';
import { ChartBlock, ScriptBlock } from './blocks.js';
import { layout, type Block, type TableBlock } from './model.js';
import { BusinessCanvas } from './business-canvas.js';
import { BusinessScopeHeader, useBusinessScope, type ResearchBusiness } from './business-scope.js';
import { ChainOverview } from './chain-overview.js';
import { DataStructureView } from './data-structure.js';
import { JudgmentOverview } from './judgment-overview.js';
import { MoatOverview } from './moat-overview.js';
import { RiskMatrix } from './risk-matrix.js';
import { FitScore } from './fit-score.js';
import { RecordTable } from './record-table.js';
import { tableNote } from './table-notes-data.js';
import { TableNotes } from './table-notes.js';
import './research.css';

type BlockNote = ReturnType<typeof tableNote>;
const scopedCollections = new Set(['vi_biz_model', 'vi_value_chain', 'vi_competitor']);

function scopedTable(block: TableBlock, business: ResearchBusiness, all = false): TableBlock {
  return {
    ...block,
    scope: { company_id: business.company_id, ...(all ? {} : { business_id: business.id }) },
    createValues: { company_id: business.company_id, business_id: business.id },
    actions: {
      ...block.actions,
      add: block.actions.add?.filter((field) => field !== 'company' && field !== 'business'),
      edit: block.actions.edit?.filter((field) => field !== 'company' && (all || field !== 'business')),
    },
  };
}

function BusinessRecordTable({ block, note, business }: { block: TableBlock; note?: BlockNote; business: ResearchBusiness }) {
  const [all, setAll] = useState(false);
  const isCompetitor = block.collection === 'vi_competitor';
  const scoped = useMemo(() => scopedTable(block, business, all), [all, block, business]);
  return <>
    {isCompetitor && <Segmented className="research-competitor-scope" aria-label="对手查看范围"
      options={['当前业务', '全公司']} value={all ? '全公司' : '当前业务'} onChange={(value) => setAll(value === '全公司')} />}
    <RecordTable key={String(all)} block={scoped} note={note} />
  </>;
}

function PageBlock({ block, note, focusBusiness, scopedPage, business, editBlock, competitorEditBlock, businessEditBlock, onScoreSaved, onBusinessSaved }: {
  block: Block; note?: BlockNote; focusBusiness?: boolean; scopedPage: boolean; business?: ResearchBusiness; editBlock?: TableBlock;
  competitorEditBlock?: TableBlock; businessEditBlock?: TableBlock; onScoreSaved: () => void; onBusinessSaved: () => void;
}) {
  switch (block.type) {
    case 'table': {
      const scoped = scopedPage && scopedCollections.has(block.collection);
      if (scoped && !business) return null;
      const table = scoped && business
        ? <BusinessRecordTable key={business.code} block={block} note={note} business={business} />
        : <RecordTable block={block} note={note} onSaved={scopedPage && block.collection === 'vi_business' ? onBusinessSaved : undefined} />;
      const open = block.fold === '产业链' || block.fold === '竞争对手' || (block.fold === '业务范围' && (focusBusiness || !business));
      return block.fold ? <details className="research-table-fold" open={open || undefined}><summary>{block.fold}</summary>{table}</details> : table;
    }
    case 'businessCanvas': return business && <BusinessCanvas business={business} editBlock={editBlock} />;
    case 'chainOverview': return business && <ChainOverview business={business} editBlock={editBlock} competitorEditBlock={competitorEditBlock}
      businessEditBlock={businessEditBlock} onBusinessSaved={onBusinessSaved} />;
    case 'moatOverview': return <MoatOverview companyCode={block.companyCode} editBlock={editBlock} />;
    case 'riskMatrix': return <RiskMatrix companyCode={block.companyCode} editBlock={editBlock} />;
    case 'judgmentOverview': return <JudgmentOverview companyCode={block.companyCode} editBlock={editBlock} />;
    case 'fitScore': return <FitScore companyCode={block.companyCode} onSaved={onScoreSaved} />;
    case 'chart': return <ChartBlock {...block} />;
    case 'script': return <ScriptBlock script={block.script} />;
    case 'markdown':
      return block.content.includes('## 每张基础表的字段') ? (
        <DataStructureView content={block.content} />
      ) : (
        <article className="research-markdown">
          <ReactMarkdown remarkPlugins={[remarkGfm]}>{block.content}</ReactMarkdown>
        </article>
      );
  }
}

const overviewCollections: Partial<Record<Block['type'], string>> = {
  businessCanvas: 'vi_biz_model',
  chainOverview: 'vi_value_chain',
  moatOverview: 'vi_moat',
  riskMatrix: 'vi_risk',
  judgmentOverview: 'vi_judgment',
};

function overviewEditor(id: string, collection?: string, business?: ResearchBusiness) {
  if (!collection) return undefined;
  const editTab = layout.pages[id].tabs.find((tab) => tab.title === '明细（编辑）');
  const block = editTab?.rows.flat().flatMap(({ blocks }) => blocks)
    .find((block): block is TableBlock => block.type === 'table' && block.collection === collection);
  return block && business && scopedCollections.has(collection) ? scopedTable(block, business) : block;
}

function competitionSummaryEditor(id: string) {
  const block = overviewEditor(layout.pages[id].businessAnalysis!.relatedPageId, 'vi_business');
  return block && { ...block, actions: { ...block.actions, edit: ['competition_summary', 'competition_facts', 'competition_metrics'] } };
}

function ResearchTab({ id, tab, focusBusiness, scopedPage, business, onBusinessSaved }: {
  id: string; tab: (typeof layout.pages)[string]['tabs'][number]; focusBusiness: boolean;
  scopedPage: boolean; business?: ResearchBusiness; onBusinessSaved: () => void;
}) {
  const [summaryRevision, setSummaryRevision] = useState(0);
  const note = tableNote(id, tab.title);
  const recordTable = tab.rows.flatMap((row) => row.flatMap((column) => column.blocks)).find((block) => block.type === 'table');
  const hasFitScore = tab.rows.some((row) => row.some(({ blocks }) => blocks.some(({ type }) => type === 'fitScore')));
  return <>
    {note && !recordTable && <TableNotes note={note} />}
    {tab.rows.map((row, index) => <div className="research-grid" key={index}>
      {row.map((column, columnIndex) => <div className="research-stack" key={columnIndex} style={{ gridColumn: `span ${column.span}` }}>
        {column.blocks.map((block, blockIndex) => <PageBlock
          key={hasFitScore && index === 0 && block.type === 'script' ? `${blockIndex}:${summaryRevision}` : blockIndex}
          block={block}
          focusBusiness={focusBusiness}
          scopedPage={scopedPage}
          business={business}
          editBlock={overviewEditor(id, overviewCollections[block.type], business)}
          competitorEditBlock={block.type === 'chainOverview' ? overviewEditor(id, 'vi_competitor', business) : undefined}
          businessEditBlock={block.type === 'chainOverview' ? competitionSummaryEditor(id) : undefined}
          onBusinessSaved={onBusinessSaved}
          note={block.type === 'table' ? tableNote(id, tab.title, block.collection) : undefined}
          onScoreSaved={() => setSummaryRevision((revision) => revision + 1)}
        />)}
      </div>)}
    </div>)}
  </>;
}

export default function ResearchPage() {
  const { pathname, search } = useLocation();
  const id = pathname.split('/').filter(Boolean).at(-1) ?? '';
  const page = layout.pages[id];
  const [businessRevision, setBusinessRevision] = useState(0);
  const scope = useBusinessScope(page?.businessAnalysis, businessRevision);
  const content = useRef<HTMLElement>(null);
  useLayoutEffect(() => {
    const scroller = content.current?.closest('[data-app-page-scroll]');
    scroller?.scrollTo({ top: 0, left: 0, behavior: 'instant' });
  }, [id]);
  useEffect(() => {
    if (!page) return;
    const prior = document.title;
    document.title = page.documentTitle;
    return () => { document.title = prior; };
  }, [page]);
  if (!page) return <Alert type="error" message="页面不存在" />;
  const requestedTab = new URLSearchParams(search).get('tab');
  const focusBusiness = requestedTab === 'business';
  const focusFacts = requestedTab === 'facts';
  const targetTabIndex = focusBusiness
    ? page.tabs.findIndex((tab) => tab.title === '明细（编辑）')
    : focusFacts
      ? page.tabs.findIndex((tab) => tab.title === '全部事实'
        || tab.rows.some((row) => row.some((col) => col.blocks.some((b) => b.type === 'table' && b.collection === 'vi_fact'))))
      : -1;
  const tabs = page.tabs.map((tab, tabIndex) => ({
    key: String(tabIndex),
    label: tab.title,
    children: <ResearchTab id={id} tab={tab} focusBusiness={focusBusiness}
      scopedPage={Boolean(page.businessAnalysis)} business={scope.business}
      onBusinessSaved={() => setBusinessRevision((revision) => revision + 1)} />,
  }));
  return <ConfigProvider locale={zhCN} theme={{ algorithm: theme.defaultAlgorithm }}>
    <section className="research-page" ref={content} key={id} aria-labelledby="research-page-title">
      <div className="research-page-head">
        <h1 id="research-page-title">{page.documentTitle}</h1>
        {page.businessAnalysis && <BusinessScopeHeader id={id} config={page.businessAnalysis} scope={scope} />}
      </div>
      {page.businessEditorId && <Link className="research-business-scope-link"
        to={`/research/${page.businessEditorId}?tab=business`}>业务范围与资本口径</Link>}
      {tabs.length === 1 ? tabs[0].children : <Tabs key={requestedTab ?? 'default'} items={tabs} defaultActiveKey={String(Math.max(targetTabIndex, 0))} destroyOnHidden />}
    </section>
  </ConfigProvider>;
}
