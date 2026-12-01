"""Compare copied research relations and calculation results before switching traffic."""
import pathlib
import re
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parents[2]
source = sys.argv[1] if len(sys.argv) > 1 else 'nocobase'
target = sys.argv[2] if len(sys.argv) > 2 else 'vi_workbench'


def psql(db, sql):
    return subprocess.run(
        ['docker', 'compose', 'exec', '-T', 'postgres', 'psql', '-XAt',
         '-v', 'ON_ERROR_STOP=1', '-U', 'nocobase', '-d', db, '-c', sql],
        text=True, capture_output=True, check=True, cwd=root
    ).stdout.strip()


def inventory(db):
    return psql(db, """
      SELECT relname FROM pg_class WHERE relnamespace='public'::regnamespace
      AND relkind IN ('r','v','m') AND left(relname,3)='vi_' ORDER BY relname
    """).splitlines()


def fingerprints(db, names):
    query = []
    for name in names:
        if not re.fullmatch(r'vi_[a-z0-9_]+', name):
            raise ValueError(f'Unexpected relation name: {name}')
        query.append(f"""
          SELECT '{name}', count(*), md5(coalesce(string_agg(row, '|' ORDER BY row), ''))
          FROM (SELECT to_jsonb(t)::text AS row FROM public.{name} t) AS x
        """)
    return dict((row.split('|',1) for row in psql(db, ' UNION ALL '.join(query)).splitlines()))


if __name__ == '__main__':
    left, right = inventory(source), inventory(target)
    if left != right:
        sys.exit(f'对象差异：原库独有 {sorted(set(left)-set(right))}；新库独有 {sorted(set(right)-set(left))}')
    a, b = fingerprints(source, left), fingerprints(target, right)
    discrepancies = [f'{name}: {a[name]} / {b[name]}' for name in left if a[name] != b[name]]
    if discrepancies:
        sys.exit('行数或数据指纹差异：\n' + '\n'.join(discrepancies))
    print(f'{len(left)} 张表、关联表和视图的行级指纹一致。')
    for name in ['vi_company', 'vi_fin_stmt', 'vi_observation', 'vi_gw_value', 'vi_check']:
        print(f'{name} {a[name].split("|")[0]} 行')
