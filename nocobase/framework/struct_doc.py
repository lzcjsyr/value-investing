"""生成「框架与后台 / 数据结构」和本地字段字典。

  python3 struct_doc.py                    # 打印当前说明
  python3 struct_doc.py --write-local      # 更新本地两份 Markdown
  python3 struct_doc.py --write-workbench  # 更新 3.x 工作台的页面正文
  python3 struct_doc.py --apply            # 原地更新旧版 NocoBase 的 Markdown 区块
"""
import argparse
from collections import Counter
import json
from pathlib import Path
import subprocess
import sys

import database_documentation as documentation

FRAMEWORK = Path(__file__).resolve().parent
ROOT = FRAMEWORK.parent
LAYOUT = ROOT / 'workbench/client/pages/research/layout.json'
CATALOG = ROOT / 'workbench/server/research/catalog.json'
FIELDS_MARKER = '<!-- 表清单与字段 -->'


def q(sql):
    out = subprocess.run([str(ROOT / 'psql.sh'), '-qAt', '-c', 'BEGIN READ ONLY', '-c', sql, '-c', 'ROLLBACK'],
                         capture_output=True, text=True, check=True).stdout.strip()
    return json.loads(out) if out else []


def render_documents(cat=None):
    if cat is None:
        cat = documentation.catalogue(q)
    physical = {o['name'] for o in cat['objects'] if o['kind'] == 'r'}
    counts = Counter(o['kind'] for o in cat['objects'])
    base = {name for name in physical if name.endswith('_base')}
    tables = [name for name in documentation.TABLES if name in base]
    tables.extend(sorted(base.difference(tables)))
    links = {name for name in physical if name.startswith('vi_lnk_')}
    support = sorted(physical.difference(tables, links))
    if not tables:
        raise ValueError('当前库没有研究基础表')
    status = (
        f"> {documentation.today()} 核对本地 NocoBase 3 工作台研究库。"
        f"共有 **{len(tables)} 张业务基础表**、{len(links)} 张多对多关联表、{len(support)} 张系统辅助表，"
        f"合计 {len(physical)} 张实体表。另有 {counts['v']} 个普通视图和 {counts['m']} 个计算缓存（物化视图）。"
    )
    workbench_fields = json.loads(CATALOG.read_text())
    fields = documentation.field_sections(cat, workbench_fields, tables, '###')
    support_fields = documentation.field_sections(cat, workbench_fields, support, '###')
    outline = (
        '## 每张基础表的字段\n\n'
        '每节标题标明实际存储字段数，包括主键、时间和外键。多对多关联列在各表下方，'
        '通过中间表保存。最新股价、事项侧面数和每股价值由视图计算。'
    )
    field_page = '\n\n'.join([outline, fields, '## 系统辅助表的字段', support_fields])
    design = (FRAMEWORK / 'database_design.md').read_text().strip()
    if design.count(FIELDS_MARKER) != 1:
        raise ValueError('数据结构正文需要一个字段清单占位符')
    md = f"# 数据结构\n\n{status}\n\n" + design.replace(FIELDS_MARKER, field_page) + '\n'
    dictionary = f"# 字段字典\n\n{status}\n\n" + field_page + '\n'
    return md, dictionary


def render():
    return render_documents()[0]


def write_workbench(md):
    layout = json.loads(LAYOUT.read_text())
    group = next(item for item in layout['menu'] if item['title'] == '框架与后台')
    entry = next(item for item in group['items'] if item['title'] == '数据结构')
    blocks = [block for tab in layout['pages'][entry['id']]['tabs']
              for row in tab['rows'] for column in row for block in column['blocks']
              if block['type'] == 'markdown']
    if len(blocks) != 1:
        raise ValueError('数据结构页面需要一个 Markdown 区块')
    blocks[0]['content'] = md.removeprefix('# 数据结构\n\n')
    LAYOUT.write_text(json.dumps(layout, ensure_ascii=False, indent=2) + '\n')


def apply(md):
    st = json.loads((FRAMEWORK / 'pages_state.json').read_text())
    uid = st['pages']['doc_structure']['pageSchemaUid']
    tree = json.loads(subprocess.run(['nb', 'api', 'flow-surfaces', 'get', '--page-schema-uid', uid, '-j'],
                                     capture_output=True, text=True, cwd=ROOT, check=True).stdout)['data']['tree']
    found = []

    def walk(x):
        if isinstance(x, dict):
            if x.get('use') == 'MarkdownBlockModel':
                found.append(x['uid'])
            for v in x.values():
                walk(v)
        elif isinstance(x, list):
            for v in x:
                walk(v)
    walk(tree)
    assert len(found) == 1, found
    p = subprocess.run(['nb', 'api', 'flow-surfaces', 'configure', '--body',
                        json.dumps({'target': {'uid': found[0]}, 'changes': {'content': md}}, ensure_ascii=False), '-j'],
                       capture_output=True, text=True, cwd=ROOT)
    if p.returncode:
        sys.exit(p.stdout[-1500:] + p.stderr[-500:])
    print('已更新「数据结构」', found[0])


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write-local', action='store_true')
    parser.add_argument('--write-workbench', action='store_true')
    parser.add_argument('--apply', action='store_true')
    args = parser.parse_args()
    md, dictionary = render_documents()
    if args.write_local:
        folder = FRAMEWORK / 'docs'
        (folder / '数据结构说明.md').write_text(md)
        (folder / '字段字典.md').write_text(dictionary)
    if args.write_workbench:
        write_workbench(md)
    if args.apply:
        apply(md)
    if not (args.write_local or args.write_workbench or args.apply):
        print(md, end='')
