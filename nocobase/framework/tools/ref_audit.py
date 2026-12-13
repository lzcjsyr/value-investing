"""正文编号引用体检：商业模式、风险、假设依据等正文里写的编号（B3、M1、R2、J-WC、Q11……），
是否在这家公司的对应表里存在。只读在线库，不改任何数据。

  python3 tools/ref_audit.py            全部公司
  python3 tools/ref_audit.py 600900.SH  只查一家

“每个观点只写一处”靠编号互相引用；编号改了、删了，正文里的引用不会自动更新，用这个脚本找断链。
结构化关联（多对多）不在这里查，它们由外键保证。
"""
import json
import pathlib, re, subprocess, sys
from collections import defaultdict

ROOT = pathlib.Path(__file__).resolve().parents[2]
# 编号前缀 → (表, 编号列)
TARGETS = {'B': ('biz_model', 'code'), 'M': ('moat', 'code'),
           'R': ('risk', 'code'), 'J': ('judgment', 'code'), 'Q': ('issue', 'code')}
# 被扫描的正文列（表 → 列）
TEXT = {
    'biz_model': ['title', 'content', 'trend'],
    'value_chain': ['analysis', 'key_scale'],
    'entity': ['strategy', 'vs_us'],
    'moat': ['analysis', 'financial_link', 'counter', 'monitoring'],
    'risk': ['analysis', 'counter', 'monitoring'],
    'governance': ['title', 'analysis', 'counter'],
    'judgment': ['fact_layer', 'judgment', 'transmission', 'change_threshold', 'no_change_condition', 'counter_evidence'],
}
# J-XXX 的假设依据编号；其余是“字母＋数字”。前后不能紧挨字母数字（避免 B2B、5G、M2 芯片型号之类误报时仍可人工判断）
# 议题编号一律两位补零（Q01、Q02……）：裸写的 Q1—Q4 是季度（如「Q3 现金及存款」「Q2—Q4 约 24—25 亿」），不当引用；
# Q5—Q9 与 Q10 以上仍按议题编号查，写漏补零会被报出来。
PAT = re.compile(r'(?<![A-Za-z0-9-])(J-[A-Z][A-Z0-9]*(?:-[A-Z0-9]+)*|[BMR]\d{1,2}|Q(?:0\d|[1-9]\d|[5-9]))(?![A-Za-z0-9])')


def psql(sql):
    p = subprocess.run([str(ROOT / 'psql.sh'), '-At', '-c', f'SELECT row_to_json(x) FROM ({sql}) x'],
                       capture_output=True, text=True, check=True)
    return [list(json.loads(line).values()) for line in p.stdout.splitlines() if line]


def main(only=None):
    cos = psql("SELECT id, code, name FROM vi_company_base ORDER BY id")
    total = 0
    for cid, ccode, cname in cos:
        if only and ccode not in only:
            continue
        have = defaultdict(set)
        for t, col in set(TARGETS.values()):
            for (v,) in psql(f"SELECT {col} FROM vi_{t}_base WHERE company_id = {cid} AND {col} IS NOT NULL"):
                have[t].add(v)
        broken = defaultdict(set)       # 编号 → 出现在哪些行
        for t, cols in TEXT.items():
            label = {'entity': 'name', 'governance': 'element', 'value_chain': 'participant'}.get(t, 'code')
            for row in psql(f"SELECT {label}, {', '.join(cols)} FROM vi_{t}_base WHERE company_id = {cid}"):
                key, text = row[0], ' '.join(value for value in row[1:] if value)
                for ref in set(PAT.findall(text)):
                    tbl = TARGETS['J' if ref.startswith('J-') else ref[0]][0]
                    if ref not in have[tbl]:
                        broken[ref].add(f'{t}:{key}')
        print(f'{cname}（{ccode}）：' + ('无断链' if not broken else f'{len(broken)} 个编号找不到'))
        for ref in sorted(broken):
            print(f'  {ref:<10} 出现在 {"、".join(sorted(broken[ref]))}')
        total += len(broken)
    return total


if __name__ == '__main__':
    sys.exit(1 if main(set(sys.argv[1:]) or None) else 0)
