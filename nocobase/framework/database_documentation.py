"""只读核验数据库目录，生成《字段字典》。"""
import collections
import datetime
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
# spec.py 语义类型 → 文档类型
KIND_TYPES = {
    'text': '单行文本',
    'long': '多行文本',
    'num': '数字',
    'pct': '比率',
    'int': '整数',
    'year': '年份',
    'date': '日期',
    'ts': '日期时间',
    'url': '链接',
    'bool': '布尔值',
    'select': '单选',
    'm2o': '关联',
    'json': 'JSON',
}
# PostgreSQL 列类型 → 文档类型（系统字段、扩展列与系统辅助表兜底）
PG_TYPES = {
    'bigint': '整数',
    'integer': '整数',
    'smallint': '整数',
    'double precision': '数字',
    'real': '数字',
    'boolean': '布尔值',
    'date': '日期',
    'json': 'JSON',
    'jsonb': 'JSON',
    'text': '文本',
}
PG_TYPE_PREFIXES = [
    ('numeric', '数字'),
    ('decimal', '数字'),
    ('character varying', '文本'),
    ('character', '文本'),
    ('timestamp', '日期时间'),
    ('time', '日期时间'),
]


def today():
    return datetime.datetime.now(ZoneInfo('Asia/Shanghai')).date().isoformat()


def catalogue(q):
    objects = q("""SELECT json_agg(json_build_object('name',c.relname,'kind',c.relkind) ORDER BY c.relname)
        FROM pg_class c WHERE c.relnamespace='public'::regnamespace AND c.relname LIKE 'vi\\_%' AND c.relkind IN ('r','v','m')""")
    columns = q("""SELECT json_agg(json_build_object('table',c.relname,'name',a.attname,
        'description',col_description(c.oid,a.attnum),
        'pg_type',format_type(a.atttypid,a.atttypmod),'not_null',a.attnotnull) ORDER BY c.relname,a.attnum)
        FROM pg_class c JOIN pg_attribute a ON a.attrelid=c.oid AND a.attnum>0 AND NOT a.attisdropped
        WHERE c.relnamespace='public'::regnamespace AND c.relname LIKE 'vi\\_%' AND c.relkind IN ('r','v','m')""")
    return {'objects': objects or [], 'columns': columns or []}


def table_title(name):
    return TABLE_TITLES.get(name) or TABLES.get(name, {}).get('title', name)


def cell(s):
    return str(s or '').replace('|', '／').replace('\n', ' ').replace('；', '。')


def explain(f, text):
    """正文来自列注释。枚举和关联信息取自字段定义。"""
    parts = [text.rstrip('。')] if text else []
    if f.get('kind') == 'm2o':
        parts.insert(0, f"关联{table_title('vi_' + f['target'] + '_base')}")
    if f.get('options'):
        parts.append('可选值为' + '｜'.join(map(str, f['options'])))
    return '。'.join(parts)


def data_type(f, column):
    """spec.py 语义类型优先，PostgreSQL 列类型兜底，一律输出可读中文。"""
    pg_type = column.get('pg_type') or ''
    # 列注释声明存的是 JSON 文本时，按 JSON 展示（spec.py 用 long 承载这类内容）
    if 'JSON' in (column.get('description') or '') and pg_type.startswith(('text', 'json')):
        return 'JSON'
    if f.get('kind') in KIND_TYPES:
        return KIND_TYPES[f['kind']]
    base = pg_type.split('(')[0].strip()
    if base in PG_TYPES:
        return PG_TYPES[base]
    for prefix, label in PG_TYPE_PREFIXES:
        if base.startswith(prefix):
            return label
    return '文本'


def field_sections(cat, tables, heading):
    cols = collections.defaultdict(list)
    for c in cat['columns']:
        cols[c['table']].append(c)
    existing = {o['name'] for o in cat['objects']}
    out = []
    for name in tables:
        t = TABLES.get(name, {'fields': []})
        fields = {f['name'] + ('_id' if f['kind'] == 'm2o' else ''): f for f in t['fields'] if f['kind'] != 'm2m'}
        out += [f"{heading} {table_title(name)} `{name}`（{len(cols[name])} 个字段）", '',
                '| 字段 | 类型 | 必填 | 用途 |', '|---|---|---|---|']
        for c in cols[name]:
            key = c['name']
            f = fields.get(key, {})
            label, _, description = (c['description'] or '').partition('：')
            title = SYSTEM_COLUMNS.get(key) or label or f.get('title', key)
            detail = '' if key in SYSTEM_COLUMNS else explain(f, description)
            required = '是' if c.get('not_null') else '—'
            out.append(f"| `{key}` | {data_type(f, c)} | {required} | {cell('。'.join(filter(None, [title, detail])))} |")
        rels = [(f, spec.lnk_table(t, f)) for f in spec.m2m_fields(t) if spec.lnk_table(t, f) in existing]
        if rels:
            out += ['', '多对多关联', '']
            out.extend(f"- {f['title']} → {table_title('vi_' + f['target'] + '_base')}（`{link}`）" for f, link in rels)
        out.append('')
    return '\n'.join(out).rstrip()
