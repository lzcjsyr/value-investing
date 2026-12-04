"""Translate an exported, trusted workbench layout to application source (one-time V2 migration).

Read-only extraction queries are documented in MIGRATION.md. Review generated JSX
and chart SQL as source changes before using the output.
"""
import collections
import hashlib
import json
import re
import sys
from pathlib import Path
from research_layers import BUSINESS_TITLE, business_analysis_fields, fit_score_guide, organize

app = Path(__file__).resolve().parents[1]
source = Path(sys.argv[1])
page_dir = app / 'client/pages/research'
block_dir = page_dir / 'blocks'


def load(name):
    # Normalize display text from older V2 exports before rebuilding the workbench.
    text = (source / f'{name}.json').read_text()
    return json.loads(text.replace('来源文档', '数据来源')
                      .replace('这张表格引用了哪些表格', '引用来源')
                      .replace('哪些表格引用了这张表格', '被引用情况'))


def dump(value):
    return json.dumps(value, ensure_ascii=False)


def write(path, value):
    path.write_text(value + '\n', encoding='utf-8')


routes = sorted(load('routes'), key=lambda row: (row['sort'] or 0, row['id']))
models = {row['uid']: row['options'] or {} for row in load('models')}
companies = load('companies')
children = collections.defaultdict(list)
for edge in sorted(load('edges'), key=lambda row: (row['sort'] or 0, row['descendant'])):
    children[edge['ancestor']].append(edge['descendant'])
# Old exports include computed metric backlinks and reverse fact associations.
FACT_BACKLINKS = {'vi_metric': {'tracked_by', 'tracked_codes'}, 'vi_fact': {'judgments', 'theses'}}
column_rows = collections.defaultdict(dict)
for column in load('columns'):
    if column['column_name'] not in FACT_BACKLINKS.get(column['table_name'], ()):
        column_rows[column['table_name']][column['column_name']] = column

catalog = {}
for row in load('collections'):
    name = row['name']
    if name.startswith('vi_lnk_') or name not in column_rows:
        continue
    base = column_rows[name + '_base']
    title = BUSINESS_TITLE if name == 'vi_business' else row['title']
    catalog[name] = dict(title=title, label=row['options'].get('titleField') or 'id',
                         columns=list(column_rows[name]), writable=[x for x in base if x not in ('id', 'created_at', 'updated_at')],
                         required=[x for x, c in base.items() if x != 'id' and c['is_nullable']=='NO' and c['column_default'] is None],
                         fields={})
for row in sorted(load('fields'), key=lambda item: item['sort'] or 0):
    collection, name, options = row['collectionName'], row['name'], row['options']
    if collection not in catalog or name in FACT_BACKLINKS.get(collection, ()):
        continue
    schema = options.get('uiSchema') or {}
    field = dict(title=schema.get('title', name), kind=row['interface'], description=row['description'] or '')
    if options.get('enum'):
        field['options'] = options['enum']
    if options.get('target') in catalog and row['type'] in ('belongsTo', 'belongsToMany', 'hasMany', 'hasOne'):
        field['relation'] = {k: options[k] for k in ('target', 'foreignKey', 'through', 'otherKey', 'sourceKey', 'targetKey') if k in options}
        field['relation']['type'] = row['type']
        field['relation']['label'] = schema.get('x-component-props', {}).get('fieldNames', {}).get('label') or catalog[options['target']]['label']
    elif name not in column_rows[collection]:
        continue
    catalog[collection]['fields'][name] = field

chart_sql = {}
scripts = set()


def use(uid):
    return models.get(uid, {}).get('use')


def step(uid):
    return models.get(uid, {}).get('stepParams', {})


def descendants(uid):
    for child in children[uid]:
        yield child
        yield from descendants(child)


