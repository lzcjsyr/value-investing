import React from "react";

export default async function renderBlock(ctx) {
const COMPANY = '601668.SH';   // 由 build_bizviews.py 写入：只看这家公司
const EDIT_TAB = '明细（编辑）';
const { React } = ctx.libs;
const { useState, useRef } = React;
const { Tooltip, Alert, Empty, Segmented, theme } = ctx.libs.antd;

async function listRows(name, filter, appends, pageSize = 500) {
  const resource = ctx.makeResource('MultiRecordResource');
  resource.setResourceName(name);
  resource.setPageSize?.(pageSize);
  if (filter) resource.setFilter?.(filter);
  if (appends) resource.setAppends?.(appends);
  await resource.refresh();
  return resource.getData() || [];
}

// 布局按页面实际可用宽度切换（不是窗口宽度）
function useWidth(ref) {
  const [w, setW] = useState(0);
  React.useLayoutEffect(() => {
    const el = ref.current;
    if (!el) return undefined;
    setW(el.getBoundingClientRect().width);
    const RO = typeof window !== 'undefined' ? window.ResizeObserver : undefined;
    if (!RO) return undefined;
    const ro = new RO((es) => setW(es[0].contentRect.width));
    ro.observe(el);
    return () => ro.disconnect();
  }, []);
  return w;
}

const usable = (s) => s !== null && s !== undefined && String(s).trim() !== '' && s !== '—';
const codeNum = (c) => Number(String(c || '').replace(/\D/g, '')) || 0;
const byCode = (a, b) => codeNum(a.code) - codeNum(b.code) || String(a.code).localeCompare(String(b.code));
const head = (s) => String(s || '').split(/[：:]/)[0];
const short = (s, n = 16) => { const x = head(String(s || '').replace(/^伪壁垒[：:]\s*/, '')).replace(/（[^）]*）/g, '').trim(); return x.length > n ? x.slice(0, n) + '…' : x; };
const clamp = (n) => ({ overflow: 'hidden', display: '-webkit-box', WebkitLineClamp: n, WebkitBoxOrient: 'vertical', wordBreak: 'normal', overflowWrap: 'anywhere' });
const REF_KIND = { V: '产业链', M: '壁垒', T: '论点', B: '商业模式', J: '假设依据', R: '风险' };
const REF_RE = /(?<![A-Za-z0-9-])(V\d{1,2}|M\d{1,2}|T\d{1,2}|B\d{1,2}|R\d{1,2}|K\d{1,2}|W\d{1,2}|J-[A-Z0-9]+)(?![0-9])/g;

// 设计约定：颜色只出现在圆点、色条这类标记上（表示状态），文字一律用正文色；
// 字号三级：结论 22、卡片标题 15—16、正文 14；灰字只用于编号和辅助说明。
function useUI() {
  const { token: t } = theme.useToken();
  const orange = t.orange6 || '#d46b08';
  return {
    t,
    status: { 成立: t.colorSuccess, 观察: t.colorWarning, 存疑: orange, 证伪: t.colorError },
    verdict: { 真实壁垒: t.colorSuccess, 局部优势: t.colorPrimary, 待验证: t.colorWarning, 伪壁垒: t.colorTextQuaternary },
    level: { 重大: t.colorError, 重要: orange, 一般: t.colorTextQuaternary },
    fs: {
      h1: { fontSize: 22, fontWeight: 600, lineHeight: 1.45, color: t.colorTextHeading, margin: 0 },
      h2: { fontSize: 20, fontWeight: 600, lineHeight: 1.45, color: t.colorTextHeading, margin: 0 },
      title: { fontSize: 15, fontWeight: 600, lineHeight: 1.5, color: t.colorText },
      body: { fontSize: 14, lineHeight: 1.75, color: t.colorText },
      meta: { fontSize: 13, lineHeight: 1.6, color: t.colorTextSecondary },
      code: { fontSize: 12, color: t.colorTextTertiary, fontVariantNumeric: 'tabular-nums', letterSpacing: 0.3 },
    },
  };
}

function Dot({ color, size = 8 }) {
  const { t } = useUI();
  return <span style={{ width: size, height: size, borderRadius: '50%', flex: 'none', display: 'inline-block', background: color || t.colorBorder }} />;
}

// 状态：色点＋文字（文字用正文色，不靠颜色单独表意）
function Status({ label, color, size = 13, strong }) {
  const { t } = useUI();
  return (
    <span style={{ display: 'inline-flex', alignItems: 'center', gap: 6, fontSize: size, color: t.colorText, fontWeight: strong ? 600 : 400, whiteSpace: 'nowrap' }}>
      <Dot color={color} />{label}
    </span>
  );
}

function Tag({ children }) {
  const { t } = useUI();
  return <span style={{ fontSize: 12, lineHeight: '20px', padding: '0 7px', borderRadius: 4, background: t.colorFillTertiary, color: t.colorTextSecondary, whiteSpace: 'nowrap' }}>{children}</span>;
}

function Flag({ children }) {
  const { t } = useUI();
  return <span style={{ fontSize: 12, lineHeight: '20px', padding: '0 7px', borderRadius: 4, background: t.colorWarningBg, color: t.colorWarningText, whiteSpace: 'nowrap' }}>⚠ {children}</span>;
}

// 正文里的编号（V/M/T/B/R/K/J-）：悬停看标题
function RefText({ text, refs }) {
  const { t } = useUI();
  if (!usable(text)) return null;
  const parts = String(text).split(REF_RE);
  return (
    <>
      {parts.map((p, i) => {
        if (i % 2 === 0) return <React.Fragment key={i}>{p}</React.Fragment>;
        const kind = p.startsWith('J-') ? 'J' : p[0];
        const title = refs[p];
        return (
          <Tooltip key={i} title={title ? `${REF_KIND[kind]} ${p}：${title}` : `${REF_KIND[kind]} ${p}`}>
            <span style={{ color: t.colorPrimary, cursor: 'help', borderBottom: `1px dashed ${t.colorPrimaryBorder}` }}>{p}</span>
          </Tooltip>
        );
      })}
    </>
  );
}

function Label({ children }) {
  const { t } = useUI();
  return <div style={{ fontSize: 13, fontWeight: 600, color: t.colorTextHeading, marginBottom: 6 }}>{children}</div>;
}

// 详情里的一段：tone＝plain / pro（正方或证据，绿条）/ con（反方或反证，橙条）/ key（结论，浅底）
function Section({ label, text, refs, tone = 'plain', children }) {
  const { t, fs } = useUI();
  if (!children && !usable(text)) return null;
  const box = {
    plain: {},
    pro: { borderLeft: `3px solid ${t.colorSuccess}`, paddingLeft: 14 },
    con: { borderLeft: `3px solid ${t.colorWarning}`, paddingLeft: 14 },
    key: { background: t.colorFillQuaternary, borderRadius: 10, padding: '12px 16px' },
  }[tone];
  return (
    <div style={box}>
      <Label>{label}</Label>
      {children || <p style={{ ...fs.body, fontSize: 14.5, lineHeight: 1.8, margin: 0, whiteSpace: 'pre-wrap' }}><RefText text={text} refs={refs} /></p>}
    </div>
  );
}

function Attrs({ items }) {
  const { t } = useUI();
  const xs = items.filter((x) => x);
  return (
    <div style={{ display: 'grid', gridTemplateColumns: `repeat(${Math.min(xs.length, 4)}, minmax(0,1fr))`, gap: 16, padding: '14px 0',
                  borderTop: `1px solid ${t.colorSplit}`, borderBottom: `1px solid ${t.colorSplit}` }}>
      {xs.map(([k, v]) => (
        <div key={k} style={{ minWidth: 0 }}>
          <div style={{ fontSize: 12, color: t.colorTextSecondary, marginBottom: 4 }}>{k}</div>
          <div style={{ fontSize: 15, fontWeight: 600, color: t.colorText }}>{v || '—'}</div>
        </div>
      ))}
    </div>
  );
}

// 关联到的记录：编号＋标题（＋状态）
function LinkList({ label, items }) {
  const { t, fs } = useUI();
  if (!items || !items.length) return null;
  return (
    <div>
      <Label>{label}</Label>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
        {items.map((x, i) => (
          <div key={i} style={{ display: 'flex', gap: 10, alignItems: 'baseline' }}>
            {x.code ? <span style={{ ...fs.code, flex: 'none', minWidth: 30 }}>{x.code}</span> : null}
            <span style={{ ...fs.body, flex: 1, minWidth: 0 }}>{x.title}</span>
            {x.tag ? <Status label={x.tag} color={x.color} /> : null}
          </div>
        ))}
      </div>
    </div>
  );
}

function Facts({ facts }) {
  const { fs } = useUI();
  if (!facts || !facts.length) return null;
  return (
    <div>
      <Label>依据事实</Label>
      {facts.map((f) => (
        <div key={f.id} style={{ ...fs.meta, paddingLeft: 14, position: 'relative' }}>
          <span style={{ position: 'absolute', left: 2 }}>·</span>{f.title}
        </div>
      ))}
    </div>
  );
}

// 一排大数字：色点＋名称，数字是视觉重点
function Stats({ items }) {
  const { t } = useUI();
  return (
    <div style={{ display: 'flex', flexWrap: 'wrap', rowGap: 12 }}>
      {items.map((x, i) => (
        <div key={x.label} style={{ paddingRight: 28, marginRight: 28, borderRight: i < items.length - 1 ? `1px solid ${t.colorSplit}` : 'none', opacity: x.value ? 1 : 0.45 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 13, color: t.colorTextSecondary }}>{x.color ? <Dot color={x.color} /> : null}{x.label}</div>
          <div style={{ fontSize: 28, fontWeight: 600, lineHeight: 1.25, color: t.colorTextHeading, fontVariantNumeric: 'tabular-nums' }}>
            {x.value}<span style={{ fontSize: 14, fontWeight: 400, color: t.colorTextSecondary, marginLeft: 4 }}>{x.unit || ''}</span>
          </div>
        </div>
      ))}
    </div>
  );
}

// 需要处理的事项，集中在一处（不在卡片里到处标橙色）
function Notice({ items }) {
  const { t, fs } = useUI();
  if (!items || !items.length) return null;
  return (
    <div style={{ background: t.colorWarningBg, border: `1px solid ${t.colorWarningBorder}`, borderRadius: 10, padding: '12px 16px' }}>
      <div style={{ ...fs.title, fontSize: 14, marginBottom: 4 }}>⚠ 需要处理</div>
      {items.map((x, i) => <div key={i} style={{ ...fs.body, fontSize: 13.5, lineHeight: 1.7 }}>{x}</div>)}
    </div>
  );
}

// 卡片：白底细边；选中＝主色描边；muted＝弱化（例如伪壁垒）
function Card({ selected, onClick, children, style, accent, muted }) {
  const { t } = useUI();
  const base = selected ? t.colorPrimary : t.colorBorderSecondary;
  return (
    <div onClick={onClick}
         onMouseEnter={(e) => { if (!selected) e.currentTarget.style.borderColor = t.colorPrimaryBorderHover || t.colorPrimaryBorder; }}
         onMouseLeave={(e) => { if (!selected) e.currentTarget.style.borderColor = base; }}
         style={{ background: muted ? t.colorFillQuaternary : t.colorBgContainer, cursor: 'pointer', borderRadius: 12, minWidth: 0,
                  border: `1px solid ${base}`, boxShadow: selected ? `0 0 0 3px ${t.colorPrimaryBg}` : '0 1px 2px rgba(0,0,0,0.03)',
                  borderLeft: accent ? `4px solid ${accent}` : `1px solid ${base}`, transition: 'border-color .15s, box-shadow .15s', ...style }}>
      {children}
    </div>
  );
}

function DetailHead({ meta, title, children }) {
  const { fs } = useUI();
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
      <div style={fs.meta}>{meta}</div>
      <h2 style={fs.h2}>{title}</h2>
      {children}
    </div>
  );
}

