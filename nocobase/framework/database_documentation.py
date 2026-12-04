"""只读核验数据库目录，生成《字段字典》。"""
import collections
import datetime
import re
from zoneinfo import ZoneInfo
import spec

TABLES = {f"vi_{table['code']}_base": table for table in spec.TABLES}
SYSTEM_COLUMNS = {
    'id': '记录主键',
    'created_at': '创建时间',
    'updated_at': '最后修改时间',
    'prefix': '编号前缀，计数表的主键',
    'last_value': '此编号前缀已分配到的序号',
}
TABLE_TITLES = {
    'vi_source_base': '信息来源',
    'vi_event_base': '事项',
    'vi_fact_base': '定性事实',
    'vi_business_base': '业务划分',
    'vi_biz_model_base': '商业模式拆解',
    'vi_metric_base': '指标定义',
    'vi_observation_base': '逐期数据',
    'vi_fact_number_counter': '定性事实编号计数',
    'vi_source_number_counter': '信息来源编号计数',
}
FIELD_NOTES = {
    ('vi_source_base', 'code'): ('编号', '系统分配的永久编号，例如 `01698.HK-S001` 或 `GLOBAL-S001`。'),
    ('vi_fact_base', 'code'): ('编号', '系统分配的永久编号，例如 `01698.HK-F001`。'),
    ('vi_fin_stmt_base', 'doc_id'): ('信息来源', '关联 `vi_source_base` 的报表出处。'),
    ('vi_company_base', 'is_default'): ('原驾驶舱默认展示标记', '每家公司现在通过自己的驾驶舱入口展示，旧标记仍随公司记录存储。'),
}


def today():
    return datetime.datetime.now(ZoneInfo('Asia/Shanghai')).date().isoformat()


def catalogue(q):
    objects = q("""SELECT json_agg(json_build_object('name',c.relname,'kind',c.relkind) ORDER BY c.relname)
        FROM pg_class c WHERE c.relnamespace='public'::regnamespace AND c.relname LIKE 'vi\\_%' AND c.relkind IN ('r','v','m')""")
    columns = q("""SELECT json_agg(json_build_object('table',c.relname,'name',a.attname,
        'description',col_description(c.oid,a.attnum)) ORDER BY c.relname,a.attnum)
        FROM pg_class c JOIN pg_attribute a ON a.attrelid=c.oid AND a.attnum>0 AND NOT a.attisdropped
        WHERE c.relnamespace='public'::regnamespace AND c.relname LIKE 'vi\\_%' AND c.relkind IN ('r','v','m')""")
    return {'objects': objects or [], 'columns': columns or []}


def table_title(name):
    return TABLE_TITLES.get(name) or TABLES.get(name, {}).get('title', name)


def cell(s):
    return str(s or '').replace('|', '／').replace('\n', ' ').replace('；', '。')


def explain(f, comment, title):
    """说明栏：优先 spec 的说明；没有时取数据库注释里“名称：”之后的部分，去掉重复的可选值与关联。"""
    text = (f.get('desc') or re.sub(r'（(可选|关联)[^）]*）', '', comment or '')).strip()
    if text.startswith(title):
        text = text[len(title):].lstrip('：。 ')
    parts = [text.rstrip('。')] if text else []
    if f.get('kind') == 'm2o':
        parts.insert(0, f"关联{table_title('vi_' + f['target'] + '_base')}")
    if f.get('options'):
        parts.append('可选值为' + '、'.join(map(str, f['options'])))
    return '。'.join(parts)


def field_sections(cat, workbench_fields, tables, heading):
    cols = collections.defaultdict(list)
    for c in cat['columns']:
        cols[c['table']].append(c)
    existing = {o['name'] for o in cat['objects']}
    out = []
    for name in tables:
        t = TABLES.get(name, {'fields': []})
        fields = {f['name'] + ('_id' if f['kind'] == 'm2o' else ''): f for f in t['fields'] if f['kind'] != 'm2m'}
        ui_fields = workbench_fields.get(name.removesuffix('_base'), {}).get('fields', {})
        out += [f"{heading} {table_title(name)} `{name}`（{len(cols[name])} 个字段）", '', '| 字段 | 用途 |', '|---|---|']
        for c in cols[name]:
            key = c['name']
            f = fields.get(key, {})
            ui = ui_fields.get(key, {})
            title = SYSTEM_COLUMNS.get(key) or f.get('title') or ui.get('title') or re.split(r'[：（]', c['description'] or key)[0]
            detail = '' if key in SYSTEM_COLUMNS else explain(f, c['description'] or ui.get('description'), title)
            title, detail = FIELD_NOTES.get((name, key), (title, detail))
            out.append(f"| `{key}` | {cell('。'.join(filter(None, [title, detail])))} |")
        rels = [(f, spec.lnk_table(t, f)) for f in spec.m2m_fields(t) if spec.lnk_table(t, f) in existing]
        if rels:
            out += ['', '多对多关联', '']
            out.extend(f"- {f['title']} → {table_title('vi_' + f['target'] + '_base')}（`{link}`）" for f, link in rels)
        out.append('')
    return '\n'.join(out).rstrip()
