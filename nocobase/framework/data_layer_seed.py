"""种子用：写入一家公司的“关注”与数据底稿补充（companies/<公司>/data/data_layer.json），按业务键定位，可重复执行。

data_layer.json 记录 2026-10-26 几次重构的结果，由 framework/migrate_*.py 写入（数据底稿四样东西、指标与数据、历史年度与资产项目）：
  new_metrics       数据里还没有、要先建的指标
  stmt_metrics      与三大报表重复的指标：改为报表计算（写公式、删掉另存的数）
  display_basis        指标的展示口径；basis_fix  口径记错的指标（连同每期数据一起改）
  metric_updates    指标的跟踪用途（说明）、数据来源、频率
  judgment_metrics  假设依据 → 跟踪指标        risk_metrics  风险 → 预警指标
  moat_metrics      竞争壁垒 → 依据指标
  text              研究正文的改写（原跟踪事项编号换成名称、补写的“持续跟踪：…”），整段覆盖
  facts             定性事实（原“重要事实”）的备注
  new_stmt          资产项目要引用、数据里还没有的报表计算指标
  history           历史年度每列对应的指标（报表公式或披露）与需要录入的年份值（追溯调整值、报表外的数；值为空＝该年明确不取报表值）
  assets            资产估值与调整：引用指标的项目（按编号＋情景）
  merge_metrics     同一序列被拆成两个指标的：并入保留的那个（按系数换算单位）后删除
  year_notes        原历史年度的年度备注，写成定性事实（“<年> 年度数据口径与说明”；腾讯音乐已并入数据来源）
  company           公司表补充字段（如口径变化年份）
报表原值（data/fin_stmt.json）由 fin_stmt_statements() 写入，放在最前。
指标按 名称＋单位＋归属（公司或宏观）定位（一个指标一行，口径记在每期数据上）。放在种子最后执行（指标、假设依据、事实都写完之后）。
"""
import json


def lit(v):
    return 'NULL' if v is None else "'" + str(v).replace("'", "''") + "'"


def occurred_at(period, as_of):
    """定性事实/事项的发生时间：迁移 2026-12-03e 的合并规则——
    period 只是 4 位年份、as_of 是同年非年末日期时用 as_of 的精确日期，否则保留 period。"""
    import re
    if period and re.fullmatch(r'\d{4}', str(period)) and as_of:
        m = re.fullmatch(r'(\d{4})-(\d{2})-(\d{2})', str(as_of))
        if m and int(m.group(1)) == int(period) and f'{m.group(2)}-{m.group(3)}' != '12-31':
            return str(as_of)
    return period


def metric(co, m):
    owner = 'company_id IS NULL' if m.get('macro') else f'company_id = {co}'
    return (f"(SELECT id FROM vi_metric_base WHERE {owner} AND name = {lit(m['name'])} "
            f"AND unit IS NOT DISTINCT FROM {lit(m.get('unit'))} ORDER BY id LIMIT 1)")


def fin_stmt_statements(co, path):
    """三大报表原值（tools/fin_stmt.py 的快照）：先删后写，一条语句写完（报表缓存只刷新一次）。"""
    rows = json.loads(path.read_text())['rows']
    if any(r.get('source_url') for r in rows):
        values = ',\n'.join('(' + ', '.join(lit(v) for v in (
            r['period'], r['period_end'], r['stmt'], r['item'], r['seq'], r['amount'],
            r.get('currency'), r.get('unit'), r.get('source_doc_url') or r.get('source_url'),
            r.get('notes'),
        )) + ')' for r in rows)
        return [f'DELETE FROM vi_fin_stmt_base WHERE company_id = {co};',
                f"""INSERT INTO vi_fin_stmt_base
(company_id,period,period_end,stmt,item,seq,amount,currency,unit,doc_id,notes)
SELECT {co}, v.period,v.period_end::date,v.stmt,v.item,v.seq::integer,v.amount::double precision,
       v.currency,v.unit,(SELECT min(id) FROM vi_source_base WHERE company_id={co} AND url=v.url),v.notes
FROM (VALUES {values}) v(period,period_end,stmt,item,seq,amount,currency,unit,url,notes);"""]
    vals = ',\n'.join(f"({co}, {lit(r['period'])}, {lit(r['period_end'])}, {lit(r['stmt'])}, {lit(r['item'])}, "
                      f"{r['seq'] if r.get('seq') is not None else 'NULL'}, {repr(r['amount']) if r.get('amount') is not None else 'NULL'}, "
                      f"{lit(r.get('currency'))}, {lit(r.get('unit'))})" for r in rows)
    return [f'DELETE FROM vi_fin_stmt_base WHERE company_id = {co};',
            f'INSERT INTO vi_fin_stmt_base (company_id, period, period_end, stmt, item, seq, amount, currency, unit) VALUES\n{vals};']



