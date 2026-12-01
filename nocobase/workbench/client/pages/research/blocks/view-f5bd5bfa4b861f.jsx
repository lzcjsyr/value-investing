import React from "react";

export default async function renderBlock(ctx) {
const raw = await ctx.getVar('ctx.record.trend');
let points = [];
try {
  points = JSON.parse(raw || '[]');
} catch (e) {
  points = [];
}
const rows = points.filter((p) => Number.isFinite(Number(p[1])));
if (rows.length < 2) {
  ctx.render(<span style={{ color: '#bfbfbf' }}>{rows.length ? `仅 ${rows[0][0]} 一期` : '—'}</span>);
  return;
}
const vals = rows.map((p) => Number(p[1]));
const W = 140;
const H = 30;
const pad = 3;
const min = Math.min(...vals);
const max = Math.max(...vals);
const span = max - min || 1;
const xy = vals.map((v, i) => [pad + (i * (W - 2 * pad)) / (vals.length - 1), H - pad - ((v - min) / span) * (H - 2 * pad)]);
const path = xy.map(([x, y], i) => `${i ? 'L' : 'M'}${x.toFixed(1)},${y.toFixed(1)}`).join(' ');
const last = xy[xy.length - 1];
const first = rows[0];
const end = rows[rows.length - 1];
const fmt = (v) => Number(v).toLocaleString('zh-CN', { maximumFractionDigits: 2 });
const tip = `${first[0]} → ${end[0]}：${fmt(first[1])} → ${fmt(end[1])}（共 ${rows.length} 期）`;
ctx.render(
  <div title={tip} style={{ lineHeight: 1 }}>
    <svg width={W} height={H} viewBox={`0 0 ${W} ${H}`} style={{ display: 'block' }}>
      <path d={path} fill="none" stroke="#5470c6" strokeWidth={1.5} strokeLinejoin="round" />
      <circle cx={last[0]} cy={last[1]} r={2.5} fill="#5470c6" />
    </svg>
    <div style={{ fontSize: 11, color: '#8c8c8c', marginTop: 2 }}>{`${first[0]}—${end[0]}`}</div>
  </div>,
);
}
