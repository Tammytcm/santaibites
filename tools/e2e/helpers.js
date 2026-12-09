const { chromium } = require('playwright');
require('fs').mkdirSync(require('path').join(process.cwd(), 'out'), { recursive: true });
const fs = require('fs');
const path = require('path');
// Optional: set LOCAL_FIREBASE_SDK=/path/to/node_modules/firebase when the test
// machine cannot reach www.gstatic.com (the SDK files are then served locally).
const FB = process.env.LOCAL_FIREBASE_SDK;

async function launch() {
  return chromium.launch();
}
async function newContext(browser, opts = {}) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, ...opts });
  if (FB) await ctx.route(/https:\/\/www\.gstatic\.com\/firebasejs\/[^/]+\/(.+)$/, (route) => {
    const file = route.request().url().split('/').pop();
    const p = path.join(FB, file);
    if (fs.existsSync(p)) return route.fulfill({ status: 200, contentType: 'application/javascript', body: fs.readFileSync(p) });
    return route.abort();
  });
  return ctx;
}
async function open(ctx, url, logs) {
  const page = await ctx.newPage();
  page.on('pageerror', (e) => logs && logs.push('PAGEERROR: ' + e.message));
  page.on('console', (m) => { if (logs && m.type() === 'error') logs.push('console: ' + m.text()); });
  await page.goto(url);
  await enableSemantics(page);
  return page;
}
async function enableSemantics(page) {
  await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 30000 }).catch(() => {});
  await page.evaluate(() => { const p = document.querySelector('flt-semantics-placeholder'); if (p) p.click(); });
  await page.waitForTimeout(1500);
}
async function settle(page, ms = 1500) { await page.waitForTimeout(ms); }
module.exports = { launch, newContext, open, enableSemantics, settle };
async function tap(page, locator) {
  let bb = await locator.boundingBox();
  if (!bb) throw new Error('no bbox');
  const vh = page.viewportSize().height;
  for (let i = 0; i < 12 && (bb.y + bb.height > vh - 70 || bb.y < 130); i++) {
    const dy = bb.y + bb.height > vh - 70 ? Math.min(400, bb.y - vh / 2) : Math.max(-400, bb.y - vh / 2);
    await page.mouse.move(page.viewportSize().width / 2, vh / 2);
    await page.mouse.wheel(0, dy); await page.waitForTimeout(500);
    const nb = await locator.boundingBox(); if (!nb || (nb.y === bb.y)) { bb = nb || bb; break; } bb = nb;
  }
  await page.mouse.click(bb.x + bb.width / 2, bb.y + bb.height / 2);
}
async function typeInto(page, locator, text) {
  await tap(page, locator); await page.waitForTimeout(400);
  await page.keyboard.press('Control+A'); await page.keyboard.type(text, { delay: 5 }); await page.waitForTimeout(300);
}
async function adminLogin(page, base) {
  const tb = page.getByRole('textbox');
  await typeInto(page, tb.nth(0), 'operator@santaibites.demo');
  await page.keyboard.press('Tab'); await page.waitForTimeout(300);
  await page.keyboard.type('demo-only-123', { delay: 5 });
  await page.keyboard.press('Enter');
  await page.waitForTimeout(4000);
}
module.exports.typeInto = typeInto; module.exports.adminLogin = adminLogin;
module.exports.tap = tap;
