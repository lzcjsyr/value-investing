import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { chromium } from '@playwright/test';

const base = new URL(process.env.VI_TEST_URL ?? 'http://127.0.0.1:13001/main/');
const { pages } = JSON.parse(readFileSync(new URL('../client/pages/research/layout.json', import.meta.url)));
const browser = await chromium.launch(
  process.env.VI_BROWSER_EXECUTABLE ? { executablePath: process.env.VI_BROWSER_EXECUTABLE } : {},
);
const entries = Object.values(pages);
const selected = process.env.VI_AUDIT_FILTER
  ? entries.filter((entry) => new RegExp(process.env.VI_AUDIT_FILTER).test(entry.documentTitle))
  : entries;
const errors = [];
let tabs = 0;
try {
  const context = await browser.newContext({ colorScheme: 'dark', viewport: { width: 1440, height: 900 } });
  const login = await context.request.post(new URL('api/auth/sign-in/email', base).href, {
    headers: { Origin: base.origin },
    data: { email: process.env.INITIAL_ADMIN_EMAIL, password: process.env.INITIAL_ADMIN_PASSWORD },
  });
  assert.equal(login.status(), 200, '登录失败');

  async function audit(batch) {
    const screen = await context.newPage();
    let current;
    screen.on('pageerror', (error) => errors.push(`${current}: ${error.message}`));
    screen.on('response', (response) => {
      if (response.status() >= 400 && /\/api\/research\//.test(response.url()))
        errors.push(`${current}: HTTP ${response.status()} ${response.url()}`);
    });
    for (const entry of batch) {
      current = entry.documentTitle;
      try {
        await screen.goto(new URL('research/' + entry.id, base).href, { waitUntil: 'commit', timeout: 45000 });
        const page = screen.locator('.research-page');
        await page.locator('#research-page-title').filter({ hasText: entry.documentTitle }).waitFor({ timeout: 30000 });
        assert.equal(await page.evaluate((el) => getComputedStyle(el).backgroundColor), 'rgb(247, 248, 250)');
        for (let index = 0; index < entry.tabs.length; index++) {
          const tab = entry.tabs[index];
          current = `${entry.documentTitle} / ${tab.title}`;
          if (entry.tabs.length > 1 && index > 0) await page.getByRole('tab').nth(index).click();
          await screen.waitForLoadState('networkidle', { timeout: 45000 });
          await screen.waitForFunction(() => ![...document.querySelectorAll('.research-page .ant-spin-spinning')]
            .some((spinner) => spinner.getClientRects().length > 0), undefined, { timeout: 35000 });
          const alerts = await page.locator('.ant-alert-error:visible').allTextContents();
          if (alerts.length) errors.push(`${current}: ${alerts.join(' | ')}`);
          if (await page.locator('.ant-spin-spinning:visible').count()) errors.push(`${current}: 仍在加载`);
          tabs++;
        }
      } catch (error) {
        errors.push(`${current}: ${error.message}`);
      }
    }
    await screen.close();
  }
  if (process.env.VI_AUDIT_SAMPLE !== '1') {
    const groups = Array.from({ length: 4 }, (_, i) => selected.filter((_, n) => n % 4 === i));
    await Promise.all(groups.map(audit));
    console.log(`检查 ${selected.length} 个页面、${tabs} 个标签`);
    for (const error of errors) console.error(error);
    assert.equal(tabs, selected.reduce((count, page) => count + page.tabs.length, 0));
  }

  const canvas = entries.find((entry) => entry.documentTitle === '长江电力 · 商业模式');
  const risk = entries.find((entry) => entry.documentTitle === '长江电力 · 风险分析');
  const screen = await context.newPage();
  await screen.setViewportSize({ width: 1440, height: 720 });
  await screen.goto(new URL('research/' + canvas.id, base).href);
  await screen.getByText('清洁、可调节的大规模电力', { exact: true }).first().waitFor();
  const scroller = screen.locator('[data-app-page-scroll]');
  assert.equal(await screen.locator('html').evaluate((el) => el.classList.contains('dark')), true);
  await scroller.evaluate((el) => { el.scrollTop = 550; });
  assert(await scroller.evaluate((el) => el.scrollTop) > 0);
  await screen.getByRole('link', { name: '风险分析', exact: true }).first().click();
  await screen.getByRole('heading', { name: risk.documentTitle, exact: true }).waitFor();
  assert.equal(await scroller.evaluate((el) => el.scrollTop), 0);
  await screen.locator('.research-risk-grid').waitFor();
  if (process.env.VI_AUDIT_ARTIFACTS)
    await screen.screenshot({ path: process.env.VI_AUDIT_ARTIFACTS + '/risk-dark.png' });
  await screen.getByRole('tab', { name: '明细（编辑）' }).click();
  await screen.locator('.research-page .ant-table-tbody').waitFor();
  await screen.getByRole('button', { name: /编\s*辑/ }).first().click();
  const dialog = screen.getByRole('dialog');
  await dialog.waitFor();
  assert.equal(await dialog.locator('.ant-modal-content').evaluate((el) => getComputedStyle(el).backgroundColor), 'rgb(255, 255, 255)');
  await dialog.getByRole('button', { name: /取\s*消/ }).click();
  await dialog.waitFor({ state: 'hidden' });
  await screen.setViewportSize({ width: 390, height: 844 });
  await screen.getByRole('tab', { name: '风险矩阵' }).click();
  const matrix = screen.locator('.research-risk-grid');
  await matrix.waitFor();
  assert(await matrix.evaluate((el) => el.scrollWidth <= el.clientWidth + 1), '手机矩阵应适配可见宽度');
  assert(await scroller.evaluate((el) => el.scrollWidth <= el.clientWidth + 1), '手机页面不应出现横向溢出');
  if (process.env.VI_AUDIT_ARTIFACTS)
    await screen.screenshot({ path: process.env.VI_AUDIT_ARTIFACTS + '/risk-mobile.png' });
  console.log('深色外壳、跨页滚动归零、明细弹窗和手机风险矩阵通过。');
  assert.deepEqual(errors, []);
  if (process.env.VI_AUDIT_MOBILE === '1') {
    await screen.emulateMedia({ colorScheme: 'light' });
    const mobilePages = entries.filter((entry) => entry.documentTitle.startsWith('腾讯音乐 · ')
      || /宏观数据 · 高频数据|研究框架 · 使用说明/.test(entry.documentTitle));
    for (const entry of mobilePages) {
      await screen.goto(new URL('research/' + entry.id, base).href, { waitUntil: 'commit', timeout: 45000 });
      await screen.locator('#research-page-title').waitFor();
      await screen.waitForLoadState('networkidle', { timeout: 45000 });
      assert(await scroller.evaluate((el) => el.scrollWidth <= el.clientWidth + 1), entry.documentTitle);
      assert.deepEqual(await screen.locator('.research-page .ant-alert-error:visible').allTextContents(), []);
    }
    console.log(`浅色外壳下检查 ${mobilePages.length} 个手机横向布局。`);
  }
} finally {
  await browser.close();
}
