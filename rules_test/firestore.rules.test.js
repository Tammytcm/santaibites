// Automated security-rule tests for Santai Bites.
// Run from this folder:  npm test   (starts the Firestore emulator automatically)
import { test, before, after, beforeEach } from 'node:test';
import { readFileSync } from 'node:fs';
import {
  initializeTestEnvironment, assertFails, assertSucceeds,
} from '@firebase/rules-unit-testing';
import {
  doc, getDoc, setDoc, updateDoc, deleteDoc, collection, query, where, getDocs,
  runTransaction, serverTimestamp, writeBatch, Timestamp,
} from 'firebase/firestore';

let env;
const OPERATOR = 'op-1';
const ALICE = 'cust-alice';
const BOB = 'cust-bob';

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-santai-bites',
    firestore: { rules: readFileSync('../firestore.rules', 'utf8'), host: '127.0.0.1', port: 8080 },
  });
});
after(async () => { await env.cleanup(); });

const settings = {
  businessName: 'Santai Bites', status: 'open', deliveryFeeSen: 200,
  deliveryEnabled: true, pickupEnabled: true, acceptCashOnDelivery: true,
  acceptCashOnPickup: true, acceptDuitNow: false, whatsappNumber: '60123456789',
  pickupLocation: 'Santai Bites stall, Ghedup', announcement: '',
};
const menu = {
  lok: { name: 'Original Lokching', category: 'lokching', description: '', priceSen: 100, available: true, visible: true, stock: 45, imageAsset: '', imageUrl: '', isDemo: true },
  chk: { name: 'Spicy Chicken Skewers', category: 'lokching', description: '', priceSen: 250, available: true, visible: true, stock: null, imageAsset: '', imageUrl: '', isDemo: true },
  out: { name: 'Classic Mojito', category: 'drinks', description: '', priceSen: 400, available: false, visible: true, stock: null, imageAsset: '', imageUrl: '', isDemo: true },
  hid: { name: 'Old Item', category: 'potato', description: '', priceSen: 300, available: true, visible: false, stock: null, imageAsset: '', imageUrl: '', isDemo: false },
};

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'operators', OPERATOR), { active: true, email: 'op@example.com' });
    await setDoc(doc(db, 'settings', 'business'), settings);
    await setDoc(doc(db, 'counters', 'orders'), { next: 1025, lastOrderId: '' });
    for (const [id, m] of Object.entries(menu)) await setDoc(doc(db, 'menu_items', id), m);
  });
});

const customer = (uid) => env.authenticatedContext(uid, { firebase: { sign_in_provider: 'anonymous' } }).firestore();
const operator = () => env.authenticatedContext(OPERATOR).firestore();

function orderData(uid, overrides = {}) {
  return {
    ref: 'SB-1025', refNumber: 1025, customerUid: uid,
    customerName: 'Aisyah Demo', customerPhone: '0123456789',
    fulfilment: 'delivery', address: 'DPP Demo, Block A', pickupLocation: settings.pickupLocation,
    items: [
      { itemId: 'lok', name: 'Original Lokching', unitPriceSen: 100, qty: 5, note: '' },
      { itemId: 'chk', name: 'Spicy Chicken Skewers', unitPriceSen: 250, qty: 2, note: 'less spicy' },
    ],
    subtotalSen: 1000, deliveryFeeSen: 200, totalSen: 1200, orderNote: '',
    paymentMethod: 'cash_on_delivery', paymentStatus: 'pending', status: 'submitted',
    statusTimes: { submitted: serverTimestamp() },
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(), isDemo: false,
    ...overrides,
  };
}

// Same steps as lib/services/order_repository.dart
async function submit(db, uid, orderId, overrides = {}, counterNext = 1025) {
  const batch = writeBatch(db);
  batch.set(doc(db, 'orders', orderId), orderData(uid, overrides));
  batch.update(doc(db, 'counters', 'orders'), { next: counterNext + 1, lastOrderId: orderId });
  return batch.commit();
}

test('anyone can read settings and visible menu items, not hidden ones', async () => {
  const anon = env.unauthenticatedContext().firestore();
  await assertSucceeds(getDoc(doc(anon, 'settings', 'business')));
  await assertSucceeds(getDoc(doc(anon, 'menu_items', 'lok')));
  await assertFails(getDoc(doc(anon, 'menu_items', 'hid')));
  await assertSucceeds(getDocs(query(collection(anon, 'menu_items'), where('visible', '==', true))));
  await assertFails(getDocs(collection(anon, 'menu_items')));
});

test('customers cannot change menu, settings or operators', async () => {
  const db = customer(ALICE);
  await assertFails(updateDoc(doc(db, 'menu_items', 'lok'), { priceSen: 1 }));
  await assertFails(updateDoc(doc(db, 'settings', 'business'), { status: 'closed' }));
  await assertFails(setDoc(doc(db, 'operators', ALICE), { active: true }));
});

