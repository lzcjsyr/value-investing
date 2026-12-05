import React from "react";

export default async function renderBlock(ctx) {
const { React } = ctx.libs;
const { useState } = React;
const { Segmented, Table, Button, Input, InputNumber, Select, Space, Alert, Empty, Tag, theme, message } = ctx.libs.antd;
const BASES = ['时点', '单季', '半年累计', '前三季度累计', '全年', '年初至今累计', '滚动四季度'];
// 展示口径同时决定可录入的时点或时期口径。
const FLOW_BASES = BASES.filter((b) => b !== '时点');
const allowedBases = (displayBasis) => displayBasis === '时点' ? ['时点'] : FLOW_BASES;

async function listRows(name, filter, pageSize = 2000) {
  const resource = ctx.makeResource('MultiRecordResource');
  resource.setResourceName(name);
  resource.setPageSize?.(pageSize);
  if (filter) resource.setFilter?.(filter);
  await resource.refresh();
  return resource.getData() || [];
}
const num = (v, d = 2) => (v === null || v === undefined || v === '' || Number.isNaN(Number(v)) ? '—'
  : Number(v).toLocaleString('zh-CN', { minimumFractionDigits: d, maximumFractionDigits: d }));
const digits = (vals) => { const m = Math.max(0, ...vals.map((v) => Math.abs(Number(v) || 0))); return m >= 1000 ? 0 : m >= 100 ? 1 : 2; };
const yoyText = (v) => (v === null || v === undefined ? '—' : `${v >= 0 ? '+' : ''}${num(v * 100, 1)}%`);
const yoyColor = (v) => (v === null || v === undefined ? undefined : v >= 0 ? '#067647' : '#cf1322');

// 期间 → 期末日期：2026Q2、2026H1、2026、2026M09
function periodEnd(p) {
  const s = String(p || '').trim();
  let m;
  if ((m = s.match(/^(\d{4})Q([1-4])$/))) return `${m[1]}-${['03-31', '06-30', '09-30', '12-31'][m[2] - 1]}`;
  if ((m = s.match(/^(\d{4})H1$/))) return `${m[1]}-06-30`;
  if ((m = s.match(/^(\d{4})M(\d{2})$/))) { const d = new Date(Number(m[1]), Number(m[2]), 0); return `${m[1]}-${m[2]}-${String(d.getDate()).padStart(2, '0')}`; }
  if ((m = s.match(/^(\d{4})$/))) return `${m[1]}-12-31`;
  return null;
}

function Chart({ points, unit, token }) {
  const [hovered, setHovered] = useState(null);
  if (points.length < 2) {
    return <Empty image={Empty.PRESENTED_IMAGE_SIMPLE} description="这个口径的数据不足两期，画不出趋势" />;
  }
  const W = 760, H = 228, L = 60, R = 18, T = 18, B = 34;
  const vals = points.map((p) => Number(p.value));
  let lo = Math.min(...vals), hi = Math.max(...vals);
  if (lo === hi) { lo -= 1; hi += 1; }
  const pad = (hi - lo) * 0.1;
  lo -= pad;
  hi += pad;
  const x = (i) => L + (i * (W - L - R)) / (points.length - 1);
  const y = (v) => T + ((hi - v) * (H - T - B)) / (hi - lo);
  const d = digits(vals);
  const ticks = [0, 1, 2, 3].map((k) => lo + ((hi - lo) * k) / 3);
  const every = Math.max(1, Math.ceil(points.length / 8));
  const linePath = points.map((p, i) => `${i ? 'L' : 'M'}${x(i).toFixed(1)},${y(Number(p.value)).toFixed(1)}`).join(' ');
  const areaPath = `${linePath} L${x(points.length - 1).toFixed(1)},${(H - B).toFixed(1)} L${L.toFixed(1)},${(H - B).toFixed(1)} Z`;
  const activePoint = hovered != null ? points[hovered] : points[points.length - 1];
  const gradId = `metric-area-${points[0]?.id ?? 'g'}`;

  return (
    <div>
      <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', justifyContent: 'space-between', gap: 8, marginBottom: 6, fontSize: 12 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, color: token.colorTextSecondary }}>
          <span style={{ fontWeight: 600, color: token.colorText }}>{activePoint.period || activePoint.obs_date}</span>
          <span style={{ fontVariantNumeric: 'tabular-nums', fontWeight: 600, color: token.colorPrimary }}>
            {num(activePoint.value, d)} {unit || ''}
          </span>
          {activePoint.yoy !== null && activePoint.yoy !== undefined && (
            <span style={{ fontVariantNumeric: 'tabular-nums', color: yoyColor(activePoint.yoy) }}>
              同比 {yoyText(activePoint.yoy)}
            </span>
          )}
          <Tag style={{ marginInlineEnd: 0 }} color={activePoint.origin === '录入' ? 'blue' : 'default'}>{activePoint.origin}</Tag>
        </div>
        <div style={{ display: 'flex', alignItems: 'center', gap: 12, color: token.colorTextTertiary }}>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}>
            <span style={{ width: 8, height: 8, borderRadius: '50%', background: token.colorPrimary, display: 'inline-block' }} />
            手工/采集录入
          </span>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}>
            <span style={{ width: 8, height: 8, borderRadius: '50%', background: '#fff', border: `1.5px solid ${token.colorPrimary}`, display: 'inline-block' }} />
            报表公式计算
          </span>
        </div>
      </div>
      <svg viewBox={`0 0 ${W} ${H}`} style={{ width: '100%', height: 'auto', display: 'block' }} onMouseLeave={() => setHovered(null)}>
        <defs>
          <linearGradient id={gradId} x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor={token.colorPrimary} stopOpacity="0.16" />
            <stop offset="100%" stopColor={token.colorPrimary} stopOpacity="0.01" />
          </linearGradient>
        </defs>
        {ticks.map((t, k) => (
          <g key={k}>
            <line x1={L} x2={W - R} y1={y(t)} y2={y(t)} stroke={token.colorSplit} strokeDasharray={k === 0 ? undefined : '3 3'} />
            <text x={L - 8} y={y(t) + 4} fontSize="11" textAnchor="end" fill={token.colorTextTertiary}>{num(t, d)}</text>
          </g>
        ))}
        {lo < 0 && hi > 0 && (
          <line x1={L} x2={W - R} y1={y(0)} y2={y(0)} stroke={token.colorBorder} strokeWidth="1" />
        )}
        <path d={areaPath} fill={`url(#${gradId})`} />
        <path d={linePath} fill="none" stroke={token.colorPrimary} strokeWidth="2.2" strokeLinejoin="round" />
        {hovered != null && (
          <line x1={x(hovered)} x2={x(hovered)} y1={T} y2={H - B} stroke={token.colorPrimary} strokeOpacity="0.28" strokeDasharray="3 3" />
        )}
        {points.map((p, i) => {
          const isActive = hovered === i;
          return (
            <g key={p.id} style={{ cursor: 'pointer' }} onMouseEnter={() => setHovered(i)}>
              <circle cx={x(i)} cy={y(Number(p.value))} r="10" fill="transparent" />
              <circle
                cx={x(i)}
                cy={y(Number(p.value))}
                r={isActive ? 5 : 3.5}
                fill={p.origin === '录入' ? token.colorPrimary : '#fff'}
                stroke={token.colorPrimary}
                strokeWidth={isActive ? 2.2 : 1.6}
              >
                <title>{`${p.period || p.obs_date}：${num(p.value, d)} ${unit || ''}${p.yoy !== null && p.yoy !== undefined ? `（同比 ${yoyText(p.yoy)}）` : ''}｜${p.origin}`}</title>
              </circle>
              {(i % every === 0 || i === points.length - 1) ? (
                <text x={x(i)} y={H - 12} fontSize="11" textAnchor="middle" fill={token.colorTextTertiary}>
                  {p.period || String(p.obs_date || '').slice(0, 7)}
                </text>
              ) : null}
            </g>
          );
        })}
      </svg>
    </div>
  );
}

