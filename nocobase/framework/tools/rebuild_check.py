"""空库重建核对：在临时库 vi_rebuild 用项目里的文件重建全部数据，再与在线库逐表比较。

  python3 framework/tools/rebuild_check.py              # 数据步用线上导出（默认）
  python3 framework/tools/rebuild_check.py --data seed  # 数据步用宏观与各公司手写种子（已落后，见下）
  python3 framework/tools/rebuild_check.py --data seed-live  # 数据步用 export_seed_live.py 按公司拆分的在线库种子
  python3 framework/tools/rebuild_check.py --no-export  # 复用上一次的 04_data_live.sql，不重新导出

两种数据步：
  live  01_schema.sql → 02_calc.sql → 03_ui.sql → 04_data_live.sql（由 export_live_data.py 从在线库导出）。
        验证的是框架本身：框架文件建出来的库能原样装下线上数据，且对象清单与线上逐条一致。
  seed  01_schema.sql → 02_calc.sql → 03_ui.sql → macro 与各公司 seed.sql → 各公司 greenwald.sql。
        验证的是手写种子能否重建。种子已落后于线上库（实体缺 value_chain_id、moat/risk 仍用旧列、
        缺 7 个「本环节」节点），当前必然中断在 600900 的 seed.sql；保留该模式用于观察差距。
  seed-live  01_schema.sql → 02_calc.sql → 03_ui.sql → macro/seed_live.sql → 各公司 seed_live.sql（顺序任意），
        随后重置各表 id 序列并刷新两张缓存物化视图。验证的是「按公司拆分后仍与在线库逐表一致」。

比较方法：每张 vi_ 输入表按“去掉 id、外键 id、时间戳之后的整行内容”求指纹（与插入顺序、id 分配无关）；
live 模式另外比较每张表的主键集合；关联表比较条数；估值结论按公司与情景比较每股价值，自动检查比较结果。
另外比较框架对象清单（表、视图、函数、触发器、序列、CHECK/UNIQUE 约束），用来发现“线上有、框架文件里没有”的对象，
以及两张缓存物化视图的内容。

退出码：0＝重建跑完并已列出差异；2＝重建在某一步失败（临时库保留，可直接查看）。
"""
import argparse, os, pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import export_live_data  # noqa: E402

SEEDS = ['macro', 'companies/600900_长江电力', 'companies/002078_太阳纸业', 'companies/601668_中国建筑', 'companies/01698_腾讯音乐', 'companies/01810_小米集团']
# 宏观数据与长江电力用固定 id，必须最先灌入；之后各公司按业务键写入
TMP = 'vi_rebuild'
LIVE = os.environ.get('VI_DB_NAME') or ('vi_workbench' if (ROOT / 'workbench/.env.local').is_file() else 'nocobase')
ADMIN = os.environ.get('VI_DB_ADMIN') or 'postgres'   # 建库与删库用的管理库，必须已存在且不是 TMP
SETVAL_SQL = ("DO $$ DECLARE r record; BEGIN FOR r IN SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename LIKE 'vi\\_%\\_base' LOOP "
              "EXECUTE format('SELECT setval(pg_get_serial_sequence(%L, ''id''), GREATEST((SELECT max(id) FROM %I), 1))', r.tablename, r.tablename); "
              "END LOOP; END $$;")
REFRESH_SQL = 'REFRESH MATERIALIZED VIEW vi_stmt_cache; REFRESH MATERIALIZED VIEW vi_fin_history_cache;'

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


