import React from "react";

export default function renderBlock(ctx) {
const rows = ctx.data?.objects || [];
return {
  animation: false,
  grid: { left: 12, right: 20, top: 30, bottom: 40, containLabel: true },
  tooltip: { trigger: 'axis', valueFormatter: (v) => `${Number(v).toFixed(1)}%` },
  xAxis: { type: 'category', data: rows.map((row) => row.year) },
  yAxis: { type: 'value', name: '%', splitLine: { lineStyle: { color: '#edf0f4' } } },
  graphic: [{ type: 'text', left: 'center', bottom: 0, style: {
    text: '（当年实付股息＋现金回购）÷ 同年归母利润；非持股收益率', fill: '#8c8c8c', fontSize: 11,
  } }],
  series: [{ name: '现金回报占归母利润', type: 'bar', barMaxWidth: 42,
    itemStyle: { color: '#5470c6' },
    label: { show: true, position: 'top', formatter: (p) => `${Number(p.value).toFixed(1)}%` },
    data: rows.map((row) => row['%'] === null ? null : Number(row['%'])) }],
};
}
