# Known limitations

These are deliberate choices or current constraints of the prototype. They
should be reported honestly in any evaluation.

## Out of scope (proposal Table 1, "Won't Have in This Phase")

| ID | Feature | What the prototype does instead |
|---|---|---|
| FR-15 | Live GPS tracking of the runner | Text statuses ("Out for delivery") plus an estimate and delay message |
| FR-16 | Online payment gateway | Payment method is recorded (cash / DuitNow); the operator marks it **Paid** manually. No money moves through the website |
| FR-17 | Loyalty programme | Not implemented |

## Design constraints

1. **Guest orders belong to one browser.** Customers sign in anonymously. A
   different device, a private window or cleared site data cannot see earlier
   orders. Customers keep the order reference (e.g. SB-1025) and contact the
   business on WhatsApp. This avoids collecting passwords from customers.
2. **At most 8 different items per order, and 1–20 of each item.** The
   security rules check every line's price inside Firestore's
   expression budget. 8 lines is the tested maximum (`rules_test/limits.test.js`).
3. **No server code (no Cloud Functions).** This keeps the project on the free
   Spark plan. All checks run in Firestore security rules:
   - prices and names match the menu;
   - totals add up;
   - the shop is open;
   - the item is available and stock is sufficient;
   - the payment method is allowed.

   Rules cannot send notifications or run scheduled jobs.
4. **No App Check or rate limiting.** A determined person could create many
   guest orders. Operators can reject them. Firebase App Check with reCAPTCHA
   could be added later, but it was not enabled because it needs extra
   console setup.
5. **Stock is deducted when the operator accepts an order, not when the
   customer submits it.** A sold-out item can therefore appear in two
   submitted orders at once. The operator sees the stock when accepting. The
   rules also refuse new orders asking for more than the current stock.
6. **The admin screens load the newest 300 orders**
   (`AppConfig.adminOrderLimit`). Older orders stay in Firestore. Export CSV
   regularly if a full history is needed.
7. **No push / SMS / email notifications.** Customers see live updates while
   the order page is open. Messages to customers and runners go through
   WhatsApp links that a person must send by hand. Nothing is sent automatically.
8. **No separate runner portal.** The operator shares delivery details with
   the runner through WhatsApp from the Delivery screen.
9. **Product photos are placeholders.** Real photos must be added by the team
   to `assets/images/menu/` (see the README there). Until then each item shows
   a drawn category placeholder. External image URLs (https) also work.
10. **The "Customer site | Admin portal" switch** from the storyboard is shown
    for prototype testing. Hide it for a public launch with
    `--dart-define=SHOW_PREVIEW_SWITCH=false`.
11. **Times are shown in Malaysian time (UTC+8)** regardless of the device's
    time zone. Operating hours are display text. The shop does not
    open or close automatically; the operator sets Open / Paused / Closed.
12. **Customers cannot cancel orders in the app.** As in the current business
    process, they message the business on WhatsApp, and the operator cancels
    the order with a reason.
13. **Password recovery** sends Firebase's standard reset email. It only works
    in connected mode. In demo mode, the email appears in the emulator log /
    Emulator UI instead of being delivered.

14. **The home-page announcement is free text** and is not linked to the
    business status. For example, the demo text "We are open today!" stays
    visible while ordering is paused. Operators should update it in Admin →
    Business when the situation changes.

## Testing limitations

- Automated end-to-end checks were run in Chromium (Playwright) against the
  local emulators, at widths 360, 390, 768 and 1280 px. They were **not**
  run on real phones, Safari or Firefox.
- No usability test with real participants has been conducted yet.
  `USABILITY_EVALUATION.md` contains the materials only.
- Connected mode (a real Firebase project) could not be tested from the
  development environment, because no project credentials were used. Follow
  `DEPLOYMENT.md` §3 after your first deployment.
