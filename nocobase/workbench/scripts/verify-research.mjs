import assert from 'node:assert/strict';
import fs from 'node:fs';
import { chromium } from '@playwright/test';

const url = new URL(process.env.VI_TEST_URL ?? 'http://127.0.0.1:13001/main/');
const { pages } = JSON.parse(fs.readFileSync(new URL('../client/pages/research/layout.json', import.meta.url)));
const catalog = JSON.parse(fs.readFileSync(new URL('../server/research/catalog.json', import.meta.url)));
const browser = await chromium.launch(process.env.VI_BROWSER_EXECUTABLE ? { executablePath: process.env.VI_BROWSER_EXECUTABLE } : {});
const context = await browser.newContext({ baseURL: url.href });
const api = context.request;
const failures = [];
try {
  const json = (endpoint, data) => api.post(new URL(endpoint, url).href, { data, headers: { Origin: url.origin } });
  assert.equal((await json('api/research/data/vi_company/list', {})).status(), 401);
  const signedIn = await api.post(new URL('api/auth/sign-in/email', url).href, {
    headers: { Origin: url.origin },
    data: { email: process.env.INITIAL_ADMIN_EMAIL, password: process.env.INITIAL_ADMIN_PASSWORD },
  });
  assert.equal(signedIn.status(), 200, '登录测试账号');
  const company = await json('api/research/data/vi_company/list', { pageSize: 50, count: true });
  assert.equal(company.status(), 200, await company.text());
  const companyRows = (await company.json()).data;
  const codes = companyRows.map((row) => row.code);
  assert.deepEqual(codes.sort(), ['002078.SZ', '01698.HK', '01810.HK', '600900.SH', '601668.SH']);

  const checks = Object.values(pages).flatMap((page) => page.tabs.flatMap((tab) => tab.rows.flatMap((row) =>
    row.flatMap((column) => column.blocks.map((block) => ({ page, tab, block }))))));
  for (let i = 0; i < checks.length; i += 10) {
    await Promise.all(checks.slice(i, i + 10).map(async ({ page, tab, block }) => {
      const description = `${page.documentTitle} / ${tab.title}`;
      let response;
      if (block.type === 'chart') response = await api.get(new URL('api/research/chart/' + block.id, url).href);
      if (block.type === 'table') response = await json('api/research/data/' + block.collection + '/list', {
        filter: block.scope, sort: block.sort, pageSize: 10, count: true,
        appends: [...new Set([
          ...block.columns.map((column) => column.field),
          ...(block.actions.view ?? []), ...(block.actions.edit ?? []),
        ].filter((name) => catalog[block.collection].fields[name]?.relation))],
      });
      if (response && !response.ok()) failures.push(`${description} ${block.collection ?? block.id}: ${response.status()} ${await response.text()}`);
    }));
  }
  assert.deepEqual(failures, [], '所有表格数据范围和图表 SQL 必须能执行');
  const ticker = companyRows.find((row) => row.code === '01698.HK');
  const scoped = await json('api/research/data/vi_fact/list', {
    filter: { logic: '$and', items: [{ path: 'company_id', operator: '$eq', value: { companyCode: ticker.code } }] },
    appends: ['source'], pageSize: 20,
  });
  assert.equal(scoped.status(), 200, await scoped.text());
  const facts = (await scoped.json()).data;
  assert(facts.length && facts.every((row) => row.company_id === ticker.id));
  assert(facts.some((row) => row.source?.title));
  if (process.env.VI_API_ONLY === '1') {
    console.log('五家公司、全部图表和表格数据接口通过。');
    process.exitCode = 0;
  } else {
  const screen = await context.newPage();
  screen.on('pageerror', (error) => failures.push(error.message));
  screen.on('response', (response) => {
    if (/\/api\/research\//.test(response.url()) && !response.ok()) failures.push(`浏览器 ${response.status()} ${response.url()}`);
  });
  for (const title of ['驾驶舱', '财务报表', '① 资产价值', '② 盈利能力', '③ 增长价值', '④ 独立资产', '⑤ 股权价值', '定量指标', '假设依据']) {
    const page = Object.values(pages).find((p) => p.title === title && p.documentTitle.includes('腾讯音乐'));
    if (!page) throw new Error('未找到页面 ' + title);
    await screen.goto(new URL('research/' + page.id, url).href, { waitUntil: 'domcontentloaded' });
    try {
      await screen.waitForSelector('.research-page h1', { timeout: 20_000 });
      await screen.waitForLoadState('networkidle', { timeout: 20_000 });
      for (const tab of await screen.getByRole('tab').all()) {
        await tab.click();
        await screen.waitForLoadState('networkidle', { timeout: 20_000 });
        const errors = await screen.locator('.research-page .ant-alert-error').allTextContents();
        if (errors.length) failures.push(`选项卡 ${title}：${errors.join(' | ')}`);
      }
      const errors = await screen.locator('.research-page .ant-alert-error').allTextContents();
      if (errors.length) failures.push(`${title}: ${errors.join(' | ')}`);
      console.log('浏览器验证', title, '图表/表格', await screen.locator('canvas,table').count());
    } catch (error) {
      failures.push(`${title}: ${error.message}\n${(await screen.locator('body').innerText()).slice(0, 500)}`);
    }
  }
  const issuePage = Object.values(pages).find((p) => p.title === '待办清单' && p.documentTitle.includes('腾讯音乐'));
  await screen.goto(new URL('research/' + issuePage.id, url).href, { waitUntil: 'domcontentloaded' });
  await screen.getByRole('button', { name: /新\s*增/ }).click();
  const dialog = screen.getByRole('dialog');
  const testCode = 'MIGRATION-' + Date.now();
  const titleInput = () => dialog.getByLabel('待办', { exact: true });
  await dialog.getByLabel('编号', { exact: true }).fill(testCode);
  await titleInput().fill('迁移验收临时记录');
  await dialog.getByRole('button', { name: /保\s*存/ }).click();
  await dialog.waitFor({ state: 'hidden' });
  try {
    const result = await json('api/research/data/vi_issue/list', { filter: { code: testCode } });
    const [row] = (await result.json()).data;
    assert.equal(row.company_id, ticker.id);
    const update = await json('api/research/data/vi_issue/save', { id: row.id, values: { title: '迁移验收编辑后' } });
    assert.equal(update.status(), 200, await update.text());
    const fetched = await json('api/research/data/vi_issue/get', { id: row.id });
    assert.equal((await fetched.json()).data.title, '迁移验收编辑后');
  } finally {
    const result = await json('api/research/data/vi_issue/list', { filter: { code: testCode } });
    const ids = (await result.json()).data.map((row) => row.id);
    if (ids.length) assert.equal((await json('api/research/data/vi_issue/delete', { ids })).status(), 200);
  }
  const tableCount = checks.filter(({ block }) => block.type === 'table').length;
  const chartCount = checks.filter(({ block }) => block.type === 'chart').length;
  console.log(`${Object.keys(pages).length} 个页面，${tableCount} 张表格、${chartCount} 张图表通过实际 API 请求检查。`);
  assert.deepEqual(failures, []);
  }
} finally {
  await browser.close();
}
