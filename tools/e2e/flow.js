// One realistic run: customer orders, operator processes, customer sees updates live.
const fs = require('fs');
const { launch, newContext, open, settle, enableSemantics, typeInto, adminLogin, tap } = require('./helpers');
const BASE = 'http://127.0.0.1:5000';
const allLabels = (p) => p.evaluate(() => { const h = document.querySelector('flt-semantics-host'); if (!h) return []; const a = [...h.querySelectorAll('[aria-label]')].map(e => e.getAttribute('aria-label')); return [...a, ...h.innerText.split('\n')].map(t => (t||'').replace(/\s+/g,' ').trim()).filter(Boolean); });
const results = [];
const check = (name, ok, extra='') => { results.push(`${ok ? 'PASS' : 'FAIL'}  ${name} ${extra}`); };
(async () => {
  const logs = []; const bad = [];
  const b = await launch();
  const cA = await newContext(b); cA.on('response', r => { if (r.status() === 400) bad.push('A ' + r.url().slice(0, 140)); });
  let pA = await open(cA, BASE + '/menu/demo_classic_mojito', logs); await settle(pA, 2500);
  await tap(pA, pA.getByRole('button', { name: /Add to cart/ })); await settle(pA, 1000);
  await pA.goto(BASE + '/cart'); await enableSemantics(pA); await settle(pA, 2000);
  // refresh keeps cart
  await pA.reload(); await enableSemantics(pA); await settle(pA, 2500);
  const cartLabels = await allLabels(pA);
  check('cart survives refresh', cartLabels.some(l => /Classic Mojito/.test(l)));
  await tap(pA, pA.getByRole('button', { name: /Proceed to checkout/ })); await settle(pA, 2000);
  await tap(pA, pA.locator('[aria-label^="Self-pickup"]').first()); await settle(pA, 600);
  const tb = pA.getByRole('textbox');
  await typeInto(pA, tb.nth(0), 'Pickup Tester (Demo)');
  await typeInto(pA, tb.nth(1), '0198765432');
  await pA.screenshot({ path: 'out/f_checkout_pickup.png' });
  const lbl = await allLabels(pA);
  check('pickup shows cash on pickup, hides cash on delivery', lbl.some(l=>/Cash on pickup/.test(l)) && !lbl.some(l=>/^Cash on delivery/.test(l)));
  await tap(pA, pA.locator('[aria-label^="Cash on pickup"]').first()); await settle(pA, 500);
  await tap(pA, pA.getByRole('button', { name: /Place order/ })); await settle(pA, 5000);
  const url = pA.url(); const orderId = url.split('/order/')[1]?.split('/')[0];
  check('pickup order placed → confirmation', /confirmation/.test(url), url);
  // go to tracking page and keep it open
  await pA.goto(BASE + '/order/' + orderId); await enableSemantics(pA); await settle(pA, 3000);
  await pA.screenshot({ path: 'out/f_track_before.png' });

  const cO = await newContext(b, { viewport: { width: 1280, height: 900 } });
  const pO = await open(cO, BASE + '/admin/login', logs); await adminLogin(pO);
  await pO.goto(BASE + '/admin/orders/' + orderId); await enableSemantics(pO); await settle(pO, 3000);
  await tap(pO, pO.getByRole('button', { name: /Accept order/ })); await settle(pO, 3000);
  const est = pO.getByRole('textbox').nth(0);
  await typeInto(pO, est, '10–15 min');
  await typeInto(pO, pO.getByRole('textbox').nth(1), 'Sorry, slight delay (demo test).');
  await settle(pO, 500);
  await tap(pO, pO.getByRole('button', { name: 'Save & update customer' })); await settle(pO, 3000);
  await pO.screenshot({ path: 'out/f_admin_after_estimate.png' });
  // payment paid
  await tap(pO, pO.getByRole('button', { name: 'Mark paid' })); await settle(pO, 1000);
  await tap(pO, pO.getByRole('button', { name: 'Mark paid' }).last()); await settle(pO, 2500);

  await settle(pA, 1500);
  await pA.screenshot({ path: 'out/f_track_after.png' });
  const tA = (await allLabels(pA)).join(' | ');
  check('customer view updated live: Accepted', /Accepted/.test(tA));
  check('customer view shows estimate', /10–15 min/.test(tA));
  check('customer view shows delay message', /slight delay/.test(tA));
  check('customer view shows Paid', /\bPaid\b/.test(tA)); await pA.mouse.wheel(0, 1500); await settle(pA, 800); await pA.screenshot({ path: 'out/f_track_after_bottom.png' });
  // refresh tracking page in same browser
  await pA.reload(); await enableSemantics(pA); await settle(pA, 3500);
  const tA2 = (await allLabels(pA)).join(' | ');
  check('order still visible after refresh (same browser)', /Accepted/.test(tA2));
  await pA.goto(BASE + '/orders'); await enableSemantics(pA); await settle(pA, 3000);
  await pA.screenshot({ path: 'out/f_history.png' });
  // other browser
  const cB = await newContext(b); cB.on('response', r => { if (r.status() === 400) bad.push('B ' + r.url().slice(0, 140)); });
  const pB = await open(cB, BASE + '/order/' + orderId, logs); await settle(pB, 4000);
  const tB = (await allLabels(pB)).join(' | ');
  check('other browser cannot view the order', /not available/i.test(tB) && !/Pickup Tester/.test(tB));
  fs.writeFileSync('out/flow_order.txt', orderId);
  console.log(results.join('\n'));
  console.log('customer labels:', tA.slice(0, 700));
  console.log('LOGS', logs); console.log('400s', bad);
  await b.close();
})().catch(e => { console.log(results.join('\n')); console.log('ERR', e.message.slice(0, 300)); process.exit(1); });
