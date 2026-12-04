import { useApiClient } from '@nocobase/app-client';
import { Alert, Card, Empty, Skeleton, Tag } from 'antd';
import { useEffect, useRef, useState } from 'react';
import { FactReferences, MetricReferences } from './business-canvas.js';
import type { ResearchBusiness } from './business-scope.js';
import { failure, list, type Row } from './model.js';

const positions = ['上游供给', '本公司环节', '下游客户', '渠道与流量', '互补方', '监管'];
const forces = ['供应商议价能力', '买方议价能力', '行业内竞争', '新进入者威胁', '替代品威胁'];
const shortPosition: Record<string, string> = { 上游供给: '上游', 本公司环节: '本业务', 下游客户: '下游客户' };

function NodeDetail({ node }: { node: Row }) {
  const [expanded, setExpanded] = useState(false);
  const sections = [
    ['交易内容', node.role],
    ['关键数据', node.profit_share],
    ['分析', node.analysis],
    ['反面证据', node.counter],
  ].filter(([, value]) => typeof value === 'string' && value.trim() && value.trim() !== '—');
  const metrics = Array.isArray(node.basis_metrics) ? node.basis_metrics as Row[] : [];
  const facts = Array.isArray(node.facts) ? node.facts as Row[] : [];
  const peers = Array.isArray(node.competitors) ? node.competitors as Row[] : [];

  return <Card className="research-chain-detail" size="small">
    <div className="research-chain-node-meta">{String(node.code)} · {String(node.position)}</div>
    <h2>{String(node.participant)}</h2>
    <div>
      {node.force && node.force !== '不适用' ? <Tag>{String(node.force)}</Tag> : null}
      {node.power ? <Tag>强度 {String(node.power)}</Tag> : null}
      {node.trend ? <Tag>趋势 {String(node.trend)}</Tag> : null}
      {node.effect && node.effect !== '中性' ? <Tag>{String(node.effect)}</Tag> : null}
    </div>
    {sections.map(([title, value]) => <section key={String(title)}>
      <h3>{String(title)}</h3>
      <p>{String(value)}</p>
    </section>)}
    {peers.length > 0 && <section>
      <h3>相关对手</h3>
      <div>{peers.map((peer) => <Tag key={String(peer.id)}>{String(peer.name)}</Tag>)}</div>
    </section>}
    <MetricReferences values={metrics} expanded={expanded} onToggle={() => setExpanded((value) => !value)} />
    <FactReferences values={facts} />
  </Card>;
}

export function ChainOverview({ business }: { business: ResearchBusiness }) {
  const api = useApiClient();
  const [state, setState] = useState<{ id: ResearchBusiness['id']; rows?: Row[]; error?: unknown }>();
  const [selected, setSelected] = useState<unknown>();
  const detailRef = useRef<HTMLDivElement>(null);
  const id = business.id;

  useEffect(() => {
    let active = true;
    void list(api, 'vi_value_chain', {
      filter: { company_id: business.company_id, business_id: id },
      appends: ['facts', 'basis_metrics', 'competitors'],
      pageSize: 100,
    }).then(({ data }) => {
      if (active) setState({ id, rows: [...data].sort((a, b) => String(a.code).localeCompare(String(b.code), 'zh-CN', { numeric: true })) });
    }, (error: unknown) => { if (active) setState({ id, error }); });
    return () => { active = false; };
  }, [api, business.company_id, id]);

  const current = state?.id === id ? state : undefined;
  if (current?.error) return <Alert type="error" showIcon message="产业链读取失败" description={failure(current.error)} />;
  if (!current?.rows) return <Skeleton active paragraph={{ rows: 5 }} />;
  const rows = current.rows;
  if (!rows.length) return <Empty description="可在「明细（编辑）」添加该业务的产业链与五力记录" />;

  const detail = rows.find((row) => row.id === selected) ?? rows.find((row) => row.position === '本公司环节') ?? rows[0];
  const nodeButtons = (nodes: Row[]) => nodes.map((row) => <button type="button" key={String(row.id)}
    aria-pressed={row.id === detail.id} onClick={() => {
      setSelected(row.id);
      if (window.matchMedia('(max-width: 900px)').matches) {
        requestAnimationFrame(() => detailRef.current?.scrollIntoView({ block: 'start' }));
      }
    }}>
    {String(row.participant)}
  </button>);

  return <div className="research-chain">
    <p className="research-chain-market"><span>竞争市场</span> {business.research_market}</p>
    <div className="research-chain-grid">
      <div>
        <section className="research-chain-section" aria-labelledby="research-chain-map">
          <h2 id="research-chain-map">产业链</h2>
          <div className="research-chain-lanes">
            {positions.map((position) => {
              const nodes = rows.filter((row) => row.position === position);
              if (!nodes.length && !shortPosition[position]) return null;
              return <div key={position}>
                <h3>{shortPosition[position] ?? position}</h3>
                <div className="research-chain-options">{nodes.length ? nodeButtons(nodes) : <small>待补充</small>}</div>
              </div>;
            })}
          </div>
        </section>
        <section className="research-chain-section" aria-labelledby="research-chain-forces">
          <h2 id="research-chain-forces">五力</h2>
          <div className="research-chain-forces">
            {forces.map((force) => {
              const nodes = rows.filter((row) => row.force === force);
              return <div key={force}>
                <h3>{force}</h3>
                <div className="research-chain-options">{nodes.length ? nodeButtons(nodes) : <small>待核验</small>}</div>
              </div>;
            })}
          </div>
        </section>
      </div>
      <div ref={detailRef}><NodeDetail key={String(detail.id)} node={detail} /></div>
    </div>
  </div>;
}
