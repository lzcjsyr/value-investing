import fileUi from '../extensions/nocobase-file-component-ui/locales/en-US.js';
import type { LocaleResource } from '@nocobase/i18n';

import systemEnUS from './system/en-US.js';

const enUS = {
  // The template's own copy: the shell, the sign-in pages, shared components and the homepage. Keep it in
  // `./system/` so a template upgrade can replace it without touching the application's copy below.
  ...systemEnUS,
  ...fileUi,
  cashFlowStatement: {
    operating: 'Operating activities',
    investing: 'Investing activities',
    financing: 'Financing activities',
    cashReconciliation: 'Changes in cash and cash equivalents',
  },
  balanceSheet: {
    assets: 'Assets',
    nonCurrentAssets: 'Non-current assets',
    currentAssets: 'Current assets',
    equity: 'Equity',
    liabilities: 'Liabilities',
    nonCurrentLiabilities: 'Non-current liabilities',
    currentLiabilities: 'Current liabilities',
  },
  fitScore: {
    title: 'Value-investing fit',
    edit: 'Edit scores',
    editDimension: 'Edit this dimension',
    dimension: 'Dimension',
    score: 'Score (0–5)',
    rationale: 'Rationale and evidence',
    counter: 'Counterevidence',
    progress: '{{rated}} of {{total}} dimensions scored',
    unscored: 'Unscored',
    weaknesses: 'Weaknesses',
    noWeaknesses: 'No dimensions scored 0–2',
    compound: 'Fits a compounding framework',
    suitable: 'Fits, pending value classification',
    limited: 'Generally falls short',
    invalidScore: 'Enter a whole number from 0 to 5',
    companyMissing: 'The company record could not be found',
  },
  researchAnalysis: {
    edit: 'Edit',
    basisMetrics: 'Supporting metrics',
    facts: 'Supporting facts',
    moreMetrics: 'Show all {{count}} metrics ({{hidden}} more)',
    fewerMetrics: 'Show fewer metrics',
    loadFailed: 'Could not load records',
    empty: 'Add records in the details tab',
    otherNodes: 'Other nodes',
    unclassified: 'Unclassified',
    relatedJudgments: 'Related assumptions',
    autoCheck: 'Automated check',
    unconfigured: 'Not configured',
    riskMatrix: 'Risk matrix',
    riskAxes: 'Likelihood / Impact',
    riskCheck: 'Company risk check',
    warningMetrics: 'Early warning indicators',
    judgments: 'Assumptions',
    judgmentStatus: 'Filter by assumption status',
    allStatuses: 'All statuses',
    emptyStatus: 'No records for this status',
    basisMoats: 'Supporting competitive advantages',
    trackingMetrics: 'Tracking metrics',
    relatedRisks: 'Related risks',
    valuationUsage: 'Used in valuation',
    adoptedWithoutValuation: 'Adopted, with no references in valuation inputs yet',
    assetValue: '① Asset value',
    earningPower: '② Earning power',
    growthValue: '③ Growth value',
    independentAssets: '④ Independent assets',
    unclassifiedAsset: 'Asset item',
    valuationItem: 'Item #{{id}}',
    growthRateSummary: 'Growth {{value}}',
    ronicSummary: 'RONIC {{value}}',
    advantageYearsSummary: 'Advantage period (years) {{years}}',
    perpetualAdvantage: 'Perpetual advantage period',
    mainCompetitors: 'Main competitors in this business',
    noCompetitors: 'No competitors recorded for this business',
    competitorsLoadFailed: 'Could not load competitors',
    source: 'Source',
    bargainingPower: 'Bargaining power',
    nodeTrend: 'Trend',
    market: 'Competitive market',
    verticalChain: 'Vertical value chain',
    horizontalCompetition: 'Horizontal competition',
    competitionSummary: 'Competitive landscape summary',
    noCompetitionSummary: 'Add concentration, pricing dynamics, or other significant competitive changes.',
    noParticipants: 'No external participants',
    moatScope: 'Moat scope',
    allMoatScopes: 'All scopes',
    groupMoatScope: 'Group level',
    competitorSegment: 'Segment',
    competitorScale: 'Scale',
    competitorGrossMargin: 'Gross margin',
    competitorGrowth: 'Growth',
    competitorPayingRate: 'Paying rate or penetration',
    competitorPrice: 'Price',
    competitorAsOf: 'As of',
    competitorStrategy: 'Strategy',
    competitorComparison: 'Strengths and weaknesses relative to the company',
  },
  tableNotes: {
    title: 'Table notes',
    purpose: 'Purpose',
    storage: 'Database base table',
    outgoing: 'Reference sources',
    incoming: 'Referenced by',
    fields: 'This table’s fields',
    method: 'Reference type',
    sourceGroup: 'Source group',
    sourcePage: 'Source page',
    sourceTab: 'Source tab',
    group: 'Sidebar group',
    page: 'Page',
    tab: 'Tab',
    referenceFields: 'Referencing fields',
    none: 'None',
    association: 'Association',
    calculated: 'Calculated',
    display: 'Displayed',
  },
  // The application's copy goes here, one group per feature. A shared group such as `navigation` is extended by
  // spreading the system one first, `navigation: { ...systemEnUS.navigation, orders: 'Orders' }`, since a group
  // written here replaces the system group of the same name rather than merging with it.
};

/**
 * The shape every locale of this application follows, derived from the English wording above.
 *
 * Anything a plugin does not translate falls back to this namespace, so a term defined here is reused everywhere
 * without each plugin repeating it.
 */
export type AppResource = LocaleResource<typeof enUS>;

export default enUS;