def save_script(code, chart=False):
    # React/Vite compile legacy JSX as regular source. The application never
    # evaluates scripts read from the database or sent from the browser.
    if not chart:
        code = fit_score_guide(code)
    if not chart and 'title="报表明细"' in code and "'vi_fin_stmt'" in code:
        company = re.search(r"const COMPANY = '([0-9]+\.[A-Z]+)';", code)[1]
        key = 'view-financial-statements-' + company.lower().replace('.', '-')
        imports = "import renderStatements from '../financial-statements.jsx';\n"
        args = repr(company)
        if company == '01698.HK':
            imports += "import disclosures from '../financial-statement-disclosures.json';\n"
            args += ', disclosures'
        write(block_dir / f'{key}.jsx',
              imports + f'\nexport default function renderBlock(ctx) {{\n  return renderStatements(ctx, {args});\n}}')
        scripts.add(key)
        return key
    code = re.sub(r'''href=(["'])/admin/([a-z0-9]+)\1''', r'href={ctx.pagePrefix + "\2"}', code)
    code = re.sub(r'(["\'])/admin/', r'ctx.pagePrefix + \1', code)
    if "const FLOWS =" in code and "async function flowState()" in code:
        code = re.sub(r'^const FLOWS = .*\n', '', code, flags=re.M)
        code = re.sub(r'async function flowState\(\) \{.*?\n}', """async function flowState() {
  const { data } = await ctx.request({ url: 'collection:status' });
  return { manual: { enabled: data.manual }, scheduled: [{ enabled: data.scheduled }] };
}""", code, flags=re.S)
        code = code.replace("cur.status !== '完成' &&", "!['完成', '失败'].includes(cur.status) &&")
        code = code.replace('3 分钟内没有跑完：到「设置 → 工作流 → ④ 手动采集」打开执行记录，看哪个节点出错。', '采集未完成。请到「框架与后台 → 采集 → 采集运行」查看状态。')
    matrix = "    <div style={{ display: 'grid', gridTemplateColumns: '44px repeat(3, minmax(0,1fr))',"
    code = code.replace(matrix, '    <div className="research-risk-matrix" style={{ display: \'grid\',')
    key = ('chart' if chart else 'view') + '-' + hashlib.sha256(code.encode()).hexdigest()[:14]
    if key not in scripts:
        write(block_dir / f'{key}.jsx', f'import React from "react";\n\nexport default {"async " if not chart else ""}function renderBlock(ctx) {{\n{code.rstrip()}\n}}')
        scripts.add(key)
    return key


def script(uid):
    return save_script(step(uid)['jsSettings']['runJs']['code'])


def field_path(uid):
    return step(uid).get('fieldSettings', {}).get('init', {}).get('fieldPath')


def form_fields(uid, kind, collection):
    popup = step(uid).get('popupSettings', {}).get('openView', {})
    for root in [*children[uid], popup.get('uid'), popup.get('popupTemplateUid')]:
        if not root:
            continue
        form = next((x for x in descendants(root) if use(x) == kind), None)
        if form:
            grid = next((x for x in children[form] if use(x) in ('FormGridModel', 'DetailsGridModel')), None)
            if grid:
                return [f for x in children[grid] if (f := field_path(x)) in catalog[collection]['fields']]
    return []


def bind_companies(node, collection):
    if isinstance(node, dict):
        node = {key: bind_companies(value, collection) for key, value in node.items()}
        if (node.get('path', '').endswith('company_id') or (collection == 'vi_company' and node.get('path') == 'id')) and node.get('operator') == '$eq':
            company = companies.get(str(node.get('value')))
            if company:
                node['value'] = {'companyCode': company}
    if isinstance(node, list):
        return [bind_companies(value, collection) for value in node]
    return node


def table_description(text, collection):
    text = text.replace('，“重点跟踪”列出盯着它的假设依据和风险。', '。')
    lines = []
    for line in text.splitlines():
        if '「重点跟踪」列' in line:
            continue
        if collection in ('vi_judgment', 'vi_risk') and any(
                f'的「{name}」列（自动）' in line for name in ('使用公司', '用到的宏观数据')):
            continue
        if '「使用公司」列（自动）←' in line:
            line = '　「使用公司」列（自动）← 框架与后台 / 公司'
        if '「用到的宏观数据」列（自动）←' in line:
            line = line.split('、')[0]
        lines.append(line)
    for index, line in enumerate(lines):
        if line in ('③ 引用来源：', '④ 被引用情况：') and (
                index + 1 == len(lines) or lines[index + 1].startswith('④')):
            lines[index] += '无'
    return '\n'.join(lines)


def table(uid):
    params = step(uid)
    collection = params['resourceSettings']['init']['collectionName']
    settings = params.get('tableSettings', {})
    result = dict(type='table', collection=collection, columns=[], actions={},
                  description=table_description(params.get('cardSettings', {}).get('titleDescription', {}).get('description') or '', collection),
                  scope=bind_companies(settings.get('dataScope', {}).get('filter'), collection),
                  sort=settings.get('defaultSorting', {}).get('sort', []))
    # In the current SQL migration assets belong to the company. Legacy
    # pages still split on the removed business_id column in four companies.
    if collection == 'vi_bs_item' and result['scope']:
        for item in result['scope'].get('items', []):
            if item.get('path') == 'business_id':
                item.update(path='category', operator='$in' if item['operator'] == '$notEmpty' else '$notIn',
                            value=['经营资产', '经营负债'])
    action_ids = list(children[uid])
    for child in children[uid]:
        model = models[child]
        props = model.get('props', {})
        if use(child) == 'TableColumnModel' and field_path(child) in catalog[collection]['fields']:
            result['columns'].append(dict(field=field_path(child), width=props.get('width')))
        if use(child) == 'JSColumnModel':
            result['columns'].append(dict(script=script(child), title=props.get('title'), width=props.get('width')))
        if use(child) == 'TableActionsColumnModel':
            action_ids.extend(children[child])
    for child in action_ids:
        action = use(child)
        if action == 'AddNewActionModel':
            result['actions']['add'] = form_fields(child, 'CreateFormModel', collection)
        elif action == 'EditActionModel':
            result['actions']['edit'] = form_fields(child, 'EditFormModel', collection)
        elif action == 'ViewActionModel':
            result['actions']['view'] = form_fields(child, 'DetailsBlockModel', collection)
            detail = next((x for x in descendants(child) if use(x) == 'JSBlockModel'), None)
            if detail:
                result['detail'] = script(detail)
        elif action == 'DeleteActionModel':
            result['actions']['delete'] = True
        elif action == 'BulkDeleteActionModel':
            result['actions']['bulkDelete'] = True
    return result


