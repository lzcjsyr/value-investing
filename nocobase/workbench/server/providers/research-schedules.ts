import { type Application } from '@nocobase/app-server/application';
import { schedulerServiceToken } from '@nocobase/app-plugin-scheduler/server/tokens';
import { notificationServiceToken } from '@nocobase/app-plugin-notification/server';
import { databaseManagerToken } from '@nocobase/db';
import { ServiceProvider } from '@nocobase/service-provider';
import { pool } from '../research/data.js';
import { startCollection } from '../research/collection.js';

const tasks = [
  { name: 'capture', title: '采集 · 所有启用的数据源', cron: '30 18 * * *' },
  { name: 'ingest', title: '入库 · 校验去重写入高频数据', cron: '40 18 * * *' },
  { name: 'health', title: '自检 · 采集健康检查', cron: '10 19 * * *' },
] as const;

export default class ResearchSchedules extends ServiceProvider<Application> {
  readonly name = 'app/research-schedules';

  override async boot(): Promise<void> {
    if (process.env.VI_SCHEDULED_COLLECTION !== '1') return;
    const scheduler = this.app.container.resolve(schedulerServiceToken);
    const type = 'value-investing.collection';
    scheduler.registerTarget({
      type,
      title: '价值投资研究工作台数据采集',
      validate(config) {
        const action = (config as { action?: string } | undefined)?.action;
        return tasks.some((task) => task.name === action)
          ? { valid: true }
          : { valid: false, reason: '未知采集任务' };
      },
      start: async (config, { occurrenceId }) => {
        if (config.action === 'capture') {
          const run = await startCollection(null, '定时｜' + occurrenceId, true);
          await run.finished;
          const status = await pool.query('SELECT status FROM vi_collect_run_base WHERE id = $1', [run.id]);
          if (status.rows[0]?.status !== '完成') return { state: 'failed', reason: '采集失败，请查看采集运行记录' };
        } else if (config.action === 'ingest') {
          await pool.query('SELECT * FROM vi_ingest()');
        } else {
          await pool.query('SELECT * FROM vi_selfcheck()');
          const result = await pool.query('SELECT count(*) AS count FROM vi_collector WHERE needs_alert IS TRUE');
          const count = Number(result.rows[0].count);
          if (count) {
            const database = this.app.container.resolve(databaseManagerToken).connection();
            const admin = await database.repository<{ id: string; username: string }>('user').findOne({ filter: (f) => f.string('username').eq(process.env.INITIAL_ADMIN_USERNAME ?? 'nocobase') });
            if (admin) await this.app.container.resolve(notificationServiceToken).send({
              idempotencyKey: 'value-investing.health:' + occurrenceId,
              messages: { 'research-inbox': { title: '自动采集异常', body: `有 ${count} 个数据源需要处理，请查看「框架与后台 / 采集 / 采集配置」。`, to: String(admin.id) } },
            });
          }
        }
        return { state: 'completed', outcome: 'succeeded' };
      },
    });
    for (const task of tasks) {
      scheduler.defineSchedule({
        key: 'value-investing.' + task.name,
        title: task.title,
        schedule: { cron: task.cron, timezone: 'Asia/Shanghai' },
        target: { type, config: { action: task.name } },
      });
    }
  }
}
