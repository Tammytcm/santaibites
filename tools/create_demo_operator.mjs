// Creates an operator account in the LOCAL Firebase Emulator only (demo mode).
//
// Usage (while `firebase emulators:start` is running, from the project folder):
//   node tools/create_demo_operator.mjs
//   node tools/create_demo_operator.mjs you@example.com YourOwnPassw0rd
//
// It talks only to localhost emulator ports, so it can never change your
// real Firebase project. For the real project, create operators in the
// Firebase Console instead (docs/FIREBASE_SETUP.md, Step 3.7).

const PROJECT = 'demo-santai-bites';
const AUTH = 'http://127.0.0.1:9099';
const FIRESTORE = 'http://127.0.0.1:8080';

const email = process.argv[2] ?? 'operator@santaibites.demo';
const password = process.argv[3] ?? 'demo-only-123';

async function main() {
  // 1. Create (or sign in) the Auth user in the emulator.
  let res = await fetch(`${AUTH}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo`, {
    method: 'POST', headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
  });
  let body = await res.json();
  if (!res.ok && body?.error?.message === 'EMAIL_EXISTS') {
    res = await fetch(`${AUTH}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=demo`, {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ email, password, returnSecureToken: true }),
    });
    body = await res.json();
  }
  if (!res.ok) throw new Error(`Auth emulator error: ${JSON.stringify(body)}`);
  const uid = body.localId;

  // 2. Create /operators/{uid} (the emulator accepts "Bearer owner" as an admin).
  const doc = {
    fields: {
      active: { booleanValue: true },
      email: { stringValue: email },
      displayName: { stringValue: 'Demo Operator' },
      role: { stringValue: 'owner' },
    },
  };
  res = await fetch(`${FIRESTORE}/v1/projects/${PROJECT}/databases/(default)/documents/operators/${uid}`, {
    method: 'PATCH', headers: { 'content-type': 'application/json', Authorization: 'Bearer owner' },
    body: JSON.stringify(doc),
  });
  if (!res.ok) throw new Error(`Firestore emulator error: ${await res.text()}`);

  console.log('Demo operator ready (EMULATOR ONLY):');
  console.log(`  email:    ${email}`);
  console.log(`  password: ${password}`);
  console.log(`  uid:      ${uid}`);
  console.log('Sign in at http://localhost:<port>/admin/login, then Settings > "Load / reset demo data".');
}

main().catch((e) => {
  console.error('Could not create the demo operator. Is the emulator running? (firebase emulators:start)');
  console.error(e.message);
  process.exit(1);
});
