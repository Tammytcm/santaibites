// Finds the largest number of different items the rules accept in one order.
import { test } from 'node:test';
import { readFileSync } from 'node:fs';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, setDoc, writeBatch, serverTimestamp } from 'firebase/firestore';
import assert from 'node:assert';

test('rules accept at least 8 different items per order', async () => {
  const env = await initializeTestEnvironment({ projectId: 'demo-santai-bites-limits',
    firestore: { rules: readFileSync('../firestore.rules', 'utf8'), host: '127.0.0.1', port: 8080 } });
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'settings', 'business'), { status: 'open', deliveryFeeSen: 200, deliveryEnabled: true, pickupEnabled: true,
      acceptCashOnDelivery: true, acceptCashOnPickup: true, acceptDuitNow: false, pickupLocation: 'Stall' });
    await setDoc(doc(db, 'counters', 'orders'), { next: 1, lastOrderId: '' });
    for (let i = 0; i < 10; i++) await setDoc(doc(db, 'menu_items', `m${i}`), { name: `Item ${i}`, priceSen: 250, available: true, visible: true, stock: 50 });
  });
  const db = env.authenticatedContext('u1').firestore();
  let max = 0;
  for (let n = 1; n <= 10; n++) {
    const items = [];
    for (let i = 0; i < n; i++) items.push({ itemId: `m${i}`, name: `Item ${i}`, unitPriceSen: 250, qty: 2, note: 'a note' });
    const b = writeBatch(db);
    const id = `o${n}`;
    b.set(doc(db, 'orders', id), { ref: `SB-${max + 1}`, refNumber: max + 1, customerUid: 'u1', customerName: 'Test', customerPhone: '0123456789',
      fulfilment: 'delivery', address: 'Somewhere 123', pickupLocation: 'Stall', items, subtotalSen: 500 * n, deliveryFeeSen: 200,
      totalSen: 500 * n + 200, orderNote: '', paymentMethod: 'cash_on_delivery', paymentStatus: 'pending', status: 'submitted',
      statusTimes: { submitted: serverTimestamp() }, createdAt: serverTimestamp(), updatedAt: serverTimestamp(), isDemo: false });
    b.update(doc(db, 'counters', 'orders'), { next: max + 2, lastOrderId: id });
    try { await b.commit(); max = n; } catch (e) { console.log(`n=${n} rejected:`, e.message.split('\n')[1]?.slice(0, 140)); }
  }
  console.log('MAX DISTINCT ITEMS ACCEPTED =', max);
  await env.cleanup();
  assert.ok(max === 8, `expected exactly 8 (9+ must be rejected by size check), got ${max}`);
});
