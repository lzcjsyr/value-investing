"""按公司把在线库数据拆成可独立装载的种子文件（由在线库生成，不进 git）。

  python3 framework/tools/export_seed_live.py             # 生成 macro/seed_live.sql 与 companies/*/seed_live.sql
  python3 framework/tools/export_seed_live.py --db vi_rebuild

空库装载：01_schema.sql → 02_calc.sql → 03_ui.sql → macro/seed_live.sql → 各公司 seed_live.sql（顺序任意），
随后重置各表 id 序列并刷新两张缓存物化视图；rebuild_check.py --data seed-live 会自动完成并与在线库逐表核对。

分区规则（每行恰好进一个文件）：
  · 有 company_id 的表按 company_id；vi_company_base 按 id；
  · 关联表按第一根外键指向的父表（vi_*_base，带 company_id）的公司归属；
  · vi_observation_base、vi_collector_base 按 metric_id 指向指标的公司归属；
  · vi_raw_capture_base 按 collector_id → 采集配置 → 指标的公司归属；
  · 其余（计数器、设置、归档表）以及公司归属为空的行（宏观指标、汇率、利率等）归 macro。
文件内先禁用全部触发器、提交前恢复（与 pg_dump --disable-triggers 同理：公司与指标互相引用，装载顺序解不开）。
保留原表 id，因此五家公司文件可按任意顺序灌入同一空库。
"""
import argparse, os, pathlib, subprocess, time

ROOT = pathlib.Path(__file__).resolve().parents[2]
LIVE = os.environ.get('VI_DB_NAME') or ('vi_workbench' if (ROOT / 'workbench/.env.local').is_file() else 'nocobase')
DIRS = {'600900.SH': '600900_长江电力', '002078.SZ': '002078_太阳纸业', '601668.SH': '601668_中国建筑',
        '01698.HK': '01698_腾讯音乐', '01810.HK': '01810_小米集团'}

HEADER = """-- 按公司拆分的在线库种子（自动生成，勿手改）
-- 生成时间：{ts}
-- 来源库：{db}
-- 分区：{title}
-- 生成方式：export_seed_live.py（COPY 文本格式，保留原表 id；文件内先禁用全部触发器，提交前恢复）
-- 装载：01_schema.sql → 02_calc.sql → 03_ui.sql → macro/seed_live.sql → 各公司 seed_live.sql（顺序任意）；
--   全部装完后重置各表 id 序列，并刷新 vi_stmt_cache 与 vi_fin_history_cache（顺序不能反）。
-- 与 framework/sql/04_data_live.sql 是同一份数据的两种切法：整库一份 / 按公司拆分。
"""


def psql(db, sql=None, script=None):
    cmd = ['docker', 'compose', 'exec', '-T', 'postgres', 'psql', '-v', 'ON_ERROR_STOP=1', '-U', 'nocobase', '-d', db, '-q', '-At']
    if sql is not None:
        cmd += ['-c', sql]
    else:
        cmd += ['-f', '-']
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, input=script)
    if p.returncode:
        raise SystemExit(f'psql 失败：\n{p.stderr[-2000:]}')
    return p.stdout


def load_meta(db):
    tables = psql(db, "SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename LIKE 'vi\\_%' ORDER BY 1").split()
    cols = {}
    out = psql(db, "SELECT table_name || ':' || string_agg(column_name, ',' ORDER BY ordinal_position) FROM information_schema.columns "
                   "WHERE table_schema = 'public' AND table_name LIKE 'vi\\_%' GROUP BY table_name")
    for line in out.split('\n'):
        if line.strip():
            t, c = line.split(':', 1)
            cols[t] = c.split(',')
    companies = [ln.split(' ', 1) for ln in psql(db, 'SELECT id || \' \' || code FROM vi_company_base ORDER BY id').split('\n') if ln.strip()]
    unknown = [code for _, code in companies if code not in DIRS]
    if unknown:
        raise SystemExit(f'在线库有未登记目录的公司：{unknown}；请先在 DIRS 里补上目录再导出')
    return tables, cols, [(int(i), code) for i, code in companies]


def via(table, cols, cid):
    """返回 (外键列, 父表)；父表带 company_id。找不到时返回 None。"""
    for c in cols[table]:
        if not c.endswith('_id'):
            continue
        parent = f'vi_{c[:-3]}_base'
        if parent in cols and 'company_id' in cols[parent]:
            return c, parent
    return None