def track_statements(co, path):
    """跟踪脚本的快照（framework/tools/track.py 写 companies/<公司>/data/track.json）→ SQL；在线入库与种子共用。
    指标按 名称＋单位＋归属 定位，没有才建（编号：公司指标＝公司代码.T 顺序号，宏观指标用快照里的 code）；宏观指标同时登记“订阅的宏观数据”。
    公司指标的每期数据走 vi_put_disclosed（同期间同口径先删后写）；宏观日度行情只补库里没有的日期（采集工作流写过的日期不动）。"""
    if not path.exists():
        return []
    d = json.loads(path.read_text())
    out = []
    for m in d.get('metrics', []):
        owner = 'company_id IS NULL' if m.get('macro') else f'company_id = {co}'
        cols = 'code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, notes'
        code = lit(m['code']) if m.get('macro') else (
            f"(SELECT c.code || '.T' || lpad((coalesce((SELECT max(substring(x.code FROM '\\.T(\\d+)$')::int) FROM vi_metric_base x "
            f"WHERE x.code LIKE c.code || '.T%'), 0) + 1)::text, 3, '0') FROM vi_company_base c WHERE c.id = {co})")
        out.append(f"INSERT INTO vi_metric_base ({cols}) SELECT {code}, {lit(m['name'])}, {lit(m['unit'])}, {lit(m['category'])}, "
                   f"{lit(m['source_kind'])}, {lit(m['display_basis'])}, {'NULL' if m.get('macro') else co}, {lit(m['source_name'])}, "
                   f"{lit(m['frequency'])}, {lit(m.get('notes'))} "
                   f"WHERE NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE {owner} AND name = {lit(m['name'])} AND unit IS NOT DISTINCT FROM {lit(m['unit'])});")
        out.append(f"UPDATE vi_metric_base SET category = {lit(m['category'])}, display_basis = {lit(m['display_basis'])}, source_name = {lit(m['source_name'])}, "
                   f"frequency = {lit(m['frequency'])}, notes = {lit(m.get('notes'))} "
                   f"WHERE {owner} AND name = {lit(m['name'])} AND unit IS NOT DISTINCT FROM {lit(m['unit'])};")
        if m.get('macro'):
            out.append(f"INSERT INTO vi_lnk_company_macro_metrics (company_id, metric_id, \"createdAt\", \"updatedAt\") "
                       f"SELECT {co}, id, now(), now() FROM vi_metric_base WHERE company_id IS NULL AND name = {lit(m['name'])} "
                       f"AND unit IS NOT DISTINCT FROM {lit(m['unit'])} ON CONFLICT DO NOTHING;")
    macro = {(m['name'], m['unit']) for m in d.get('metrics', []) if m.get('macro')}
    # 宏观指标分两种：日度行情（时点、无期间）只补缺的日期；按期发布的统计数（有期间，如 2026M09、2026Q3）同期间同口径先删后写
    daily = [o for o in d.get('observations', []) if (o['name'], o['unit']) in macro and not o.get('period')]
    for o in d.get('observations', []):
        if (o['name'], o['unit']) in macro and o.get('period'):
            mid = (f"(SELECT id FROM vi_metric_base WHERE company_id IS NULL AND name = {lit(o['name'])} "
                   f"AND unit IS NOT DISTINCT FROM {lit(o['unit'])})")
            yoy = 'NULL' if o.get('yoy') is None else repr(o['yoy'])
            out.append(f"DELETE FROM vi_observation_base WHERE metric_id = {mid} AND period = {lit(o['period'])} AND basis = {lit(o['basis'])};")
            out.append(f"INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES "
                       f"({mid}, {lit(o['obs_date'])}, {lit(o['period'])}, {lit(o['basis'])}, {repr(o['value'])}, {lit(o.get('summary'))});")
    if daily:
        by = {}
        for o in daily:
            by.setdefault((o['name'], o['unit']), []).append(o)
        for (name, unit), rows in by.items():
            vals = ',\n'.join(f"({lit(o['obs_date'])}::date, {repr(o['value'])})" for o in rows)
            out.append(f"INSERT INTO vi_observation_base (metric_id, obs_date, basis, value, summary)\n"
                       f"SELECT m.id, v.d, '时点', v.x, {lit(d.get('daily_note'))} FROM (VALUES\n{vals}) v(d, x)\n"
                       f"JOIN vi_metric_base m ON m.company_id IS NULL AND m.name = {lit(name)} AND m.unit IS NOT DISTINCT FROM {lit(unit)}\n"
                       f"WHERE NOT EXISTS (SELECT 1 FROM vi_observation_base o WHERE o.metric_id = m.id AND o.obs_date = v.d);")
    source_titles = {(m['name'], m['unit']): m.get('source_title') for m in d.get('metrics', [])}
    for o in d.get('observations', []):
        key = (o['name'], o['unit'])
        if key in macro:
            continue
        title = source_titles.get(key)
        doc = (f"(SELECT id FROM vi_source_base WHERE company_id = {co} "
               f"AND title = {lit(title)} ORDER BY id LIMIT 1)") if title else 'NULL'
        yoy = 'NULL' if o.get('yoy') is None else repr(o['yoy'])
        out.append(f"SELECT vi_put_disclosed({co}, {lit(o['name'])}, {lit(o['basis'])}, {lit(o['unit'])}, {lit(o['period'])}, "
                   f"{lit(o['obs_date'])}, {repr(o['value'])}, {yoy}, {lit(o.get('summary'))}, {doc});")
    return out

