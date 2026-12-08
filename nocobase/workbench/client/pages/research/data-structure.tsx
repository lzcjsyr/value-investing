import { CheckOutlined, CopyOutlined, SearchOutlined } from '@ant-design/icons';
import { copyText } from '@nocobase/app-client';
import { Empty, Input, Segmented, Switch, Tag } from 'antd';
import { Fragment, useMemo, useState } from 'react';
import ReactMarkdown from 'react-markdown';
import remarkGfm from 'remark-gfm';
import {
  DOMAIN_ORDER,
  SYSTEM_FIELD_KEYS,
  parseDataStructure,
  type ParsedDataStructure,
} from './data-structure-parser.js';

type InlineToken = { key: string; kind: 'text' | 'code'; value: string };

function tokenizeInlineCode(text: string): InlineToken[] {
  const parts = text.split(/(`[^`]+`)/g);
  const tokens: InlineToken[] = [];
  let offset = 0;
  for (const part of parts) {
    if (!part) continue;
    const key = `${offset}:${part.slice(0, 12)}`;
    offset += part.length;
    if (part.startsWith('`') && part.endsWith('`')) {
      tokens.push({ key, kind: 'code', value: part.slice(1, -1) });
    } else {
      tokens.push({ key, kind: 'text', value: part });
    }
  }
  return tokens;
}

function InlineRichText({
  text,
  knownTables,
  onSelectTable,
}: {
  text: string;
  knownTables: Set<string>;
  onSelectTable: (tableName: string) => void;
}) {
  const tokens = tokenizeInlineCode(text);
  return (
    <>
      {tokens.map((token) => {
        if (token.kind === 'code') {
          if (knownTables.has(token.value)) {
            return (
              <button
                type='button'
                key={token.key}
                className='research-ds-code-link'
                onClick={() => onSelectTable(token.value)}
                title={`查看 ${token.value} 字段定义`}
              >
                {token.value}
              </button>
            );
          }
          return (
            <code key={token.key} className='research-ds-code'>
              {token.value}
            </code>
          );
        }
        return <Fragment key={token.key}>{token.value}</Fragment>;
      })}
    </>
  );
}

type ViewTab = 'tables' | 'mapping' | 'flow' | 'review';

const TYPE_CATEGORIES: [RegExp, string][] = [
  [/^(单行文本|多行文本|文本|链接)$/, 'text'],
  [/^(数字|比率|整数|年份)$/, 'number'],
  [/^(日期|日期时间)$/, 'time'],
  [/^(布尔值|单选)$/, 'enum'],
  [/^关联$/, 'relation'],
  [/^JSON$/, 'json'],
];

function typeCategory(dataType: string): string {
  return TYPE_CATEGORIES.find(([pattern]) => pattern.test(dataType))?.[1] ?? 'text';
}

export function DataStructureView({ content }: { content: string }) {
  const parsed = useMemo(() => parseDataStructure(content), [content]);
  if (!parsed) {
    return (
      <article className='research-markdown'>
        <ReactMarkdown remarkPlugins={[remarkGfm]}>{content}</ReactMarkdown>
      </article>
    );
  }
  return <DataStructureContent parsed={parsed} />;
}

function DataStructureContent({ parsed }: { parsed: ParsedDataStructure }) {
  const [activeTab, setActiveTab] = useState<ViewTab>('tables');
  const [selectedTableName, setSelectedTableName] = useState<string>('');
  const [domainFilter, setDomainFilter] = useState<string>('全部');
  const [query, setQuery] = useState<string>('');
  const [hideSystem, setHideSystem] = useState<boolean>(false);
  const [onlyMatchedFields, setOnlyMatchedFields] = useState<boolean>(false);
  const [copiedTable, setCopiedTable] = useState<string>('');

  const knownTables = useMemo(() => new Set(parsed.tables.map((t) => t.name)), [parsed.tables]);
  const titleToTable = useMemo(() => {
    const map = new Map<string, string>();
    for (const table of parsed.tables) {
      map.set(table.title, table.name);
    }
    return map;
  }, [parsed.tables]);

  const domains = useMemo(() => {
    const present = new Set(parsed.tables.map((t) => t.domain));
    return ['全部', ...DOMAIN_ORDER.filter((d) => present.has(d))];
  }, [parsed.tables]);

  const normalizedQuery = query.trim().toLowerCase();

  const filteredTables = useMemo(() => {
    return parsed.tables
      .filter((table) => domainFilter === '全部' || table.domain === domainFilter)
      .map((table) => {
        if (!normalizedQuery) {
          return { table, matchedFieldKeys: new Set<string>(), tableMatched: true };
        }
        const tableMatched =
          table.title.toLowerCase().includes(normalizedQuery) ||
          table.name.toLowerCase().includes(normalizedQuery) ||
          table.domain.toLowerCase().includes(normalizedQuery);
        const matchedFieldKeys = new Set<string>();
        for (const field of table.fields) {
          const hay = [
            field.key,
            field.label,
            field.description,
            field.relationTitle ?? '',
            field.options.join(' '),
            field.dataType,
            field.required ? '必填' : '',
          ]
            .join(' ')
            .toLowerCase();
          if (hay.includes(normalizedQuery)) {
            matchedFieldKeys.add(field.key);
          }
        }
        return { table, matchedFieldKeys, tableMatched };
      })
      .filter((entry) => entry.tableMatched || entry.matchedFieldKeys.size > 0);
  }, [domainFilter, normalizedQuery, parsed.tables]);

  const groupedTables = useMemo(() => {
    const byDomain = new Map<string, typeof filteredTables>();
    for (const entry of filteredTables) {
      const list = byDomain.get(entry.table.domain) ?? [];
      list.push(entry);
      byDomain.set(entry.table.domain, list);
    }
    return DOMAIN_ORDER.filter((d) => byDomain.has(d)).map((domain) => ({
      domain,
      entries: byDomain.get(domain)!,
    }));
  }, [filteredTables]);

  const activeEntry =
    filteredTables.find((entry) => entry.table.name === selectedTableName) ?? filteredTables[0];
  const activeTable = activeEntry?.table;

  const jumpToTable = (tableName: string) => {
    if (!knownTables.has(tableName)) return;
    setActiveTab('tables');
    setDomainFilter('全部');
    setQuery('');
    setSelectedTableName(tableName);
  };

  const copyTableName = async (tableName: string) => {
    const copied = await copyText(tableName);
    if (!copied) return;
    setCopiedTable(tableName);
    window.setTimeout(() => {
      setCopiedTable((current) => (current === tableName ? '' : current));
    }, 1500);
  };

  const visibleFields = useMemo(() => {
    if (!activeTable || !activeEntry) return [];
    return activeTable.fields.filter((field) => {
      if (hideSystem && SYSTEM_FIELD_KEYS.has(field.key)) return false;
      if (normalizedQuery && onlyMatchedFields && activeEntry.matchedFieldKeys.size > 0) {
        return activeEntry.matchedFieldKeys.has(field.key);
      }
      return true;
    });
  }, [activeEntry, activeTable, hideSystem, normalizedQuery, onlyMatchedFields]);

  const hiddenSystemCount = activeTable
    ? activeTable.fields.filter((f) => SYSTEM_FIELD_KEYS.has(f.key)).length
    : 0;

  const statItems = [
    {
      label: '业务基础表',
      value: parsed.stats.businessTables ?? parsed.tables.filter((t) => t.category === 'business').length,
    },
    { label: '多对多关联表', value: parsed.stats.linkTables },
    {
      label: '系统辅助表',
      value: parsed.stats.supportTables ?? parsed.tables.filter((t) => t.category === 'support').length,
    },
    { label: '普通视图', value: parsed.stats.views },
    { label: '计算缓存（物化视图）', value: parsed.stats.matViews },
  ].filter((item): item is { label: string; value: number } => typeof item.value === 'number');

  return (
    <div className='research-ds'>
      <section className='research-ds-hero' aria-label='数据库概览'>
        <div className='research-ds-hero-head'>
          <div>
            <h2>数据库结构总览</h2>
            <p>
              {parsed.stats.physicalTables ? `共 ${parsed.stats.physicalTables} 张实体表` : '本地 NocoBase 3 工作台研究库'}
              {' · '}页面通过 <code className='research-ds-code'>vi_&lt;名称&gt;</code> 视图读写，写入由触发器落回{' '}
              <code className='research-ds-code'>*_base</code> 基础表。
            </p>
          </div>
          {parsed.checkedDate && <span className='research-ds-date'>核对日期 {parsed.checkedDate}</span>}
        </div>
        {statItems.length > 0 && (
          <div className='research-ds-stats'>
            {statItems.map((item) => (
              <div className='research-ds-stat' key={item.label}>
                <strong>{item.value}</strong>
                <span>{item.label}</span>
              </div>
            ))}
          </div>
        )}
      </section>

      <div className='research-ds-nav'>
        <Segmented<ViewTab>
          value={activeTab}
          onChange={setActiveTab}
          options={[
            { label: `表与字段（${parsed.tables.length}）`, value: 'tables' },
            { label: '页面对应', value: 'mapping' },
            { label: '数据流向', value: 'flow' },
            { label: '简化建议', value: 'review' },
          ]}
        />
      </div>

      {activeTab === 'tables' && (
        <section className='research-ds-dict' aria-label='表与字段字典'>
          <div className='research-ds-toolbar'>
            <Input
              allowClear
              prefix={<SearchOutlined />}
              placeholder='搜索表名、字段名、中文名称、可选值、类型或必填（如 vi_fact、classification、布尔值、必填）'
              value={query}
              onChange={(event) => setQuery(event.target.value)}
              className='research-ds-search'
              aria-label='搜索表或字段'
            />
            <div className='research-ds-switches'>
              <label className='research-ds-switch-label'>
                <Switch size='small' checked={hideSystem} onChange={setHideSystem} />
                <span>隐藏系统字段</span>
              </label>
              {normalizedQuery && (
                <label className='research-ds-switch-label'>
                  <Switch size='small' checked={onlyMatchedFields} onChange={setOnlyMatchedFields} />
                  <span>仅看命中字段</span>
                </label>
              )}
            </div>
          </div>

          <div className='research-ds-domains' role='group' aria-label='按模块筛选'>
            {domains.map((domain) => {
              const count =
                domain === '全部'
                  ? parsed.tables.length
                  : parsed.tables.filter((t) => t.domain === domain).length;
              return (
                <button
                  type='button'
                  key={domain}
                  className='research-ds-domain-pill'
                  aria-pressed={domainFilter === domain}
                  onClick={() => setDomainFilter(domain)}
                >
                  <span>{domain}</span>
                  <small>{count}</small>
                </button>
              );
            })}
          </div>

          {filteredTables.length === 0 ? (
            <div className='research-ds-card'>
              <Empty description='没有匹配的表或字段，请换个关键词试试' />
            </div>
          ) : (
            <div className='research-ds-split'>
              <aside className='research-ds-sidebar' aria-label='数据表目录'>
                {groupedTables.map(({ domain, entries }) => (
                  <div className='research-ds-sidebar-group' key={domain}>
                    <div className='research-ds-sidebar-heading'>{domain}</div>
                    {entries.map(({ table, matchedFieldKeys }) => {
                      const active = activeTable?.name === table.name;
                      return (
                        <button
                          type='button'
                          key={table.name}
                          className='research-ds-table-item'
                          aria-current={active ? 'true' : undefined}
                          onClick={() => setSelectedTableName(table.name)}
                        >
                          <div className='research-ds-table-item-top'>
                            <span className='research-ds-table-title'>{table.title}</span>
                            <span className='research-ds-table-count'>{table.fields.length}</span>
                          </div>
                          <div className='research-ds-table-item-sub'>
                            <code>{table.name}</code>
                            {normalizedQuery && matchedFieldKeys.size > 0 && (
                              <span className='research-ds-hit-badge'>命中 {matchedFieldKeys.size} 列</span>
                            )}
                          </div>
                        </button>
                      );
                    })}
                  </div>
                ))}
              </aside>

              {activeTable && activeEntry && (
                <div className='research-ds-detail research-ds-card'>
                  <header className='research-ds-detail-head'>
                    <div className='research-ds-detail-title'>
                      <h3>{activeTable.title}</h3>
                      <button
                        type='button'
                        className='research-ref-copy'
                        onClick={() => void copyTableName(activeTable.name)}
                        title='复制表名'
                      >
                        <span className='research-ref-code'>{activeTable.name}</span>
                        {copiedTable === activeTable.name ? <CheckOutlined /> : <CopyOutlined />}
                      </button>
                      <Tag>{activeTable.domain}</Tag>
                      <span className='research-ds-field-meta'>
                        共 {activeTable.fields.length} 个字段
                        {hideSystem && hiddenSystemCount > 0 ? `（已隐藏 ${hiddenSystemCount} 个系统字段）` : ''}
                      </span>
                    </div>

                    {(parsed.tableToPages[activeTable.name]?.length ?? 0) > 0 && (
                      <div className='research-ds-used-by'>
                        <span>对应页面</span>
                        {parsed.tableToPages[activeTable.name].map((pageName) => (
                          <Tag key={pageName} color='blue'>
                            {pageName}
                          </Tag>
                        ))}
                      </div>
                    )}

                    {activeTable.relations.length > 0 && (
                      <div className='research-ds-m2m'>
                        <span>多对多关联</span>
                        <div className='research-ds-m2m-list'>
                          {activeTable.relations.map((rel) => {
                            const targetName = titleToTable.get(rel.targetTitle);
                            return (
                              <div className='research-ds-m2m-chip' key={rel.linkTable}>
                                <strong>{rel.label}</strong>
                                <span className='research-ds-arrow'>→</span>
                                {targetName ? (
                                  <button
                                    type='button'
                                    className='research-ds-inline-jump'
                                    onClick={() => jumpToTable(targetName)}
                                  >
                                    {rel.targetTitle}
                                  </button>
                                ) : (
                                  <span>{rel.targetTitle}</span>
                                )}
                                <code className='research-ds-code'>{rel.linkTable}</code>
                              </div>
                            );
                          })}
                        </div>
                      </div>
                    )}
                  </header>

                  <div className='research-ds-table-scroll'>
                    <table className='research-ds-field-table'>
                      <thead>
                        <tr>
                          <th style={{ width: '13rem' }}>字段名</th>
                          <th style={{ width: '9.5rem' }}>名称</th>
                          <th style={{ width: '8.5rem' }}>类型</th>
                          <th>说明与约束</th>
                        </tr>
                      </thead>
                      <tbody>
                        {visibleFields.map((field) => {
                          const isHit = normalizedQuery && activeEntry.matchedFieldKeys.has(field.key);
                          const targetName = field.relationTitle ? titleToTable.get(field.relationTitle) : undefined;
                          return (
                            <tr
                              key={field.key}
                              className={[
                                field.kind === 'sys' ? 'is-sys' : '',
                                isHit ? 'is-hit' : '',
                              ]
                                .filter(Boolean)
                                .join(' ')}
                            >
                              <td>
                                <div className='research-ds-col-key'>
                                  <code>{field.key}</code>
                                  {field.kind === 'pk' && <span className='research-ds-kind is-pk'>PK</span>}
                                  {field.kind === 'fk' && <span className='research-ds-kind is-fk'>FK</span>}
                                  {field.kind === 'sys' && <span className='research-ds-kind is-sys'>SYS</span>}
                                </div>
                              </td>
                              <td className='research-ds-col-label'>{field.label}</td>
                              <td className='research-ds-col-type'>
                                <div className='research-ds-type-wrap'>
                                  {field.dataType ? (
                                    <span className={`research-ds-type is-${typeCategory(field.dataType)}`}>
                                      {field.dataType}
                                    </span>
                                  ) : (
                                    <span className='research-ds-empty-desc'>—</span>
                                  )}
                                  {field.required && field.kind !== 'pk' && (
                                    <span className='research-ds-required'>必填</span>
                                  )}
                                </div>
                              </td>
                              <td className='research-ds-col-desc'>
                                <div className='research-ds-desc-body'>
                                  {field.relationTitle && (
                                    <span className='research-ds-rel-badge'>
                                      关联{' '}
                                      {targetName ? (
                                        <button
                                          type='button'
                                          className='research-ds-inline-jump'
                                          onClick={() => jumpToTable(targetName)}
                                        >
                                          {field.relationTitle}
                                        </button>
                                      ) : (
                                        field.relationTitle
                                      )}
                                    </span>
                                  )}
                                  {field.description && (
                                    <span>
                                      <InlineRichText
                                        text={field.description}
                                        knownTables={knownTables}
                                        onSelectTable={jumpToTable}
                                      />
                                    </span>
                                  )}
                                  {!field.relationTitle && !field.description && field.options.length === 0 && (
                                    <span className='research-ds-empty-desc'>—</span>
                                  )}
                                </div>
                                {field.options.length > 0 && (
                                  <div className='research-ds-options'>
                                    <span>可选值</span>
                                    {field.options.map((option) => (
                                      <span className='research-ds-option-tag' key={option}>
                                        {option}
                                      </span>
                                    ))}
                                  </div>
                                )}
                              </td>
                            </tr>
                          );
                        })}
                      </tbody>
                    </table>
                  </div>
                </div>
              )}
            </div>
          )}
        </section>
      )}

      {activeTab === 'mapping' && (
        <section className='research-ds-mapping' aria-label='基础表与前端页面对应关系'>
          {parsed.mappingIntro.length > 0 && (
            <div className='research-ds-card research-ds-intro'>
              {parsed.mappingIntro.map((paragraph) => (
                <p key={paragraph.slice(0, 24)}>
                  <InlineRichText text={paragraph} knownTables={knownTables} onSelectTable={jumpToTable} />
                </p>
              ))}
            </div>
          )}

          {parsed.mappingSections.map((section) => (
            <div className='research-ds-mapping-section' key={section.title}>
              <h3>{section.title}</h3>
              <div className='research-ds-card-grid'>
                {section.groups.map((group) => (
                  <div className='research-ds-card research-ds-mapping-card' key={group.title}>
                    <h4>{group.title}</h4>
                    <ul className='research-ds-mapping-list'>
                      {group.items.map((item) => (
                        <li key={item.title}>
                          <div className='research-ds-mapping-item-head'>
                            {group.items.length > 1 && <strong>{item.title}</strong>}
                          </div>
                          <p>
                            <InlineRichText text={item.body} knownTables={knownTables} onSelectTable={jumpToTable} />
                          </p>
                        </li>
                      ))}
                    </ul>
                  </div>
                ))}
              </div>
            </div>
          ))}
        </section>
      )}

      {activeTab === 'flow' && (
        <section className='research-ds-flow' aria-label='数字和估值数据流向'>
          <div className='research-ds-flow-grid'>
            {parsed.flowSteps.map((step, index) => (
              <div className='research-ds-card research-ds-flow-card' key={step.title}>
                <div className='research-ds-flow-step'>
                  <span className='research-ds-step-num'>{String(index + 1).padStart(2, '0')}</span>
                  <h3>{step.title}</h3>
                </div>
                <p>
                  <InlineRichText text={step.body} knownTables={knownTables} onSelectTable={jumpToTable} />
                </p>
              </div>
            ))}
          </div>
        </section>
      )}

      {activeTab === 'review' && (
        <section className='research-ds-review' aria-label='表与字段简化建议'>
          <div className='research-ds-card-grid'>
            {parsed.reviewGroups.map((group) => (
              <div className='research-ds-card research-ds-review-card' key={group.title}>
                <h3>{group.title}</h3>
                <ul className='research-ds-review-list'>
                  {group.items.map((item) => (
                    <li key={item.title}>
                      <div className='research-ds-review-head'>
                        <strong>
                          <InlineRichText text={item.title} knownTables={knownTables} onSelectTable={jumpToTable} />
                        </strong>
                        {item.badge && <Tag color={item.badge.color}>{item.badge.text}</Tag>}
                      </div>
                      <p>
                        <InlineRichText text={item.body} knownTables={knownTables} onSelectTable={jumpToTable} />
                      </p>
                    </li>
                  ))}
                </ul>
              </div>
            ))}
          </div>
        </section>
      )}
    </div>
  );
}
