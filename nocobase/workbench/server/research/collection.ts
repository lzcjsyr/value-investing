import { InputError, pool } from './data.js';

const sourceHosts = new Set([
  'hq.sinajs.cn', 'qt.gtimg.cn', 'www.cjh.com.cn', 'yield.chinabond.com.cn',
  ...(process.env.VI_COLLECTOR_HOSTS ?? '').split(',').map((host) => host.trim().toLowerCase()).filter(Boolean),
]);
const lock = 2665873;

async function capture(url: string): Promise<{ body: string; result: string }> {
  try {
    const target = new URL(url);
    if (!['https:', 'http:'].includes(target.protocol) || !sourceHosts.has(target.hostname)
        || target.username || target.password || target.port) {
      throw new Error('采集网址不在已配置的来源站点中');
    }
    const response = await fetch(target, {
      redirect: 'error',
      signal: AbortSignal.timeout(20_000),
      headers: { 'User-Agent': 'Mozilla/5.0', Referer: 'https://finance.sina.com.cn/' },
    });
    const encoding = target.hostname === 'hq.sinajs.cn' || target.hostname === 'qt.gtimg.cn' ? 'gb18030' : 'utf-8';
    const decoder = new TextDecoder(encoding);
    const reader = response.body?.getReader();
    let size = 0;
    let body = '';
    if (reader) {
      try {
        for (;;) {
          const { done, value } = await reader.read();
          if (done) break;
          size += value.length;
          if (size > 8_000_000) throw new Error('原始响应超过 8 MB');
          body += decoder.decode(value, { stream: true });
        }
        body += decoder.decode();
      } finally {
        await reader.cancel().catch(() => undefined);
      }
    }
    return { body, result: `HTTP ${response.status} ${response.statusText}` };
  } catch (error) {
    return { body: '', result: `HTTP ${error instanceof Error ? error.message : '连接失败'}` };
  }
}

export async function startCollection(companyId: unknown, label: unknown, scheduled = false) {
  if (!scheduled && !/^\d{1,19}$/.test(String(companyId))) throw new InputError('请选择采集公司');
  const db = await pool.connect();
  let held = false;
  try {
    held = (await db.query('SELECT pg_try_advisory_lock($1) AS ok', [lock])).rows[0].ok;
    if (!held) throw new InputError('另一次采集仍在运行，请稍后重试', 409);
    if (!scheduled && !(await db.query('SELECT 1 FROM vi_company_base WHERE id=$1', [companyId])).rowCount) {
      throw new InputError('公司不存在', 404);
    }
    await db.query(`UPDATE vi_collect_run_base SET status='失败'
      WHERE status IN ('排队', '运行中') AND trigger_source IN ('手动', '定时')`);
    const result = await db.query(`INSERT INTO vi_collect_run_base (company_id,label,trigger_source,status)
      VALUES ($1,$2,$3,'运行中') RETURNING id`, [companyId, String(label ?? '').slice(0, 250), scheduled ? '定时' : '手动']);
    const id = result.rows[0].id;
    const finished = (async () => {
      try {
        const targets = await db.query('SELECT * FROM vi_collect_targets($1) ORDER BY id', [id]);
        // The original pipeline preserves each site's response and processing status separately.
        await Promise.all(targets.rows.map(async (source) => {
          const { body, result } = await capture(source.url);
          await db.query(`INSERT INTO vi_raw_capture_base
            (collector_id,run_label,collected_at,status,raw_response,fetch_result,run_id)
            VALUES ($1,$2,now(),'待入库',$3,$4,$5)`, [source.id, source.name + (scheduled ? '｜定时' : '｜手动'), body, result, id]);
        }));
        if (!scheduled) {
          await db.query('SELECT * FROM vi_ingest()');
          await db.query('SELECT * FROM vi_selfcheck()');
        }
        await db.query("UPDATE vi_collect_run_base SET status='完成' WHERE id=$1", [id]);
      } catch (error) {
        console.error('采集运行失败', error);
        await db.query("UPDATE vi_collect_run_base SET status='失败' WHERE id=$1", [id]);
      } finally {
        try {
          await db.query('SELECT pg_advisory_unlock($1)', [lock]);
        } finally {
          db.release();
        }
      }
    })();
    void finished.catch((error: unknown) => console.error('无法保存采集运行状态', error));
    return { id: Number(id), finished };
  } catch (error) {
    try {
      if (held) await db.query('SELECT pg_advisory_unlock($1)', [lock]);
    } finally {
      db.release();
    }
    throw error;
  }
}
