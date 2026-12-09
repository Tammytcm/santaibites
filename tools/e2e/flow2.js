const fs = require('fs');
const { launch, newContext, open, settle, enableSemantics, typeInto, adminLogin, tap } = require('./helpers');
const { getDoc, list } = require('./rest');
const BASE = 'http://127.0.0.1:5000';
const allText = (p) => p.evaluate(() => { const h = document.querySelector('flt-semantics-host'); if (!h) return ''; const a = [...h.querySelectorAll('[aria-label]')].map(e => e.getAttribute('aria-label')); return [...a, h.innerText].join(' | ').replace(/\s+/g, ' '); });
const DUPNAME = 'Dup2 ' + Date.now().toString(36) + ' (Demo)'; const results = []; const check = (n, ok, x = '') => results.push(`${ok ? 'PASS' : 'FAIL'}  ${n} ${x}`);
async function go(p, path, ms = 2500) { await p.goto(BASE + path); await enableSemantics(p); await settle(p, ms); }
async function addToCart(p, id, extra = 0) {
  await go(p, '/menu/' + id);
  for (let i = 0; i < extra; i++) { await tap(p, p.getByRole('button', { name: /Increase/ })); await settle(p, 300); }
  await tap(p, p.getByRole('button', { name: /Add to cart/ })); await settle(p, 1000);
}
async function checkoutPickup(p, name, phone) {
  await go(p, '/checkout');
  await tap(p, p.locator('[aria-label^="Self-pickup"]').first()); await settle(p, 500);
  const tb = p.getByRole('textbox');
  await typeInto(p, tb.nth(0), name); await typeInto(p, tb.nth(1), phone);
  await tap(p, p.locator('[aria-label^="Cash on pickup"]').first()); await settle(p, 400);
}
(async () => {
  const b = await launch();
  const cO = await newContext(b, { viewport: { width: 1280, height: 900 }, acceptDownloads: true });
  const pO = await open(cO, BASE + '/admin/login'); await adminLogin(pO);
  const cA = await newContext(b);
  const pA = await open(cA, BASE + '/menu'); await settle(pA, 1500);
  // 1. Accept deducts stock, cancel after acceptance restores it
  const s0 = (await getDoc('menu_items/demo_curly_fries')).stock;
  await addToCart(pA, 'demo_curly_fries', 1);
  await checkoutPickup(pA, 'Stock Tester (Demo)', '0144444444');
  await tap(pA, pA.getByRole('button', { name: /Place order/ })); await settle(pA, 5000);
  const sb1025 = pA.url().split('/order/')[1]?.split('/')[0];
  const placed = await getDoc('orders/' + sb1025);
  check('qty stepper → 2 × Loaded Curly Fries saved, total RM12.00', placed && placed.items[0].qty === 2 && placed.totalSen === 1200, JSON.stringify(placed && placed.items));
  check('submitted order does not deduct stock', (await getDoc('menu_items/demo_curly_fries')).stock === s0);
  await go(pO, '/admin/orders/' + sb1025, 3000);
  await tap(pO, pO.getByRole('button', { name: /Accept order/ })); await settle(pO, 3000);
  const before = (await getDoc('menu_items/demo_curly_fries')).stock;
  check('accept deducts stock', before === s0 - 2, `${s0} → ${before}`);
  const line = { qty: 2, itemId: 'demo_curly_fries' };
  await go(pO, '/admin/orders/' + sb1025, 3000);
  await tap(pO, pO.getByRole('button', { name: /Cancel this order/ })); await settle(pO, 1000);
  // confirm with empty reason first → must be blocked
  await tap(pO, pO.getByRole('button', { name: 'Cancel order' })); await settle(pO, 800);
  const stillOpen = /Please give a short reason/.test(await allText(pO));
  check('cancel without reason is blocked', stillOpen);
  await typeInto(pO, pO.getByRole('textbox').last(), 'Customer asked to cancel (demo test)');
  await tap(pO, pO.getByRole('button', { name: 'Cancel order' })); await settle(pO, 3000);
  const o1 = await getDoc('orders/' + sb1025); const after = (await getDoc('menu_items/' + line.itemId)).stock;
  check('cancelled after acceptance → status cancelled + reason', o1.status === 'cancelled' && /demo test/.test(o1.statusReason), o1.status);
  check('cancel restores stock', after === before + line.qty, `${before} → ${after}`);

  // 2. New order then reject → stock untouched
  await addToCart(pA, 'demo_sausage_lokching', 1);
  await checkoutPickup(pA, 'Reject Tester (Demo)', '0111111111');
  await tap(pA, pA.getByRole('button', { name: /Place order/ })); await settle(pA, 5000);
  const rejId = pA.url().split('/order/')[1]?.split('/')[0];
  const sausageBefore = (await getDoc('menu_items/demo_sausage_lokching')).stock;
  const rejOrder = await getDoc('orders/' + rejId);
  check('order lines saved (2 × Sausage = RM3.00)', rejOrder && rejOrder.items[0].qty === 2 && rejOrder.totalSen === 300, JSON.stringify(rejOrder && rejOrder.items));
  await go(pO, '/admin/orders/' + rejId, 3000);
  await tap(pO, pO.getByRole('button', { name: 'Reject', exact: true })); await settle(pO, 1000);
  await typeInto(pO, pO.getByRole('textbox').last(), 'Sold out for tonight (demo test)');
  await tap(pO, pO.getByRole('button', { name: 'Reject order' })); await settle(pO, 3000);
  const r = await getDoc('orders/' + rejId);
  check('reject → status rejected, no stock deducted', r.status === 'rejected' && !r.stockDeducted && (await getDoc('menu_items/demo_sausage_lokching')).stock === sausageBefore, `${r.status} stock ${sausageBefore}`);
  await go(pA, '/order/' + rejId, 3000);
  const tA = await allText(pA);
  check('customer sees Rejected + reason', /Rejected/.test(tA) && /Sold out for tonight/.test(tA));
  await pA.screenshot({ path: 'out/g_customer_rejected.png' });

  // 3. Sold out item cannot be added
  await go(pA, '/menu/demo_strawberry_mojito');
  const tS = await allText(pA);
  const addBtns = await pA.getByRole('button', { name: /Add to cart/ }).count();
  check('sold-out item: label shown, no Add to cart', /Sold out/.test(tS) && addBtns === 0, `addBtns=${addBtns}`);
  await pA.screenshot({ path: 'out/g_sold_out.png' });

  // 4. Pause shop → checkout blocked
  await addToCart(pA, 'demo_original_lokching');
  await go(pO, '/admin/business', 2500);
  await tap(pO, pO.locator('[aria-label^="Paused"]').first()); await settle(pO, 2500);
  check('business status saved as paused', (await getDoc('settings/business')).status === 'paused');
  await go(pA, '/cart', 3000);
  const tC = await allText(pA);
  const proceedEnabled = await pA.getByRole('button', { name: /Proceed to checkout/ }).isEnabled().catch(() => false);
  check('paused: checkout disabled with message', /Checkout opens when/.test(tC) && !proceedEnabled);
  await pA.screenshot({ path: 'out/g_paused_cart.png' });
  await go(pA, '/', 2500); await pA.screenshot({ path: 'out/g_paused_home.png' });
  // direct /checkout while paused: Place order must not succeed
  await checkoutPickup(pA, 'Paused Tester (Demo)', '0122222222');
  const n0 = (await list('orders')).length;
  await tap(pA, pA.getByRole('button', { name: /Place order/ })).catch(() => {}); await settle(pA, 3000);
  check('paused: direct /checkout cannot create order', (await list('orders')).length === n0, pA.url());
  await pA.screenshot({ path: 'out/g_paused_checkout.png' });
  await go(pO, '/admin/business', 2500);
  await tap(pO, pO.locator('[aria-label^="Open"]').first()); await settle(pO, 2500);
  check('business re-opened', (await getDoc('settings/business')).status === 'open');

  // (Duplicate submission is tested separately in dup.js.)
  // 6. CSV export
  await go(pO, '/admin/records', 3000);
  const [dl] = await Promise.all([pO.waitForEvent('download', { timeout: 10000 }).catch(() => null), tap(pO, pO.getByRole('button', { name: /Export CSV/ }))]);
  if (dl) { await dl.saveAs('out/export.csv'); const csv = fs.readFileSync('out/export.csv', 'utf8'); check('CSV downloaded', csv.length > 50, dl.suggestedFilename() + ' lines=' + csv.trim().split('\n').length); console.log(csv.split('\n').slice(0, 3).join('\n')); }
  else check('CSV downloaded', false);
  await pO.screenshot({ path: 'out/g_records.png' });
  console.log(results.join('\n'));
  await b.close();
})().catch(e => { console.log(results.join('\n')); console.log('ERR', e.message.slice(0, 400)); process.exit(1); });