test('valid customer order succeeds (realistic transaction)', async () => {
  const db = customer(ALICE);
  await assertSucceeds(runTransaction(db, async (tx) => {
    const existing = await tx.get(doc(db, 'orders', 'order-a'));
    if (existing.exists()) throw new Error('exists');
    const c = await tx.get(doc(db, 'counters', 'orders'));
    const next = c.data().next;
    tx.set(doc(db, 'orders', 'order-a'), orderData(ALICE, { refNumber: next, ref: `SB-${next}` }));
    tx.update(doc(db, 'counters', 'orders'), { next: next + 1, lastOrderId: 'order-a' });
  }));
});

test('order with 8 lines is accepted (rule limits)', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    for (let i = 0; i < 8; i++) {
      await setDoc(doc(ctx.firestore(), 'menu_items', `m${i}`), { ...menu.chk, name: `Item ${i}` });
    }
  });
  const items = [];
  for (let i = 0; i < 8; i++) items.push({ itemId: `m${i}`, name: `Item ${i}`, unitPriceSen: 250, qty: 1, note: '' });
  await assertSucceeds(submit(customer(ALICE), ALICE, 'big', { items, subtotalSen: 2000, totalSen: 2200 }));
});

test('order with 9 lines is rejected', async () => {
  const items = [];
  for (let i = 0; i < 9; i++) items.push({ itemId: `m${i}`, name: `Item ${i}`, unitPriceSen: 250, qty: 1, note: '' });
  await assertFails(submit(customer(ALICE), ALICE, 'big9', { items, subtotalSen: 2250, totalSen: 2450 }));
});

test('tampered price, total, fee or status is rejected', async () => {
  const db = customer(ALICE);
  const [lok, chk] = orderData(ALICE).items;
  await assertFails(submit(db, ALICE, 'x1', { items: [{ ...lok, unitPriceSen: 10 }, chk], subtotalSen: 550, totalSen: 750 }));
  await assertFails(submit(db, ALICE, 'x1b', { items: [{ ...lok, qty: 0 }, chk], subtotalSen: 500, totalSen: 700 }));
  await assertFails(submit(db, ALICE, 'x1c', { items: [{ ...lok, name: 'FREE food' }, chk] }));
  await assertFails(submit(db, ALICE, 'x1d', { items: [{ ...lok, extra: 'junk' }, chk] }));
  await assertFails(submit(db, ALICE, 'x2', { totalSen: 100 }));
  await assertFails(submit(db, ALICE, 'x3', { deliveryFeeSen: 0, totalSen: 1000 }));
  await assertFails(submit(db, ALICE, 'x4', { status: 'accepted' }));
  await assertFails(submit(db, ALICE, 'x5', { paymentStatus: 'paid' }));
  await assertFails(submit(db, ALICE, 'x6', { customerUid: BOB }));
});

test('sold-out, hidden or over-stock items are rejected', async () => {
  const db = customer(ALICE);
  const soldOut = [{ itemId: 'out', name: 'Classic Mojito', unitPriceSen: 400, qty: 1, note: '' }];
  await assertFails(submit(db, ALICE, 'y1', { items: soldOut, subtotalSen: 400, totalSen: 600 }));
  const hidden = [{ itemId: 'hid', name: 'Old Item', unitPriceSen: 300, qty: 1, note: '' }];
  await assertFails(submit(db, ALICE, 'y2', { items: hidden, subtotalSen: 300, totalSen: 500 }));
  await env.withSecurityRulesDisabled((ctx) => updateDoc(doc(ctx.firestore(), 'menu_items', 'lok'), { stock: 3 }));
  await assertFails(submit(db, ALICE, 'y3'));
});

test('orders are refused while the shop is paused or closed', async () => {
  await env.withSecurityRulesDisabled((ctx) => updateDoc(doc(ctx.firestore(), 'settings', 'business'), { status: 'paused' }));
  await assertFails(submit(customer(ALICE), ALICE, 'z1'));
});

test('payment method must match fulfilment and be enabled', async () => {
  const db = customer(ALICE);
  await assertFails(submit(db, ALICE, 'p1', { paymentMethod: 'duitnow' })); // disabled
  await assertFails(submit(db, ALICE, 'p2', { paymentMethod: 'cash_on_pickup' })); // wrong for delivery
  await assertSucceeds(submit(db, ALICE, 'p3', {
    fulfilment: 'pickup', address: '', deliveryFeeSen: 0, totalSen: 1000, paymentMethod: 'cash_on_pickup',
  }));
});