// 页面骨架：小标题 → 一句话结论 → 大数字 → 需要处理 → 图（左）＋详情（右；不够宽时在图下方，选中后滚过去）
function Shell({ eyebrow, headline, hint, stats, notice, main, detail, sel, detailWidth = 420, minSide = 1200 }) {
  const { t, fs } = useUI();
  const rootRef = useRef(null);
  const detailRef = useRef(null);
  const first = useRef(true);
  const W = useWidth(rootRef);
  const side = W >= minSide;
  React.useEffect(() => {
    if (first.current) { first.current = false; return; }
    // 只滚动最近的滚动容器：scrollIntoView 会连外层框架和窗口一起滚，详情较短时页面底部会露出空白
    const el = detailRef.current;
    if (side || !el) return;
    let box = el.parentElement;
    while (box && !(/(auto|scroll)/.test(window.getComputedStyle(box).overflowY) && box.scrollHeight > box.clientHeight)) box = box.parentElement;
    if (!box) return;
    const r = el.getBoundingClientRect(), b = box.getBoundingClientRect();
    if (r.top >= b.top && r.top < b.bottom - 120) return;       // 详情开头已在视野内
    const top = Math.min(box.scrollTop + r.top - b.top - 12, box.scrollHeight - box.clientHeight);
    box.scrollTo({ top: Math.max(0, top), behavior: 'smooth' });
  }, [sel]);
  return (
    <div ref={rootRef} style={{ maxWidth: 1480, margin: '0 auto', padding: '8px 8px 16px' }}>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 6, marginBottom: 24 }}>
        <div style={{ ...fs.meta, fontWeight: 500 }}>{eyebrow}</div>
        <h1 style={fs.h1}>{headline}</h1>
        <div style={fs.meta}>{hint}　修改请切到“{EDIT_TAB}”标签。</div>
      </div>
      {stats || notice ? (
        <div style={{ display: 'flex', flexDirection: 'column', gap: 18, marginBottom: 28 }}>{stats}{notice}</div>
      ) : null}
      <div style={{ display: 'grid', gridTemplateColumns: side ? `minmax(0,1fr) ${detailWidth}px` : '1fr', gap: side ? 36 : 28, alignItems: 'start' }}>
        <div style={{ minWidth: 0 }}>{typeof main === 'function' ? main(W - (side ? detailWidth + 36 : 0)) : main}</div>
        <div ref={detailRef} style={side ? { position: 'sticky', top: 12, borderLeft: `1px solid ${t.colorSplit}`, paddingLeft: 32 }
                                         : { borderTop: `1px solid ${t.colorSplit}`, paddingTop: 28, maxWidth: 760 }}>
          {detail}
        </div>
      </div>
    </div>
  );
}

