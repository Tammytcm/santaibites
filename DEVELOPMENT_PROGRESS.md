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

## Not done yet / next steps

1. **Connected mode on a real Firebase project.** Steps are documented, but
   they were not run here, because no project credentials were used. After
   your first deployment, follow `docs/DEPLOYMENT.md` §3.
2. **Real product photos and confirmed business details** (prices, contact
   numbers) from the team.
3. **Phase 4 usability testing** with customers and operators, using
   `docs/USABILITY_EVALUATION.md`, then revise the prototype based on findings.
4. Testing on real phones (Android Chrome, iOS Safari).