function Panel({ metric, rows, sources, reload, companyCode }) {
  const { token } = theme.useToken();
  const bases = BASES.filter((b) => rows.some((r) => r.basis === b));
  const [basis, setBasis] = useState(bases.includes(metric.display_basis) ? metric.display_basis : bases[0]);
  const [range, setRange] = useState('近 5 年');
  const allowed = allowedBases(metric.display_basis);
  const [form, setForm] = useState({ basis: allowed.includes(metric.display_basis) ? metric.display_basis : allowed[0] });
  const [saving, setSaving] = useState(false);

  const cut = new Date();
  cut.setFullYear(cut.getFullYear() - 5);
  const series = rows.filter((r) => r.basis === basis).sort((a, b) => String(a.obs_date).localeCompare(String(b.obs_date)));
  const shown = range === '全部' ? series : series.filter((r) => new Date(r.obs_date) >= cut);
  const d = digits(rows.map((r) => r.value));
  const latest = series[series.length - 1];

  const sourceOptions = (sources || []).map((s) => ({
    value: s.id,
    label: [s.code, s.title].filter(Boolean).join(' · '),
  }));

  const add = async () => {
    const end = periodEnd(form.period);
    if (!end) { message.warning('统计时间写成 2026Q3、2026H1、2026 或 2026M09'); return; }
    if (form.value === undefined || form.value === null || form.value === '') { message.warning('请填写数值'); return; }
    setSaving(true);
    try {
      await ctx.request({
        url: 'vi_observation:create',
        method: 'post',
        data: {
          metric_id: metric.id,
          period: form.period.trim(),
          basis: form.basis,
          obs_date: end,
          value: form.value,
          doc_id: form.doc_id ?? null,
          summary: form.summary || null,
        },
      });
      message.success(`已录入 ${form.period} ${form.basis}`);
      setForm({ basis: form.basis, doc_id: form.doc_id });
      await reload();
    } catch (e) {
      message.error('录入失败：' + String(e?.response?.data?.errors?.[0]?.message || e?.message || e));
    } finally { setSaving(false); }
  };

  const cardStyle = {
    background: '#fff',
    border: `1px solid ${token.colorBorderSecondary}`,
    borderRadius: 10,
    padding: '12px 14px',
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
      {/* 头部概览卡片 */}
      <div style={{ ...cardStyle, background: '#f8fafc', display: 'flex', flexDirection: 'column', gap: 8 }}>
        <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', justifyContent: 'space-between', gap: '8px 16px' }}>
          <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: 8 }}>
            {metric.code && (
              <span style={{
                fontFamily: 'var(--font-mono)', fontSize: 12, padding: '2px 7px',
                borderRadius: 5, background: '#edf3ff', color: '#175cd3', fontWeight: 600,
              }}>
                {metric.code}
              </span>
            )}
            <span style={{ fontSize: 16, fontWeight: 700, color: '#182230' }}>{metric.name}</span>
            {metric.category && <Tag style={{ marginInlineEnd: 0 }}>{metric.category}</Tag>}
            {metric.source_kind === '报表计算'
              ? <Tag color="geekblue" style={{ marginInlineEnd: 0 }}>报表计算：{metric.formula}</Tag>
              : metric.source_kind ? <Tag style={{ marginInlineEnd: 0 }}>{metric.source_kind}</Tag> : null}
          </div>
          {latest && (
            <div style={{ display: 'flex', alignItems: 'baseline', gap: 8, fontVariantNumeric: 'tabular-nums' }}>
              <span style={{ fontSize: 12, color: token.colorTextTertiary }}>最新 {latest.period || latest.obs_date}</span>
              <span style={{ fontSize: 19, fontWeight: 700, color: '#182230' }}>{num(latest.value, d)}</span>
              {metric.unit && <span style={{ fontSize: 12, color: token.colorTextSecondary }}>{metric.unit}</span>}
              {latest.yoy !== null && latest.yoy !== undefined && (
                <Tag
                  style={{ marginInlineEnd: 0, fontVariantNumeric: 'tabular-nums' }}
                  color={latest.yoy >= 0 ? 'green' : 'red'}
                >
                  同比 {yoyText(latest.yoy)}
                </Tag>
              )}
            </div>
          )}
        </div>
        {(metric.source_name || metric.notes) && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: 3, fontSize: 12, color: token.colorTextSecondary, lineHeight: 1.55, borderTop: `1px solid ${token.colorBorderSecondary}`, paddingTop: 7 }}>
            {metric.source_name && <div><span style={{ color: token.colorTextTertiary }}>取数说明：</span>{metric.source_name}</div>}
            {metric.notes && <div><span style={{ color: token.colorTextTertiary }}>口径说明：</span>{metric.notes}</div>}
          </div>
        )}
      </div>

      {/* 趋势图与历期明细 */}
      {rows.length === 0 ? (
        <div style={cardStyle}>
          <Empty description="还没有数据：可在下方录入第一期" />
        </div>
      ) : (
        <>
          <div style={cardStyle}>
            <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', justifyContent: 'space-between', gap: 8, marginBottom: 10 }}>
              <Space wrap size={8}>
                {bases.length > 1 ? <Segmented size="small" options={bases} value={basis} onChange={setBasis} /> : <Tag color="blue">{basis}</Tag>}
                <Segmented size="small" options={['近 5 年', '全部']} value={range} onChange={setRange} />
              </Space>
              <span style={{ fontSize: 12, color: token.colorTextTertiary }}>共 {series.length} 期（当前展示 {shown.length} 期）</span>
            </div>
            <Chart points={shown} unit={metric.unit} token={token} />
          </div>

          <div style={cardStyle}>
            <div style={{ fontSize: 13, fontWeight: 600, color: '#182230', marginBottom: 8 }}>
              历期明细（{basis} · {series.length} 期）
            </div>
            <Table
              size="small"
              rowKey="id"
              pagination={{ pageSize: 8, size: 'small', hideOnSinglePage: true }}
              dataSource={series.slice().reverse()}
              columns={[
                { title: '统计时间', dataIndex: 'period', width: 105, render: (v, r) => v || r.obs_date || '—' },
                {
                  title: `数值${metric.unit ? `（${metric.unit}）` : ''}`,
                  dataIndex: 'value',
                  align: 'right',
                  width: 120,
                  render: (v) => <span style={{ fontVariantNumeric: 'tabular-nums', fontWeight: 500 }}>{num(v, d)}</span>,
                },
                {
                  title: '同比',
                  dataIndex: 'yoy',
                  align: 'right',
                  width: 92,
                  render: (v) => (
                    <span style={{ fontVariantNumeric: 'tabular-nums', color: yoyColor(v) }}>
                      {yoyText(v)}
                    </span>
                  ),
                },
                { title: '取值', dataIndex: 'origin', width: 82, render: (v) => <Tag color={v === '录入' ? 'blue' : 'default'}>{v}</Tag> },
                {
                  title: '说明',
                  dataIndex: 'summary',
                  ellipsis: true,
                  render: (v) => v ? <span title={v}>{v}</span> : <span style={{ color: token.colorTextQuaternary }}>—</span>,
                },
                {
                  title: companyCode ? '来源编号' : '数据来源',
                  dataIndex: 'doc_title',
                  ellipsis: true,
                  width: 190,
                  render: (title, row) => {
                    const refs = row.source_refs || (row.source_number ? [{
                      number: row.source_number, title, publisher: row.source_publisher, url: row.source_url,
                    }] : []);
                    if (!refs.length) return companyCode ? '—' : title || '—';
                    return (
                      <Space size={[0, 4]} wrap>
                        {refs.map((ref) => {
                          const tag = <Tag color="blue" title={[ref.title, ref.publisher].filter(Boolean).join(' · ')}>{ref.number}</Tag>;
                          return /^https?:\/\//i.test(ref.url || '')
                            ? <a key={ref.number} href={ref.url} target="_blank" rel="noreferrer">{tag}</a>
                            : <span key={ref.number}>{tag}</span>;
                        })}
                      </Space>
                    );
                  },
                },
              ]}
            />
          </div>
        </>
      )}

      {/* 底部快捷录入卡片 */}
      {metric.source_kind === '自动采集' ? null : (
        <div style={{ ...cardStyle, background: '#fafbfc' }}>
          <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'baseline', justifyContent: 'space-between', gap: 6, marginBottom: 10 }}>
            <span style={{ fontSize: 13, fontWeight: 600, color: '#182230' }}>录入一期</span>
            {metric.source_kind === '报表计算' && (
              <span style={{ fontSize: 12, color: token.colorTextTertiary }}>
                录入值会覆盖报表公式算出的同期数，用于追溯调整或口径差异年份
              </span>
            )}
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(150px, 1fr))', gap: '8px 10px', marginBottom: 8 }}>
            <div>
              <div style={{ fontSize: 11, color: token.colorTextTertiary, marginBottom: 4 }}>统计时间 *</div>
              <Input
                style={{ width: '100%' }}
                placeholder={metric.display_basis === '时点' ? '如 2026Q3（季末）' : '如 2026Q3 / 2026'}
                value={form.period}
                onChange={(e) => setForm({ ...form, period: e.target.value })}
              />
            </div>
            <div>
              <div style={{ fontSize: 11, color: token.colorTextTertiary, marginBottom: 4 }}>口径</div>
              <Select
                style={{ width: '100%' }}
                options={allowed.map((b) => ({ value: b, label: b }))}
                value={form.basis}
                onChange={(v) => setForm({ ...form, basis: v })}
              />
            </div>
            <div>
              <div style={{ fontSize: 11, color: token.colorTextTertiary, marginBottom: 4 }}>数值{metric.unit ? `（${metric.unit}）` : ''} *</div>
              <InputNumber
                style={{ width: '100%' }}
                placeholder="输入数值"
                value={form.value}
                onChange={(v) => setForm({ ...form, value: v })}
              />
            </div>
            <div style={{ gridColumn: 'span 2', minWidth: 200 }}>
              <div style={{ fontSize: 11, color: token.colorTextTertiary, marginBottom: 4 }}>数据来源（可选）</div>
              <Select
                allowClear
                showSearch
                optionFilterProp="label"
                style={{ width: '100%' }}
                placeholder="搜索编号或资料名称关联信息来源"
                options={sourceOptions}
                value={form.doc_id}
                onChange={(v) => setForm({ ...form, doc_id: v })}
              />
            </div>
          </div>
          <div style={{ display: 'flex', gap: 10, alignItems: 'flex-end' }}>
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 11, color: token.colorTextTertiary, marginBottom: 4 }}>说明（可选）</div>
              <Input
                placeholder="可记录口径说明、出处页码或补充备注"
                value={form.summary}
                onChange={(e) => setForm({ ...form, summary: e.target.value })}
              />
            </div>
            <Button type="primary" loading={saving} onClick={add}>录入</Button>
          </div>
        </div>
      )}
    </div>
  );
}

