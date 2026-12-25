# Usability evaluation materials (Phase 4, proposal §7.4)

These materials put §7.4 of the UCD proposal into practice: task-based
usability testing with separate customer and operator tasks, followed by a
post-test questionnaire. Results are grouped into usability themes and
prioritised by severity and frequency.

> **No results are included.** The tables below are blank recording sheets.
> Fill them in only with what you actually observe. Do not estimate or invent
> participant data.

> **Updated for the redesign (25 Dec 2026).** Tasks and wording match the new
> screens. Do not start before the redesign is on the live site.

> **Lecturer's instructions (added 15 Dec 2026). These override §7.4 where they differ.**
> - Participants are **real end users** (e.g. UUM students), **not** members of our group.
>   Group members may only act as facilitator or as the "other side" (§1).
> - Every participant gets the **same, specific tasks** (e.g. "Add 2 Loaded
>   Fries to the cart", not "add an item to the cart").
> - The **participant instructions and consent form** go in the report **appendix**.
> - The usability report contains the **testing findings only**. No version 2 of the
>   prototype is built; problems are listed as **recommendations**, ranked as in §8.
> - Santai Bites has stopped operating, so the site keeps **fictional, labelled demo
>   data**. Say in the report how far the client was involved.

---

## 1. Preparation checklist (facilitator)

- [ ] Consent form and participant instructions prepared (both go in the report appendix).
- [ ] The evaluation uses the **live site** <https://santai-bites.web.app>
      (project owner's decision, 24 Dec 2026), with sample data. First check that the
      redesign is deployed: the customer pages have the tabs Home, Menu, My order, Help.
- [ ] Open the site once on the phone before the session. The first visit on a
      slow connection can take a minute, and that is not part of any task.
- [ ] Before **each** participant: Admin → **Settings → For testing → Load /
      reset demo data**, so everyone starts from the same state:
  - business status Open;
  - Curly Potato sold out, all other sample items available;
  - ten sample orders, SB-1015 to SB-1024, placed "today".

  One session at a time: the reset changes the site for everybody.
- [ ] After **each** participant, end that participant's test orders with the
      reason **"Usability test"**:
  - status New: **Details → Reject**;
  - status Accepted up to Out for delivery: **Details → Cancel order**.

  Do **not** press "Mark as delivered" or "Mark as collected" on a test order. It
  can then no longer be cancelled and counts in the totals of Records.
- [ ] Know that **real orders cannot be deleted**, also not by operators. The
      reset does not remove them either. Test orders stay in Records, and order
      numbers keep increasing. So never use a fixed number for a new order in a
      task card (say "the order you just placed").
- [ ] **No WhatsApp message is sent.** The number on the site is a sample and
      may belong to a stranger. If WhatsApp opens, go back.
- [ ] Operator participants: the facilitator signs in before the session and logs
      out after it. Do not give the password to participants.
- [ ] Customer participants use a **phone** (NF-04). Operator participants
      use a laptop or tablet.
- [ ] Each customer participant gets a **new private window**, and it is closed
      after the session. Orders and the cart belong to one browser, so otherwise
      the next participant sees them.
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
| C1 | "Find out whether Santai Bites is taking orders right now." | FR-03, NF-05 | States "open" (green box on Home) |
| C2 | "Find a drink that you can order now, and one item that is sold out." | FR-01, FR-02 | Names any mojito as available and Curly Potato as sold out |
| C3 | "Order 1 Potato Spring without cheese, and ask for it to be cut into small pieces. Also order 1 Berry Soda. You want delivery and you pay cash." | FR-04, FR-05, NF-03 | Reaches "Thank you" with an order number (SB-…). The order has the choice "No cheese" and the written request |
| C4 | "Check that the order has the right food, address and total." | FR-06, NF-06 | Reads the items, the address and the total **RM9** (RM4 + RM3 + RM2 delivery) |
| C5 | "Find out whether Santai Bites has accepted your order." *(facilitator presses Accept during this task)* | FR-06, FR-07 | States "Accepted", without reloading the page |
| C6 | "Find out when your food will be ready and whether it is late." *(facilitator presses "+15 min" in Order details)* | FR-07, FR-08, FR-13 | Reads the new time and "Running 15 minutes late" |

## 4. Operator tasks (from §7.4)

| # | Task given to the participant | Requirement(s) | Expected outcome / success criterion |
|---|---|---|---|
| O1 | "Loaded Fries have run out. Make sure customers cannot order them." | FR-10, FR-02 | Pressed "Mark sold out"; the customer menu shows "Sold out" |
| O2 | "A new order from Test Customer has arrived. Find it and read the phone number, the address and what the customer asked for." *(facilitator places the order of task C3 just before)* | FR-11, FR-12 | Reads phone, address, "No cheese" and the request correctly |
| O3 | "Accept the order. What time does the customer see?" | FR-06, FR-08, FR-13 | Status Accepted; reads the estimated time in Order details |
| O4 | "You start cooking, and then the food is ready. Update the order." | FR-13 | Status Ready for delivery; closes the runner pop-up with "Not now" |
| O5 | "It is raining and the order will be 15 minutes late. Tell the customer." | FR-13 | Pressed "+15 min"; the delay shows on the customer page |
| O6 | "Stop new orders for a short break, then open again." | FR-10, FR-03 | Status Paused and saved, then Open and saved |
| O7 *(optional, FR-14)* | "Find the finished order SB-1015 from today. Was it paid?" | FR-14 | Finds it in Records and says it is paid |

SB-1015 is a sample order that the reset creates again, so its number is always the same.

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
