import React from "react";

export default function renderBlock(ctx) {
const rows = ctx.data?.objects || [];
return {
  animation: false,
  grid: { left: 12, right: 30, top: 16, bottom: 12, containLabel: true },
  tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' } },
  xAxis: { type: 'value', min: 0, max: 5, interval: 1, splitLine: { lineStyle: { color: '#edf0f4' } } },
  yAxis: { type: 'category', inverse: true, data: rows.map((row) => row['维度']), axisTick: { show: false } },
  series: [{ name: '评分', type: 'bar', barMaxWidth: 22, itemStyle: { color: '#5470c6' },
    label: { show: true, position: 'right' }, data: rows.map((row) => Number(row['评分'])) }],
};
}