def statements(co, path):
    """co：公司 id 的 SQL 表达式（如 '7' 或 '(SELECT id FROM vi_company_base WHERE code = ...)'）。"""
    d = json.loads(path.read_text())
    out = []
    for m in d.get('new_metrics', []):
        out.append(f"""INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency)
SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\\.D(\\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),
       {lit(m['name'])}, {lit(m['unit'])}, {lit(m['category'])}, {lit(m['source_kind'])}, {lit(m['display_basis'])}, c.id, {lit(m['source_name'])}, {lit(m['frequency'])}
FROM vi_company_base c WHERE c.id = {co} AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = {lit(m['name'])});""")
    out.append(f'SELECT vi_merge_company_metrics({co});')
    for g in d.get('merge_metrics', []):
        frm, into = metric(co, g['from']), metric(co, g['into'])
        out.append(f"UPDATE vi_observation_base SET metric_id = {into}, value = value * {g['factor']} WHERE metric_id = {frm} AND {into} IS NOT NULL;")
        out.append(f"DELETE FROM vi_metric_base WHERE id = {frm} AND {into} IS NOT NULL;")
    if d.get('company'):
        sets = ', '.join(f'{k} = {lit(v)}' for k, v in d['company'].items())
        out.append(f"UPDATE vi_company_base SET {sets} WHERE id = {co};")
    for n in d.get('year_notes', []):
        title = f"{n['year']} 年度数据口径与说明"
        src = f"(SELECT id FROM vi_source_base WHERE company_id = {co} AND title = {lit(n['source'])} ORDER BY id LIMIT 1)" if n.get('source') else 'NULL'
        out.append(f"DELETE FROM vi_fact_base WHERE company_id = {co} AND title = {lit(title)};")
        # occurred_at：年度口径写年份（迁移 2026-12-03e 的合并规则：as_of 为同年 12-31 时保留 period）
        out.append(f"INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at, verify_status, source_id) VALUES "
                   f"({co}, {lit(title)}, '财务', {lit(n['statement'])}, '{n['year']}', '待核验', {src});")
    for m in d.get('metric_updates', []):          # 先于报表计算：报表计算会把数据来源改写为报表公式
        sets = ', '.join(f'{k} = {lit(m[k])}' for k in ('notes', 'source_name', 'frequency') if k in m)
        out.append(f"UPDATE vi_metric_base SET {sets} WHERE id = {metric(co, m)};")
    for m in d.get('stmt_metrics', []):
        out.append(f"SELECT vi_metric_to_stmt({co}, {lit(m['name'])}, {lit(m['unit'])}, {lit(m['formula'])}, {lit(m['display_basis'])});")
    for m in d.get('display_basis', []):
        out.append(f"UPDATE vi_metric_base SET display_basis = {lit(m['display_basis'])} WHERE id = {metric(co, m)};")
    for m in d.get('basis_fix', []):
        out.append(f"UPDATE vi_observation_base SET basis = {lit(m['display_basis'])} WHERE metric_id = {metric(co, m)};")
        out.append(f"UPDATE vi_metric_base SET display_basis = {lit(m['display_basis'])} WHERE id = {metric(co, m)};")
    for t, key, link in (('judgment', 'judgment_metrics', 'metrics'), ('risk', 'risk_metrics', 'metrics'),
                         ('moat', 'moat_metrics', 'basis_metrics')):
        for code, m in d.get(key, []):
            indicator = metric(co, m)
            out.append(f"INSERT INTO vi_lnk_{t}_{link} ({t}_id, metric_id, \"createdAt\", \"updatedAt\") SELECT x.id, {indicator}, now(), now() FROM vi_{t}_base x "
                       f"WHERE x.company_id = {co} AND x.code = {lit(code)} AND {indicator} IS NOT NULL ON CONFLICT DO NOTHING;")
    for t, code, col, text in d.get('text', []):
        out.append(f"UPDATE vi_{t}_base SET {col} = {lit(text)} WHERE company_id = {co} AND code = {lit(code)};")
    for title, _metric, notes in d.get('facts', []):        # 第二项是已取消的“相关指标”（2026-10-27），不再写入
        out.append(f"UPDATE vi_fact_base SET notes = {lit(notes)} WHERE company_id = {co} AND title = {lit(title)};")
    for m in d.get('new_stmt', []):
        out.append(new_metric(co, m['name'], m['unit'], '财务', '报表计算', '时点', '季', m['formula']))
    for e in d.get('history', []):
        m, f = e['metric'], e['formula']
        out.append(new_metric(co, m['name'], m['unit'], '经营' if e['field'] == 'volume' else '财务', '报表计算' if f else '年报',
                              '时点' if e['balance'] else '全年', '年', f))
        for v in e['values']:
            basis, period = ('时点', f"{v['year']}Q4") if e['balance'] else ('全年', str(v['year']))
            out.append(f"DELETE FROM vi_observation_base WHERE metric_id = {metric(co, m)} AND basis = {lit(basis)} AND period = {lit(period)};")
            out.append(f"INSERT INTO vi_observation_base (metric_id, obs_date, period, basis, value, summary) VALUES "
                       f"({metric(co, m)}, '{v['year']}-12-31', {lit(period)}, {lit(basis)}, {repr(v['value']) if v['value'] is not None else 'NULL'}, {lit(v['summary'])});")
    return out


def new_metric(co, name, unit, category, kind, basis, frequency, formula):
    """没有同名同单位的指标才新建（代码＝公司代码.D 顺序号）。"""
    source = ('财务数据（三大报表）：' + formula) if formula else '年报'
    return (f"INSERT INTO vi_metric_base (code, name, unit, category, source_kind, display_basis, company_id, source_name, frequency, formula)\n"
            f"SELECT c.code || '.D' || lpad((coalesce((SELECT max(substring(x.code FROM '\\.D(\\d+)$')::int) FROM vi_metric_base x WHERE x.code LIKE c.code || '.D%'), 0) + 1)::text, 3, '0'),\n"
            f"       {lit(name)}, {lit(unit)}, {lit(category)}, {lit(kind)}, {lit(basis)}, c.id, {lit(source)}, {lit(frequency)}, {lit(formula)}\n"
            f"FROM vi_company_base c WHERE c.id = {co} AND NOT EXISTS (SELECT 1 FROM vi_metric_base WHERE company_id = c.id AND name = {lit(name)} "
            f"AND unit IS NOT DISTINCT FROM {lit(unit)});")
