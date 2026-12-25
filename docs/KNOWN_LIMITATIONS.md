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
2. **At most 8 lines per order, and 1–20 of each item.** The same item with a
   different choice or request is a separate line. The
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
   submitted orders at once. Accepting is refused when the stock is not enough. The
   rules also refuse new orders asking for more than the current stock. The
   rules check each line alone; the total of the same item on several lines is
   checked by the app and again when the operator accepts. Walk-in sales are not counted.
6. **The admin screens load the newest 300 orders**
   (`AppConfig.adminOrderLimit`). Older orders stay in Firestore. Records says
   so when this limit is reached, and its totals then cover only those orders.
7. **No push / SMS / email notifications.** Customers see live updates while
   the order page is open. Messages to customers and runners go through
   WhatsApp links that a person must send by hand. Nothing is sent automatically.
8. **No separate runner portal.** When a delivery order is ready, a pop-up
   offers "Share on WhatsApp" with the delivery details. A person sends the message.
9. **Six items have a photo; the others show "Photo needed".** "Change photo"
   chooses a photo that is already in the app, or an https image link. Nothing
   is uploaded, because the free plan has no Firebase Storage. A new bundled
   photo needs a rebuild and a deploy.
10. **There is no link from the customer site to the admin site.** Operators
    open `/admin` themselves.
11. **Times are shown in Malaysian time (UTC+8)** regardless of the device's
    time zone. "Open until 11 PM" is read from the opening hours text. The shop does not
    open or close automatically: after closing time Home still says it is open
    until the operator sets Paused or Closed.
12. **Customers cannot cancel orders in the app.** As in the current business
    process, they message the business on WhatsApp, and the operator cancels
    the order with a reason.
13. **Password recovery** sends Firebase's standard reset email. It only works
    in connected mode. In demo mode, the email appears in the emulator log /
    Emulator UI instead of being delivered.

14. **The message to customers on Home is free text** and does not change with
    the business status. Operators update it in Admin → Business.
15. **Real orders cannot be deleted**, also not by operators. Test orders on the
    live site are cancelled or rejected with the reason "Usability test" and stay in Records.
16. **Ingredients are not known.** The item page says "ask Santai Bites", and an
    item without a description shows no description. Nothing was invented.
17. **Old functions are hidden, their data is kept:** internal operator note,
    typed delay message, tagline, About text, display order, "Remove demo
    data" and the "These are demo settings" switch.
18. **A cart saved before the redesign is emptied once**, because its format changed.
19. **An old order note with a line break can be shown as choices** if it happens
    to fit the new format. This rare mistake was accepted.
20. **The first visit on a slow connection is still slow:** about 2.9 MB is
    downloaded once. The logo and "Loading..." show at once. The engine and the
    Firebase files come from Google (`www.gstatic.com`); if a network blocks
    that server, the site cannot start.
21. **The quantity on an open Edit item page does not follow new orders.** Saving
    other changes keeps the stock of the database. But if the operator types a new
    quantity, that number is saved, also when an order was accepted meanwhile.
22. **On a 390 px phone the fifth menu tab** (for example Pasta) is partly
    outside the screen. Swipe the tabs sideways to reach it.

## Testing limitations

- The redesign (December 2026) was tested in headless Chrome on a Windows
  laptop against the **local emulators**, at 390 and 1024 px wide (eight admin pages also at 360 and 768 px).
  It is **not deployed yet**, so nothing of it was tested on the live site, on a
  real phone, in Safari or in Firefox.
- The loading times are from a test server that limits our own files to
  50 KB per second. Files from Google were not limited, so a phone on a slow
  network will be slower.
- The cache headers in `firebase.json` were checked against every built file,
  but the local emulator does not send them. Check them after the deploy.
- `tools/e2e` is for the old design and was not updated.
- WhatsApp buttons were not pressed to the end, and the password email was not received.
- No usability test with real participants has been conducted yet.
  `USABILITY_EVALUATION.md` contains the materials only.
- The old design was tested on the live site and on one Android phone on 11 and
  13 December 2026 (see TESTING_CHECKLIST.md, "before redesign").
