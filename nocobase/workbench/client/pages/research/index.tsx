import { Alert, ConfigProvider, Tabs, theme } from 'antd';
import zhCN from 'antd/locale/zh_CN';
import { useEffect, useLayoutEffect, useRef } from 'react';
import { useLocation } from 'react-router';
import ReactMarkdown from 'react-markdown';
import remarkGfm from 'remark-gfm';
import { ChartBlock, ScriptBlock } from './blocks.js';
import { layout, type Block } from './model.js';
import { RecordTable } from './record-table.js';
import { tableNote } from './table-notes-data.js';
import { TableNotes } from './table-notes.js';
import './research.css';

function PageBlock({ block, note }: { block: Block; note?: ReturnType<typeof tableNote> }) {
  switch (block.type) {
    case 'table': return <RecordTable block={block} note={note} />;
    case 'chart': return <ChartBlock {...block} />;
    case 'script': return <ScriptBlock script={block.script} />;
    case 'markdown': return <article className="research-markdown"><ReactMarkdown remarkPlugins={[remarkGfm]}>{block.content}</ReactMarkdown></article>;
  }
}

function ResearchTab({ id, tab }: { id: string; tab: (typeof layout.pages)[string]['tabs'][number] }) {
  const note = tableNote(id, tab.title);
  const recordTable = tab.rows.flatMap((row) => row.flatMap((column) => column.blocks)).find((block) => block.type === 'table');
  return <>
    {note && !recordTable && <TableNotes note={note} />}
    {tab.rows.map((row, index) => <div className="research-grid" key={index}>
      {row.map((column, columnIndex) => <div className="research-stack" key={columnIndex} style={{ gridColumn: `span ${column.span}` }}>
        {column.blocks.map((block, blockIndex) => <PageBlock key={blockIndex} block={block} note={block === recordTable ? note : undefined} />)}
      </div>)}
    </div>)}
  </>;
}

export default function ResearchPage() {
  const { pathname } = useLocation();
  const id = pathname.split('/').filter(Boolean).at(-1) ?? '';
  const page = layout.pages[id];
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
  const tabs = page.tabs.map((tab, tabIndex) => ({
    key: String(tabIndex),
    label: tab.title,
    children: <ResearchTab id={id} tab={tab} />,
  }));
  return <ConfigProvider locale={zhCN} theme={{ algorithm: theme.defaultAlgorithm }}>
    <section className="research-page" ref={content} key={id} aria-labelledby="research-page-title">
      <h1 id="research-page-title">{page.documentTitle}</h1>
      {tabs.length === 1 ? tabs[0].children : <Tabs items={tabs} destroyOnHidden />}
    </section>
  </ConfigProvider>;
}
