// Signs in as the demo operator and loads the demo data (emulator only).
const { launch, newContext, open, settle, enableSemantics, adminLogin, tap } = require('./helpers');
const BASE = process.env.BASE || 'http://127.0.0.1:5000';
(async () => {
  const b = await launch();
  const ctx = await newContext(b, { viewport: { width: 1280, height: 900 } });
  const p = await open(ctx, BASE + '/admin/login'); await adminLogin(p);
  await p.goto(BASE + '/admin/settings'); await enableSemantics(p); await settle(p, 3000);
  await tap(p, p.getByRole('button', { name: /Load \/ reset demo data/ }).first()); await settle(p, 1000);
  await tap(p, p.getByRole('button', { name: 'Load demo data' })); await settle(p, 5000);
  console.log('Demo data loaded:', p.url());
  await b.close();
})();
