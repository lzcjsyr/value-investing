import React from "react";

export default function renderBlock(ctx) {
const spec = {"x": "period", "y": "毛利率（%）", "group": "口径", "label": "单季毛利率：太阳纸业 vs 七家同业中位数", "kind": "line", "unit": "%", "labels": {"手机×AIoT 分部收入": "手机×AIoT", "智能电动汽车及AI分部收入": "汽车及 AI", "生态经营利润（推算）": "手机×AIoT（推算）", "汽车及AI分部经营损益": "汽车及 AI（含 AI 投入）", "智能手机毛利率": "手机", "IoT毛利率": "IoT", "互联网服务毛利率": "互联网", "汽车及AI分部毛利率": "汽车及 AI"}, "scale": false};
const rows = (ctx.data?.objects || []).map((r) => ({...r, [spec.group]: spec.labels?.[r[spec.group]] || r[spec.group]}));
const categories = [...new Set(rows.map((r) => String(r[spec.x])))];
const names = [...new Set(rows.map((r) => spec.group ? String(r[spec.group]) : spec.label))];
const colors = ['#5470c6', '#2b9d8f', '#d99044', '#66758a', '#9b72b0'];
const fixedColors = {'隐含收益率': '#5470c6', '现金支持口径': '#2b9d8f', '要求收益率': '#66758a', '悲观': '#d99044', '基准': '#5470c6', '乐观': '#2b9d8f', '市场价': '#66758a'};
const zoom = categories.length > 45;
return {
  animation: false,
  grid: {left: 12, right: 22, top: 48, bottom: zoom ? 54 : 18, containLabel: true},
  legend: {top: 0, type: 'scroll', textStyle: {fontSize: 11}},
  tooltip: {trigger: 'axis', valueFormatter: (v) => v === null ? '—' : `${Number(v).toLocaleString('zh-CN', {maximumFractionDigits: spec.digits ?? 2})} ${spec.unit}`},
  xAxis: {type: 'category', data: categories, boundaryGap: spec.kind === 'bar',
    axisLabel: {hideOverlap: true, formatter: (v) => /^\d{4}Q/.test(v) ? v.slice(2) : v}, axisTick: {alignWithLabel: true}},
  yAxis: {type: 'value', name: spec.unit, scale: spec.scale || false, splitLine: {lineStyle: {color: '#edf0f4'}}},
  dataZoom: zoom ? [{type: 'inside'}, {type: 'slider', height: 18, bottom: 8, showDetail: false}] : [],
  series: names.map((name, i) => ({name, type: spec.kind, barMaxWidth: 30,
    showSymbol: categories.length < 25, symbolSize: 5, connectNulls: false,
    itemStyle: {color: fixedColors[name] || colors[i % colors.length]},
    lineStyle: {width: 2, type: /市场价|要求收益率/.test(name) ? 'dashed' : 'solid'},
    data: categories.map((category) => {
      const row = rows.find((r) => String(r[spec.x]) === category && (!spec.group || String(r[spec.group]) === name));
      return row && row[spec.y] !== null && row[spec.y] !== undefined ? Number(row[spec.y]) : null;
    }),
  })),
};
}
