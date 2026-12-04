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
