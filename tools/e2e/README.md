# Automated browser tests (optional)

> **These scripts are for the old design (before the redesign of December 2026).**
> They look for old texts and old demo items, so they do not pass on the new site.

These Playwright scripts produced the "before redesign" results (T-01 to T-22)
in `docs/TESTING_CHECKLIST.md`. They were not run on the new design.
They work **only against the local emulators** in demo mode. They create,
change and delete data, so never point them at a real project.

## Run

From the project folder (Terminal 1):

```bash
flutter build web --dart-define=USE_EMULATOR=true
```

```bash
firebase emulators:start --project demo-santai-bites
```

Terminal 2:

```bash
node tools/create_demo_operator.mjs
```

```bash
cd tools/e2e
```

```bash
npm install
```

```bash
npx playwright install chromium
```

```bash
npm run setup
```

```bash
npm test
```

Start from a **freshly started** emulator. `rules_test` (`npm test` in
`rules_test/`) clears the same emulator project, including the operator
record. If you ran it, restart the emulators and run `create_demo_operator.mjs`
again.

## What each script checks

| Script | Checks (checklist IDs) |
|---|---|
| `flow.js` | Cart survives refresh, pickup payment options, ordering, live accept / estimate / delay / paid, refresh, privacy (T-07, T-10, T-13–T-15, T-21) |
| `flow2.js` | Stock deduct/restore, cancel/reject reasons, sold out, paused shop, CSV (T-17–T-20, T-05, T-06) |
| `flow3.js` | Add/edit menu item, price snapshot, status progression, delivery screen, mark sold out (T-16, T-22) |
| `dup.js` | Triple-click creates one order (T-12) |
| `firstrun.js` | New database without order counter (T-11). It deletes and recreates `counters/orders` |
| `responsive.js` | Layout errors at 360/390/768/1280 px. Needs a **debug** server: `flutter run -d web-server --web-port 5050 --dart-define=USE_EMULATOR=true`, then `BASE=http://127.0.0.1:5050 node responsive.js` (T-01). `SHOTS=1` also saves screenshots |

Screenshots and the exported CSV go to `tools/e2e/out/`, which git ignores.
Each script prints one `PASS` / `FAIL` line per check.

Note: Flutter draws to a canvas, so the scripts find buttons through
Flutter's accessibility (semantics) tree.
