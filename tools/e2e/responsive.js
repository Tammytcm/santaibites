// Visit customer + admin screens at several widths, record debug overflow errors and take screenshots.
const fs = require('fs');
const { launch, newContext, open, settle, enableSemantics, adminLogin, tap } = require('./helpers');
const { list } = require('./rest');
const BASE = process.env.BASE || 'http://127.0.0.1:5050';
const widths = (process.env.WIDTHS || '360,390,768,1280').split(',').map(Number);
const shots = process.env.SHOTS === '1';
(async () => {
  const b = await launch();
  const orders = await list('orders');
  const mine = orders.find(o => o.customerName === 'Pickup Tester (Demo)');
  const anyId = orders.find(o => o.status === 'out_for_delivery').id;
  const report = [];
  for (const w of widths) {
    const h = w >= 1024 ? 900 : w >= 768 ? 1024 : 800;
    const c = await newContext(b, { viewport: { width: w, height: h } });
    const errs = [];
    const p = await open(c, BASE + '/menu/demo_spicy_chicken', null);
    p.on('console', m => { const t = m.text(); if (/overflow|EXCEPTION|Another exception/i.test(t)) errs.push(t.split('\n').slice(0,4).join(' ⏎ ').slice(0, 400)); });
    await settle(p, 4000);
    await tap(p, p.getByRole('button', { name: /Add to cart/ })).catch(() => {}); await settle(p, 800);
    const cust = ['/', '/menu', '/menu/demo_spicy_chicken', '/menu/demo_strawberry_mojito', '/cart', '/checkout', '/my-order', '/orders', '/help'];
    for (const path of cust) { const before = errs.length; await p.goto(BASE + path); await settle(p, 3500); if (shots) await p.screenshot({ path: `out/r_${w}_${path.replace(/\W+/g, '_') || 'home'}.png` }); for (let i = before; i < errs.length; i++) errs[i] = path + ' :: ' + errs[i]; }
    const a = await newContext(b, { viewport: { width: w, height: h } });
    const pa = await open(a, BASE + '/admin/login', null);
    pa.on('console', m => { const t = m.text(); if (/overflow|EXCEPTION|Another exception/i.test(t)) errs.push(t.split('\n').slice(0,4).join(' ⏎ ').slice(0, 400)); });
    if (shots) await pa.screenshot({ path: `out/r_${w}_admin_login.png` });
    await adminLogin(pa);
    const adm = ['/admin', '/admin/orders', '/admin/orders/' + anyId, '/admin/menu', '/admin/menu/new', '/admin/menu/demo_spicy_chicken', '/admin/business', '/admin/delivery', '/admin/records', '/admin/settings', '/admin/forgot-password'];
    for (const path of adm) { const before = errs.length; await pa.goto(BASE + path); await settle(pa, 3500); if (shots) await pa.screenshot({ path: `out/r_${w}_${path.replace(/\W+/g, '_')}.png` }); for (let i = before; i < errs.length; i++) errs[i] = path + ' :: ' + errs[i]; }
    report.push(`width ${w}: ${errs.length} overflow/exception messages`); errs.forEach(e => report.push('   ' + e));
    await c.close(); await a.close();
  }
  console.log(report.join('\n'));
  await b.close();
})();
