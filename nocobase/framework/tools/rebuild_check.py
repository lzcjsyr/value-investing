"""空库重建核对：只用项目里的文件（01→02→03→宏观数据与各公司 seed.sql→各公司 greenwald.sql）在临时库 vi_rebuild 重建全部数据，再与在线库逐表比较。

  python3 tools/rebuild_check.py

比较方法：每张 vi_ 输入表按“去掉 id、外键 id、时间戳之后的整行内容”求指纹（与插入顺序、id 分配无关），关联表比较条数，
估值结论按公司与情景比较每股价值，自动检查比较结果。运行时才产生的数据（采集运行、重建之后自动采集的观察与原始记录）会列为差异，属正常。

另外比较框架对象清单（表、视图、函数、触发器、序列、CHECK/UNIQUE 约束），用来发现“线上有、框架文件里没有”的对象。

退出码：0＝重建跑完并已列出差异；2＝重建在某一步失败（临时库保留，可直接查看）。
"""
import os, pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
SEEDS = ['macro', 'companies/600900_长江电力', 'companies/002078_太阳纸业', 'companies/601668_中国建筑', 'companies/01698_腾讯音乐', 'companies/01810_小米集团']
# 宏观数据与长江电力用固定 id，必须最先灌入；之后各公司按业务键写入
TMP = 'vi_rebuild'
LIVE = os.environ.get('VI_DB_NAME') or ('vi_workbench' if (ROOT / 'workbench/.env.local').is_file() else 'nocobase')
ADMIN = os.environ.get('VI_DB_ADMIN') or 'postgres'   # 建库与删库用的管理库，必须已存在且不是 TMP

OBJECTS_SQL = (
    "SELECT 'table', c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND c.relkind = 'r' "
    "UNION ALL SELECT 'view', c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND c.relkind IN ('v', 'm') "
    "UNION ALL SELECT 'func', p.proname FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public' "
    "UNION ALL SELECT 'trigger', t.tgname FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_namespace n ON n.oid = c.relnamespace "
    "WHERE n.nspname = 'public' AND NOT t.tgisinternal "
    "UNION ALL SELECT 'seq', c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND c.relkind = 'S' "
    "UNION ALL SELECT 'con', conrelid::regclass::text || '.' || conname FROM pg_constraint "
    "WHERE connamespace = 'public'::regnamespace AND contype IN ('c', 'u')"
)


def psql(db, sql=None, file=None):
    cmd = ['docker', 'compose', 'exec', '-T', 'postgres', 'psql', '-v', 'ON_ERROR_STOP=1', '-U', 'nocobase', '-d', db, '-q', '-At']
    if sql:
        cmd += ['-c', sql]
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, input=pathlib.Path(file).read_text() if file else None)
    if p.returncode:
        raise RuntimeError(f'{db} {file or sql[:80]}\n{p.stderr[-1500:]}')
    return p.stdout


def rebuild():
    """按顺序灌入全部文件；返回 [(文件, 是否成功, 错误信息)]，失败即停。"""
    steps = []
    psql(ADMIN, f'DROP DATABASE IF EXISTS {TMP}')
    psql(ADMIN, f'CREATE DATABASE {TMP}')
    plan = [ROOT / 'framework/sql' / f for f in ['01_schema.sql', '02_calc.sql', '03_ui.sql']]
    plan += [ROOT / s / 'seed.sql' for s in SEEDS]
    plan += [ROOT / s / 'greenwald.sql' for s in SEEDS[1:]]   # 三层估值：在全部种子之后（要引用论点与假设依据）
    for f in plan:
        try:
            psql(TMP, file=f)
            steps.append((f, True, ''))
        except RuntimeError as e:
            steps.append((f, False, str(e)))
            break
    return steps


def tables(db):
    return psql(db, "SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename LIKE 'vi\\_%' ORDER BY 1").split()


def objects(db):
    return {line for line in psql(db, OBJECTS_SQL).split('\n') if line}


def fingerprint(db, t):
    if not psql(db, f"SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = '{t}'").strip():
        return '缺失', None
    cols = psql(db, f"""SELECT string_agg(quote_ident(column_name), ', ' ORDER BY column_name) FROM information_schema.columns
                        WHERE table_name = '{t}' AND column_name NOT IN ('id', 'created_at', 'updated_at', 'createdAt', 'updatedAt')
                        AND column_name NOT LIKE '%\\_id'""").strip()
    if not cols:
        return psql(db, f'SELECT count(*) FROM {t}').strip(), None
    out = psql(db, f"SELECT count(*), md5(coalesce(string_agg(r, '|' ORDER BY r), '')) FROM (SELECT ({cols})::text AS r FROM {t}) x")
    n, h = out.strip().split('|')
    return n, h


def report_objects():
    a, b = objects(LIVE), objects(TMP)
    only_live, only_tmp = sorted(a - b), sorted(b - a)
    print(f'框架对象：在线 {len(a)} 个，重建 {len(b)} 个')
    for line in only_live:
        print(f'  仅在线：{line}')
    for line in only_tmp:
        print(f'  仅重建：{line}')
    if not only_live and not only_tmp:
        print('  对象清单完全一致')


if __name__ == '__main__':
    steps = rebuild()
    for f, ok, _ in steps:
        print(('  ok    ' if ok else '  失败  ') + str(f.relative_to(ROOT)))
    failed = [s for s in steps if not s[1]]
    if failed:
        f, _, err = failed[0]
        print(f'\n重建在 {f.relative_to(ROOT)} 中断，临时库 {TMP} 已保留。')
        print(err)
        sys.exit(2)

    report_objects()

    diff, same = [], 0
    for t in sorted(set(tables(LIVE)) | set(tables(TMP))):
        a, b = fingerprint(LIVE, t), fingerprint(TMP, t)
        if a != b:
            diff.append((t, a[0], b[0]))
        else:
            same += 1
    val = ("SELECT c.code || ' ' || round(v.av_ps::numeric, 2) || ' ' || round(v.epv_ps::numeric, 2) || ' ' "
           "|| round(v.full_ps::numeric, 2) FROM vi_gw_value v JOIN vi_company_base c ON c.id = v.company_id ORDER BY 1")
    chk = "SELECT c.code || ' ' || k.code || ' ' || k.result FROM vi_check k JOIN vi_company_base c ON c.id = k.company_id ORDER BY 1"
    v1, v2 = psql(LIVE, val).split('\n'), psql(TMP, val).split('\n')
    c1, c2 = psql(LIVE, chk).split('\n'), psql(TMP, chk).split('\n')
    print(f'三层估值：{len(v1) - 1} 行，' + ('完全一致' if v1 == v2 else '不一致：' + str(sorted(set(v1) ^ set(v2)))))
    print(f'自动检查：{len(c1) - 1} 行，' + ('完全一致' if c1 == c2 else '不一致：' + str(sorted(set(c1) ^ set(c2)))))
    print(f'数据表：一致 {same} 张，不一致 {len(diff)} 张（在线 / 重建 行数）')
    for t, a, b in diff:
        print(f'  {t}: {a} / {b}')