// 所有编号 → 标题（正文里的引用悬停用）
async function loadRefs(scope) {
  const [chain, moats, theses, biz, judgments, risks] = await Promise.all([
    listRows('vi_value_chain', scope), listRows('vi_moat', scope), listRows('vi_thesis', scope), listRows('vi_biz_model', scope),
    listRows('vi_judgment', scope), listRows('vi_risk', scope),
  ]);
  const refs = {};
  chain.forEach((r) => { refs[r.code] = r.participant; });
  moats.forEach((r) => { refs[r.code] = `${r.title}（${r.verdict || ''}）`; });
  theses.forEach((r) => { refs[r.code] = `${r.title}${r.status ? '（' + r.status + '）' : ''}`; });
  biz.filter((r) => !r.business_id).forEach((r) => { refs[r.code] = `${r.element}：${r.title}`; });
  judgments.forEach((r) => { refs[r.code] = r.title; });
  risks.forEach((r) => { refs[r.code] = r.title; });
  return refs;
}

async function boot(what, fn) {
  try {
    const cos = await listRows('vi_company', { code: { $eq: COMPANY } });
    const company = cos[0];
    if (!company) { ctx.render(<Alert type="info" showIcon message={`公司表里没有代码为 ${COMPANY} 的公司`} />); return; }
    await fn(company, { company_id: { $eq: company.id } });
  } catch (error) {
    ctx.render(<Alert type="error" showIcon message={`${what}读取失败`} description={String(error?.message || error)} />);
  }
}

