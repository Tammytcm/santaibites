# Functional testing checklist

This file has two parts:

- **Part 1: after the redesign** (December 2026). The current design.
- **Part 2: before the redesign** (8 to 15 December 2026). Kept as history. Its
  screens, texts, items and prices no longer exist, so its results do **not**
  count for the new design.

**Result values:** **PASS** = run and working. **FAIL** = run and not working.
**NOT TESTED** = not run. Never change it to PASS without running the test.

# Part 1: after the redesign

**Environment:** 25 December 2026, branch `redesign-final`, demo mode (Firebase
emulators for Auth, Firestore and Hosting), Google Chrome (headless) on a
Windows laptop, tested by Claude Code. Customer pages 390 px wide, admin pages
1024 px wide. **Live site and real phones: NOT TESTED**, because the redesign is
not deployed yet. Fill in the last column after the deploy.

| ID | Requirement | Test steps | Expected result | Result (demo mode) | Result (live site, phone) |
|---|---|---|---|---|---|
| R-01 | all | `flutter analyze` and `flutter test` | No issues; all tests pass | **PASS** (0 issues with `dart analyze`; 96 of 96) | — |
| R-02 | NF-06, NF-07 | `rules_test` (security rules) | All pass; 8 lines accepted, 9 refused | **PASS** (22 of 22) | — |
| R-03 | FR-01 to FR-14 | **Delivery order, full path:** Loaded Fries with "Sauce on the side" and a request → Accept → Start preparing → Mark as ready → runner pop-up → Out for delivery → Mark as delivered → Records | Every status saved; stock 7 → 6; time "About …"; pop-up says "Collect RM7 cash"; payment Paid; in Records; customer page changes without reload | **PASS** (SB-1030, RM7) | |
| R-04 | FR-01 to FR-14 | **Pick up order, full path:** Berry Soda with "Less ice" and a request → Accept → Start preparing → Mark as ready → Mark as collected → Records | No delivery fee; no runner pop-up; stock 11 → 10; payment Paid; in Records; customer page changes without reload | **PASS** (SB-1031, RM3) | |
| R-05 | FR-12 | Look at a new order with a choice and a request in Admin → Orders | Choice in capitals on yellow, request in quotation marks | **PASS** (SB-1032) | |
| R-06 | FR-08, FR-13 | Order details → "+15 min" | Customer sees the new time and "Running 15 minutes late. Sorry for the wait." | **PASS** | |
| R-07 | FR-09 | Add an item in a new category "Pasta" | New tab on the customer menu | **PASS** | |
| R-08 | FR-09 | Add a choice to an item | Choice on the customer item page | **PASS** | |
| R-09 | FR-10 | Mark sold out, then Mark available with a new quantity | Sold out, then "Available, 20 left" | **PASS** | |
| R-10 | FR-13 | Reject one order and cancel one order, first without a reason | "Please give a short reason."; the customer sees the reason | **PASS** | |
| R-11 | FR-13 | Cancel an order that is already Preparing | Stock does not come back | **PASS** (stock 9 → 7, stays 7; 24 December, stage 3 build) | |
| R-12 | NF-04 | Open all 9 customer pages and 16 admin pages at 390 and 1024 px (debug build) | No layout errors, no cut text | **PASS** (0 layout errors; the check itself was proved with a 130 px screen). The fifth menu tab must be swiped on a phone, see KNOWN_LIMITATIONS 22 | |
| R-13 | NF-07 | Sign in at `/admin` with an account that is not an operator | Refused with "This account cannot open the admin site…", and the message stays | **PASS** | |
| R-14 | NF-05 | Block the database, open Home, Cart and Admin → Orders; unblock; press Try again | "The connection is slow" + Try again; then the page works; cart kept; operator still signed in | **PASS** | |
| R-15 | NF-05 | Block `main.dart.js` (customer) or the admin code file | Slow message + Try again, no white screen | **PASS** | |
| R-16 | NF-03 | First visit with our files limited to 50 KB per second | Logo at once; first screen much faster than before | **PASS** (see "Loading time") | |
| R-17 | NF-06 | Reject a test order with the reason "Usability test" | Rejected; order stays | **PASS** (SB-1032) | |
| R-18 | — | `Cache-Control` rules in `firebase.json` against every file in `build/web` | Pages and code `no-cache`; photos and text fonts 30 days; never both | **PASS** for the rules. The real headers: **NOT TESTED** (needs the live site) | |
| R-19 | FR-03, FR-10 | Set Paused, try to order, set Open | "Too busy right now"; Checkout and Place order cannot be pressed; then they work again | **PASS** | |
| R-20 | FR-14 | Records → "Download this list" and open the file | Correct file for the chosen days | **PASS** (12 orders of today; the content was read by a script, not opened in Excel) | |
| R-21 | FR-09, FR-10 | Open Edit item, accept an order for that item in another tab, then press Save without changing the quantity | The lower stock stays | **PASS** (stock 10 → 9, still 9 after Save) | |
| R-22 | FR-13 | Order details: tap Collected on an Accepted order; "No, go back"; tap Preparing; tap Collected, "Yes, skip" | "Skip to Collected?" asks first; No changes nothing; the normal next step does not ask | **PASS** (SB-1033) | |
| R-23 | NF-05 | Block each Firebase file from Google in turn (app, auth, firestore), then allow it and press Try again | "The connection is slow" + Try again, no developer text; then Home opens | **PASS** (all three) | |