try {
  const rec = await ctx.getVar('ctx.popup.record');
  const id = rec?.id;
  const companyCode = await ctx.getVar('ctx.popup.companyCode');
  if (!id) {
    ctx.render(<Alert type="info" showIcon message="没有拿到指标" />);
  } else {
    async function load() {
      const [metric] = await listRows('vi_metric', { id: { $eq: id } }, 1);
      const rows = await listRows('vi_metric_value', { metric_id: { $eq: id } });
      let targetCompanyId = metric?.company_id ?? null;
      if (targetCompanyId == null && companyCode) {
        const [company] = await listRows('vi_company', { code: { $eq: companyCode } }, 1);
        targetCompanyId = company?.id ?? null;
      }
      const sourceFilter = targetCompanyId != null
        ? { $or: [{ company_id: { $eq: targetCompanyId } }, { company_id: { $eq: null } }] }
        : { company_id: { $eq: null } };
      const sources = await listRows('vi_source', sourceFilter, 500);
      sources.sort((a, b) => String(b.publish_date || '').localeCompare(String(a.publish_date || '')) || (b.id - a.id));

      if (companyCode && metric?.company_id == null) {
        const byUrl = new Map(sources.filter((source) => source.code && source.url).map((source) => [source.url, source]));
        for (const row of rows) {
          const source = byUrl.get(row.source_url);
          if (source) row.source_refs = [{ number: source.code, title: source.title, publisher: source.publisher, url: source.url }];
        }
      }
      ctx.render(<Panel key={rows.length} metric={metric || rec} rows={rows} sources={sources} reload={load} companyCode={companyCode} />);
    }
    await load();
  }
} catch (error) {
  ctx.render(<Alert type="error" showIcon message="指标趋势读取失败" description={String(error?.message || error)} />);
}
}
