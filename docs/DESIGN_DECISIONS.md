# Design decisions, data model and assumptions

## 1. Architecture

```
Browser (Flutter Web)
 ├── Customer site ── Firebase app "[DEFAULT]" ── Anonymous Auth ─┐
 └── Admin portal ─── Firebase app "admin" ────── Email/Password ─┤
                                                                   ▼
                                       Cloud Firestore (+ security rules)
                                       Firebase Hosting (static files)
```

- **Two Firebase app instances.** The customer login (anonymous) and the
  operator login (email/password) are kept separately. One browser can show
  both sides during a demonstration without one signing the other out.
- **State management:** `provider` + `ChangeNotifier`:
  - `CartController`: cart saved in the browser with `shared_preferences`;
  - `ShopData`: live settings and menu. `ShopData` and `AdminData` know the
    difference between "the server says it is empty" and "no answer yet"
    (`lib/state/live_value.dart`), so a slow connection is never shown as
    "not set up" or "no orders";
  - `CustomerSession` / `OperatorSession`;
  - `AdminData`: live order and menu streams, started only after an operator signs in.
- **Routing:** `go_router` with clean URLs (`/menu/:id`, `/order/:id`,
  `/admin/orders/:id`). Admin routes redirect to `/admin/login` unless an
  active operator is signed in. When the database is slow the operator stays
  signed in on the same page and sees "The connection is slow" + Try again.
- **Admin code is loaded only at `/admin`** (Dart deferred import, `lib/routing/admin_area.dart`).
- **Loading:** `web/index.html` shows the logo and "Loading..." until the first
  Flutter frame. The engine comes from Google. Photos and fonts are kept 30 days by
  the browser; code files are always checked (see DEPLOYMENT.md §4).
- **No Cloud Functions.** All trusted validation runs in `firestore.rules`.
  This keeps the project on the free Spark plan (an explicit requirement: no
  billable resources).

## 2. Firestore data model

| Path | Main fields |
|---|---|
| `settings/business` | `status` (open/paused/closed), `operatingHours`, `prepTime`, `deliveryEnabled`, `deliveryFeeSen`, `serviceAreas`, `pickupEnabled`, `pickupLocation`, payment flags, `whatsappNumber`, `announcement`, `isDemo` |
| `menu_items/{id}` | `name`, `category` (`lokching`, `potato`, `drinks`, or the name of a new category), `priceSen`, `description`, `stock` (null = not tracked), `available`, `visible`, `featured`, `sortOrder`, `imageAsset` / `imageUrl`, `choices[]` (0–6, each 1–20 letters), `ingredients` (0–300), `isDemo` |
| `orders/{id}` | `ref` (SB-1025), `refNumber`, `customerUid`, `customerName`, `customerPhone`, `fulfilment`, `address`, `pickupLocation`, `items[]` (snapshot: `itemId`, `name`, `unitPriceSen`, `qty`, `note`), `subtotalSen`, `deliveryFeeSen`, `totalSen`, `orderNote`, `paymentMethod`, `paymentStatus`, `status`, `statusTimes{}`, `statusReason`, `estimate`, `etaAt` (optional time), `lateMinutes` (optional, 0–240), `delayMessage`, `operatorNote`, `stockDeducted`, `createdAt`, `updatedAt`, `isDemo` |
| `counters/orders` | `next` (next reference number), `lastOrderId` |
| `operators/{uid}` | `active`, `displayName`; created in the Console only |

### Choices and requests on an order line

The rules allow exactly five fields on an order line and are close to
Firestore's limit for 8 lines. So no field was added: choices and request share
the existing `note` (at most 120 letters).

- With choices: `No cheese, Less spicy` + line break + request (at most 60 letters).
  The line break is always there when there is a choice.
- Without choices: only the request on one line. Old notes stay readable.
- `lib/models/line_note.dart` is the only place that reads and writes this format.
- The same item with a different note is a separate cart line. Stock and the
  limit of 20 are counted over all lines of the item.

### Estimated time

On accept, `etaAt` = now + the longest preparation time, rounded up to 5 minutes.
"+10", "+15" and "+30 min" move `etaAt` and add to `lateMinutes`. `estimate`
and `delayMessage` are written from them, and the customer sees both at once.

### How an order is validated without a server

A checkout is one transaction with two writes, and **both** must pass the rules:

1. **Create `orders/{id}`.** The rules check:
   - the owner is the signed-in user;
   - the field list;
   - every line's name and price equal the current menu item;
   - quantity is 1–20 and there are at most 8 lines;
   - subtotal, fee and total add up;
   - timestamps are server times;
   - the reference matches the counter.
2. **Update `counters/orders`.** Using `getAfter()` on the new order, the
   rules check:
   - the shop is open;
   - the customer fields are valid (Malaysian mobile, address for delivery);
   - the fulfilment type is enabled;
   - the payment method fits it;
   - every item is available and has enough stock.

The checks are split this way because Firestore allows a limited number of
rule expressions per document. Splitting them keeps both documents under the
limit (tested in `rules_test/limits.test.js`).

### Order status model

- Delivery: `submitted → accepted → preparing → ready_for_delivery → out_for_delivery → delivered`
- Pickup: `submitted → accepted → preparing → ready_for_pickup → collected`
- `rejected` is allowed only from `submitted`. `cancelled` is allowed from any
  non-final status. Both need a reason of at least 3 characters.