def predicate(table, cols, cid):
    """该表属于公司 cid 的 WHERE 条件；cid 为 None 表示 macro（不属于任何公司）。"""
    c = cols[table]
    if 'company_id' in c:
        return 'company_id IS NULL' if cid is None else f'company_id = {cid}'
    if table == 'vi_company_base':
        return 'FALSE' if cid is None else f'id = {cid}'
    if table in ('vi_observation_base', 'vi_collector_base'):
        return (f'metric_id IN (SELECT id FROM vi_metric_base WHERE company_id = {cid})' if cid is not None
                else 'metric_id IS NULL OR metric_id IN (SELECT id FROM vi_metric_base WHERE company_id IS NULL)')
    if table == 'vi_raw_capture_base':
        if cid is not None:
            return (f'collector_id IN (SELECT id FROM vi_collector_base WHERE metric_id IN '
                    f'(SELECT id FROM vi_metric_base WHERE company_id = {cid}))')
        return ('collector_id IS NULL OR collector_id IN (SELECT id FROM vi_collector_base WHERE metric_id IS NULL '
                'OR metric_id IN (SELECT id FROM vi_metric_base WHERE company_id IS NULL))')
    if table.startswith('vi_lnk_'):
        v = via(table, cols, cid)
        if v:
            fk, parent = v
            return (f'{fk} IN (SELECT id FROM {parent} WHERE company_id = {cid})' if cid is not None
                    else f'{fk} IS NULL OR {fk} IN (SELECT id FROM {parent} WHERE company_id IS NULL)')
    return 'TRUE' if cid is None else 'FALSE'


def dump_partition(db, tables, cols, cid):
    script = []
    for t in tables:
        pred = predicate(t, cols, cid)
        if pred == 'FALSE':
            continue
        collist = ', '.join(f'"{c}"' for c in cols[t])
        script.append(f'\\echo ###TABLE {t}')
        script.append(f'COPY (SELECT {collist} FROM public.{t} WHERE {pred}) TO STDOUT;')
    out = psql(db, script='\n'.join(script) + '\n')
    lines = out.split('\n')
    if lines and lines[-1] == '':
        lines.pop()
    sections, cur = {}, None
    for line in lines:
        if line.startswith('###TABLE '):
            cur = line[len('###TABLE '):]
            sections[cur] = []
        elif cur is not None:
            sections[cur].append(line)
    return sections


def write_file(path, db, title, tables, cols, sections):
    ts = time.strftime('%Y-%m-%d %H:%M:%S')
    parts = [HEADER.format(ts=ts, db=db, title=title), 'BEGIN;']
    parts += [f'ALTER TABLE public.{t} DISABLE TRIGGER ALL;' for t in tables]
    rows_total = 0
    for t in tables:
        rows = sections.get(t) or []
        if not rows:
            continue
        collist = ', '.join(f'"{c}"' for c in cols[t])
        parts.append(f'COPY public.{t} ({collist}) FROM stdin;')
        parts.extend(rows)
        parts.append('\\.')
        rows_total += len(rows)
    parts += [f'ALTER TABLE public.{t} ENABLE TRIGGER ALL;' for t in tables]
    parts.append('COMMIT;')
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text('\n'.join(parts) + '\n', encoding='utf-8')
    return rows_total, path.stat().st_size


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--db', default=LIVE)
    a = ap.parse_args()

    tables, cols, companies = load_meta(a.db)
    n, size = write_file(ROOT / 'macro/seed_live.sql', a.db, 'macro（不属于任何公司的行：宏观指标、汇率、利率、计数器、设置、归档）',
                         tables, cols, dump_partition(a.db, tables, cols, None))
    print(f'macro/seed_live.sql：{n} 行，{size / 1048576:.2f} MB')
    for cid, code in companies:
        n, size = write_file(ROOT / 'companies' / DIRS[code] / 'seed_live.sql', a.db,
                             f'{DIRS[code]}（{code}，company_id = {cid}）', tables, cols, dump_partition(a.db, tables, cols, cid))
        print(f'companies/{DIRS[code]}/seed_live.sql：{n} 行，{size / 1048576:.2f} MB')
