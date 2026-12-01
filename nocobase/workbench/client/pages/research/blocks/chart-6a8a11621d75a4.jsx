import React from "react";

export default function renderBlock(ctx) {
const rows = ctx.data?.objects || [];
const spec = {"x": "period", "y": "同比（%）", "group": "项目", "kind": "line", "unit": "%", "names": ["会员订阅", "社交娱乐", "营业收入"], "colors": ["#5470c6", "#d99044", "#66758a"]};
const categories = [...new Set(rows.map((row) => String(row[spec.x])))];
const names = spec.names || [...new Set(rows.map((row) => spec.group ? String(row[spec.group]) : spec.label))];
const colors = spec.colors || ['#5470c6', '#2b9d8f', '#d99044', '#66758a'];
const numeric = (value) => value === null || value === undefined ? null : Number(value);
const series = names.map((name, index) => ({
  name,
  type: spec.kind,
  stack: spec.stack ? 'total' : undefined,
  barMaxWidth: 32,
  connectNulls: false,
  showSymbol: categories.length < 30,
  symbolSize: 5,
  lineStyle: { width: 2 },
  itemStyle: { color: colors[index % colors.length] },
  data: categories.map((category) => {
    const row = rows.find((item) => String(item[spec.x]) === category && (!spec.group || String(item[spec.group]) === name));
    return row ? numeric(row[spec.y]) : null;
  }),
}));
return {
  animation: false,
  grid: { left: 12, right: 22, top: 44, bottom: spec.note ? 42 : 16, containLabel: true },
  legend: { top: 0, type: 'scroll', textStyle: { fontSize: 12 } },
  tooltip: { trigger: 'axis', valueFormatter: (v) => v === null ? '—' : `${Number(v).toFixed(spec.digits ?? 1)} ${spec.unit}` },
  xAxis: {
    type: 'category',
    data: categories,
    boundaryGap: spec.kind === 'bar',
    axisLabel: { hideOverlap: true, formatter: (v) => /^\d{4}Q/.test(v) ? v.slice(2) : v },
    axisTick: { alignWithLabel: true },
  },
  yAxis: { type: 'value', min: spec.min, max: spec.max, name: spec.unit, splitLine: { lineStyle: { color: '#edf0f4' } } },
  graphic: spec.note ? [{ type: 'text', left: 'center', bottom: 0, style: { text: spec.note, fill: '#8c8c8c', fontSize: 11 } }] : [],
  series,
};
}
