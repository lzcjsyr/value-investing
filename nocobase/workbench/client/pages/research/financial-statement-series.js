const profit = '利润表';
const cashFlow = '现金流量表';
const balance = '资产负债表';

const domesticDebt = [
  '短期借款',
  '应付短期债券',
  '一年内到期的非流动负债',
  '长期借款',
  '应付债券',
  '租赁负债',
];
const tencentDebt = [
  '短期借款',
  '长期借款',
  '应付票据（流动）',
  '应付票据（非流动）',
  '租赁负债（流动）',
  '租赁负债（非流动）',
];
const stock = new Set(['cash', 'interest_debt', 'liability_ratio', 'equity_total', 'equity_parent']);

export function financialStatementSeries(rows, companyCode) {
  const tencent = companyCode === '01698.HK';
  const xiaomi = companyCode === '01810.HK';
  const periods = new Map();
  for (const row of rows) {
    if (
      !/^\d{4}Q[1-4]$/.test(row.period) ||
      !Number.isFinite(row.amount) ||
      (row.unit && row.unit !== '亿元')
    )
      continue;
    if (!periods.has(row.period)) periods.set(row.period, {});
    const statements = periods.get(row.period);
    (statements[row.stmt] ??= new Map()).set(row.item, row.amount);
  }

  const cumulative = {};
  for (const [period, statements] of periods) {
    const get = (statement, ...items) =>
      items
        .map((item) => statements[statement]?.get(item))
        .find((value) => value !== undefined);
    const sum = (statement, items, absolute = false) => {
      const values = items
        .map((item) => get(statement, item))
        .filter((value) => value !== undefined);
      return values.length
        ? values.reduce(
            (total, value) => total + (absolute ? Math.abs(value) : value),
            0,
          )
        : undefined;
    };
    const absolute = (value) =>
      value === undefined ? undefined : Math.abs(value);
    const revenue = get(profit, '营业收入', '营业额', '营业总收入');
    const cost = get(profit, '营业成本', '销售成本');
    const grossProfit = get(profit, '毛利');
    const cash = get(balance, '货币资金', '现金及现金等价物', '现金及等价物');
    const deposits = sum(balance, ['短期存款', '中长期存款']);
    const capex = get(
      cashFlow,
      '购建固定资产、无形资产和其他长期资产所支付的现金',
    );
    const assets = get(balance, '资产总计', '总资产');
    const liabilities = get(balance, '负债合计', '总负债');
    cumulative[period] = {
      liability_ratio: assets > 0 && liabilities !== undefined ? liabilities / assets : undefined,
      revenue,
      cost_of_sales:
        tencent && revenue !== undefined && grossProfit !== undefined
          ? revenue - grossProfit
          : absolute(cost),
      np_parent: get(
        profit,
        '归属于母公司所有者的净利润',
        '归属于母公司股东的净利润',
        '股东应占溢利',
      ),
      cfo: get(
        cashFlow,
        '经营活动产生的现金流量净额',
        '经营活动现金流量净额',
        '经营业务现金净额',
      ),
      capex:
        absolute(capex) ??
        sum(
          cashFlow,
          tencent
            ? ['购置物业厂房及设备', '购置无形资产', '购置土地使用权']
            : ['购建固定资产', '购建无形资产及其他资产'],
          true,
        ),
      cash: cash === undefined ? undefined : cash + (deposits ?? 0),
      interest_debt: sum(
        balance,
        tencent
          ? tencentDebt
          : xiaomi
            ? ['短期贷款', '长期贷款']
            : domesticDebt,
      ),
      equity_total: get(balance, '总权益', '所有者权益合计', '股东权益合计'),
      equity_parent: get(balance, '归属于母公司股东权益合计', '股东权益'),
      dividend_total: tencent
        ? sum(
            cashFlow,
            ['支付给母公司股东的股息', '回购普通股支付的款项'],
            true,
          )
        : undefined,
    };
  }

  const fields = [
    'revenue',
    'cost_of_sales',
    'np_parent',
    'cfo',
    'capex',
    'cash',
    'interest_debt',
    'liability_ratio',
    'equity_total',
    'equity_parent',
    'dividend_total',
  ];
  const annual = Object.fromEntries(fields.map((field) => [field, {}]));
  const ttm = Object.fromEntries(fields.map((field) => [field, {}]));
  for (const [period, values] of Object.entries(cumulative)) {
    const year = Number(period.slice(0, 4));
    const yearEnd = period.endsWith('Q4');
    for (const field of fields) {
      const value = values[field];
      if (value === undefined) continue;
      if (yearEnd) annual[field][year] = value;
      if (stock.has(field) || yearEnd) {
        ttm[field][period] = value;
      } else {
        const previousAnnual = cumulative[`${year - 1}Q4`]?.[field];
        const previousComparable =
          cumulative[`${year - 1}${period.slice(4)}`]?.[field];
        if (previousAnnual !== undefined && previousComparable !== undefined)
          ttm[field][period] = value + previousAnnual - previousComparable;
      }
    }
  }
  return { annual, cumulative, ttm, stock };
}

const tencentStatementSubtotals = {
  资产负债表: [
    '非流动资产合计', '流动资产合计', '总资产',
    '归属于母公司股东权益合计', '总权益',
    '非流动负债合计', '流动负债合计', '总负债', '总权益及总负债',
  ],
  利润表: [
    '营业收入', '毛利', '经营费用合计', '经营利润',
    '税前利润', '净利润', '非控股权益应占净利润', '稀释每股收益',
  ],
  现金流量表: [
    '经营活动现金流量净额', '投资活动现金流量净额',
    '融资活动现金流量净额', '期末现金及现金等价物',
  ],
};

export function tencentStatementOrder(statement, rows, periods) {
  const subtotals = tencentStatementSubtotals[statement];
  const byPeriod = new Map(periods.map((period) => [period, []]));
  for (const row of rows) byPeriod.get(row.period)?.push(row);

  const merged = Array.from({ length: subtotals.length + 1 }, () => []);
  const placed = new Set();
  const presentSubtotals = new Set();

  // The newest displayed report sets the order. Older lines are inserted
  // beside their nearest following line within the same section.
  for (const entries of byPeriod.values()) {
    entries.sort((a, b) => a.seq - b.seq);
    const sections = merged.map(() => []);
    let section = 0;
    for (const { item } of entries) {
      const subtotal = subtotals.indexOf(item);
      if (subtotal >= 0) {
        presentSubtotals.add(item);
        section = subtotal + 1;
      } else {
        sections[section].push(item);
      }
    }
    sections.forEach((items, index) => {
      const ordered = merged[index];
      // Start with all lines in a section the first time it appears.
      if (!ordered.length) {
        for (const item of items) {
          if (placed.has(item)) continue;
          ordered.push(item);
          placed.add(item);
        }
        return;
      }
      let next = ordered.length;
      for (const item of items.toReversed()) {
        if (placed.has(item)) {
          const position = ordered.indexOf(item);
          if (position >= 0) next = position;
          continue;
        }
        ordered.splice(next, 0, item);
        placed.add(item);
      }
    });
  }

  return merged.flatMap((items, index) => presentSubtotals.has(subtotals[index])
    ? [...items, subtotals[index]]
    : items);
}