## Loading time

Release build, empty cache, headless Chrome. Files from our own site limited to
50 KB per second (about the speed measured from Firebase Hosting). Files from
Google were **not** limited, so a slow phone network will take longer.

| | Before | After |
|---|---|---|
| Something on the screen | 61.8 s (white until then) | 0.1 to 0.3 s (logo and "Loading...") |
| First screen of the app | 61.8 s | 21.4 to 21.5 s |
| All photos and files | 71.9 s | 24.0 s |
| Downloaded, total | 3,601 KB | 2,908 KB |
| Downloaded from our own site | 3,342 KB | 1,032 KB |
| First screen without a limit | 1.3 to 2.0 s | 1.2 to 3.5 s |

| File | Before (KB) | After (KB) |
|---|---|---|
| App code `main.dart.js` (compressed) | 839 | 776 |
| Logo | 176.4 | 21.4 |
| Category photos, three together | 226.3 | 51.7 |
| Potato Spring and Loaded Fries photos | 76.5 | 48.8 |
| Four mojito photos | 55.9 | 33.6 |
| Icon-192 | 80.5 | 19.6 |
| Icon-512 | 518.2 | 87.3 |

## Not tested after the redesign

| What | Why | How to test |
|---|---|---|
| Live site, mobile data, real loading time | Not deployed yet | DEPLOYMENT.md §3 |
| Real phones, Safari (iOS), Firefox | Only headless Chrome was used | Repeat Part 1 and fill in the last column |
| Sending a WhatsApp message | Nothing may be sent during tests | Tap on a phone; you press Send yourself |
| Password reset email | The emulator does not deliver email | Live site: Forgot password |
| Screen reader | None was used | TalkBack / VoiceOver |
| Usability with real users | Not done yet | USABILITY_EVALUATION.md |

# Part 2: before the redesign (history)

**Environment for the recorded results:**

- Date: 2026-12-08.
- Mode: demo mode, with Firebase Emulator Suite (Auth + Firestore + Hosting).
- Build: release web build, `--no-web-resources-cdn`.
- Browser: Chromium (headless), driven by Playwright scripts in `tools/e2e/`.
  T-01 used a debug build, because layout errors are only reported in debug mode.

A result applies only to the environment above. Do not fill in the empty
columns any more; use Part 1.

**Environment for the connected-mode column** (added 15 Dec 2026, reported by Qil):
real Firebase project `santai-bites` (Spark plan), run with `flutter run -d chrome`
on a Windows laptop (Chrome), 11 Dec 2026. Real-phone results are in the
"Post-deployment checks" section below.