def rebuild(mode='live', export=True):
    """按顺序灌入全部文件；返回 [(文件, 是否成功, 错误信息)]，失败即停。"""
    steps = []
    psql(ADMIN, f'DROP DATABASE IF EXISTS {TMP}')
    psql(ADMIN, f'CREATE DATABASE {TMP}')
    plan = [ROOT / 'framework/sql' / f for f in ['01_schema.sql', '02_calc.sql', '03_ui.sql']]
    after = []                                   # 框架文件跑完后、装数据前的准备动作
    tail = []                                    # 装完数据后的收尾动作
    def clear_preset():
        # 框架文件预置了少量数据（01_schema.sql 的全局门槛行等），整库导出或按公司拆分的种子会再写一遍，先清空
        psql(TMP, 'TRUNCATE ' + ', '.join(t for t in tables(TMP) if psql(TMP, f'SELECT count(*) FROM {t}').strip() not in ('0', '')) + ';')

    if mode == 'live':
        if export or not export_live_data.DEFAULT_OUT.is_file():
            sql = export_live_data.dump(LIVE)
            out = export_live_data.DEFAULT_OUT
            out.write_text(export_live_data.HEADER.format(ts=__import__('time').strftime('%Y-%m-%d %H:%M:%S'), db=LIVE) + sql,
                           encoding='utf-8')
        data = [export_live_data.DEFAULT_OUT]
        after.append(('清空框架预置数据', clear_preset))
        # 导出时禁用了触发器，缓存物化视图不会自动刷新，这里补一次。
        # 顺序不能反：vi_series 读 vi_stmt_cache，vi_fin_history_cache 又读 vi_series，
        # 先刷财务历史缓存会读到空的报表缓存，只有观察值那部分。
        tail.append(('刷新缓存物化视图', lambda: psql(TMP, REFRESH_SQL)))
    elif mode == 'seed-live':
        data = [ROOT / 'macro/seed_live.sql'] + [ROOT / s / 'seed_live.sql' for s in SEEDS[1:]]
        after.append(('清空框架预置数据', clear_preset))
        tail.append(('重置 id 序列', lambda: psql(TMP, SETVAL_SQL)))
        tail.append(('刷新缓存物化视图', lambda: psql(TMP, REFRESH_SQL)))
    else:
        data = [ROOT / s / 'seed.sql' for s in SEEDS]
        data += [ROOT / s / 'greenwald.sql' for s in SEEDS[1:]]   # 三层估值：在全部种子之后（要引用论点与假设依据）

    def run(items, labeler):
        for item in items:
            try:
                if callable(item):
                    item()
                    steps.append((pathlib.Path(f'({labeler})'), True, ''))
                else:
                    psql(TMP, file=item)
                    steps.append((item, True, ''))
            except RuntimeError as e:
                steps.append((item if not callable(item) else pathlib.Path(f'({labeler})'), False, str(e)))
                return False
        return True

    if not run(plan, '框架文件'):
        return steps
    if not run([fn for _, fn in after], '清空框架预置数据'):
        return steps
    if not run(data, '数据文件'):
        return steps
    for label, fn in tail:
        try:
            fn()
            steps.append((pathlib.Path(f'({label})'), True, ''))
        except RuntimeError as e:
            steps.append((pathlib.Path(f'({label})'), False, str(e)))
            return steps
    return steps


def tables(db):
    return psql(db, "SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename LIKE 'vi\\_%' ORDER BY 1").split()


def matviews(db):
    return psql(db, "SELECT matviewname FROM pg_matviews WHERE schemaname = 'public' AND matviewname LIKE 'vi\\_%' ORDER BY 1").split()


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


def rowtext(db, rel, floats=False):
    """按列名排序拼出整行文本；floats=True 时把浮点列四舍五入到 8 位小数（缓存物化视图有浮点尾差）。"""
    # 用 pg_attribute 而不是 information_schema.columns：后者不包含物化视图的列
    cols = [ln.split('|') for ln in psql(db, f"""SELECT a.attname, format_type(a.atttypid, a.atttypmod)
        FROM pg_attribute a JOIN pg_class c ON c.oid = a.attrelid JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public' AND c.relname = '{rel}' AND a.attnum > 0 AND NOT a.attisdropped ORDER BY a.attname""").split('\n') if ln.strip()]
    parts = []
    for c, dt in cols:
        if floats and dt in ('double precision', 'real', 'numeric'):
            parts.append(f"coalesce(round(\"{c}\"::numeric, 8)::text, 'NULL')")
        else:
            parts.append(f"coalesce(\"{c}\"::text, 'NULL')")
    return " || '|' || ".join(parts)


