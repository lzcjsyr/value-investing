import { useTranslation } from '@nocobase/i18n/client';
import zhCN from '../../locales/zh-CN.js';
import { financialStatementSeries, tencentStatementOrder } from './financial-statement-series.js';

const balanceHeadingsAfter = new Map([
  ['非流动资产合计', [['currentAssets', 'balance-subsection']]],
  ['总资产', [['equity', 'balance-section']]],
  ['总权益', [['liabilities', 'balance-section'], ['nonCurrentLiabilities', 'balance-subsection']]],
  ['非流动负债合计', [['currentLiabilities', 'balance-subsection']]],
]);

const cashFlowHeadingsAfter = new Map([
  ['经营活动现金流量净额', [['investing', 'balance-section']]],
  ['投资活动现金流量净额', [['financing', 'balance-section']]],
  ['融资活动现金流量净额', [['cashReconciliation', 'balance-section']]],
]);

export default async function renderBlock(ctx, COMPANY, DISCLOSURES = {}) {

  const React = ctx.libs.React;
  const { Table, Segmented, Select, Space, Typography, Card, Row, Col, Empty, Popover, theme } = ctx.libs.antd;
  const { Text } = Typography;
  const STMTS = ['资产负债表', '利润表', '现金流量表'];
  // 合计、小计与关键利润、现金行：加粗加底色，“关键科目”只列这些
  const BOLD = /(经营利润|税前利润|现金流量净额|现金及现金等价物净变动|每股收益|合计|总计|小计|毛利|净利润|净资产|净增加额|现金净额|溢利|利润总额|营业利润|营业总收入|营业总成本|营业收入|营业额|总资产|总负债|总权益|经营业务现金净额|经营活动产生的现金流量净额|投资活动产生的现金流量净额|筹资活动产生的现金流量净额|期初现金|期末现金|货币资金|现金及现金等价物)$/;
  const get = async (url, params) => (await ctx.request({ url, params }))?.data?.data;
  const listOf = async (name, params = {}) => (await get(`${name}:list`, { pageSize: 2000, ...params })) || [];
  const fetchAll = async (name, filter, sort) => {
    const rows = [];
    for (let page = 1; ; page += 1) {
      const batch = await listOf(name, { filter: JSON.stringify(filter), sort, page, pageSize: 2000 });
      rows.push(...batch);
      if (batch.length < 2000) break;
    }
    return rows;
  };
  const cos = await listOf('vi_company', { filter: JSON.stringify({ code: { $eq: COMPANY } }) });
  if (!cos.length) {
    ctx.render(<Text type="danger">未找到公司 {COMPANY}</Text>);
    return;
  }
  const co = cos[0];
  const debtLabel = COMPANY === '01810.HK' ? '借款' : '带息负债';
  const UNIT = `${co.currency && co.currency !== '人民币' ? co.currency : ''}亿元`;

  const [bsRows, isRows, cfRows] = await Promise.all(STMTS.map((s) => fetchAll('vi_fin_stmt', { company_id: { $eq: co.id }, stmt: { $eq: s } }, 'period_end')));

  const { annual, cumulative, ttm, stock: STOCK } = financialStatementSeries([...bsRows, ...isRows, ...cfRows], COMPANY);
  const yearsAll = Object.keys(annual.revenue).sort();
  const years = yearsAll.slice(-10);
  const lastKey = (obj) => Object.keys(obj).sort().pop();
  const prevYearPeriod = (p) => (/^\d{4}Q\d$/.test(p) ? `${Number(p.slice(0, 4)) - 1}${p.slice(4)}` : String(Number(p) - 1));
  const div = (a, b) => (a === undefined || b === undefined || a === null || b === null || b === 0 ? undefined : a / b);
  const minus = (a, b) => (a === undefined || b === undefined ? undefined : a - b);

  // 卡片取“最近四个季度”（有报表季度数据时），否则取最近完整年度；同比与同一口径的上年同期比
  const pick = (f) => {
    const t = lastKey(ttm[f]), y = lastKey(annual[f]);
    if (t && (!y || t > `${y}Q4` || STOCK.has(f))) {
      const p = prevYearPeriod(t);
      return { v: ttm[f][t], prev: ttm[f][p], label: STOCK.has(f) ? `${t} 末` : `截至 ${t} 的四个季度`, cmp: STOCK.has(f) ? `${p} 末` : `上年同期（截至 ${p}）`, src: ttm[f], key: t };
    }
    if (y) return { v: annual[f][y], prev: annual[f][String(Number(y) - 1)], label: `${y} 年`, cmp: `${Number(y) - 1} 年`, src: annual[f], key: y };
    return null;
  };
  const rev = pick('revenue');
  const at = (f, key, isTtm) => (isTtm ? ttm[f][key] : annual[f][key]);
  const revTtm = rev && rev.src === ttm.revenue;
  const prevKey = rev ? (revTtm ? prevYearPeriod(rev.key) : String(Number(rev.key) - 1)) : null;
  const gm = (k) => { const r = at('revenue', k, revTtm), c = at('cost_of_sales', k, revTtm); return r && c !== undefined ? 1 - c / r : undefined; };
  const npNow = rev && at('np_parent', rev.key, revTtm), npPrev = rev && at('np_parent', prevKey, revTtm);
  const cfoNow = rev && at('cfo', rev.key, revTtm), cfoPrev = rev && at('cfo', prevKey, revTtm);
  let fcfNow = rev && minus(at('cfo', rev.key, revTtm), at('capex', rev.key, revTtm));
  let fcfPrev = rev && minus(at('cfo', prevKey, revTtm), at('capex', prevKey, revTtm));
  let fcfLabel = rev?.label, fcfCmp = rev ? (revTtm ? `较上年同期（截至 ${prevKey}）` : `较 ${prevKey} 年`) : '';
  if (fcfNow === undefined) {      // 资本开支没有同口径的季度数时，退回最近完整年度
    const fy = [...yearsAll].reverse().find((yy) => annual.cfo[yy] !== undefined && annual.capex[yy] !== undefined);
    if (fy) {
      fcfNow = minus(annual.cfo[fy], annual.capex[fy]);
      fcfPrev = minus(annual.cfo[String(Number(fy) - 1)], annual.capex[String(Number(fy) - 1)]);
      fcfLabel = `${fy} 年`;
      fcfCmp = `较 ${Number(fy) - 1} 年`;
    }
  }
  const bsKey = Object.keys(ttm.cash).sort().reverse().find((period) => ttm.interest_debt[period] !== undefined);
  const netAssets = pick('equity_total');
  const liabilityRatio = pick('liability_ratio');
  const interestDebt = pick('interest_debt');
  const netCash = bsKey ? minus(ttm.cash[bsKey], ttm.interest_debt[bsKey]) : undefined;
  const lastY = [...years].reverse().find((y) => annual.np_parent[y] !== undefined && annual.equity_parent[y] !== undefined && annual.equity_parent[String(Number(y) - 1)] !== undefined);
  const roe = lastY ? div(annual.np_parent[lastY], (annual.equity_parent[lastY] + annual.equity_parent[String(Number(lastY) - 1)]) / 2) : undefined;
  const divY = [...years].reverse().find((y) => annual.dividend_total[y] !== undefined);

  const num = (v, d = 1) => (v === undefined || v === null || Number.isNaN(v) ? '—' : v.toLocaleString('zh-CN', { minimumFractionDigits: d, maximumFractionDigits: d }));
  const pct = (v, d = 1) => (v === undefined ? '—' : `${num(v * 100, d)}%`);
  const growth = (a, b) => (a === undefined || b === undefined || !b || b < 0 ? undefined : a / b - 1);

  const cardBackground = {
    balance: '#edf4ff',
    earnings: '#edf7f0',
    cashFlow: '#fff6e7',
    returns: '#f4effb',
  };
  const Kpi = ({ title, value, suffix, note, change, changeLabel, token, category }) => (
    <Card size="small" styles={{ body: { padding: '12px 14px' } }} style={{ height: '100%', background: cardBackground[category] }}>
      <div style={{ fontSize: 13, color: token.colorTextSecondary }}>{title}</div>
      <div style={{ fontSize: 24, fontWeight: 600, lineHeight: 1.4 }}>{value}<span style={{ fontSize: 13, fontWeight: 400, marginLeft: 4 }}>{suffix}</span></div>
      {change !== undefined ? (
        <div style={{ fontSize: 12, color: change >= 0 ? '#389e0d' : '#cf1322' }}>{change >= 0 ? '▲' : '▼'} {changeLabel}</div>
      ) : <div style={{ fontSize: 12 }}>&nbsp;</div>}
      <div style={{ fontSize: 12, color: token.colorTextTertiary, marginTop: 2 }}>{note}</div>
    </Card>
  );

  // 通用组合图：柱＝金额（左轴），线＝比率（右轴，%）。鼠标移到某一年（整列都可以），高亮这一列并浮出当年各项数值
  const Combo = ({ title, cats, bars = [], lines = [], token, note }) => {
    const [hover, setHover] = React.useState(null);
    const W = 560, H = 240, L = 52, R = 46, T = 16, B = 30;
    const vals = bars.flatMap((b) => cats.map((c) => b.values[c])).filter((v) => v !== undefined && v !== null);
    if (!cats.length || !vals.length) return <Card size="small" title={title}><Empty image={Empty.PRESENTED_IMAGE_SIMPLE} description="数据不足" /></Card>;
    let lo = Math.min(0, ...vals), hi = Math.max(0, ...vals);
    if (hi === lo) hi = lo + 1;
    const pv = lines.flatMap((l) => cats.map((c) => l.values[c])).filter((v) => v !== undefined && v !== null);
    let plo = pv.length ? Math.min(0, ...pv) : 0, phi = pv.length ? Math.max(...pv) : 1;
    if (phi === plo) phi = plo + 0.1;
    const gw = (W - L - R) / cats.length, bw = Math.min(26, (gw * 0.75) / Math.max(1, bars.length));
    const y = (v) => T + ((hi - v) * (H - T - B)) / (hi - lo);
    const py = (v) => T + ((phi - v) * (H - T - B)) / (phi - plo);
    const cx = (i) => L + gw * i + gw / 2;
    const ticks = [0, 1, 2, 3].map((k) => lo + ((hi - lo) * k) / 3);
    const has = (v) => v !== undefined && v !== null;
    const dim = (i) => (hover === null || hover === i ? 1 : 0.4);
    const c = hover === null ? null : cats[hover];
    const interim = (period) => period.includes('Q');
    const axisLabel = (period) => period.replace(/Q2$/, 'H1');
    const left = hover === null ? 0 : (cx(hover) / W) * 100;
    return (
      <Card size="small" title={title} extra={<span style={{ fontSize: 12, color: token.colorTextTertiary }}>{note}</span>}>
        <div style={{ position: 'relative' }} onMouseLeave={() => setHover(null)}>
          <svg viewBox={`0 0 ${W} ${H}`} style={{ width: '100%', height: 'auto', display: 'block' }}>
            {hover !== null ? <rect x={L + gw * hover} y={T} width={gw} height={H - T - B} fill={token.colorFillSecondary} /> : null}
            {ticks.map((t, k) => (
              <g key={k}>
                <line x1={L} x2={W - R} y1={y(t)} y2={y(t)} stroke={token.colorSplit} />
                <text x={L - 6} y={y(t) + 4} fontSize="12" textAnchor="end" fill={token.colorTextTertiary}>{num(t, Math.abs(hi) >= 100 ? 0 : 1)}</text>
              </g>
            ))}
            <line x1={L} x2={W - R} y1={y(0)} y2={y(0)} stroke={token.colorTextQuaternary} />
            {cats.map((cat, i) => (
              <g key={cat} opacity={dim(i)}>
                {bars.map((b, j) => {
                  const v = b.values[cat];
                  if (!has(v)) return null;
                  const x = cx(i) - (bars.length * bw) / 2 + j * bw;
                  return <rect key={b.name} x={x} y={Math.min(y(v), y(0))} width={bw - 2} height={Math.max(1, Math.abs(y(v) - y(0)))} fill={b.color} rx="2" />;
                })}
                <text x={cx(i)} y={H - 10} fontSize="12" textAnchor="middle" fill={hover === i ? token.colorText : token.colorTextTertiary}
                  fontWeight={hover === i || interim(cat) ? 600 : 400}>{axisLabel(cat)}</text>
              </g>
            ))}
            {lines.map((l) => {
              const pts = cats.map((cat, i) => [i, l.values[cat]]).filter(([, v]) => has(v));
              return (
                <g key={l.name}>
                  <path d={pts.map(([i, v], k) => `${k ? 'L' : 'M'}${cx(i).toFixed(1)},${py(v).toFixed(1)}`).join(' ')} fill="none" stroke={l.color} strokeWidth="2" />
                  {pts.map(([i, v]) => <circle key={i} cx={cx(i)} cy={py(v)} r={hover === i ? 5 : 3} fill={hover === i ? l.color : '#fff'} stroke={l.color} strokeWidth="1.5" />)}
                </g>
              );
            })}
            {lines.length ? [0, 1, 2].map((k) => {
              const t = plo + ((phi - plo) * k) / 2;
              return <text key={k} x={W - R + 6} y={py(t) + 4} fontSize="12" fill={token.colorTextTertiary}>{pct(t, 0)}</text>;
            }) : null}
            {cats.map((cat, i) => (
              <rect key={`hit-${cat}`} x={L + gw * i} y={0} width={gw} height={H} fill="transparent" style={{ cursor: 'crosshair' }}
                onMouseEnter={() => setHover(i)} onClick={() => setHover(i)} />
            ))}
          </svg>
          {c !== null ? (
            <div style={{
              position: 'absolute', top: 6, left: `${left}%`, transform: left > 55 ? 'translateX(calc(-100% - 14px))' : 'translateX(14px)',
              background: token.colorBgElevated, boxShadow: token.boxShadowSecondary, borderRadius: 6, padding: '8px 12px',
              fontSize: 12, lineHeight: 1.8, pointerEvents: 'none', whiteSpace: 'nowrap', zIndex: 2,
            }}>
              <div style={{ fontWeight: 600 }}>{interim(c) ? axisLabel(c) : `${c} 年`}</div>
              {bars.map((b) => (
                <div key={b.name} style={{ display: 'flex', justifyContent: 'space-between', gap: 16 }}>
                  <span><span style={{ display: 'inline-block', width: 9, height: 9, background: b.color, borderRadius: 2, marginRight: 6 }} />{b.name}</span>
                  <b>{has(b.values[c]) ? `${num(b.values[c])} ${UNIT}` : '—'}</b>
                </div>
              ))}
              {lines.map((l) => (
                <div key={l.name} style={{ display: 'flex', justifyContent: 'space-between', gap: 16 }}>
                  <span><span style={{ display: 'inline-block', width: 9, height: 9, background: l.color, borderRadius: 5, marginRight: 6 }} />{l.name}</span>
                  <b>{has(l.values[c]) ? pct(l.values[c]) : '—'}</b>
                </div>
              ))}
            </div>
          ) : null}
        </div>
        <Space size={14} wrap style={{ display: 'flex', justifyContent: 'center', fontSize: 12 }}>
          {bars.map((b) => <span key={b.name}><span style={{ display: 'inline-block', width: 10, height: 10, background: b.color, borderRadius: 2, marginRight: 4 }} />{b.name}</span>)}
          {lines.map((l) => <span key={l.name}><span style={{ display: 'inline-block', width: 14, height: 2, background: l.color, verticalAlign: 'middle', marginRight: 4 }} />{l.name}（右轴）</span>)}
        </Space>
      </Card>
    );
  };

  const Overview = () => {
    const { token } = theme.useToken();
    const latestAnnual = years.at(-1);
    const interimPeriods = COMPANY === '01698.HK' && latestAnnual
      ? Object.keys(cumulative).filter((p) => p.slice(0, 4) > latestAnnual && !p.endsWith('Q4')).sort()
      : [];
    const latest = (predicate) => interimPeriods.filter((p) => predicate(cumulative[p])).at(-1);
    const pairs = (...periods) => [...new Set(periods.filter(Boolean))].sort();
    const incomePeriods = pairs(latest((r) => r.revenue !== undefined));
    const cashPeriods = pairs(latest((r) => r.cfo !== undefined), latest((r) => r.cfo !== undefined && r.capex !== undefined));
    const balancePeriods = pairs(latest((r) => r.cash !== undefined && r.interest_debt !== undefined));
    const returnPeriods = pairs(latest((r) => r.np_parent !== undefined), latest((r) => r.dividend_total !== undefined));
    const incomeCats = [...years, ...incomePeriods];
    const cashCats = [...years, ...cashPeriods];
    const balanceCats = [...years, ...balancePeriods];
    const returnCats = [...years, ...returnPeriods];
    const val = (field, period) => cumulative[period]?.[field] ?? annual[field][period];
    const values = (periods, calculate) => Object.fromEntries(periods.map((p) => [p, calculate(p)]));
    const series = (field, periods) => values(periods, (p) => val(field, p));
    const ratio = (a, b, periods) => values(periods, (p) => div(val(a, p), val(b, p)));
    const fcf = values(cashCats, (p) => minus(val('cfo', p), val('capex', p)));
    const gpS = values(incomeCats, (p) => minus(val('revenue', p), val('cost_of_sales', p)));
    const net = values(balanceCats, (p) => minus(val('cash', p), val('interest_debt', p)));
    const gmS = values(incomeCats, (p) => div(gpS[p], val('revenue', p)));
    const roeS = values(returnCats, (p) => {
      const year = p.slice(0, 4);
      const e0 = annual.equity_parent[String(Number(year) - 1)], e1 = val('equity_parent', p);
      return e0 !== undefined && e1 !== undefined ? div(val('np_parent', p), (e0 + e1) / 2) : undefined;
    });
    const span = years.length ? `${years[0]}—${years[years.length - 1]} 年` : '';
    const chartNote = (periods, basis) => periods.length ? `${UNIT} · 本年${basis}` : `${span}，${UNIT}`;
    const cmpTxt = rev ? (revTtm ? `较上年同期（截至 ${prevKey}）` : `较 ${prevKey} 年`) : '';
    const gNow = rev && gm(rev.key), gPrev = rev && gm(prevKey);
    return (
      <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
        <Row gutter={[12, 12]}>
          {COMPANY === '01698.HK' && <Col xs={12} md={6}><Kpi token={token} category="balance" title="净资产" value={num(netAssets?.v, 2)} suffix={UNIT}
            note={netAssets ? `${netAssets.label} · 合并股东权益（含非控股权益）` : '缺期末余额'} /></Col>}
          {COMPANY === '01698.HK' && <>
            <Col xs={12} md={6}><Kpi token={token} category="balance" title="资产负债率" value={pct(liabilityRatio?.v, 2)}
              note={liabilityRatio ? `${liabilityRatio.label} · 总负债 ÷ 总资产` : '缺期末余额'} /></Col>
            <Col xs={12} md={6}><Kpi token={token} category="balance" title="有息负债余额" value={num(interestDebt?.v, 2)} suffix={UNIT}
              note={interestDebt ? `${interestDebt.label} · 借款、应付票据及租赁负债` : '缺期末余额'} /></Col>
          </>}
          <Col xs={12} md={6}><Kpi token={token} category="balance" title={netCash !== undefined && netCash < 0 ? '净负债' : '净现金'} value={num(netCash === undefined ? undefined : Math.abs(netCash))} suffix={UNIT}
            note={bsKey ? `${bsKey} 末：现金 ${num(ttm.cash[bsKey])}、${debtLabel} ${num(ttm.interest_debt[bsKey])}` : '缺期末余额'} /></Col>
          <Col xs={12} md={6}><Kpi token={token} category="earnings" title="营业收入" value={num(rev?.v)} suffix={UNIT} note={rev?.label}
            change={growth(rev?.v, rev?.prev)} changeLabel={`${pct(growth(rev?.v, rev?.prev))} ${cmpTxt}`} /></Col>
          <Col xs={12} md={6}><Kpi token={token} category="earnings" title="毛利率" value={pct(gNow)} note={rev?.label}
            change={minus(gNow, gPrev)} changeLabel={`${num(minus(gNow, gPrev) * 100)} 个百分点 ${cmpTxt}`} /></Col>
          <Col xs={12} md={6}><Kpi token={token} category="earnings" title="归母净利润" value={num(npNow)} suffix={UNIT} note={`${rev?.label || ''}；净利率 ${pct(div(npNow, rev?.v))}`}
            change={growth(npNow, npPrev)} changeLabel={`${pct(growth(npNow, npPrev))} ${cmpTxt}`} /></Col>
          <Col xs={12} md={6}><Kpi token={token} category="cashFlow" title="经营现金流" value={num(cfoNow)} suffix={UNIT} note={`${rev?.label || ''}；÷归母净利 ${num(div(cfoNow, npNow), 2)} 倍`}
            change={growth(cfoNow, cfoPrev)} changeLabel={`${pct(growth(cfoNow, cfoPrev))} ${cmpTxt}`} /></Col>
          <Col xs={12} md={6}><Kpi token={token} category="cashFlow" title="自由现金流" value={num(fcfNow)} suffix={UNIT} note={`经营现金流 − 资本开支；${fcfLabel || ''}`}
            change={growth(fcfNow, fcfPrev)} changeLabel={`${pct(growth(fcfNow, fcfPrev))} ${fcfCmp}`} /></Col>
          <Col xs={12} md={6}><Kpi token={token} category="returns" title="ROE（归母）" value={pct(roe)} note={lastY ? `${lastY} 年归母净利 ÷ 年初年末平均归母净资产` : '数据不足'} /></Col>
          {divY && <Col xs={12} md={6}><Kpi token={token} category="returns" title="股东现金回报（实付股息与回购）" value={num(annual.dividend_total[divY])} suffix={UNIT}
            note={`${divY} 年；占归母净利 ${pct(div(annual.dividend_total[divY], annual.np_parent[divY]))}`} /></Col>}
        </Row>
        <Row gutter={[12, 12]}>
          <Col xs={24} lg={12}><Combo token={token} title="收入与利润" note={chartNote(incomePeriods, '累计')} cats={incomeCats}
            bars={[{ name: '营业收入', color: '#5470c6', values: series('revenue', incomeCats) }, { name: '毛利润', color: '#73c0de', values: gpS }, { name: '归母净利润', color: '#91cc75', values: series('np_parent', incomeCats) }]}
            lines={[{ name: '毛利率', color: '#ee6666', values: gmS }, { name: '净利率', color: '#fac858', values: ratio('np_parent', 'revenue', incomeCats) }]} /></Col>
          <Col xs={24} lg={12}><Combo token={token} title="现金流" note={chartNote(cashPeriods, '累计')} cats={cashCats}
            bars={[{ name: '经营现金流', color: '#5470c6', values: series('cfo', cashCats) }, { name: '资本开支', color: '#fac858', values: series('capex', cashCats) }, { name: '自由现金流', color: '#3ba272', values: fcf }]} /></Col>
          <Col xs={24} lg={12}><Combo token={token} title={balancePeriods.length ? '现金与负债（期末）' : '现金与负债（年末）'} note={chartNote(balancePeriods, '期末')} cats={balanceCats}
            bars={[{ name: '现金', color: '#3ba272', values: series('cash', balanceCats) }, { name: debtLabel, color: '#ee6666', values: series('interest_debt', balanceCats) }, { name: '净现金', color: '#73c0de', values: net }]} /></Col>
          <Col xs={24} lg={12}><Combo token={token} title={divY ? '盈利与股东现金回报' : '盈利与净资产收益率'} note={chartNote(returnPeriods, '累计，ROE 未年化')} cats={returnCats}
            bars={[{ name: '归母净利润', color: '#91cc75', values: series('np_parent', returnCats) }, ...(divY ? [{ name: '股东现金回报', color: '#9a60b4', values: series('dividend_total', returnCats) }] : [])]}
            lines={[{ name: 'ROE', color: '#ee6666', values: roeS }, { name: '派息率', color: '#5470c6', values: ratio('dividend_total', 'np_parent', returnCats) }]} /></Col>
        </Row>
      </div>
    );
  };

  // ---------- 报表明细：年度（四季度＝全年或年末）／季度（累计或单季），关键科目／全部科目 ----------
  const TME_REVENUE = new Map([
    ['会员及订阅收入（附注）', ['会员服务', 0]],
    ['营销及消费服务收入', ['营销及消费服务', 1]],
    ['社交娱乐服务及其他收入', ['社交娱乐及其他', 2]],
  ]);
  const TME_REVENUE_LABELS = new Set([...TME_REVENUE.values()].map(([label]) => label));
  const TME_EXPENSE_BREAKDOWN = [
    '服务成本（附注）',
    '广告代理费（附注）',
    '员工福利费用（附注）',
    '推广及广告开支（附注）',
    '其他经营成本费用（测算差额）',
  ];
  const tmeIncomeRows = (rows) => rows.flatMap((row) => {
    const item = TME_REVENUE.get(row.item);
    if (item) return [{ ...row, item: item[0], seq: item[1] }];
    if (['在线音乐服务收入', '音乐相关服务收入', '广告服务收入（附注）'].includes(row.item)) return [];
    return [row];
  });
  const isComprehensiveItem = (item) => item.includes('综合收益');
  const isKeyComprehensive = (item) => item === '综合收益总额'
    || (/归属于(母公司|本公司).*综合收益/.test(item) && !item.includes('其他综合收益'));
  const comprehensiveRank = (item) => {
    if (item === '综合收益总额') return 2;
    if (/归属于(母公司|本公司).*综合收益/.test(item) && !item.includes('其他综合收益')) return 3;
    if (/归属于(少数|非控股).*综合收益/.test(item) && !item.includes('其他综合收益')) return 4;
    return 1;
  };
  const incomeRows = COMPANY === '01698.HK' ? tmeIncomeRows(isRows) : isRows;
  const ROWS = { '资产负债表': bsRows, '利润表': incomeRows, '现金流量表': cfRows };
  const round6 = (v) => Math.round(v * 1e6) / 1e6;
  const fmt = (v) => {
    if (v === null || v === undefined) return '';
    return v.toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
  };
  const matrix = (rows, single) => {
    const perDate = {}, seqOf = {}, cum = {}, metadata = {}, notes = {};
    for (const r of rows) {
      perDate[r.period] = r.period_end;
      if (!(r.item in seqOf) || r.seq < seqOf[r.item]) seqOf[r.item] = r.seq;
      const key = `${r.item}|${r.period}`;
      metadata[key] = r.unit && r.currency ? `${r.currency} ${r.unit}` : r.unit;
      if (typeof r.notes === 'string' && r.notes.trim()) notes[key] = r.notes.trim();
      if (!r.item.includes('每股') || r.unit) cum[key] = r.amount;
    }
    const periods = Object.keys(perDate).sort((a, b) => (perDate[a] < perDate[b] ? 1 : -1));
    const items = Object.keys(seqOf).sort((a, b) => seqOf[a] - seqOf[b]);
    const prevOf = (p) => {
      const yy = p.slice(0, 4), q = Number(p.slice(5));
      return q > 1 ? `${yy}Q${q - 1}` : null;
    };
    const value = (item, p) => {
      const v = cum[`${item}|${p}`];
      if (v == null) return null;
      if (!single) return v;
      if (item.includes('每股') && !p.endsWith('Q1')) return null;
      const pp = prevOf(p);
      if (!pp) return v;
      const previousKey = `${item}|${pp}`;
      const base = cum[previousKey];
      return base == null || metadata[previousKey] !== metadata[`${item}|${p}`] ? null : round6(v - base);
    };
    return { periods, items, perDate, value, metadata, notes, raw: (item, p) => cum[`${item}|${p}`] };
  };
  const Spark = ({ vals }) => {
    const pts = vals.filter((v) => v !== null && v !== undefined);
    if (pts.length < 2) return null;
    const W = 90, H = 22, lo = Math.min(...pts), hi = Math.max(...pts), s = hi - lo || 1;
    const d = pts.map((v, i) => `${i ? 'L' : 'M'}${(2 + (i * (W - 4)) / (pts.length - 1)).toFixed(1)},${(H - 2 - ((v - lo) / s) * (H - 4)).toFixed(1)}`).join(' ');
    return <svg width={W} height={H}><path d={d} fill="none" stroke="#5470c6" strokeWidth="1.3" /></svg>;
  };

  // 常用比率：按概念找本公司报表里的科目（A 股、港股两种格式），找不到的比率不显示
  const CONCEPT = {
    rev: ['营业收入', '营业额'], cogs: ['营业成本', '销售成本'], gp: ['毛利'],
    sell: ['销售费用', '销售及分销费用', '销售及营销费用'], admin: ['管理费用', '行政开支', '一般及行政费用'], rd: ['研发费用'],
    op: ['营业利润', '经营溢利', '经营利润'], pretax: ['利润总额', '除税前溢利', '税前利润'], tax: ['所得税费用', '税项'],
    np: ['净利润', '除税后溢利'], npp: ['归属于母公司所有者的净利润', '归属于母公司股东的净利润', '股东应占溢利'],
    ta: ['资产总计', '总资产'], tl: ['负债合计', '总负债'], ca: ['流动资产合计'], cl: ['流动负债合计'],
    cfo: ['经营活动产生的现金流量净额', '经营业务现金净额', '经营活动现金流量净额'],
  };
  const ITEM = {};
  for (const [k, names] of Object.entries(CONCEPT)) {
    for (const st of STMTS) {
      const have = new Set(ROWS[st].map((r) => r.item));
      const it = names.find((n) => have.has(n));
      if (it) { ITEM[k] = [st, it]; break; }
    }
  }
  const cfItems = new Set(cfRows.map((r) => r.item));
  const CAPEX = cfItems.has('购建固定资产、无形资产和其他长期资产所支付的现金') ? ['购建固定资产、无形资产和其他长期资产所支付的现金']
    : ['购建固定资产', '购建无形资产及其他资产', '购置物业厂房及设备', '购置无形资产', '购置土地使用权'].filter((n) => cfItems.has(n));
  const RATIOS = {
    '利润表': [
      ['毛利率', 'pct', (g) => div(g('gp') ?? minus(g('rev'), g('cogs')), g('rev')), ['gp', 'cogs']],
      ['销售费用率', 'pct', (g) => div(g('sell'), g('rev')), ['sell']],
      ['管理费用率', 'pct', (g) => div(g('admin'), g('rev')), ['admin']],
      ['研发费用率', 'pct', (g) => div(g('rd'), g('rev')), ['rd']],
      ['营业利润率', 'pct', (g) => div(g('op'), g('rev')), ['op']],
      ['有效税率', 'pct', (g) => div(g('tax'), g('pretax')), ['tax']],
      ['净利率', 'pct', (g) => div(g('np'), g('rev')), ['np']],
      ['归母净利率', 'pct', (g) => div(g('npp'), g('rev')), ['npp']],
    ],
    '资产负债表': [
      ['资产负债率', 'pct', (g) => div(g('tl'), g('ta')), ['tl']],
      ...(COMPANY === '01698.HK' ? [['有息负债余额', 'amt', (g) => g('interest_debt'), ['tl']]] : []),
      ['流动比率', 'x', (g) => div(g('ca'), g('cl')), ['cl']],
    ],
    '现金流量表': [
      ['经营现金流 ÷ 净利润', 'x', (g) => div(g('cfo'), g('np')), ['cfo']],
      ['自由现金流（经营现金流 − 资本开支）', 'amt', (g) => minus(g('cfo'), g('capex')), ['capex']],
      ['资本开支 ÷ 经营现金流', 'pct', (g) => div(g('capex'), g('cfo')), ['capex']],
    ],
  };
  const anchorOf = (st, keys) => {
    for (const k of keys) {
      if (k === 'capex' && CAPEX.length) return CAPEX[CAPEX.length - 1];
      if (ITEM[k] && ITEM[k][0] === st) return ITEM[k][1];
    }
    return null;
  };
  const LOWER_BETTER = /(费用率|有效税率|资产负债率|资本开支 ÷)/;   // 这些比率下降是好事，同比颜色反过来
  const showCalc = (v, f) => (v === undefined || v === null ? '' : f === 'pct' ? `${num(v * 100)}%` : f === 'x' ? `${num(v, 2)} 倍` : fmt(v));

  const Statements = () => {
    const { token } = theme.useToken();
    const { t } = useTranslation();
    const [stmt, setStmt] = React.useState(STMTS[1]);
    const [freq, setFreq] = React.useState('年度');
    const [single, setSingle] = React.useState(false);
    const [scope, setScope] = React.useState('关键科目');
    const [win, setWin] = React.useState(8);
    const isFlow = stmt !== '资产负债表';
    const on = freq === '季度' && single && isFlow;
    const m = matrix(ROWS[stmt], on);
    const periods = freq === '年度' ? m.periods.filter((p) => p.endsWith('Q4')) : m.periods;
    const shown = periods.slice(0, win > 0 ? win : undefined);
    const label = (p) => (freq === '年度' ? p.slice(0, 4) : p);
    const NOT_KEY = /(被合并方|终止经营)/;      // 名字像合计行、但不是关键数的科目
    const showBalanceSections = COMPANY === '01698.HK' && stmt === '资产负债表';
    const showCashFlowSections = COMPANY === '01698.HK' && stmt === '现金流量表';
    const headingsAfter = showBalanceSections ? balanceHeadingsAfter : showCashFlowSections ? cashFlowHeadingsAfter : null;
    const headingsLocale = showCashFlowSections ? 'cashFlowStatement' : 'balanceSheet';
    const isKey = (item) => BOLD.test(item) || isKeyComprehensive(item) || (showBalanceSections && item === '总权益及总负债');
    const rawStatementItems = COMPANY === '01698.HK'
      ? tencentStatementOrder(stmt, ROWS[stmt], shown)
      : m.items;
    const statementItems = stmt === '利润表'
      ? [
        ...rawStatementItems.filter((i) => !isComprehensiveItem(i)),
        ...rawStatementItems
          .filter((i) => isComprehensiveItem(i))
          .sort((a, b) => comprehensiveRank(a) - comprehensiveRank(b)),
      ]
      : rawStatementItems;
    const reportedDash = (item, period) => showCashFlowSections && !on
      && m.raw(item, period) === null && m.notes[`${item}|${period}`]?.includes('原报列示：—');
    const items = (scope === '关键科目' ? statementItems.filter((i) => (isKey(i) && !NOT_KEY.test(i) && (!isComprehensiveItem(i) || isKeyComprehensive(i))) || (COMPANY === '01698.HK' && stmt === '利润表' && TME_REVENUE_LABELS.has(i))) : statementItems)
      .filter((i) => shown.some((p) => m.value(i, p) !== null || reportedDash(i, p)));   // 所示各期都空的科目不列
    const mats = Object.fromEntries(STMTS.map((st) => [st, st === stmt ? m : matrix(ROWS[st], freq === '季度' && single && st !== '资产负债表')]));
    const getter = (p) => (k) => {
      if (k === 'interest_debt') return ttm.interest_debt[p];
      if (k === 'capex') {
        const vs = CAPEX.map((it) => mats['现金流量表'].value(it, p)).filter((v) => v !== null);
        return vs.length ? vs.reduce((a, b) => a + Math.abs(b), 0) : undefined;
      }
      const x = ITEM[k];
      if (!x) return undefined;
      const v = mats[x[0]].value(x[1], p);
      if (v === null) return undefined;
      return COMPANY === '01698.HK' && ['cogs','tax','sell','admin','rd'].includes(k) ? -v : v;
    };
    const unitsForPeriod = [...new Set(ROWS[stmt].filter((r) => r.unit === '亿元' && shown.includes(r.period)).map((r) => r.currency).filter(Boolean))];
    const commonUnit = unitsForPeriod.length === 1 ? `${unitsForPeriod[0]} 亿元` : null;
    const latest = shown[0];
    const disclosure = DISCLOSURES[latest]?.[stmt];
    const yoyBase = latest ? (freq === '年度' ? `${Number(latest.slice(0, 4)) - 1}Q4` : `${Number(latest.slice(0, 4)) - 1}${latest.slice(4)}`) : null;
    const isTmeIncome = COMPANY === '01698.HK' && stmt === '利润表';
    const breakdownItems = isTmeIncome && items.includes('经营费用合计')
      ? TME_EXPENSE_BREAKDOWN.filter((item) => items.includes(item))
      : [];
    const columns = [
      { title: '科目', dataIndex: 'item', fixed: 'left', width: 220,
        render: (v, r) => r.kind.startsWith('balance-')
          ? <span role="heading" aria-level={r.kind === 'balance-section' ? 3 : 4}>{v}</span>
          : <span style={{
          display: 'block',
          paddingInlineStart: ['calc', 'expense-detail'].includes(r.kind) ? 16 : 0,
          color: r.kind === 'calc' ? token.colorTextSecondary : undefined,
          fontWeight: ['key', 'expense-heading'].includes(r.kind) ? 600 : 400,
        }}>{v}
          {r.notes?.length > 0 && (
            <Popover
              title="科目备注（口径 / 名称变更）"
              placement="right"
              overlayStyle={{ maxWidth: 400 }}
              content={(
                <div style={{ display: 'flex', flexDirection: 'column', gap: 6, fontSize: 12, lineHeight: 1.6 }}>
                  {r.notes.map((entry) => (
                    <div key={entry.text}>
                      {r.notes.length > 1 && <Text type="secondary" style={{ marginRight: 6 }}>{entry.periods}：</Text>}
                      <span>{entry.text}</span>
                    </div>
                  ))}
                </div>
              )}
            >
              <span className="vi-item-note-badge" tabIndex={0} aria-label="查看科目备注">注</span>
            </Popover>
          )}
          {r.unit && <Text type="secondary" style={{ display: 'block', fontSize: 11 }}>{r.unit}</Text>}
        </span> },
      { title: '趋势', dataIndex: 'spark', width: 104, render: (v) => v && <Spark vals={v} /> },
      { title: latest ? <div style={{ textAlign: 'center', lineHeight: 1.3 }}><div>同比</div><div style={{ fontSize: 11, color: token.colorTextTertiary }}>{label(latest)} 对 {label(yoyBase)}</div></div> : '同比',
        dataIndex: 'yoy', width: 96, align: 'right',
        render: (v, r) => {
          if (v === undefined) return '';
          const txt = r.fmt === 'pct' ? `${num(v * 100)}pt` : r.fmt === 'x' ? `${num(v, 2)} 倍` : `${num(v * 100)}%`;
          const good = r.lower ? v <= 0 : v >= 0;
          return <span style={{ color: good ? '#389e0d' : '#cf1322' }}>{v >= 0 ? '+' : ''}{txt}</span>;
        } },
      ...shown.map((p) => ({
        title: (<div style={{ textAlign: 'center', lineHeight: 1.3 }}>
          <div>{label(p)}</div>
          <div style={{ fontSize: 11, color: token.colorTextTertiary }}>{m.perDate[p]}</div>
        </div>),
        dataIndex: p, align: 'right', width: 112,
        render: (v, r) => <span style={{ color: v < 0 ? '#cf1322' : r.fmt ? token.colorTextSecondary : undefined }}>
          {r.fmt ? showCalc(v, r.fmt) : reportedDash(r.item, p) ? '—' : fmt(v)}
          {v != null && r.units?.[p] && <Text type="secondary" style={{ display: 'block', fontSize: 11 }}>{r.units[p]}</Text>}
        </span>,
      })),
    ];
    const calcRows = RATIOS[stmt].map(([name, f, fn, anchor]) => {
      const row = { key: `calc:${name}`, item: name, kind: 'calc', fmt: f, lower: LOWER_BETTER.test(name), anchor: anchorOf(stmt, anchor) };
      for (const p of shown) row[p] = fn(getter(p));
      row.spark = [...shown].reverse().map((p) => row[p]);
      const a = latest ? fn(getter(latest)) : undefined, b = yoyBase ? fn(getter(yoyBase)) : undefined;
      row.yoy = f === 'amt' ? (a !== undefined && b !== undefined && b > 0 ? a / b - 1 : undefined) : minus(a, b);
      return row;
    }).filter((r) => shown.some((p) => r[p] !== undefined && r[p] !== null));
    const makeStatementRow = (statement, item, kind) => {
      const row = { key: item, item, kind };
      const units = [...new Set(shown.map((p) => statement.metadata[`${item}|${p}`]).filter(Boolean))];
      row.units = units.length > 1 ? Object.fromEntries(shown.map((p) => [p, statement.metadata[`${item}|${p}`]])) : null;
      row.unit = units.length === 1 && units[0] !== commonUnit ? units[0] : '';
      const noteGroups = new Map();
      for (const p of [...shown].reverse()) {
        const text = statement.notes?.[`${item}|${p}`];
        if (!text) continue;
        const list = noteGroups.get(text) ?? [];
        list.push(label(p));
        noteGroups.set(text, list);
      }
      row.notes = [...noteGroups.entries()].map(([text, ps]) => ({
        text,
        periods: ps.length > 2 ? `${ps[0]}—${ps[ps.length - 1]}` : ps.join('、'),
      }));
      for (const p of shown) row[p] = statement.value(item, p);
      row.spark = row.units ? [] : [...shown].reverse().map((p) => row[p]);
      const a = latest ? statement.value(item, latest) : null;
      const b = yoyBase ? statement.value(item, yoyBase) : null;
      row.yoy = a !== null && b !== null && b > 0
        && statement.metadata[`${item}|${latest}`] === statement.metadata[`${item}|${yoyBase}`] ? a / b - 1 : undefined;
      return row;
    };
    const keep = new Set(items);
    const dataSource = [];
    let pendingHeadings = showBalanceSections
      ? [['assets', 'balance-section'], ['nonCurrentAssets', 'balance-subsection']]
      : showCashFlowSections ? [['operating', 'balance-section']] : [];
    let insertedComprehensiveHeading = false;
    for (const item of statementItems) {
      const showItem = keep.has(item) && !breakdownItems.includes(item);
      const anchoredCalcs = calcRows.filter((r) => r.anchor === item);
      if (stmt === '利润表' && showItem && isComprehensiveItem(item) && !insertedComprehensiveHeading) {
        dataSource.push({
          key: 'income:comprehensive',
          item: '其他综合收益与综合收益总额',
          kind: 'balance-section',
        });
        insertedComprehensiveHeading = true;
      }
      if ((showItem || anchoredCalcs.length) && pendingHeadings.length) {
        for (const [key, kind] of pendingHeadings) {
          dataSource.push({
            key: `balance:${key}`,
            item: t(`${headingsLocale}.${key}`, { defaultValue: zhCN[headingsLocale][key] }),
            kind,
          });
        }
        pendingHeadings = [];
      }
      if (showItem) dataSource.push(makeStatementRow(m, item, isKey(item) ? 'key' : 'item'));
      dataSource.push(...anchoredCalcs);
      if (headingsAfter?.has(item)) {
        pendingHeadings = headingsAfter.get(item);
      }
      if (item === '经营费用合计' && breakdownItems.length) {
        dataSource.push({ key: 'expense-breakdown', item: '其中：营业成本与经营费用拆分', kind: 'expense-heading' });
        dataSource.push(...breakdownItems.map((detail) => makeStatementRow(m, detail, 'expense-detail')));
      }
    }
    dataSource.push(...calcRows.filter((r) => !r.anchor || !statementItems.includes(r.anchor)));

    return <>
      <Card size="small" title="报表明细" extra={<Space size={10}>
        {disclosure && <a href={disclosure} target="_blank" rel="noreferrer">{label(latest)} 原文</a>}
        <Text type="secondary" style={{ fontSize: 12 }}>金额单位 {commonUnit ?? '见各期单元格'}</Text>
      </Space>}>
        <Space wrap style={{ marginBottom: 10 }}>
          <Segmented value={stmt} onChange={setStmt} options={STMTS} />
          <Segmented value={freq} onChange={setFreq} options={['年度', '季度']} />
          {freq === '季度' && isFlow ? <Segmented value={on ? '单季' : '累计'} onChange={(v) => setSingle(v === '单季')} options={['累计', '单季']} /> : null}
          <Segmented value={scope} onChange={setScope} options={['关键科目', '全部科目']} />
          <Select value={win} onChange={setWin} style={{ width: 108 }}
            options={[4, 8, 12, 20].map((n) => ({ label: `近${n}期`, value: n })).concat([{ label: '全部', value: 0 }])} />
        </Space>
        <div style={{ fontSize: 12, color: token.colorTextTertiary, marginBottom: 8 }}>
          {COMPANY === '01698.HK' && stmt === '现金流量表' && '部分季度仅披露简明现金流合计。'}
          {COMPANY === '01698.HK' && stmt === '利润表' && '收入合并呈现正表及补充披露。2025 年采用公司公布的可比口径；2024 年及以前，会员为音乐订阅，营销及消费为在线音乐减订阅的余额。'}
          {freq === '年度' ? '年度＝四季度报告：利润表、现金流量表为全年，资产负债表为年末。' : '利润表、现金流量表的“累计”是年初至报告期末；“单季”＝本年相邻两期累计之差（一季度即累计）。'}
          灰字缩进的是算出来的比率（毛利率、费用率、利润率、负债率等），放在对应科目下面，比率的同比为百分点变化；
          <span style={{ background: '#e6f0ff', padding: '0 4px' }}>蓝底行</span>是关键科目（合计、小计与关键利润、现金行）；空白＝该期无可用数值，包括单位尚待核对的历史每股数据。
        </div>
        {breakdownItems.length > 0 && <p style={{ fontSize: 12, color: token.colorTextSecondary, marginBottom: 8 }}>
          「营业成本与经营费用拆分」按费用性质列示，金额已包含在上述两类费用中。
        </p>}
        <style>{`
          .vi-fs .vi-balance-section > td {
            background: ${token.colorBgLayout} !important;
            color: ${token.colorText};
            border-top: 1px solid ${token.colorBorder};
            padding-block: 9px;
          }
          .vi-fs .vi-balance-section > td:first-child {
            box-shadow: inset 3px 0 ${token.colorPrimary};
            font-weight: 700;
          }
          .vi-fs .vi-balance-subsection > td {
            background: ${token.colorBgContainer} !important;
            color: ${token.colorTextSecondary};
          }
          .vi-fs .vi-balance-subsection > td:first-child {
            padding-inline-start: 24px;
            font-weight: 600;
          }
          .vi-fs .vi-key-row > td { background: #e6f0ff !important; }
          .vi-fs .vi-key-row:hover > td { background: #d6e6ff !important; }
          .vi-fs .vi-expense-heading > td { background: #eee8f7 !important; color: #403357; }
          .vi-fs .vi-expense-detail > td { background: #f8f5fc !important; }
          .vi-fs .vi-expense-detail:hover > td { background: #f2ecfa !important; }
          .vi-fs :is(.vi-expense-heading, .vi-expense-detail) > td:first-child { box-shadow: inset 3px 0 #b9a5d5; }
          .vi-fs .vi-item-note-badge {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            margin-inline-start: 6px;
            padding: 0 5px;
            height: 17px;
            border-radius: 999px;
            border: 1px solid #c7d7fe;
            background: #eff4ff;
            color: #175cd3;
            font-size: 11px;
            font-weight: 500;
            line-height: 1;
            vertical-align: middle;
            cursor: help;
          }
          .vi-fs .vi-item-note-badge:hover {
            background: #dce8ff;
            border-color: #175cd3;
          }
        `}</style>
        <div className="vi-fs">
          <Table columns={columns} dataSource={dataSource} pagination={false} bordered size="small" scroll={{ x: 'max-content', y: 620 }}
            rowClassName={(r) => r.kind === 'key' ? 'vi-key-row' : /^(balance|expense)-/.test(r.kind) ? `vi-${r.kind}` : ''} />
        </div>
      </Card>
    </>;
  };

  ctx.render(
    <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
      <Text type="secondary">关键数据、比率和趋势均按本页三大报表科目计算。缺少对应科目或可比期间时，相关数据留空。</Text>
      <Overview />
      <Statements />
      {COMPANY !== '01698.HK' && <Text type="secondary" style={{ fontSize: 12 }}>
        报表数据来源：A 股为新浪财报，小米为东方财富港股报表（经 AKShare）。
      </Text>}
    </div>,
  );
}