test('reference numbers cannot be reused or skipped', async () => {
  const db = customer(ALICE);
  await assertSucceeds(submit(db, ALICE, 'r1'));
  // Same number again (counter is now 1026) -> fails
  await assertFails(submit(db, ALICE, 'r2', {}, 1025));
  // Order without touching the counter -> fails
  await assertFails(setDoc(doc(db, 'orders', 'r3'), orderData(ALICE, { ref: 'SB-1026', refNumber: 1026 })));
  // Bumping the counter without an order -> fails
  await assertFails(updateDoc(doc(db, 'counters', 'orders'), { next: 1027, lastOrderId: 'nothing' }));
});

test('customers can read only their own orders', async () => {
  await submit(customer(ALICE), ALICE, 'mine');
  await assertSucceeds(getDoc(doc(customer(ALICE), 'orders', 'mine')));
  await assertFails(getDoc(doc(customer(BOB), 'orders', 'mine')));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'orders', 'mine')));
  await assertSucceeds(getDocs(query(collection(customer(ALICE), 'orders'), where('customerUid', '==', ALICE))));
  await assertFails(getDocs(collection(customer(BOB), 'orders')));
  // Checking whether a not-yet-existing order ID exists is allowed (duplicate check).
  await assertSucceeds(getDoc(doc(customer(BOB), 'orders', 'does-not-exist')));
});

test('customers cannot update their order (no self-accept, no self-paid)', async () => {
  await submit(customer(ALICE), ALICE, 'o1');
  const db = customer(ALICE);
  await assertFails(updateDoc(doc(db, 'orders', 'o1'), { status: 'accepted' }));
  await assertFails(updateDoc(doc(db, 'orders', 'o1'), { paymentStatus: 'paid' }));
  await assertFails(updateDoc(doc(db, 'orders', 'o1'), { customerName: 'Changed' }));
  await assertFails(deleteDoc(doc(db, 'orders', 'o1')));
});