// 商业模式画布：左半边怎么做（合作、业务、资源），右半边为谁做（关系、渠道、客户），中间价值主张，底部成本与收入
const AREA = { 重要合作: 'kp', 关键业务: 'ka', 核心资源: 'kr', 价值主张: 'vp', 客户关系: 'cr', 渠道通路: 'ch', 客户细分: 'cs', 成本结构: 'cost', 收入来源: 'rev' };
// 五个区域各一个颜色，只用在圆点和色条上：怎么做、价值主张、为谁做、钱怎么花、钱怎么来
function zoneColor(t, el) {
  if (el === '价值主张') return t.colorPrimary;
  if (['重要合作', '关键业务', '核心资源'].includes(el)) return t.geekblue6 || '#2f54eb';
  if (['客户关系', '渠道通路', '客户细分'].includes(el)) return t.cyan6 || '#08979c';
  return el === '成本结构' ? (t.orange6 || '#d46b08') : t.colorSuccess;
}

// 关键数字：按“；”拆成一行一条，数字加粗
// 只加粗“带单位的数”“千分位数”“小数”；年份、2026H1、A2 这类编号不加粗
const NUM_RE = /((?<![A-Za-z\d.])[+−\-–]?\d[\d,，]*(?:\.\d+)?\s*(?:%|pt|个百分点|万亿元|亿元|万元|元|亿|万㎡|万吨|倍|bp)|(?<![A-Za-z\d.])[+−\-–]?\d{1,3}(?:[,，]\d{3})+(?:\.\d+)?(?![\dA-Za-z])|(?<![A-Za-z\d.])[+−\-–]?\d+\.\d+(?![\dA-Za-z%]))/g;
function Num({ text }) {
  const { t } = useUI();
  return String(text).split(NUM_RE).map((x, i) => (i % 2
    ? <b key={i} style={{ fontWeight: 600, color: t.colorTextHeading, fontVariantNumeric: 'tabular-nums' }}>{x}</b>
    : <React.Fragment key={i}>{x}</React.Fragment>));
}
const parts = (s) => String(s || '').split(/[；;]\s*/).map((x) => x.trim()).filter(Boolean);