def idset(db, t):
    """主键集合指纹：live 模式下 id 也应与线上逐条一致；没有 id 列的表（关联表、计数器、归档表）用整行指纹。"""
    has_id = psql(db, f"SELECT 1 FROM information_schema.columns WHERE table_name = '{t}' AND column_name = 'id'").strip()
    if has_id:
        return psql(db, f"SELECT count(*), md5(coalesce(string_agg(id::text, ',' ORDER BY id), '')) FROM {t}").strip()
    expr = rowtext(db, t)
    return psql(db, f"SELECT count(*), md5(coalesce(string_agg(r, '|' ORDER BY r), '')) FROM (SELECT {expr} AS r FROM {t}) y").strip()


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


def report_matviews():
    rows = []
    live_mv, tmp_mv = set(matviews(LIVE)), set(matviews(TMP))
    for m in sorted(live_mv | tmp_mv):
        a = b = '缺失'
        if m in live_mv:
            a = psql(LIVE, f"SELECT count(*), md5(coalesce(string_agg(r, '|' ORDER BY r), '')) FROM (SELECT {rowtext(LIVE, m, True)} AS r FROM {m}) y").strip()
        if m in tmp_mv:
            b = psql(TMP, f"SELECT count(*), md5(coalesce(string_agg(r, '|' ORDER BY r), '')) FROM (SELECT {rowtext(TMP, m, True)} AS r FROM {m}) y").strip()
        rows.append((m, a, b))
    same = [m for m, a, b in rows if a == b]
    print(f'缓存物化视图：一致 {len(same)} 张，不一致 {len(rows) - len(same)} 张')
    for m, a, b in rows:
        if a != b:
            print(f'  {m}: 在线 {a} / 重建 {b}')


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--data', choices=['live', 'seed', 'seed-live'], default='live')
    ap.add_argument('--no-export', action='store_true')
    a = ap.parse_args()
    label = {'live': '线上导出 04_data_live.sql', 'seed': '手写种子', 'seed-live': '按公司拆分的在线库种子'}[a.data]
    print(f'数据步：{label}')

    steps = rebuild(a.data, export=not a.no_export)
    for f, ok, _ in steps:
        print(('  ok    ' if ok else '  失败  ') + (str(f.relative_to(ROOT)) if f.is_absolute() else str(f)))
    failed = [s for s in steps if not s[1]]
    if failed:
        f, _, err = failed[0]
        where = f.relative_to(ROOT) if f.is_absolute() else f
        print(f'\n重建在 {where} 中断，临时库 {TMP} 已保留。')
        print(err)
        sys.exit(2)

    report_objects()
    report_matviews()

    diff, same = [], 0
    iddiff = []
    for t in sorted(set(tables(LIVE)) | set(tables(TMP))):
        x, y = fingerprint(LIVE, t), fingerprint(TMP, t)
        if x != y:
            diff.append((t, x[0], y[0]))
        else:
            same += 1
            if a.data in ('live', 'seed-live') and idset(LIVE, t) != idset(TMP, t):
                iddiff.append(t)
    val = ("SELECT c.code || ' ' || round(v.av_ps::numeric, 2) || ' ' || round(v.epv_ps::numeric, 2) || ' ' "
           "|| round(v.full_ps::numeric, 2) FROM vi_gw_value v JOIN vi_company_base c ON c.id = v.company_id ORDER BY 1")
    chk = "SELECT c.code || ' ' || k.code || ' ' || k.result FROM vi_check k JOIN vi_company_base c ON c.id = k.company_id ORDER BY 1"
    v1, v2 = psql(LIVE, val).split('\n'), psql(TMP, val).split('\n')
    c1, c2 = psql(LIVE, chk).split('\n'), psql(TMP, chk).split('\n')
    print(f'三层估值：{len(v1) - 1} 行，' + ('完全一致' if v1 == v2 else '不一致：' + str(sorted(set(v1) ^ set(v2)))))
    print(f'自动检查：{len(c1) - 1} 行，' + ('完全一致' if c1 == c2 else '不一致：' + str(sorted(set(c1) ^ set(c2)))))
    print(f'数据表：一致 {same} 张，不一致 {len(diff)} 张（在线 / 重建 行数）')
    for t, x, y in diff:
        print(f'  {t}: {x} / {y}')
    if a.data in ('live', 'seed-live'):
        print(f'主键集合：{"全部一致" if not iddiff else "不一致 " + str(iddiff)}')
