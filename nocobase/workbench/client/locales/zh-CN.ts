import fileUi from '../extensions/nocobase-file-component-ui/locales/zh-CN.js';
import type { AppResource } from './en-US.js';
import systemZhCN from './system/zh-CN.js';

const zhCN: AppResource = {
  // The template's own copy; see `./en-US.ts`.
  ...systemZhCN,
  ...fileUi,
  cashFlowStatement: {
    operating: '经营活动',
    investing: '投资活动',
    financing: '融资活动',
    cashReconciliation: '现金及现金等价物变动',
  },
  balanceSheet: {
    assets: '资产',
    nonCurrentAssets: '非流动资产',
    currentAssets: '流动资产',
    equity: '权益',
    liabilities: '负债',
    nonCurrentLiabilities: '非流动负债',
    currentLiabilities: '流动负债',
  },
  fitScore: {
    title: '价投适配度',
    edit: '编辑评分',
    editDimension: '编辑此维度',
    dimension: '维度',
    score: '评分（0–5）',
    rationale: '理由与证据',
    counter: '反证',
    progress: '已评 {{rated}} / {{total}} 个维度',
    unscored: '待评分',
    weaknesses: '短板',
    noWeaknesses: '暂无 0–2 分维度',
    compound: '适合复利框架',
    suitable: '合适，需明确价值类型',
    limited: '通常不符合价投标准',
    invalidScore: '请输入 0 到 5 的整数',
    companyMissing: '找不到这家公司的评分主体',
  },
  tableNotes: {
    title: '表格说明',
    purpose: '功能定位',
    storage: '数据库基本表',
    outgoing: '引用来源',
    incoming: '被引用情况',
    fields: '本表的列',
    method: '引用方式',
    sourceGroup: '来源分组',
    sourcePage: '来源页面',
    sourceTab: '来源标签页',
    group: '左侧分组',
    page: '页面',
    tab: '标签页',
    referenceFields: '引用列',
    none: '无',
    association: '关联',
    calculated: '自动计算',
    display: '展示引用',
  },
};

export default zhCN;
