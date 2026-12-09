// FR-09 add/edit item, order snapshot, status progression via dropdown, sold-out toggle, delivery screen.
const { launch, newContext, open, settle, enableSemantics, typeInto, adminLogin, tap } = require('./helpers');
const { getDoc, list } = require('./rest');
const BASE = 'http://127.0.0.1:5000';
const allText = (p) => p.evaluate(() => { const h = document.querySelector('flt-semantics-host'); if (!h) return ''; const a = [...h.querySelectorAll('[aria-label]')].map(e => e.getAttribute('aria-label')); return [...a, h.innerText].join(' | ').replace(/\s+/g, ' '); });
const ITEM = 'Fishball ' + Date.now().toString(36) + ' (Demo)'; const results = []; const check = (n, ok, x = '') => results.push(`${ok ? 'PASS' : 'FAIL'}  ${n} ${x}`);
async function go(p, path, ms = 2500) { await p.goto(BASE + path); await enableSemantics(p); await settle(p, ms); }
async function setStatus(p, label) {
  await tap(p, p.getByRole('button', { name: /Update order status|CURRENT STATUS/ }).last()).catch(async () => {});
  await settle(p, 800);
  const opt = p.getByRole('menuitem', { name: label }).or(p.getByRole('option', { name: label })).or(p.getByRole('button', { name: label, exact: true }));
  await tap(p, opt.last()); await settle(p, 600);
  await tap(p, p.getByRole('button', { name: /Save status/ })); await settle(p, 1000);
  const conf = p.getByRole('button', { name: new RegExp('^Mark ' + label.toLowerCase()) });
  if (await conf.count()) { await tap(p, conf.last()); }
  await settle(p, 2500);
}
(async () => {
  const b = await launch();
  const cO = await newContext(b, { viewport: { width: 1280, height: 900 } });
  const pO = await open(cO, BASE + '/admin/login'); await adminLogin(pO);
  // 1. Add a new item
  await go(pO, '/admin/menu/new', 3000);
  const tb = pO.getByRole('textbox');
  await typeInto(pO, tb.nth(0), ITEM);
  await typeInto(pO, tb.nth(1), '1.80');
  await typeInto(pO, tb.nth(2), 'Added during automated testing.');
  await typeInto(pO, tb.nth(3), '5');
  await tap(pO, pO.getByRole('button', { name: 'Save item' })); await settle(pO, 3000);
  const added = (await list('menu_items')).find(m => m.name === ITEM);
  check('FR-09 add item saved (price in sen, stock)', added && added.priceSen === 180 && added.stock === 5, JSON.stringify(added && { priceSen: added.priceSen, stock: added.stock, category: added.category }));
  const cA = await newContext(b);
  const pA = await open(cA, BASE + '/menu'); await settle(pA, 3000);
  check('new item appears on customer menu', (await allText(pA)).includes(ITEM.slice(0,17)));
  // 2. Customer orders it for delivery
  await go(pA, '/menu/' + added.id);
  await tap(pA, pA.getByRole('button', { name: /Add to cart/ })); await settle(pA, 800);
  await go(pA, '/checkout');
  const t2 = pA.getByRole('textbox');
  await typeInto(pA, t2.nth(0), 'Snapshot Tester (Demo)'); await pA.keyboard.press('Tab'); await settle(pA, 300); await pA.keyboard.type('0166666666', { delay: 5 }); await pA.keyboard.press('Tab'); await settle(pA, 300); await pA.keyboard.type('Block E, Room 5 (Demo)', { delay: 5 }); await settle(pA, 400);
  await tap(pA, pA.locator('[aria-label="Cash on delivery"]').first()); await settle(pA, 400);
  await tap(pA, pA.getByRole('button', { name: /Place order/ })); await settle(pA, 5000);
  console.log('URL', pA.url(), ((await allText(pA)).match(/(Please[^.|]*|Enter a[^.|]*)/g)||[]).join(' / '), await pA.evaluate(() => [...document.querySelectorAll('input,textarea')].map(e => e.value).join(' ; ')));
  const oid = pA.url().split('/order/')[1]?.split('/')[0];
  check('delivery order placed (RM1.80 + RM2.00 fee = RM3.80)', (await getDoc('orders/' + oid))?.totalSen === 380);
  // 3. Edit price → old order keeps old price
  await go(pO, '/admin/menu/' + added.id, 3000);
  await typeInto(pO, pO.getByRole('textbox').nth(1), '2.20');
  await tap(pO, pO.getByRole('button', { name: 'Save item' })); await settle(pO, 3000);
  const edited = await getDoc('menu_items/' + added.id); const o = await getDoc('orders/' + oid);
  check('FR-09 edit price saved', edited.priceSen === 220, String(edited.priceSen));
  check('order snapshot keeps old price after edit', o.items[0].unitPriceSen === 180 && o.totalSen === 380);
  // 4. Status progression through the dropdown
  await go(pO, '/admin/orders/' + oid, 3000);
  await tap(pO, pO.getByRole('button', { name: /Accept order/ })); await settle(pO, 3000);
  for (const s of ['Preparing', 'Ready for delivery', 'Out for delivery']) {
    await setStatus(pO, s);
    const st = (await getDoc('orders/' + oid)).status;
    check('status → ' + s, st === s.toLowerCase().replace(/ /g, '_'), st);
  }
  await go(pO, '/admin/delivery', 3000);
  check('Delivery screen lists the out-for-delivery order', /Snapshot Tester/.test(await allText(pO)));
  await pO.screenshot({ path: 'out/h_delivery.png' });
  await go(pO, '/admin/orders/' + oid, 3000);
  await setStatus(pO, 'Delivered');
  const fin = await getDoc('orders/' + oid);
  check('status → Delivered (final)', fin.status === 'delivered', fin.status);
  await go(pA, '/order/' + oid, 3500);
  const tA = await allText(pA);
  check('customer timeline shows Delivered', /Delivered/.test(tA));
  await pA.screenshot({ path: 'out/h_customer_delivered.png' });
  // 5. Sold-out toggle from Menu management
  await go(pO, '/admin/menu', 3000);
  const btn = pO.getByRole('button', { name: 'Mark sold out' }).first();
  await tap(pO, btn); await settle(pO, 2500);
  const so = (await list('menu_items')).filter(m => m.available === false).map(m => m.name);
  check('FR-10 "Mark sold out" updates item', so.length >= 2, so.join(', '));
  await go(pA, '/menu', 3000);
  await pA.screenshot({ path: 'out/h_menu_after_soldout.png' });
  console.log(results.join('\n'));
  await b.close();
})().catch(e => { console.log(results.join('\n')); console.log('ERR', e.message.slice(0, 400)); process.exit(1); });