| ID | Requirement | Test steps | Expected result | Result (emulator, Chromium) | Result (connected mode) | Result (real phone) |
|---|---|---|---|---|---|---|
| T-01 | NF-04 | Open 20 customer and admin screens at widths 360, 390, 768, 1280 px (debug build) | No layout overflow or rendering exceptions | **PASS**: 0 messages (after fixing NoticeBox, see DEVELOPMENT_PROGRESS) | | |
| T-02 | NF-07 | Signed out, open `/admin` | Redirected to `/admin/login` | **PASS** | | |
| T-03 | FR-11 | Sign in with an active operator | Dashboard opens with business status and order counts | **PASS** | **PASS** (11 Dec, `admin@santaibites.demo`) | |
| T-04 | — | Settings → Load / reset demo data | Demo menu (7 items), settings and 4 sample orders appear, labelled demo | **PASS** | **PASS** (11 Dec; "These are demo settings" switched on first, PROTOTYPE label shown) | |
| T-05 | FR-01, FR-02 | Customer opens Menu; opens the sold-out Strawberry Mojito | Items with prices; sold-out item shows "Sold out" and has **no** Add to cart button | **PASS** | | |
| T-06 | FR-05 | Product page: increase quantity to 2, add to cart | Cart shows 2 × item; correct line total | **PASS** (2 × Loaded Curly Fries = RM 12.00 saved) | | |
| T-07 | NF-06 | Add item, refresh the cart page | Cart still contains the item | **PASS** | | |
| T-08 | FR-05 | Checkout: press Place order with empty fields; enter an invalid phone | Field errors ("Please enter your name.", "Enter a Malaysian mobile number…"); nothing sent | **PASS** | | |
| T-09 | FR-04, FR-05, FR-06 | Delivery order, cash on delivery: 2 × Spicy Chicken + 1 × Original Lokching | Confirmation with SB-reference, "Submitted" (label renamed to "New" on 11 Dec 2026, see A2); total RM 5.00 + 1.00 + 2.00 fee = RM 8.00; cart emptied | **PASS** (SB-1025, RM 8.00) | | |
| T-10 | FR-04 | Choose Self-pickup at checkout | No delivery fee; "Cash on pickup" offered; "Cash on delivery" hidden | **PASS** | | |
| T-11 | — | Brand-new database without the order counter: customer checks out; operator then saves Settings; customer retries | First: "The ordering system is not set up yet…". After saving settings, order succeeds as SB-1001 | **PASS** | | |
| T-12 | NF-06 | Triple-click Place order rapidly | Exactly one order created | **PASS** (3 of 3 runs) | | |
| T-13 | FR-06, FR-07, FR-11, FR-12 | Customer keeps order page open; operator opens the order and presses Accept | Customer page changes to "Accepted" **without reload**; operator sees name, phone, address, items | **PASS** | | |
| T-14 | FR-08, FR-13 | Operator sets estimate "10–15 min" and a delay message | Both appear on the customer page live | **PASS** | | |
| T-15 | FR-14 | Operator marks the order Paid | Customer payment status shows "Paid" | **PASS** | | |
| T-16 | FR-13 | Accepted delivery order → Preparing → Ready for delivery → Out for delivery → Delivered | Each status saved; Delivery screen lists it while out for delivery; customer timeline shows Delivered | **PASS** | | |
| T-17 | FR-03, FR-10 | Operator sets Paused; customer opens cart and also goes straight to `/checkout` | Home shows "Ordering paused"; checkout button disabled with message; direct checkout cannot create an order. Re-open works | **PASS** | | |
| T-18 | FR-13 | Cancel an accepted order: first without a reason, then with a reason | Without reason: blocked ("Please give a short reason."). With reason: Cancelled; stock restored | **PASS** (stock 10 → 12) | | |
| T-19 | FR-02 | Accept an order with stock-tracked items; reject another | Stock unchanged at submit; deducted on accept (12 → 10); rejected order deducts nothing; customer sees "Rejected" + reason | **PASS** | | |
| T-20 | FR-14 | Records → Export CSV | CSV downloads with header row, references, totals in RM, statuses and reasons | **PASS** | | |
| T-21 | NF-06, NF-07 | Refresh the order page in the same browser; open the same order URL in a **different** browser | Same browser: order still shown. Other browser: "Order not available on this device"; no customer details shown | **PASS** | | |
| T-22 | FR-09, FR-10 | Add item (RM 1.80, stock 5); customer orders it; operator changes price to RM 2.20; "Mark sold out" | Item appears on menu; order keeps RM 1.80 (snapshot); new price saved; item shows sold out | **PASS** | | |
| T-23 | NF-07, NF-06 | `cd rules_test && npm test`: security rules suite | All tests pass (incl. other customers cannot read orders, wrong prices rejected, 9+ lines rejected) | **PASS** (17/17) | | |
| T-24 | — | `flutter analyze` and `flutter test` | No analyzer issues; all unit tests pass | **PASS** (0 issues; 16/16) | | |

