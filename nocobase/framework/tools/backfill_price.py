"""补齐价格指标的缺日：按腾讯不复权 K 线接口找出 vi_observation_base 里缺失的交易日，生成迁移 SQL。

背景：五个价格指标（*.PRICE）由采集器按快照源（qt.gtimg.cn）采集，采集器未每日运行时就会缺日；
      2025-10-20—2026-10-22 的日线当初是用 K 线接口一次性补齐的（见各指标 source_name），
      2026-10-23 之后又出现缺日。本脚本只做同一件事：补缺，不改已有行。

  python3 framework/tools/backfill_price.py                       # 只比对，打印缺口与不一致
  python3 framework/tools/backfill_price.py --sql-out /tmp/x.sql  # 另生成迁移 SQL（不执行）

口径：K 线返回行 [日期, 开, 收, 高, 低, 量]，取下标 2 为当日不复权收盘价；
      补录范围＝该指标已有观察的最早日期起、到接口最新交易日止；已有日期只比对不改写。
"""
import argparse, json, pathlib, subprocess, sys, urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
DB = subprocess.os.environ.get('VI_DB_NAME') or 'vi_workbench'
KLINE = 'https://web.ifzq.gtimg.cn/appstock/app/kline/kline?param={sym},day,,,320'
# 指标代码 → （K 线来源行代码，用于写入观察备注）
SOURCE_CODE = {
    '600900.SH.PRICE': '600900.SH-S037',
    '002078.SZ.PRICE': '002078.SZ-S025',
    '601668.SH.PRICE': '601668.SH-S027',
    '01698.HK.PRICE': '01698.HK-S078',
    '01810.HK.PRICE': '01810.HK-S021',
}


def psql(sql):
    p = subprocess.run(['docker', 'compose', 'exec', '-T', 'postgres', 'psql', '-v', 'ON_ERROR_STOP=1',
                        '-U', 'nocobase', '-d', DB, '-At', '-F', '~', '-c', sql],
                       cwd=ROOT, capture_output=True, text=True)
    if p.returncode:
        raise SystemExit(f'psql 失败：\n{p.stderr[-2000:]}')
    return [ln for ln in p.stdout.splitlines() if ln.strip()]


def symbol(metric_code):
    ticker, _ = metric_code.split('.', 1)
    market = metric_code.split('.')[1]
    return {'SH': 'sh', 'SZ': 'sz', 'HK': 'hk'}[market] + ticker


def fetch(sym):
    url = KLINE.format(sym=sym)
    with urllib.request.urlopen(url, timeout=30) as r:
        body = json.loads(r.read().decode('utf-8', 'replace'))
    if body.get('code') != 0:
        raise SystemExit(f'{sym} 接口返回异常：{body.get("msg")}')
    node = body['data'][sym]
    rows = node.get('day') or node.get('qfqday') or []
    out = {}
    for row in rows:
        out[row[0]] = float(row[2])
    return url, out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--sql-out')
    a = ap.parse_args()

    metrics = [ln.split('~') for ln in psql(
        "SELECT m.id, m.code FROM vi_metric_base m WHERE m.code LIKE '%.PRICE' ORDER BY m.id")]
    plan, problems = [], []
    for mid, mcode in metrics:
        sym = symbol(mcode)
        url, kline = fetch(sym)
        existing = {}
        for ln in psql(f"SELECT obs_date, value FROM vi_observation_base WHERE metric_id={mid}"):
            d, v = ln.split('~')
            existing.setdefault(d, []).append(float(v))
        start = min(existing)
        missing = sorted(d for d in kline if d >= start and d not in existing)
        mismatch = [(d, existing[d], kline[d]) for d in sorted(kline) if d in existing
                    and any(abs(x - kline[d]) > 5e-4 for x in existing[d])]
        dup = sorted(d for d, vs in existing.items() if len(vs) > 1)
        if mismatch:
            problems.append((mcode, '不一致', mismatch))
        if dup:
            problems.append((mcode, '同日期多行', dup))
        plan.append(dict(mid=mid, mcode=mcode, sym=sym, url=url, start=start, last=max(kline),
                         existing=len(existing), missing=missing, values={d: kline[d] for d in missing},
                         dup=dup))
        print(f'{mcode}（{sym}）：已有 {len(existing)} 行，最早 {start}，接口最新 {max(kline)}，'
              f'缺 {len(missing)} 个交易日'
              + (f'（{missing[0]} … {missing[-1]}）' if missing else '')
              + (f'；同日期多行 {dup}' if dup else ''))

    if a.sql_out:
        lines = ['-- 自动生成：framework/tools/backfill_price.py（补齐价格指标缺日）',
                 '-- 来源：腾讯不复权 K 线接口；已有日期只比对不改写，本次仅 INSERT 缺失交易日。',
                 'BEGIN;', '']
        for p in plan:
            if not p['missing']:
                continue
            src = SOURCE_CODE.get(p['mcode'], '')
            doc = f"(SELECT id FROM vi_source_base WHERE code = '{src}')" if src else 'NULL'
            note = (f'按腾讯不复权 K 线接口补齐（{src}，{p["url"]}）；'
                    '缺日原因为采集器未每日运行，2026-12-13 一次性补录。')
            lines.append(f"-- {p['mcode']}：补 {len(p['missing'])} 个交易日（{p['missing'][0]} … {p['missing'][-1]}）")
            lines.append('INSERT INTO vi_observation_base (obs_date, value, metric_id, doc_id, basis, summary) VALUES')
            rows = [f"  (DATE '{d}', {p['values'][d]:.3f}, {p['mid']}, {doc}, '时点', '{note}')" for d in p['missing']]
            lines.append(',\n'.join(rows) + ';')
            lines.append('')
        pathlib.Path(a.sql_out).write_text('\n'.join(lines) + '\n', encoding='utf-8')
        print(f'已生成迁移 SQL：{a.sql_out}')

    if problems:
        print('\n需要人工判断的问题：')
        for mcode, kind, items in problems:
            print(f'  {mcode} {kind}：{items[:5]}{" …" if len(items) > 5 else ""}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