function Cell({ r, element, selected, onSelect, max = 3, core, wide }) {
  const { t, fs } = useUI();
  const color = zoneColor(t, element);
  if (!r) {
    return (
      <div style={{ gridArea: AREA[element], border: `1px dashed ${t.colorBorder}`, borderRadius: 12, padding: 16 }}>
        <Status label={element} color={color} />
        <div style={{ ...fs.meta, color: t.colorTextQuaternary, marginTop: 6 }}>未填写</div>
      </div>
    );
  }
  const ms = usable(r.metric) ? parts(r.metric) : [];
  return (
    <Card selected={selected} onClick={() => onSelect(r.code)}
          style={{ gridArea: AREA[element], padding: core ? '18px 18px 20px' : '14px 16px 16px', display: 'flex', flexDirection: 'column', gap: 12,
                   background: core && !selected ? t.colorPrimaryBg : undefined, borderTop: `3px solid ${color}` }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <span style={{ fontSize: 13, fontWeight: 600, color: core ? t.colorPrimary : t.colorTextSecondary }}>{element}</span>
        <span style={fs.code}>{r.code}</span>
      </div>
      <div style={{ ...fs.title, fontSize: core ? 18 : 15.5, lineHeight: 1.55, ...clamp(core ? 5 : 4) }}>{r.title}</div>
      {ms.length ? (
        <div style={{ display: wide ? 'grid' : 'flex', gridTemplateColumns: wide ? 'repeat(2, minmax(0,1fr))' : undefined, flexDirection: 'column',
                      gap: wide ? '6px 20px' : 6, paddingTop: 10, borderTop: `1px solid ${t.colorSplit}` }}>
          {ms.slice(0, max).map((m, i) => (
            <div key={i} style={{ display: 'flex', gap: 8, fontSize: 13, lineHeight: 1.6, color: t.colorTextSecondary, minWidth: 0 }}>
              <span style={{ width: 4, height: 4, borderRadius: 2, background: color, flex: 'none', marginTop: 9 }} />
              <span style={{ minWidth: 0, ...clamp(core ? 4 : 2) }}><Num text={m} /></span>
            </div>
          ))}
          {ms.length > max ? <div style={{ ...fs.code, paddingLeft: 12 }}>另有 {ms.length - max} 项，点开看</div> : null}
        </div>
      ) : null}
    </Card>
  );
}

function Detail({ r, refs }) {
  if (!r) return <Empty description="点击画布中的格子查看详情" />;
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 22 }}>
      <DetailHead meta={`${r.code} · ${r.element}`} title={r.title} />
      <Section label="关键数字" text={r.metric} refs={refs} tone="key" />
      <Section label="说明" text={r.content} refs={refs} />
      <Section label="变化与风险" text={r.trend} refs={refs} tone="con" />
      <Facts facts={r.facts} />
    </div>
  );
}

