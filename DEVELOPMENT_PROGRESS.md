# Development progress

Log of what was built in each phase, how it was checked, and what remains.
Only results that were actually observed are recorded.

Last updated: 2026-12-08.

## Phase 0: Proposal review and planning ✅

- Read the UCD proposal in full: §1–§9, Tables 1–2, storyboard Figures 8–27,
  information architecture (Fig. 28), Appendices A–C.
- Mapped requirements to screens, designed the Firestore data model, and
  listed ambiguities (now in `docs/DESIGN_DECISIONS.md` §3).
- Chose a Spark-only architecture (no Cloud Functions or paid services).

## Phase 1: Project foundation ✅

- Flutter 3.50.2 web project, `material_ui` package, Inter font bundled.
- Theme from the storyboard palette (`lib/theme/`).
- Demo mode (Firebase Emulator Suite, project `demo-santai-bites`) and connected mode (`flutterfire configure`).
- Two Firebase app instances: customer (anonymous) and admin (email/password).

## Phase 2: Data model, security rules and business logic ✅

- Models for menu, settings, orders, statuses, payments; money in sen; MYT formatting.
- `firestore.rules`:
  - customers read only their own orders;
  - operators are identified by `operators/{uid}`;
  - order prices, totals, stock, shop status and payment are validated across
    the order and counter writes.
- Order references (SB-xxxx) from a transactional counter; duplicate-submit protection.
- **Checks:** 16 unit tests (`flutter test`) and 17 rules tests
  (`rules_test`). All passed when run on 2026-12-08.

## Phase 3: Customer screens ✅

Home, Menu, Product details, Cart, Checkout, Confirmation, My order (live
tracking), Order history, Help.

## Phase 4: Admin screens ✅

Login, Password recovery, Dashboard, Order management, Order details (accept,
reject, status, cancel, estimate, delay, payment, notes, WhatsApp), Menu
management, Add/Edit item, Business availability, Delivery status, Records
(CSV export), Settings (business details, demo data load/remove, account).

## Phase 5: End-to-end testing and fixes ✅

Automated browser tests (Playwright + Chromium) against the emulators.
Results are recorded in `docs/TESTING_CHECKLIST.md`.

Bugs found and fixed in this phase:

| # | Problem found | Cause | Fix |
|---|---|---|---|
| 1 | In demo mode, a refreshed customer page could lose the guest session and the customer's orders | In release builds the Firebase Auth web SDK restores the saved login (calling Google's real server with the fake demo key) before Dart code can connect it to the emulator | `web/index.html` routes requests carrying `key=demo-api-key` to the local Auth emulator. Real-project requests are untouched. Verified: 0 requests to Google servers, same user ID across 8 reloads |
| 2 | Rendering assertion on several pages: "A borderRadius can only be given on borders with uniform colors" | `NoticeBox` combined a coloured left border with rounded corners | Uniform border + clipped accent bar. Verified: 0 rendering errors at 360/390/768/1280 px |
| 3 | On a brand-new project (no demo data), the first customer order would fail | The order counter document was only created by "Load demo data" | Saving settings now creates `counters/orders` if missing. Verified: first order became SB-1001 |
| 4 | On 360 px phones the active admin tab (e.g. Settings) could be off-screen | Horizontal tab bar did not scroll to the active tab | Tab bar scrolls the active tab into view |
| 5 | Product photo filled the whole width on desktops | No maximum size | Image capped at 560 px wide |

Test-method note: an early version of the duplicate-submission check counted
orders by a fixed customer name. That mixed in orders from earlier runs, so one
result was unreliable (one run reported 2 orders, another a false PASS). The
check now uses a unique name per run; 4 out of 4 later runs created exactly one order.

## Phase 6: Documentation ✅

README, installation (Windows and macOS), Firebase setup, deployment,
troubleshooting, testing checklist, traceability matrix, usability
evaluation materials, known limitations, maintenance, design decisions.

## Phase 7: Assumptions confirmed by the team (11 Dec 2026)

- A1 (IA "Order Cancelation" = confirmation step), A3 ("Drinks" category) and
  A4 (preview switch kept): **kept as built**.
- A2: the status of a newly placed order is now **shown as "New"** (customer and
  admin), matching storyboard Fig. 10 and Fig. 25. The stored value is still
  `submitted`, so existing orders and security rules are unaffected. The
  confirmation-page time row was renamed from "Submitted" to "Order placed".
- Checks after the change (demo mode, Chromium, local emulators):
  - `flutter analyze`: 0 issues;
  - `flutter test`: 17/17, including a new test for the label;
  - a new order shows "New" on the confirmation page, My order (badge and
    timeline) and Admin → Orders, with no "Submitted" status label left.
- The live site (santai-bites.web.app) shows the new label only after it is
  rebuilt and redeployed.

## Connected mode and deployment (11–15 Dec 2026, done by Qil)

- Connected to the real Firebase project `santai-bites` (Spark plan):
  Anonymous + Email/Password sign-in, operator document in `operators/`,
  `firestore.rules` and indexes deployed, demo data loaded with
  "These are demo settings" on.
- Live site: <https://santai-bites.web.app> (redeployed after PR #2, so the
  first status reads "New").
- `lib/firebase_options.dart` and `.firebaserc` committed in PR #3.
- Post-deployment checks on a Samsung Galaxy S24 Ultra: see
  `docs/TESTING_CHECKLIST.md`, section "Post-deployment checks" (reported by Qil).

## Redesign (24–25 Dec 2026, branch `redesign-final`)

- Stage 2: categories, choices, requests, estimated time, new stock rules, security rules and tests.
- Stage 3: new look, fonts, photos and sample data from the client's poster.
- Stage 4: the 9 customer screens. Stage 5: the admin screens.
- Stage 6: faster loading, "The connection is slow" instead of two wrong
  messages, full check and documentation.
- Results and what was **not** tested: `docs/TESTING_CHECKLIST.md`, Part 1.
- Decisions: `docs/DESIGN_DECISIONS.md` §4.
- After stage 6: Edit item no longer overwrites the stock, skipping order steps
  asks first, and no developer text when the Firebase files cannot load.
- **Not deployed yet.** The live site still shows the old design.

## Not done yet / next steps

0. Pull request to `main`, deploy rules and hosting together, reset the demo
   data on the live site, and measure the loading time on a phone.

1. **Phase 4 usability testing** by the instrument team with real end users,
   using `docs/USABILITY_EVALUATION.md`. Report findings only and list problems
   as recommendations (no version 2, per the lecturer).
2. Rows R-01 to R-23 on the live site and on real phones; iOS Safari and Firefox.
3. Optional: real product photos in `assets/images/menu/` (own or licensed).
   Menu, prices and contact details stay **fictional demo data**, because
   Santai Bites has stopped operating.