test('operator status updates follow the workflow', async () => {
  await submit(customer(ALICE), ALICE, 'o2');
  const db = operator();
  const ref = doc(db, 'orders', 'o2');
  const move = (to, extra = {}) => updateDoc(ref, { status: to, [`statusTimes.${to}`]: serverTimestamp(), updatedAt: serverTimestamp(), ...extra });
  await assertFails(move('ready_for_pickup')); // wrong track for a delivery order
  await assertSucceeds(move('accepted'));
  await assertFails(move('submitted')); // backwards
  await assertFails(move('rejected', { statusReason: 'Too late' })); // reject only from submitted
  await assertSucceeds(updateDoc(ref, { estimate: '20–30 min', delayMessage: 'Rain delay', paymentStatus: 'paid', updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref, { totalSen: 1, updatedAt: serverTimestamp() })); // protected field
  await assertSucceeds(move('preparing'));
  await assertSucceeds(move('out_for_delivery')); // skipping forward is allowed
  await assertSucceeds(move('delivered'));
  await assertFails(move('cancelled', { statusReason: 'Changed mind' })); // final
});

test('cancel and reject require a reason', async () => {
  await submit(customer(ALICE), ALICE, 'o3');
  const ref = doc(operator(), 'orders', 'o3');
  await assertFails(updateDoc(ref, { status: 'rejected', 'statusTimes.rejected': serverTimestamp(), updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(ref, { status: 'rejected', statusReason: 'Sold out today', 'statusTimes.rejected': serverTimestamp(), updatedAt: serverTimestamp() }));
});

test('non-operators signed in with email cannot use admin functions', async () => {
  const stranger = env.authenticatedContext('random-user', { email: 'x@example.com' }).firestore();
  await assertFails(getDocs(collection(stranger, 'orders')));
  await assertFails(updateDoc(doc(stranger, 'settings', 'business'), { status: 'closed' }));
  await assertSucceeds(updateDoc(doc(operator(), 'settings', 'business'), { status: 'closed' }));
});

test('operators can delete any menu item, but never a real order', async () => {
  await submit(customer(ALICE), ALICE, 'real');
  await assertFails(deleteDoc(doc(customer(ALICE), 'menu_items', 'hid')));
  await assertFails(deleteDoc(doc(customer(ALICE), 'menu_items', 'lok')));
  const db = operator();
  await assertSucceeds(deleteDoc(doc(db, 'menu_items', 'lok'))); // isDemo: true
  await assertSucceeds(deleteDoc(doc(db, 'menu_items', 'hid'))); // real item
  await assertFails(deleteDoc(doc(db, 'orders', 'real')));
});

test('operators can add a category; customers cannot', async () => {
  const pasta = { ...menu.lok, name: 'Carbonara', category: 'Pasta' };
  await assertFails(setDoc(doc(customer(ALICE), 'menu_items', 'pasta'), pasta));
  const db = operator();
  await assertSucceeds(setDoc(doc(db, 'menu_items', 'pasta'), pasta));
  await assertSucceeds(setDoc(doc(db, 'menu_items', 'c30'), { ...pasta, category: 'x'.repeat(30) }));
  await assertFails(setDoc(doc(db, 'menu_items', 'c31'), { ...pasta, category: 'x'.repeat(31) }));
  await assertFails(setDoc(doc(db, 'menu_items', 'c0'), { ...pasta, category: '' }));
  await assertFails(setDoc(doc(db, 'menu_items', 'cn'), { ...pasta, category: 5 }));
});

test('menu choices and ingredients are checked; old items without them still work', async () => {
  const db = operator();
  const ref = doc(db, 'menu_items', 'lok');
  await assertSucceeds(updateDoc(ref, { available: false })); // old item without the fields
  await assertSucceeds(updateDoc(ref, { choices: ['No cheese', 'Less spicy'], ingredients: 'Potato, salt' }));
  await assertSucceeds(updateDoc(ref, { choices: ['1', '2', '3', '4', '5', 'x'.repeat(20)], ingredients: 'x'.repeat(300) }));
  await assertSucceeds(updateDoc(ref, { choices: [], ingredients: '' }));
  await assertFails(updateDoc(ref, { choices: ['1', '2', '3', '4', '5', '6', '7'] }));
  await assertFails(updateDoc(ref, { choices: ['x'.repeat(21)] }));
  await assertFails(updateDoc(ref, { choices: ['ok', ''] }));
  await assertFails(updateDoc(ref, { choices: ['No cheese, less spicy'] }));
  await assertFails(updateDoc(ref, { choices: ['No\ncheese'] }));
  await assertFails(updateDoc(ref, { choices: ['1', '2', '3', '4', '5', 6] }));
  await assertFails(updateDoc(ref, { choices: 'No cheese' }));
  await assertFails(updateDoc(ref, { ingredients: 'x'.repeat(301) }));
  await assertFails(updateDoc(doc(customer(ALICE), 'menu_items', 'lok'), { choices: ['Free food'] }));
  await assertFails(updateDoc(doc(customer(ALICE), 'menu_items', 'lok'), { ingredients: 'none' }));
});

test('estimated time and total delay: operators only, checked values', async () => {
  const eta = Timestamp.fromDate(new Date());
  // a customer cannot send them with a new order
  await assertFails(submit(customer(ALICE), ALICE, 'e0', { etaAt: eta }));
  await assertFails(submit(customer(ALICE), ALICE, 'e0', { lateMinutes: 0 }));
  await submit(customer(ALICE), ALICE, 'e1');
  await assertFails(updateDoc(doc(customer(ALICE), 'orders', 'e1'), { etaAt: eta, updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(customer(ALICE), 'orders', 'e1'), { lateMinutes: 10, updatedAt: serverTimestamp() }));
  const ref = doc(operator(), 'orders', 'e1');
  const set = (d) => updateDoc(ref, { ...d, updatedAt: serverTimestamp() });
  await assertSucceeds(set({ status: 'accepted', 'statusTimes.accepted': serverTimestamp(), etaAt: eta, estimate: 'About 5:35 PM', stockDeducted: true }));
  await assertSucceeds(set({ etaAt: eta, lateMinutes: 15, estimate: 'About 5:50 PM', delayMessage: 'Running 15 minutes late. Sorry for the wait.' }));
  await assertSucceeds(set({ lateMinutes: 0 }));
  await assertSucceeds(set({ lateMinutes: 240 }));
  await assertFails(set({ lateMinutes: 241 }));
  await assertFails(set({ lateMinutes: -5 }));
  await assertFails(set({ lateMinutes: 7.5 }));
  await assertFails(set({ lateMinutes: '15' }));
  await assertFails(set({ etaAt: 'About 5:35 PM' }));
});

test('delivered and paid are saved in one write, and payment can be corrected later', async () => {
  await submit(customer(ALICE), ALICE, 'd1');
  const ref = doc(operator(), 'orders', 'd1');
  await assertSucceeds(updateDoc(ref, { status: 'delivered', 'statusTimes.delivered': serverTimestamp(), paymentStatus: 'paid', updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(ref, { paymentStatus: 'pending', updatedAt: serverTimestamp() }));
});

test('choices and request fit in the note of an order line', async () => {
  const lines = (note) => ({ items: [{ itemId: 'lok', name: 'Original Lokching', unitPriceSen: 100, qty: 5, note }], subtotalSen: 500, totalSen: 700 });
  const db = customer(ALICE);
  await assertFails(submit(db, ALICE, 'n1', lines('x'.repeat(121))));
  await assertSucceeds(submit(db, ALICE, 'n2', lines(`${'c'.repeat(59)}\n${'r'.repeat(60)}`)));
});