boot('商业模式', async (company, scope) => {
  const [allRows, refs, businesses] = await Promise.all([listRows('vi_biz_model', scope, ['facts']), loadRefs(scope), listRows('vi_business', scope)]);
  allRows.sort(byCode);
  businesses.sort((a, b) => (a.sort || 0) - (b.sort || 0) || byCode(a,b));
  function Page() {
    const { t, fs } = useUI();
    const [businessId, setBusinessId] = useState('group');
    const rows = allRows.filter((r) => businessId === 'group' ? !r.business_id : String(r.business_id) === String(businessId));
    const business = businesses.find((b) => String(b.id) === String(businessId));
    const of = (el) => rows.find((r) => r.element === el);
    const [sel, setSel] = useState('B2');
    if (!allRows.length) return <Empty description={`${company.name}还没有填写商业模式（切到“${EDIT_TAB}”标签新增）`} />;
    const p = (el, opt = {}) => <Cell key={el} r={of(el)} element={el} selected={of(el)?.code === sel} onSelect={setSel} core={el === '价值主张'} {...opt} />;
    const zone = (area, label, color, align) => (
      <div style={{ gridArea: area, display: 'flex', alignItems: 'center', gap: 8, justifyContent: align || 'flex-start', fontSize: 12.5, color: t.colorTextSecondary }}>
        <Dot color={color} size={7} />{label}
      </div>
    );
    const canvas = (w) => (w >= 760 ? (
      <div style={{ display: 'grid', gap: 12, gridTemplateColumns: 'repeat(10, minmax(0,1fr))', alignItems: 'stretch',
                    gridTemplateAreas: '"c1 c1 c1 c1 c2 c2 c3 c3 c3 c3" "kp kp ka ka vp vp cr cr cs cs" "kp kp kr kr vp vp ch ch cs cs" "c4 c4 c4 c4 c4 c5 c5 c5 c5 c5" "cost cost cost cost cost rev rev rev rev rev"' }}>
        {zone('c1', '怎么做 · 靠谁、做什么、靠什么', zoneColor(t, '关键业务'))}
        {zone('c2', '提供什么', t.colorPrimary, 'center')}
        {zone('c3', '为谁做 · 怎么维系、怎么送达、卖给谁', zoneColor(t, '客户细分'), 'flex-end')}
        {p('重要合作', { max: 4 })}{p('关键业务')}{p('核心资源')}{p('价值主张', { max: 4 })}{p('客户关系')}{p('渠道通路')}{p('客户细分', { max: 4 })}
        <div style={{ gridArea: 'c4', marginTop: 8 }}>{zone(undefined, '钱怎么花', zoneColor(t, '成本结构'))}</div>
        <div style={{ gridArea: 'c5', marginTop: 8 }}>{zone(undefined, '钱怎么来', zoneColor(t, '收入来源'))}</div>
        {p('成本结构', { max: 4, wide: w >= 1100 })}{p('收入来源', { max: 4, wide: w >= 1100 })}
      </div>
    ) : (
      <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
        {rows.map((r) => <Cell key={r.code} r={r} element={r.element} selected={r.code === sel} onSelect={setSel} core={r.element === '价值主张'} />)}
      </div>
    ));
    const vp = of('价值主张');
    return (
      <div>
      {businesses.length > 0 && <div style={{ marginBottom: 18 }}>
        <Segmented value={businessId} onChange={(id) => {setBusinessId(id); setSel('B2');}} options={[{label:'集团整体 / 共性',value:'group'}, ...businesses.map((b) => ({label:b.name,value:String(b.id)}))]} block />
        {business && <div style={{ marginTop: 12, ...fs.body }}>
          <Section label="业务边界" text={business.boundary} refs={refs} />
          <Section label="费用分摊" text={business.cost_allocation} refs={refs} />
          <Section label="经营资产与投入" text={business.asset_boundary} refs={refs} />
        </div>}
      </div>}
      <Shell eyebrow={`${company.name} · ${business?.name || '集团整体 / 共性'} · 商业模式画布`} headline={vp ? vp.title : '商业模式'}
             hint="左边怎么做、右边为谁做、中间价值主张，底部是钱怎么花、怎么来。点格子看说明、变化与风险和依据事实。"
             main={canvas} sel={sel} minSide={1800} detail={<Detail r={rows.find((r) => r.code === sel)} refs={refs} />} />
      </div>
    );
  }
  ctx.render(<Page />);
});
}
