const { launch, newContext, open, settle, enableSemantics, typeInto, tap } = require('./helpers');
const { list } = require('./rest'); const NAME = 'Dup ' + Date.now().toString(36) + ' (Demo)';
const BASE = 'http://127.0.0.1:5000';
(async () => {
  const b = await launch(); const c = await newContext(b);
  const p = await open(c, BASE + '/menu/demo_original_lokching'); await settle(p, 2500);
  await tap(p, p.getByRole('button', { name: /Add to cart/ })); await settle(p, 1000);
  await p.goto(BASE + '/checkout'); await enableSemantics(p); await settle(p, 2500);
  await tap(p, p.locator('[aria-label^="Self-pickup"]').first()); await settle(p, 500);
  const tb = p.getByRole('textbox');
  await typeInto(p, tb.nth(0), NAME); await typeInto(p, tb.nth(1), '0133333333');
  await tap(p, p.locator('[aria-label^="Cash on pickup"]').first()); await settle(p, 400);
  const btn = p.getByRole('button', { name: /Place order/ });
  // scroll it into view without clicking
  for (let i = 0; i < 6; i++) { const bb = await btn.boundingBox(); if (bb.y + bb.height < 760) break; await p.mouse.move(195, 400); await p.mouse.wheel(0, 300); await settle(p, 400); }
  const bb = await btn.boundingBox(); const x = bb.x + bb.width / 2, y = bb.y + bb.height / 2;
  await p.mouse.click(x, y); await p.mouse.click(x, y); await p.mouse.click(x, y);
  await settle(p, 6000);
  const n = (await list('orders')).filter(o => o.customerName === NAME).length;
  console.log((n === 1 ? 'PASS' : 'FAIL') + '  rapid triple click → exactly one order count=' + n, p.url());
  // Retry after a failed network attempt reuses the reserved id: go offline, click, go online, click again
  await b.close();
})();
