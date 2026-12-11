# Requirements traceability matrix

Source of requirements: *UCD Proposal*, §6.1 Table 1 (functional) and §6.2
Table 2 (non-functional). Testing IDs refer to [TESTING_CHECKLIST.md](TESTING_CHECKLIST.md)
(`T-xx`), to `rules_test/` (rules tests) and to `test/business_logic_test.dart` (unit tests).

**Status legend**

- **Implemented & tested**: built, and verified by the listed test with an observed result.
- **Implemented, partly tested**: built; some parts not yet verified (stated in the description).
- **Not implemented (out of scope)**: the proposal marks it *Won't Have in This Phase*.

No requirement is marked as validated **with users**. That requires the
Phase 4 usability test ([USABILITY_EVALUATION.md](USABILITY_EVALUATION.md)).

## Functional requirements

| Requirement ID | Requirement | Implemented Screen | Implementation Description | Testing Method | Implementation Status |
|---|---|---|---|---|---|
| FR-01 | Customers can view the current menu, product information and prices before ordering (Must) | Home ("Popular right now"), Menu, Product details | Live menu from `menu_items`; category filter (Lokching / Potato / Drinks); prices stored as integer sen and shown as "RM x.xx"; description, photo or placeholder | E2E T-05, T-06; unit tests (Money.format) | Implemented & tested |
| FR-02 | Show whether menu items are currently available (Must) | Menu, Product details, Cart | "Available" / "Sold out" badges with icon + text (not colour only). Sold-out items cannot be added; cart flags lines that sell out; rules refuse unavailable or over-stock orders | E2E T-05, T-19; rules tests | Implemented & tested |
| FR-03 | Indicate whether Santai Bites is open and accepting orders (Must) | Home status card, Help, Cart/Checkout | Open / Paused / Closed with message and operating hours. Checkout disabled unless Open; rules refuse orders when not open | E2E T-17; rules tests | Implemented & tested |
| FR-04 | Delivery or pickup information incl. fees and arrangements (Must) | Home info tiles, Help, Cart, Checkout | Delivery fee, areas, pickup location and prep time from `settings/business`. Fee applied only to delivery; payment options filtered by fulfilment (cash on delivery vs cash on pickup) | E2E T-09, T-10 | Implemented & tested |
| FR-05 | Select items and provide contact and delivery information to place an order (Must) | Product details, Cart, Checkout | Quantity stepper, special instructions, persistent cart. Checkout validates name, Malaysian mobile number and address (delivery only). Duplicate-submit protection | E2E T-07, T-08, T-09, T-12 | Implemented & tested |
| FR-06 | Confirmation after submission; show whether accepted; let customers verify recorded details (Must) | Order confirmation, My order | Reference SB-xxxx; status "New" (received, NOT accepted yet) wording; summary of items, totals, address and payment. Status changes to Accepted live | E2E T-09, T-13 | Implemented & tested |
| FR-07 | Customers can view order progress after submission (Must) | My order (tracking), Order history | Real-time status badge and timeline with times (MYT); rejected/cancelled reasons shown; history of this browser's orders | E2E T-13, T-15, T-18, T-21 | Implemented & tested |
| FR-08 | Estimated preparation / pickup / delivery time when available (Must) | My order, Confirmation | Shows "Awaiting acceptance" until the operator sets an estimate; operator estimate shown live; "No longer in progress" for ended orders | E2E T-14 | Implemented & tested |
| FR-09 | Operators add, edit and update menu items, prices and product information (Must) | Admin → Menu management, Add/Edit item | Form with name, category, price (RM → sen), description, stock, photo (bundled file or https link), availability, visibility, popular, display order. Orders keep a snapshot of the price | E2E T-22 (see checklist for result); rules tests (validMenuItem) | See TESTING_CHECKLIST T-22 |
| FR-10 | Operators update item availability and whether Santai Bites accepts orders (Must) | Admin → Menu ("Mark sold out / available", Hide/Show), Business availability, Dashboard | Item flags and business status (Open / Paused / Closed). Customer pages update immediately | E2E T-17, T-22 | Implemented & tested |
| FR-11 | Organised view of incoming and active orders (Must) | Admin → Dashboard, Order management | Counts (new, preparing, ready, out for delivery), new-order list, status filter pills, search by reference/name/phone | E2E T-13 (order found and opened); visual check | Implemented & tested |
| FR-12 | Access customer and order info needed for fulfilment (Must) | Admin → Order details | Name, phone, fulfilment, address or pickup point, items with notes, totals, payment, internal note; WhatsApp customer link | E2E T-13 (screenshot) | Implemented & tested |
| FR-13 | Update order progress and communicate delays or changes (Must) | Admin → Order details, Delivery status | Accept/reject, forward-only status changes, cancel with reason, estimate and delay message; runner WhatsApp message (sent manually) | E2E T-13, T-14, T-15, T-16, T-18, T-22; rules tests (transitions) | Implemented & tested |
| FR-14 | Accessible records of current and completed orders (Should) | Admin → Payment & order records | Filters (all, paid, pending, cancelled/rejected), search, mark paid, CSV export (Excel-friendly, formula-safe) | E2E T-20 | Implemented & tested |
| FR-15 | Live GPS tracking (Won't) | — | Not built; text statuses instead | — | Not implemented (out of scope) |
| FR-16 | Online payment gateway (Won't) | — | Not built; payment method recorded, operator marks Paid | — | Not implemented (out of scope) |
| FR-17 | Loyalty programme (Won't) | — | Not built | — | Not implemented (out of scope) |

## Non-functional requirements

| Requirement ID | Requirement | Implemented Screen | Implementation Description | Testing Method | Implementation Status |
|---|---|---|---|---|---|
| NF-01 | Simple, understandable interface for customers and operators (Must) | All | Storyboard layout; one main action per screen; plain-language messages; 44 px minimum touch targets | Heuristic self-review only; **usability test pending** | Implemented, partly tested (no user test yet) |
| NF-02 | Familiar terminology and ordering patterns (Should) | All | Menu → Cart → Checkout → Confirmation pattern; "Cart", "Checkout", "My order" | **Usability test pending** | Implemented, partly tested (no user test yet) |
| NF-03 | Minimise unnecessary steps (Must) | Customer flow | Guest ordering (no registration), cart persisted across refresh, one checkout page from cart to confirmation | E2E flow; **usability timings pending** | Implemented, partly tested (no user test yet) |
| NF-04 | Works on common mobile screen sizes (Must) | All | Responsive layouts; tested 360, 390, 768, 1280 px | T-01: 0 layout overflow / rendering exceptions on 20 screens × 4 widths (debug build, Chromium) | Implemented & tested (Chromium only; real devices not tested) |
| NF-05 | Clear, consistent presentation of menu, availability, status, confirmation, progress, estimate (Must) | All | Shared components (badges, notices, order summary, timeline); status always icon + text | Visual review of screenshots | Implemented, partly tested (no user test yet) |
| NF-06 | Orders stay accessible and accurate (Must) | Confirmation, My order, Admin | Firestore persistence; price/name snapshot per order; rules verify totals; transaction-based reference numbers; duplicate-submit protection; refresh keeps order and cart | E2E T-07, T-12, T-21, T-22; rules tests; unit tests | Implemented & tested |
| NF-07 | Customer data only for authorised users (Must) | Rules, Admin | Customers read only their own orders; operators need `operators/{uid}.active == true`; operator records not writable from the app; admin routes guarded | E2E T-02, T-19; rules tests (cross-customer read denied, non-operator denied) | Implemented & tested |
