"""从 spec.py 同步建库 SQL、研究库注释、表单提示和数据结构文档。"""

import json
import re
import subprocess
import sys

import database_documentation as documentation
import gen_sql
import spec
import struct_doc

CATALOG = struct_doc.ROOT / 'workbench/server/research/catalog.json'


def validate_fields():
    expected = {}
    invalid = []
    for table in spec.TABLES:
        base = f"vi_{table['code']}_base"
        for name, field in gen_sql.base_fields(table):
            if not 10 <= len(re.findall(r'[\u3400-\u9fff]', field['desc'])) <= 28:
                invalid.append(f'{base}.{name}')
            expected[base, name] = gen_sql.col_comment(field)
    if invalid:
        raise ValueError('字段说明须有 10–28 个汉字：' + ', '.join(invalid))
    return expected


def apply_comments(expected):
    tables = set(documentation.TABLES)
    current = {(column['table'], column['name']) for column in documentation.catalogue(struct_doc.q)['columns']
               if column['table'] in tables and column['name'] not in documentation.SYSTEM_COLUMNS}
    if current != expected.keys():
        differences = sorted(current.symmetric_difference(expected))
        raise ValueError(f'研究库字段与 spec.py 不一致：{differences}')

    statements = [statement for table in spec.TABLES for statement in gen_sql.base_comments(table, 'public.')]
    sql = '\n'.join(['BEGIN;', *statements, 'COMMIT;']) + '\n'
    subprocess.run([str(struct_doc.ROOT / 'psql.sh'), '-Xq'], input=sql, text=True, check=True)

    checked = {(column['table'], column['name']): column['description']
               for column in documentation.catalogue(struct_doc.q)['columns']}
    mismatches = [f'{table}.{name}' for (table, name), comment in expected.items() if checked.get((table, name)) != comment]
    if mismatches:
        raise ValueError('研究库列注释未同步：' + ', '.join(mismatches))
    print(f'已校验 {len(tables)} 张基础表的 {len(expected)} 个列注释')


def sync_options(target, field):
    """把 spec.py 的单选选项同步到 catalog，保留已有颜色。"""
    if not field.get('options') or not isinstance(target.get('options'), list):
        return False
    existing = {option.get('value'): option for option in target['options']}
    options = []
    for value in field['options']:
        previous = existing.get(value, {})
        option = {'value': value, 'label': previous.get('label', value)}
        if previous.get('color'):
            option['color'] = previous['color']
        options.append(option)
    if options == target['options']:
        return False
    target['options'] = options
    return True


def sync_catalog():
    catalog = json.loads(CATALOG.read_text())
    physical_count = 0
    option_count = 0
    for table in spec.TABLES:
        collection = catalog[f"vi_{table['code']}"]
        fields = collection['fields']
        for name, field in gen_sql.base_fields(table):
            mapped = [key for key in dict.fromkeys((name, field['name'])) if key in fields]
            for key in mapped:
                fields[key]['description'] = field['desc']
                if sync_options(fields[key], field):
                    option_count += 1
            physical_count += bool(mapped)
        for field in table.get('calc', []):
            if field['name'] in fields:
                fields[field['name']]['description'] = field['desc']
    CATALOG.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + '\n')
    print(f'已同步工作台中有对应字段的 {physical_count} 个基础列，其中 {option_count} 个单选选项')


def main():
    expected = validate_fields()
    gen_sql.generate()
    apply_comments(expected)
    sync_catalog()
    subprocess.run([sys.executable, str(struct_doc.FRAMEWORK / 'struct_doc.py'), '--write-local', '--write-workbench'], check=True)


if __name__ == '__main__':
    main()
