// Simulates a brand-new project: no counters/orders. Operator saves settings once → customers can order.
const { launch, newContext, open, settle, enableSemantics, typeInto, adminLogin, tap } = require('./helpers');
const { getDoc, list } = require('./rest');
const BASE = 'http://127.0.0.1:5000';
const FS = 'http://127.0.0.1:8080/v1/projects/demo-santai-bites/databases/(default)/documents';
(async () => {
  const saved = await getDoc('counters/orders');
  await fetch(FS + '/counters/orders', { method: 'DELETE', headers: { Authorization: 'Bearer owner' } });
  console.log('counter deleted:', (await getDoc('counters/orders')) === null);
  const b = await launch();
  const c = await newContext(b);
  const p = await open(c, BASE + '/menu/demo_original_lokching'); await settle(p, 2500);
  await tap(p, p.getByRole('button', { name: /Add to cart/ })); await settle(p, 800);
  await p.goto(BASE + '/checkout'); await enableSemantics(p); await settle(p, 2500);
  await tap(p, p.locator('[aria-label^="Self-pickup"]').first()); await settle(p, 400);
  const tb = p.getByRole('textbox');
  await typeInto(p, tb.nth(0), 'First Run (Demo)'); await typeInto(p, tb.nth(1), '0155555555');
  await tap(p, p.locator('[aria-label^="Cash on pickup"]').first()); await settle(p, 300);
  await tap(p, p.getByRole('button', { name: /Place order/ })); await settle(p, 4000);
  const txt = await p.evaluate(() => document.querySelector('flt-semantics-host').innerText);
  console.log((/not set up yet/.test(txt) ? 'PASS' : 'FAIL') + '  without counter: customer sees "not set up yet" message, url=' + p.url());
  await p.screenshot({ path: 'out/h_not_setup.png' });
  const a = await newContext(b, { viewport: { width: 1280, height: 900 } });
  const pa = await open(a, BASE + '/admin/login'); await adminLogin(pa);
  await pa.goto(BASE + '/admin/settings'); await enableSemantics(pa); await settle(pa, 3000);
  await tap(pa, pa.getByRole('button', { name: 'Save settings' })); await settle(pa, 3000);
  const ctr = await getDoc('counters/orders');
  console.log((ctr && ctr.next === 1001 ? 'PASS' : 'FAIL') + '  Save settings created counter: ' + JSON.stringify(ctr));
  await tap(p, p.getByRole('button', { name: /Place order/ })); await settle(p, 5000);
  const o = (await list('orders')).find(x => x.customerName === 'First Run (Demo)');
  console.log((o && o.ref === 'SB-1001' ? 'PASS' : 'FAIL') + '  first order after setup: ' + (o && o.ref) + ' url=' + p.url());
  // restore the counter so later refs continue after the existing ones (SB-1001 now exists, so skip past the highest)
  const max = Math.max(...(await list('orders')).map(x => x.refNumber));
  await fetch(FS + '/counters/orders?updateMask.fieldPaths=next', { method: 'PATCH', headers: { Authorization: 'Bearer owner', 'content-type': 'application/json' }, body: JSON.stringify({ fields: { next: { integerValue: String(max + 1) } } }) });
  console.log('counter restored to', (await getDoc('counters/orders')).next, '(was', saved.next + ')');
  await b.close();
})();