## Post-deployment checks (live site, before the redesign)

Live site: <https://santai-bites.web.app> (Firebase Hosting, project `santai-bites`).
Checks from [DEPLOYMENT.md](DEPLOYMENT.md) §3. Results **reported by Qil**.

- **Phone:** Samsung Galaxy S24 Ultra (Android).
- **Browser:** 11 Dec 2026: Chrome (as recalled by Qil). 13 Dec 2026: Brave (seen in screenshot).
- **Operator side:** Windows laptop, Chrome, `/admin`.

| ID | Date | Test steps | Expected result | Result |
|---|---|---|---|---|
| D-01 | 11 Dec | Open the live URL on the phone | Home page loads with "PROTOTYPE · DEMO MENU & PRICES" label | **PASS** |
| D-02 | 11 Dec | Go to Menu, then refresh the browser | Menu page loads again, no 404 | **PASS** |
| D-03 | 11 Dec | Place an order on the phone (made-up name and phone number) | Confirmation with SB-reference | **PASS** |
| D-04 | 11 Dec | Operator accepts that order in `/admin` on the laptop | Phone order page changes to "Accepted" without reload | **PASS** |
| D-05 | 11 Dec | Operator cancels the order with reason "Deployment test" | Order shows Cancelled; stays in Records | **PASS** (stock change not checked) |
| D-06 | 11 Dec | Phone: My order → All orders | Order history list loads (Firestore index ready) | **PASS** |
| D-07 | 13 Dec | After redeploying PR #2: place order SB-1026 on the phone | Confirmation badge shows "New" (not "Submitted") | **PASS** |

The T-01 to T-24 "real phone" column is still empty: those exact steps were
not repeated on the phone.

## Not yet tested (list before the redesign)

| Feature | Why not tested | How to test |
|---|---|---|
| Password-recovery email | Emulator does not deliver email | Connected mode: Admin → Forgot password → check inbox |
| WhatsApp buttons (customer enquiry, runner message) | No WhatsApp in the test browser | Tap on a phone; WhatsApp opens with the prepared message, nothing is sent until you press Send |
| Connected mode, Firebase Hosting URL | **Partly tested** (15 Dec update): see "Post-deployment checks" above and T-03/T-04 | Repeat other T-xx rows in the connected-mode column |
| Safari (iOS), Firefox, real phones | Android phone **partly tested** (Samsung S24 Ultra, Chrome/Brave, see above). Safari (iOS) and Firefox still not tested | Fill the "real phone" column above |
| Screen-reader use | Semantic labels were present to Playwright, but no screen reader was used | TalkBack / VoiceOver walkthrough |

## Re-running the automated browser tests

See `tools/e2e/README.md`. The scripts change data in the **local emulator
only**. Never point them at a real project.
