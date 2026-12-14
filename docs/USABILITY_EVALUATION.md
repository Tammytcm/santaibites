# Usability evaluation materials (Phase 4, proposal §7.4)

These materials put §7.4 of the UCD proposal into practice: task-based
usability testing with separate customer and operator tasks, followed by a
post-test questionnaire. Results are grouped into usability themes and
prioritised by severity and frequency.

> **No results are included.** The tables below are blank recording sheets.
> Fill them in only with what you actually observe. Do not estimate or invent
> participant data.

> **Lecturer's instructions (added 15 Dec 2026). These override §7.4 where they differ.**
> - Participants are **real end users** (e.g. UUM students), **not** members of our group.
>   Group members may only act as facilitator or as the "other side" (§1).
> - Every participant gets the **same, specific tasks** (e.g. "Add 2 Spicy Chicken
>   Skewers to the cart", not "add an item to the cart").
> - The **participant instructions and consent form** go in the report **appendix**.
> - The usability report contains the **testing findings only**. No version 2 of the
>   prototype is built; problems are listed as **recommendations**, ranked as in §8.
> - Santai Bites has stopped operating, so the site keeps **fictional, labelled demo
>   data**. Say in the report how far the client was involved.

---

## 1. Preparation checklist (facilitator)

- [ ] Consent form and participant instructions prepared (both go in the report appendix).
- [ ] Prototype URL ready. Use demo mode or a deployed demo project with
      **demo data loaded**, never real customers' data.
- [ ] Before **each** participant: Admin → Settings → **Load / reset demo
      data**, so everyone starts from the same state:
  - business status Open;
  - Strawberry Mojito sold out;
  - 4 sample orders.

  Note: the reset restores the demo menu, stock and the 4 sample orders, but it
  does **not** delete orders placed by earlier participants, and order numbers
  keep increasing. So do not use fixed order numbers in task cards (say "the
  order you just placed"), and after each session cancel that participant's
  order with the reason "Usability test".
- [ ] Customer participants use a **phone** (NF-04). Operator participants
      use a laptop or tablet.
- [ ] Each customer participant starts in a fresh browser session (private
      window), so earlier orders do not appear.
- [ ] Stopwatch / screen recorder (with consent), printed sheets.
- [ ] A second facilitator acts as the "other side". The operator role
      accepts the customer's order in Task C5; a customer places the order
      the operator handles in Task O2.
- [ ] Read the same introduction script to every participant (§2).

## 2. Introduction script (read aloud)

> "Thank you for helping. We are testing the website, not you. There are no
> wrong answers. Please think aloud: tell us what you are looking for and what
> you expect to happen. You may stop at any time. Everything shown is sample
> data; please do not enter your real phone number or address. Use the
> details on the task card instead."

Test details to give customer participants (fictional):

- Name: **Test Customer**
- Phone: **012-000 0001**
- Address: **Block A, Room 1 (test)**

---

## 3. Customer tasks (from §7.4)

| # | Task given to the participant | Requirement(s) | Expected outcome / success criterion |
|---|---|---|---|
| C1 | "Find out whether Santai Bites is taking orders right now." | FR-03, NF-05 | Participant states "open / taking orders" (Home status card) |
| C2 | "Find a drink that you can order now, and one that you cannot." | FR-01, FR-02 | Identifies Classic Mojito as available and Strawberry Mojito as sold out |
| C3 | "Order 2 Spicy Chicken Skewers and 1 Classic Mojito for delivery, paying cash on delivery." | FR-04, FR-05, NF-03 | Reaches the confirmation page with an order reference (SB-…) |
| C4 | "Check that the order recorded the right items, delivery address and total." | FR-06, NF-06 | Correctly reads items, address and the total (incl. RM 2.00 fee) on the confirmation / order page |
| C5 | "Find out whether Santai Bites has accepted your order." *(facilitator accepts it during this task)* | FR-06, FR-07 | States "Accepted", having seen the status change without reloading |
| C6 | "Find out how long the order will take and whether there is any delay." *(facilitator sets 20–30 min and a delay message)* | FR-07, FR-08, FR-13 | Reads the estimate and the delay message |

## 4. Operator tasks (from §7.4)

| # | Task given to the participant | Requirement(s) | Expected outcome / success criterion |
|---|---|---|---|
| O1 | "Loaded Curly Fries have run out. Make sure customers cannot order them." | FR-10, FR-02 | Item marked sold out; customer menu shows "Sold out" |
| O2 | "A new order has arrived. Find it and check the customer's phone number and address." | FR-11, FR-12 | Opens the new order and reads phone and address correctly |
| O3 | "Accept the order and give the customer an estimated time of 20–30 minutes." | FR-06, FR-08, FR-13 | Status Accepted; estimate saved |
| O4 | "The order is now being prepared. Update its progress." | FR-13 | Status Preparing |
| O5 | "It is raining and the runner is late. Tell the customer." | FR-13 | Delay message saved and visible on the customer page |
| O6 | "Pause ordering for a short break, then open again." | FR-10, FR-03 | Status Paused, then Open |
| O7 *(optional, FR-14)* | "Find the completed order SB-1022 and check whether it was paid." | FR-14 | Finds the record and reads its payment status |

## 5. Observation sheet (one per participant)

Participant code: `P__`  Role: Customer / Operator  Device: ____________  Date: ________

| Task | Completed? (Yes / With help / No) | Time (mm:ss) | Errors (count) | Error / hesitation notes | Quote(s) |
|---|---|---|---|---|---|
| C1 / O1 | | | | | |
| C2 / O2 | | | | | |
| C3 / O3 | | | | | |
| C4 / O4 | | | | | |
| C5 / O5 | | | | | |
| C6 / O6 | | | | | |
| — / O7 | | | | | |

Definitions, so all facilitators record the same way:

- **Completed**: reached the success criterion without help.
- **With help**: the facilitator gave any hint.
- **No**: the participant gave up, or 5 minutes passed.
- **Time**: from the end of reading the task to the success criterion (or giving up).
- **Error**: an action that does not move towards the goal, e.g. tapping
  the wrong item, submitting with a missing field, or going to the wrong page.

## 6. Summary sheet (all participants)

| Task | n | Completed without help | Completed with help | Not completed | Median time | Total errors |
|---|---|---|---|---|---|---|
| C1 | | | | | | |
| … | | | | | | |

Report counts (e.g. "4 of 5"), not only percentages, because the sample is small.

## 7. Post-test questionnaire

Five-point scale: 1 = Strongly disagree … 5 = Strongly agree. The items match
the three areas named in §7.4: navigation, order-status information, and the
overall experience.

**Customers**

| # | Statement | Theme | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|---|
| Q1 | It was easy to find what I wanted on the menu. | Navigation | | | | | |
| Q2 | I could tell which items were available to order. | Information clarity | | | | | |
| Q3 | I could tell whether Santai Bites was open. | Visibility | | | | | |
| Q4 | Placing an order took a reasonable number of steps. | Efficiency | | | | | |
| Q5 | After ordering, I was confident my order had been received. | Feedback | | | | | |
| Q6 | I could easily check whether my order was accepted. | Order-status information | | | | | |
| Q7 | The estimated time and delay messages were clear. | Order-status information | | | | | |
| Q8 | The wording and layout were consistent across pages. | Consistency | | | | | |
| Q9 | The website helped me avoid mistakes (e.g. missing details). | Error prevention | | | | | |
| Q10 | Overall, I would prefer this to ordering only through WhatsApp chat. | Overall experience | | | | | |

**Operators** use Q1–Q10 with wording adapted: "managing orders" instead of
"ordering", and "I could update the order status easily" for Q6.

Open questions (both roles):

1. What was the most confusing part, and why?
2. What information was missing?
3. What would you change first?

## 8. Severity scale (for each usability problem found)

| Level | Name | Definition | Example |
|---|---|---|---|
| 4 | **Critical** | Prevents completing a task, or affects a critical activity (submitting or confirming an order, accepting an order). §7.4 says these get the **highest priority**. | Participant cannot find how to place the order |
| 3 | **Major** | Task completed only with help, or with significant delay or errors | Participant needs a hint to find the order status |
| 2 | **Minor** | Causes hesitation or a recoverable error, and the task still succeeds | Participant first taps the wrong tab |
| 1 | **Cosmetic** | Noticed or commented on, with no effect on performance | "The badge colour is a bit pale" |

**Priority = severity × frequency.** Frequency is the number of participants
affected. Rank the recommendations by priority. Any level-4 issue is listed
first regardless of frequency. (No version 2 is built in this phase, per the
lecturer's instruction.)

## 9. Problem log

| ID | Task | Description of the problem (observed) | Theme (clarity / visibility / feedback / consistency / efficiency / error prevention) | Severity (1–4) | Participants affected (n/N) | Recommended change | Status (recommendation) |
|---|---|---|---|---|---|---|---|
| U-01 | | | | | | | |
