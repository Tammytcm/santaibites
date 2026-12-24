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
  - `ShopData`: live settings and menu;
  - `CustomerSession` / `OperatorSession`;
  - `AdminData`: live order and menu streams, started only after an operator signs in.
- **Routing:** `go_router` with clean URLs (`/menu/:id`, `/order/:id`,
  `/admin/orders/:id`). Admin routes redirect to `/admin/login` unless an
  active operator is signed in.
- **No Cloud Functions.** All trusted validation runs in `firestore.rules`.
  This keeps the project on the free Spark plan (an explicit requirement: no
  billable resources).

## 2. Firestore data model

| Path | Main fields |
|---|---|
| `settings/business` | `status` (open/paused/closed), `operatingHours`, `prepTime`, `deliveryEnabled`, `deliveryFeeSen`, `serviceAreas`, `pickupEnabled`, `pickupLocation`, payment flags, `whatsappNumber`, `announcement`, `isDemo` |
| `menu_items/{id}` | `name`, `category` (lokching/potato/drinks), `priceSen`, `description`, `stock` (null = not tracked), `available`, `visible`, `featured`, `sortOrder`, `imageAsset` / `imageUrl`, `isDemo` |
| `orders/{id}` | `ref` (SB-1025), `refNumber`, `customerUid`, `customerName`, `customerPhone`, `fulfilment`, `address`, `pickupLocation`, `items[]` (snapshot: `itemId`, `name`, `unitPriceSen`, `qty`, `note`), `subtotalSen`, `deliveryFeeSen`, `totalSen`, `orderNote`, `paymentMethod`, `paymentStatus`, `status`, `statusTimes{}`, `statusReason`, `estimate`, `delayMessage`, `operatorNote`, `stockDeducted`, `createdAt`, `updatedAt`, `isDemo` |
| `counters/orders` | `next` (next reference number), `lastOrderId` |
| `operators/{uid}` | `active`, `displayName`; created in the Console only |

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
  might go straight from accepted to out for delivery.

### Stock lifecycle

| Event | Stock |
|---|---|
| Customer submits | unchanged. The rules still refuse quantities above current stock |
| Operator accepts | deducted (same transaction as the status change) |
| Accepted order cancelled | restored |
| Order rejected | unchanged (never deducted) |
| Item stock = 0 | shown as Sold out; cannot be ordered |

## 3. Assumptions and interpretations of the proposal

These are places where the proposal is ambiguous, and how the prototype
handles each. Please confirm or correct them with the team and client.

| # | Proposal text / figure | Interpretation in the prototype |
|---|---|---|
| A1 | Information architecture (Fig. 28) lists "Order Cancelation" on the customer side | Treated as the **order confirmation / status** step. Customers cannot cancel in the app; they message the business on WhatsApp (the current process), and the operator cancels with a reason. The box lists order reference, recorded items, customer, delivery and payment details and "Order Confirmation Status", i.e. confirmation content. *Confirmed by the team on 11 Dec 2026.* |
| A2 | Storyboard uses the status "New" (Fig. 10, Fig. 25) | Stored as `submitted`; **shown as "New"** on both the customer and admin side, matching the storyboard. *Confirmed by the team on 11 Dec 2026.* |
| A3 | §1 names categories "Lokching, Potato and Mojiito" | Category IDs `lokching`, `potato`, `drinks`; drinks shown as **Drinks** (mojitos are items in it). "Mojiito" is treated as a typo; the storyboard itself uses "Drinks" (Fig. 19 tagline, Fig. 20 tabs). *Confirmed by the team on 11 Dec 2026.* |
| A4 | Storyboard shows a "Customer site / Admin portal" switch | Removed in the redesign (24 Dec 2026). Operators open `/admin`. *(Before the redesign it was kept for prototype testing.)* |
| A5 | Payment: no gateway (FR-16 Won't Have) | Cash on delivery, cash on pickup, DuitNow / bank transfer (details sent by WhatsApp). Operator records Paid / Pending |
| A6 | No customer accounts mentioned; NF-03 asks for minimal steps | Guest ordering through anonymous sign-in; orders tied to the browser |
| A7 | Runner role appears in the workflow but no runner interface is specified | No runner portal; the operator shares a prepared WhatsApp message with the runner (sent by a person, never automatically) |
| A8 | Real prices, photos, phone numbers are not given in the proposal | Demo menu, prices and contacts are **fictional** and labelled "demo" |

## 4. Accessibility and usability measures

- Status, availability and errors always use **icon + text**, never colour alone.
- Minimum touch target 44 × 44 px; form labels above fields; errors next to the field.
- Semantic labels on icon buttons (e.g. "Increase quantity of Spicy Chicken Skewers").
- Plain-language messages for every Firebase error (`lib/utils/firebase_errors.dart`).
- The fonts (Berkshire Swash and Fredoka) are bundled, so text renders the same on all devices without extra downloads.