- Status can only move forward. Skipping steps is allowed: a small stall
  might go straight from accepted to out for delivery. The app asks first
  ("Skip to Delivered?"), because there is no way back.
- Delivered or Collected also sets the payment to Paid in the same write. The
  operator can correct it afterwards.

### Stock lifecycle

| Event | Stock |
|---|---|
| Customer submits | unchanged. The rules still refuse quantities above current stock |
| Operator accepts | deducted (same transaction as the status change) |
| Order cancelled while **Accepted** | given back |
| Order cancelled from **Preparing** onwards | not given back (the food is already being made) |
| Operator presses "Mark sold out" | set to 0, if stock is counted |
| Operator saves Edit item | unchanged, unless the quantity was changed or the page was opened with "Mark available" |
| Order rejected | unchanged (never deducted) |
| Item stock = 0 | shown as Sold out; cannot be ordered |

## 3. Assumptions and interpretations of the proposal

These are places where the proposal is ambiguous, and how the prototype
handles each. Please confirm or correct them with the team and client.

| # | Proposal text / figure | Interpretation in the prototype |
|---|---|---|
| A1 | Information architecture (Fig. 28) lists "Order Cancelation" on the customer side | Treated as the **order confirmation / status** step. Customers cannot cancel in the app; they message the business on WhatsApp (the current process), and the operator cancels with a reason. The box lists order reference, recorded items, customer, delivery and payment details and "Order Confirmation Status", i.e. confirmation content. *Confirmed by the team on 11 Dec 2026.* |
| A2 | Storyboard uses the status "New" (Fig. 10, Fig. 25) | Stored as `submitted`; **shown as "New"** on both the customer and admin side, matching the storyboard. *Confirmed by the team on 11 Dec 2026.* |
| A3 | §1 names categories "Lokching, Potato and Mojiito" | Category IDs `lokching`, `potato`, `drinks`; `drinks` is shown as **Mojito** since the redesign (24 Dec 2026). Operators can add categories such as Pasta. *(Before the redesign it was shown as "Drinks", confirmed on 11 Dec 2026.)* |
| A4 | Storyboard shows a "Customer site / Admin portal" switch | Removed in the redesign (24 Dec 2026). Operators open `/admin`. *(Before the redesign it was kept for prototype testing.)* |
| A5 | Payment: no gateway (FR-16 Won't Have) | Customers see "Cash" and "DuitNow QR" (the QR is sent by WhatsApp). Saved as cash on delivery, cash on pickup or DuitNow. Delivered / Collected marks it Paid; the operator can correct this |
| A6 | No customer accounts mentioned; NF-03 asks for minimal steps | Guest ordering through anonymous sign-in; orders tied to the browser |
| A7 | Runner role appears in the workflow but no runner interface is specified | No runner portal; the operator shares a prepared WhatsApp message with the runner (sent by a person, never automatically) |
| A8 | Real prices, photos, phone numbers are not given in the proposal | Since the redesign, item names and prices come from the client's poster. Stock, choices, best sellers, contacts and orders are **sample values**, and every page says "Prototype. Demo menu and prices." |

## 4. Redesign decisions (24 December 2026)

Decided by the project owner after the first review of the new design.

| # | Decision |
|---|---|
| R1 | **Change photo** opens the photos in the app and an image link. Nothing is uploaded (no Firebase Storage) |
| R2 | **Real orders cannot be deleted.** The usability evaluation uses the live site; each customer participant gets a new private window, and the team ends each test order with the reason "Usability test" (USABILITY_EVALUATION.md §1) |
| R3 | **Hidden, old data kept:** internal operator note, typed delay message, tagline, About text, display order, "Remove demo data", "These are demo settings". Saving Settings keeps `isDemo` as it is, so the reset still restores the sample settings |
| R4 | **Total delay** is the number `lateMinutes` (0–240), not read from the delay text. Only operators can write it, and the rules check it |
| R5 | **No description → no line.** No text is invented |
| R6 | "Mark sold out" sets a counted stock to 0. An item whose stock is not counted becomes available with "Mark available" and Save |
| R7 | Demo orders are always placed "today", and accepted ones are marked `stockDeducted` |
| R8 | "Open until 11 PM" is read from the opening hours text; if that is not possible, only "We are open". The status never changes by itself |
| R9 | "Today" in Dashboard, Orders and Records is the day the order was **placed** (Malaysian time), so the numbers agree |
| R10 | Reject and Cancel always need a reason, although the pictures do not show it |
| R11 | There is no Delivery page and no switch between customer and admin site. `/admin/delivery` opens Orders |
| R12 | Money is shown as `RM2.50` and `RM2` (before: `RM 2.50`) |

## 5. Accessibility and usability measures

- Status, availability and errors always use **icon + text**, never colour alone.
- Minimum touch target 44 × 44 px; form labels above fields; errors next to the field.
- Semantic labels on icon buttons (e.g. "Add one Potato Spring", "Accept, SB-1025").
- Plain-language messages for every Firebase error (`lib/utils/firebase_errors.dart`).
- The fonts (Berkshire Swash and Fredoka) are bundled, so text renders the same on all devices without extra downloads.
