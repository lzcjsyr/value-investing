"""「<公司> / 经营与财务 / 财务报表」定制页：季度完整三大报表的矩阵视图（只读）。

报表原值从 vi_fin_stmt 读取。报表明细、关键数据与趋势共用工作台的报表科目计算。
默认年度、关键科目，可切季度（累计/单季）与全部科目，带同比与趋势列。数据来自 fin_stmt（framework/tools/fin_stmt.py 灌入），
金额为亿元（报表原值÷1e8）；脚本只读，不存任何数字。

  python3 build_finstmt.py             # 给五家公司建缺的页面
  python3 build_finstmt.py --update    # 只更新已建页面的脚本（改了下面的 JS 或表的定位之后用，地址不变）
  python3 build_finstmt.py --rebuild   # 删除后重建
  ../tools/finstmt_check.sh 600900.SH  # 不开浏览器用真实数据验证脚本（Node 模拟 RunJS）
"""
import json, sys
from pathlib import Path
from build_pages import state, companies, destroy_page, ensure_group, company_root, sort_menu, blocks, page_tree, nb_json
from build_overview import apply_page, record

TITLE = '财务报表'
ICON = 'TableOutlined'
KEY = 'finstmt'

RESEARCH = Path(__file__).resolve().parents[1] / 'workbench/client/pages/research'


def script(co):
    # V2 RunJS wraps a script body, while the workbench uses ES modules.
    series = (RESEARCH / 'financial-statement-series.js').read_text().replace('export function ', 'function ', 1)
    renderer = (RESEARCH / 'financial-statements.jsx').read_text().split('\n', 1)[1]
    renderer = renderer.replace('export default async function ', 'async function ', 1)
    disclosures = {}
    if co['code'] == '01698.HK':
        snapshot = Path(__file__).resolve().parents[1] / 'companies/01698_腾讯音乐/data/fin_stmt.json'
        for row in json.loads(snapshot.read_text())['rows']:
            if row.get('source_url'):
                disclosures.setdefault(row['period'], {}).setdefault(row['stmt'], row['source_url'])
    return f"const COMPANY = '{co['code']}';\n{series}\n{renderer}\nawait renderBlock(ctx, COMPANY, {json.dumps(disclosures, ensure_ascii=False)});"


def update(co):
    uid = next(b['uid'] for b in blocks(page_tree(f"{KEY}@{co['code']}")['tree']) if b.get('use') == 'JSBlockModel')
    nb_json('flow-surfaces', 'configure', '--target', json.dumps({'uid': uid}),
            '--changes', json.dumps({'code': script(co), 'version': 'v2'}, ensure_ascii=False))
    print(co['name'], TITLE, '脚本已更新')


def page_body(co, gid=None):
    """只放三大报表；报表外的财务指标在「经营与财务 / 定量指标 / 财务指标」。"""
    return {
        'page': {'title': TITLE, 'documentTitle': f"{co['name']} · {TITLE}"},
        'assets': {'scripts': {KEY: {'version': 'v2', 'code': script(co)}}},
        'tabs': [{'title': TITLE, 'blocks': [{'key': KEY, 'type': 'jsBlock', 'script': KEY}]}]}


def create(co):
    st = state()
    gid = ensure_group(st, f"{co['name']}/经营与财务", '经营与财务', 'DatabaseOutlined', parent=company_root(st, co))
    apply_page(f"{KEY}_{co['code']}", {
        'version': '1', 'mode': 'create',
        'navigation': {'group': {'routeId': gid}, 'item': {'title': TITLE, 'icon': ICON}},
        **page_body(co, gid)})
    record(f"{KEY}@{co['code']}", gid, TITLE)


if __name__ == '__main__':
    if '--update' in sys.argv:                   # 只换脚本：页面和菜单都不动
        for co in companies():
            update(co)
        sys.exit()
    for co in companies():
        k = f"{KEY}@{co['code']}"
        if '--rebuild' in sys.argv:
            destroy_page(k)
        if k not in state()['pages']:
            create(co)
    sort_menu()
    print('完成')