def block(uid):
    kind = use(uid)
    if kind == 'TableBlockModel':
        return table(uid)
    if kind == 'JSBlockModel':
        return dict(type='script', script=script(uid))
    if kind == 'ChartBlockModel':
        config = step(uid)['chartSettings']['configure']
        chart_sql[uid] = config['query']['sql']
        props = step(uid).get('cardSettings', {}).get('titleDescription', {})
        return dict(type='chart', id=uid, title=props.get('title'), script=save_script(config['chart']['option']['raw'], chart=True))
    if kind == 'MarkdownBlockModel':
        text = (models[uid]['props']['content']
                .replace('股价汇率和重点跟踪（假设依据、风险关联的指标）直接引用；其他想看的',
                         '股价和折算汇率按公司设置读取；其他想看的')
                .replace('，“重点跟踪”列出盯着它的假设依据和风险。', '。')
                .replace('、盯着的预警指标（汇总在「经营与财务 / 重点跟踪」）',
                         '，并在「预警指标」中关联需要持续观察的指标'))
        return dict(type='markdown', content=text)
    raise ValueError(f'Unsupported block {kind}: {uid}')


def grid(uid):
    props = models[uid]['props']
    rows = []
    for row in props['rowOrder']:
        columns = props['rows'][row]
        rows.append([dict(span=span, blocks=[block(x) for x in stack])
                     for span, stack in zip(props['sizes'][row], columns, strict=True)])
    return rows


def page(row):
    uid = row['schemaUid']
    model = next(x for x in children[uid] if use(x) == 'RootPageModel')
    props = step(model).get('pageSettings', {}).get('general', {})
    tabs = []
    for tab in routes:
        if tab['parentId'] != row['id'] or tab['type'] != 'tabs' or (tab['hidden'] and props.get('enableTabs')):
            continue
        g = next(x for x in children[tab['schemaUid']] if use(x) == 'BlockGridModel')
        tabs.append(dict(title=tab['title'], rows=grid(g)))
    if not tabs:
        raise ValueError(f'No tabs for {uid}')
    return dict(id=uid, title=row['title'], documentTitle=props.get('documentTitle') or row['title'], tabs=tabs)


def menu(parent=None):
    return [dict(id=r['schemaUid'], title=r['title'], icon=r['icon'], **(
        {'items': menu(r['id'])} if r['type'] == 'group' else {}
    )) for r in routes if r['parentId'] == parent and r['type'] in ('group', 'flowPage')]


block_dir.mkdir(exist_ok=True)
pages = {r['schemaUid']: page(r) for r in routes if r['type'] == 'flowPage'}
layout = organize(menu(), pages)
business_analysis_fields(catalog)
blocks = [block for page in layout['pages'].values() for tab in page['tabs']
          for row in tab['rows'] for col in row for block in col['blocks']]
used_scripts = {script_id for block in blocks for script_id in (
    block.get('script'), block.get('detail'), *(col.get('script') for col in block.get('columns', []))
) if script_id}
used_charts = {block['id'] for block in blocks if block['type'] == 'chart'}
chart_sql = {uid: sql for uid, sql in chart_sql.items() if uid in used_charts}
for stale in block_dir.glob('*.jsx'):
    if stale.stem not in used_scripts:
        stale.unlink()
write(page_dir / 'layout.json', json.dumps(layout, ensure_ascii=False, indent=2))
write(app / 'server/research/catalog.json', json.dumps(catalog, ensure_ascii=False, indent=2))
write(app / 'server/research/charts.json', json.dumps(chart_sql, ensure_ascii=False, indent=2))
print(f'{len(layout["pages"])} pages, {len(used_scripts)} view/chart modules, {len(chart_sql)} chart queries, {len(catalog)} resources')
