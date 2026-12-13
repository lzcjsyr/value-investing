"""把在线库的全部 vi_* 数据导出为 framework/sql/04_data_live.sql（pg_dump --data-only，COPY 格式）。

空库重建的数据步用它：01_schema.sql → 02_calc.sql → 03_ui.sql → 04_data_live.sql。
导出文件由本脚本生成、不进 git（体积大且随每次写入变化），需要时重新跑一遍即可；
种子文件（companies/*/seed.sql 等）仍保留为手写来源，但已落后于线上库，见 framework/README.md。

  python3 framework/tools/export_live_data.py                 # 导出到默认路径
  python3 framework/tools/export_live_data.py --out /tmp/x.sql
  python3 framework/tools/export_live_data.py --db vi_rebuild  # 从别的库导出
"""
import argparse, os, pathlib, subprocess, sys, time

ROOT = pathlib.Path(__file__).resolve().parents[2]
DEFAULT_OUT = ROOT / 'framework/sql/04_data_live.sql'
LIVE = os.environ.get('VI_DB_NAME') or ('vi_workbench' if (ROOT / 'workbench/.env.local').is_file() else 'nocobase')

HEADER = """-- 线上库数据导出（自动生成，勿手改）
-- 生成时间：{ts}
-- 来源库：{db}
-- 生成方式：pg_dump --data-only --disable-triggers --table='public.vi_*'（COPY 格式，含各表 id 序列的 setval）
-- 为什么禁用触发器：vi_company_base.price_metric_id 与 vi_metric_base.company_id 互相引用，存在环，装载顺序解不开；
--   禁用触发器后外键与业务守卫都不检查（数据在在线库已通过），装载顺序不再受限。
-- 用法：在已执行 01_schema.sql / 02_calc.sql / 03_ui.sql 的空库上执行本文件，随后必须刷新两张缓存物化视图：
--   REFRESH MATERIALIZED VIEW vi_stmt_cache; REFRESH MATERIALIZED VIEW vi_fin_history_cache;  （顺序不能反：财务历史缓存读报表缓存）
"""


def dump(db):
    cmd = ['docker', 'compose', 'exec', '-T', 'postgres', 'pg_dump', '-U', 'nocobase', '-d', db,
           '--data-only', '--disable-triggers', '--no-owner', '--no-privileges', "--table=public.vi_*"]
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    if p.returncode:
        raise SystemExit(f'pg_dump 失败：\n{p.stderr[-2000:]}')
    return p.stdout


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', default=str(DEFAULT_OUT))
    ap.add_argument('--db', default=LIVE)
    a = ap.parse_args()

    sql = dump(a.db)
    out = pathlib.Path(a.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(HEADER.format(ts=time.strftime('%Y-%m-%d %H:%M:%S'), db=a.db) + sql, encoding='utf-8')
    copies = sql.count('\nCOPY ')
    print(f'已导出 {a.db} → {out}（{out.stat().st_size / 1048576:.1f} MB，COPY 段 {copies} 个）')
