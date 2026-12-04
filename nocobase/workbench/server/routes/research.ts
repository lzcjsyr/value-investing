import type { Application } from '@nocobase/app-server/application';
import { defineApiRoutes } from '@nocobase/app-server/router';
import { authenticationToken } from '@nocobase/app-plugin-authentication/server';
import { authorizationToken } from '@nocobase/app-plugin-authorization/server';
import { Hono } from 'hono';
import { startCollection } from '../research/collection.js';
import { deleteRows, findRows, InputError, object, pool, writeRow } from '../research/data.js';
import queries from '../research/charts.json' with { type: 'json' };

export default defineApiRoutes((app: Application) => {
  const router = new Hono();
  const auth = app.container.resolve(authenticationToken);
  const authz = app.container.resolve(authorizationToken);
  router.use('/research/*', auth.required({ scopedKeys: false }), authz.middleware(), async (c, next) => {
    const snapshot = await c.var.authz.snapshot();
    if (!snapshot.unrestricted) return c.json({ message: '研究工作台需要管理员权限' }, 403);
    await next();
  });

  const api = new Hono();
  api.onError((error, c) => {
    if (error instanceof InputError) return c.json({ message: error.message }, error.status);
    if (error instanceof SyntaxError) return c.json({ message: '请求格式不正确' }, 400);
    const code = (error as { code?: string }).code ?? '';
    const constraint = (error as { constraint?: string }).constraint;
    if (code === '23505' && (constraint === 'vi_biz_model_element_uidx' || constraint === 'vi_biz_model_uniq')) {
      return c.json({ message: '该业务已使用这个要素或编号，请编辑已有记录或选择其他要素和编号。' }, 409);
    }
    if (code.startsWith('22') || code.startsWith('23') || code === 'P0001') {
      return c.json({ message: error.message }, 400);
    }
    // Preserve framework-generated auth problems.
    if ('status' in error && typeof error.status === 'number') throw error;
    console.error('研究工作台请求失败', error);
    return c.json({ message: '研究数据库请求失败，请查看服务日志' }, 500);
  });

  api.post('/data/:name/list', async (c) => {
    const input = object(await c.req.json());
    return c.json(await findRows(c.req.param('name'), input, input.count === true));
  });
  api.post('/data/:name/get', async (c) => {
    const input = object(await c.req.json());
    const result = await findRows(c.req.param('name'), { ...input, filter: { id: input.id }, pageSize: 1 });
    return c.json({ data: result.data[0] ?? null });
  });
  api.post('/data/:name/save', async (c) => {
    const name = c.req.param('name');
    const input = object(await c.req.json());
    const values = object(input.values);
    if (name === 'vi_collect_run' && input.id === undefined) {
      const result = await startCollection(values.company_id ?? values.company, values.label);
      return c.json({ data: { id: result.id } });
    }
    return c.json({ data: await writeRow(name, values, input.id) });
  });
  api.post('/data/:name/delete', async (c) => {
    const input = object(await c.req.json());
    return c.json({ data: await deleteRows(c.req.param('name'), input.ids) });
  });
  api.get('/chart/:id', async (c) => {
    const id = c.req.param('id');
    if (!Object.hasOwn(queries, id)) throw new InputError('图表不存在', 404);
    const sql = (queries as Record<string, string>)[id].trim().replace(/;$/, '');
    const result = await pool.query(`SELECT row_to_json(x) AS data FROM (${sql}) x`);
    return c.json({ data: result.rows.map((row) => row.data) });
  });
  api.get('/collection/status', (c) => c.json({ manual: true, scheduled: process.env.VI_SCHEDULED_COLLECTION === '1' }));

  return router.route('/research', api);
});
