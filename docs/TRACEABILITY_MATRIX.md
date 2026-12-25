# Requirements traceability matrix

Source of requirements: *UCD Proposal*, §6.1 Table 1 (functional) and §6.2
Table 2 (non-functional). Testing IDs refer to [TESTING_CHECKLIST.md](TESTING_CHECKLIST.md)
(`R-xx`, after the redesign), to `rules_test/` (rules tests) and to `test/` (unit tests).

Updated on 25 December 2026 for the redesign. The earlier version, with the
`T-xx` tests of the old design, is in the Git history. The redesign is not
deployed yet: "tested" means tested in demo mode.

**Status legend**

- **Implemented & tested**: built, and verified by the listed test with an observed result.
- **Implemented, partly tested**: built; some parts not yet verified (stated in the description).
- **Not implemented (out of scope)**: the proposal marks it *Won't Have in This Phase*.

No requirement is marked as validated **with users**. That requires the
Phase 4 usability test ([USABILITY_EVALUATION.md](USABILITY_EVALUATION.md)).

## Functional requirements

| Requirement ID | Requirement | Implemented Screen | Implementation Description | Testing Method | Implementation Status |
|---|---|---|---|---|---|
| FR-01 | Customers can view the current menu, product information and prices before ordering (Must) | Home ("Best sellers"), Menu, Item details | Live menu with category tabs, price, photo or "Photo needed", description, ingredients and choices. New categories get their own tab | R-03, R-04, R-07, R-08; unit tests | Implemented & tested (demo mode) |
| FR-02 | Show whether menu items are currently available (Must) | Menu, Item details, Cart | "Available" / "Sold out" as text, not colour only. Sold-out items cannot be added; rules refuse unavailable or over-stock orders | R-09; rules tests | Implemented & tested (demo mode) |
| FR-03 | Indicate whether Santai Bites is open and accepting orders (Must) | Home, Cart, Checkout | Open / Paused / Closed box. Checkout only when Open; rules refuse orders when not open | R-19; unit and rules tests | Implemented & tested (demo mode) |
| FR-04 | Delivery or pickup information incl. fees and arrangements (Must) | Home, Cart, Checkout | Delivery or Pick up in the cart, kept in checkout. The fee changes at once; pick up is free; place shown on the order | R-03, R-04; unit tests | Implemented & tested (demo mode) |
| FR-05 | Select items and provide contact and delivery information to place an order (Must) | Item details, Cart, Checkout | Quantity, choices, written request, note for the whole order. Name, Malaysian mobile and address (delivery only) are checked next to the field. Duplicate-submit protection | R-03, R-04; unit tests | Implemented & tested (demo mode) |
| FR-06 | Confirmation after submission; show whether accepted; let customers verify recorded details (Must) | Order placed, My order, Order details | "Thank you, [name]!", number SB-xxxx, status "New" until the operator accepts, full summary | R-03, R-04 | Implemented & tested (demo mode) |
| FR-07 | Customers can view order progress after submission (Must) | My order, Order details | Ongoing and past orders of this browser. Status steps with times change live; the reason of a rejected or cancelled order is shown | R-03, R-04, R-10 | Implemented & tested (demo mode) |
| FR-08 | Estimated preparation / pickup / delivery time when available (Must) | Order details | Time is calculated on accept from the preparation duration and changes when the operator adds a delay | R-03, R-06; unit and rules tests | Implemented & tested (demo mode) |
| FR-09 | Operators add, edit and update menu items, prices and product information (Must) | Admin → Menu, Edit item | Name, category (also new), price, quantity, choices, description, ingredients, photo, best seller, delete. Orders keep their own copy of name and price | R-07, R-08; rules tests | Implemented & tested (demo mode) |
| FR-10 | Operators update item availability and whether Santai Bites accepts orders (Must) | Admin → Menu, Business | Mark sold out / Mark available with quantity; Open / Paused / Closed with a preview of what customers see | R-09, R-19 | Implemented & tested (demo mode) |
| FR-11 | Organised view of incoming and active orders (Must) | Admin → Dashboard, Orders | Counts, tabs with numbers, oldest order first, search by number, name or phone | R-03, R-04; unit tests | Implemented & tested (demo mode) |
| FR-12 | Access customer and order info needed for fulfilment (Must) | Admin → Orders, Order details | Name, phone, address or pick up place, items with choices and requests, note, total, payment, WhatsApp link | R-03, R-05 | Implemented & tested (demo mode) |
| FR-13 | Update order progress and communicate delays or changes (Must) | Admin → Orders, Order details, runner pop-up | One next step per order, forward only; reject / cancel with a reason; "+10 / +15 / +30 min"; WhatsApp text for the runner (sent by a person) | R-03, R-04, R-06, R-10, R-11; rules tests. Sending WhatsApp not tested | Implemented & tested (demo mode) |
| FR-14 | Accessible records of current and completed orders (Should) | Admin → Records | Today, last 7 / 30 / 90 days, search, totals, items sold, download | R-03, R-04, R-20; unit tests | Implemented & tested (demo mode) |
| FR-15 | Live GPS tracking (Won't) | — | Not built; text statuses instead | — | Not implemented (out of scope) |
| FR-16 | Online payment gateway (Won't) | — | Not built; payment method recorded, operator marks Paid | — | Not implemented (out of scope) |
| FR-17 | Loyalty programme (Won't) | — | Not built | — | Not implemented (out of scope) |

## Non-functional requirements

| Requirement ID | Requirement | Implemented Screen | Implementation Description | Testing Method | Implementation Status |
|---|---|---|---|---|---|
| NF-01 | Simple, understandable interface for customers and operators (Must) | All | One main action per screen, short English, 44 px minimum touch targets | Own review only; **usability test pending** | Implemented, partly tested (no user test yet) |
| NF-02 | Familiar terminology and ordering patterns (Should) | All | Menu → Cart → Checkout → Order placed; "Delivery", "Pick up", "My order" | **Usability test pending** | Implemented, partly tested (no user test yet) |
| NF-03 | Minimise unnecessary steps (Must) | Customer pages | Guest ordering, "Add" on the menu, one checkout page, cart kept after refresh. First visit made faster | R-03, R-04, R-16; **usability timings pending** | Implemented, partly tested (no user test yet) |
| NF-04 | Works on common mobile screen sizes (Must) | All | Layouts for phone and wide screens | R-12: 0 layout errors on 25 pages at 390 and 1024 px | Implemented & tested (demo mode); real phones not tested |
| NF-05 | Clear, consistent presentation of menu, availability, status, confirmation, progress, estimate (Must) | All | Shared components; status as text; "The connection is slow" + Try again instead of a wrong message | R-12, R-14, R-15; compared with the design pictures | Implemented, partly tested (no user test yet) |
| NF-06 | Orders stay accessible and accurate (Must) | Order placed, My order, Admin | Copy of price and name per order; totals checked by the rules; unique numbers; cart survives a slow connection | R-02, R-03, R-04, R-14, R-17; unit tests | Implemented & tested (demo mode) |
| NF-07 | Customer data only for authorised users (Must) | Rules, Admin | Customers read only their own orders; operators need `operators/{uid}.active == true`; admin pages are guarded | R-02, R-13 | Implemented & tested (demo mode) |
