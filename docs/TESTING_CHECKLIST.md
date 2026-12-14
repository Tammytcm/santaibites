# Functional testing checklist

**Environment for the recorded results:**

- Date: 2026-12-08.
- Mode: demo mode, with Firebase Emulator Suite (Auth + Firestore + Hosting).
- Build: release web build, `--no-web-resources-cdn`.
- Browser: Chromium (headless), driven by Playwright scripts in `tools/e2e/`.
  T-01 used a debug build, because layout errors are only reported in debug mode.

**Result values:**

- **PASS**: observed working.
- **FAIL**: observed not working.
- **NOT TESTED**: not run yet. Do not change it to PASS without running the test.

A result applies only to the environment above. Repeat the checklist in
connected mode after deployment, and on real phones. Use the empty columns.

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

## Post-deployment checks (live site)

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

## Not yet tested (honest list)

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
