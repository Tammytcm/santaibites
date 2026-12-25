# Santai Bites: web ordering system (UCD prototype)

A high-fidelity, working prototype of the Santai Bites ordering system
described in the *UCD Proposal* (§6–§9, storyboard Figures 8–27). It is built
with **Flutter Web** and **Firebase** (Authentication, Cloud Firestore, Hosting).

- **Customers** browse the menu, see whether the stall is open, and see what
  is sold out. They choose options ("No cheese"), write a request, and order
  for delivery or pick up as a guest (no registration). Then they follow the
  order status, estimated time and delays live.
- **Operators** use an admin site at `/admin`. They manage the menu, stock and business
  status; accept or reject orders; update progress and delays; record
  payments; and export records to CSV.

> **Prototype notice.** The menu, prices, contact numbers and sample orders
> shipped with the app are **fictional demonstration data** and are labelled
> as such in the app. Replace them with the team's confirmed details before
> any real use. (Santai Bites has stopped operating, so for this course
> project the data stays fictional and labelled.)
>
> **Live prototype:** <https://santai-bites.web.app> · admin: `/admin`

## Scope

| In scope (built) | Out of scope (proposal: *Won't Have in This Phase*) |
|---|---|
| FR-01 to FR-13 (Must Have), FR-14 (Should Have), NF-01 to NF-07 | FR-15 live GPS tracking, FR-16 online payment gateway, FR-17 loyalty programme |

Details: [docs/TRACEABILITY_MATRIX.md](docs/TRACEABILITY_MATRIX.md).

## Two ways to run it

| | **Demo mode** | **Connected mode** |
|---|---|---|
| What it uses | Firebase Emulator Suite on your computer, fake project `demo-santai-bites` | Your real Firebase project |
| Needs a Firebase account? | No | Yes (free Spark plan) |
| Shareable link? | No (your computer / Wi-Fi only) | Yes, `https://<project>.web.app` |
| Start with | `--dart-define=USE_EMULATOR=true` | `flutterfire configure` first |
| Guide | [docs/INSTALLATION.md](docs/INSTALLATION.md) | [docs/FIREBASE_SETUP.md](docs/FIREBASE_SETUP.md), [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) |

### Quick start (demo mode)

Terminal 1:

```bash
firebase emulators:start --project demo-santai-bites
```

Terminal 2:

```bash
flutter pub get
```

```bash
node tools/create_demo_operator.mjs
```

```bash
flutter run -d chrome --dart-define=USE_EMULATOR=true
```

Then:

1. Open `/admin` and sign in as `operator@santaibites.demo` /
   `demo-only-123`. This account exists **only in the local emulator**.
2. Go to **Settings → Load / reset demo data**.
3. Open the address without `/admin` in another tab and place an order.

## Documentation

| Document | Contents |
|---|---|
| [docs/INSTALLATION.md](docs/INSTALLATION.md) | Beginner installation for Windows and macOS; demo mode; phone testing |
| [docs/FIREBASE_SETUP.md](docs/FIREBASE_SETUP.md) | Creating the Firebase project, sign-in methods, first operator, rules |
| [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) | Building and publishing to Firebase Hosting |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) | Common errors and fixes |
| [docs/TESTING_CHECKLIST.md](docs/TESTING_CHECKLIST.md) | Test cases and results, before and after the redesign, with loading times |
| [docs/TRACEABILITY_MATRIX.md](docs/TRACEABILITY_MATRIX.md) | Requirement → screen → test → status |
| [docs/USABILITY_EVALUATION.md](docs/USABILITY_EVALUATION.md) | Phase 4 tasks, recording sheets, questionnaire, severity scale |
| [docs/KNOWN_LIMITATIONS.md](docs/KNOWN_LIMITATIONS.md) | What the prototype does not do, and why |
| [docs/MAINTENANCE.md](docs/MAINTENANCE.md) | Day-to-day operation and code maintenance |
| [docs/DESIGN_DECISIONS.md](docs/DESIGN_DECISIONS.md) | Architecture, data model, and assumptions about the proposal |
| [DEVELOPMENT_PROGRESS.md](DEVELOPMENT_PROGRESS.md) | Phase-by-phase progress log |

## Project structure

```
santai_bites/
├── lib/
│   ├── main.dart, app.dart        # start-up, providers, MaterialApp.router
│   ├── config/app_config.dart     # demo/connected switch
│   ├── firebase/                  # Firebase start-up (customer + admin app instances)
│   ├── firebase_options.dart      # placeholder → replaced by `flutterfire configure`
│   ├── models/                    # Order, MenuItem, BusinessSettings, statuses…
│   ├── services/                  # Firestore reads/writes (orders, admin, demo data)
│   ├── state/                     # ChangeNotifiers: cart, sessions, live data
│   ├── routing/                   # app_router: URLs and access guard; admin_area: admin code, loaded only at /admin
│   ├── screens/customer/          # Home, Menu, Item, Cart, Checkout, Order placed, My order, Order details, Help
│   ├── screens/admin/             # Login, Dashboard, Orders, Order details, Menu, Item form,
│   │                              # Business, Records, Settings, Password recovery
│   ├── widgets/                   # shared UI (layout, badges, inputs, order widgets, shells)
│   ├── theme/                     # colours, spacing, ThemeData (final design palette and fonts)
│   └── utils/                     # money (sen), Malaysian time, validators, WhatsApp, CSV
├── test/                          # Dart unit tests
├── rules_test/                    # Firestore security-rules tests (Node + emulator)
├── tools/create_demo_operator.mjs # creates an operator in the LOCAL emulator only
├── assets/images/menu/            # product photos
├── firestore.rules                # security rules
├── firestore.indexes.json         # composite index for order history
├── firebase.json                  # hosting + emulator configuration
└── docs/                          # guides listed above
```

## Key technical decisions (summary)

- **Money is stored as integer sen** (RM2.50 → `250`) to avoid rounding errors.
- **Times are shown in Malaysian time (UTC+8)**. Firestore stores server timestamps.
- **Each order stores a snapshot** of item names and prices, so later menu
  edits never change past orders.
- **No server code.** Security rules check every order:
  - prices and totals;
  - shop open;
  - stock and availability;
  - payment method;
  - the customer's identity.
  
  This keeps the project on the free Spark plan.
- **Stock lifecycle:** deducted when the operator **accepts** an order,
  given back only if the order is **cancelled** while still Accepted (later the
  food is already being made), untouched for **rejected** orders.
- **Duplicate-submit protection:** every checkout reserves an order ID, and
  repeated taps or retries reuse it.
- **Customer privacy:** customers can read only their own orders. Phone
  numbers and addresses are visible only to operators.

More in [docs/DESIGN_DECISIONS.md](docs/DESIGN_DECISIONS.md).

## Checks

Run in the project folder:

```bash
flutter analyze
```

```bash
flutter test
```

```bash
cd rules_test && npm install && npm test
```

## Git and GitHub

Secrets are excluded by `.gitignore`: service-account keys, `.env` files,
emulator data and CSV exports. `lib/firebase_options.dart` contains only
public web configuration and is safe to commit.

The folder is already a Git repository (`git init` was run; nothing has been
committed yet). To make the first commit and publish to your own GitHub
repository:

1. Check what will be committed. No `build/`, `node_modules/`, `.csv` or key files should appear:

```bash
git status
```

2. Make the first commit:

```bash
git add .
```

```bash
git commit -m "Santai Bites prototype: customer site, admin portal, rules, docs"
```

3. On <https://github.com/new>, create an **empty private** repository named
   `santai_bites`. Do not add a README or .gitignore there.
4. Connect and push. Replace `<your-username>`:

```bash
git remote add origin https://github.com/<your-username>/santai_bites.git
```

```bash
git push -u origin main
```

GitHub will ask you to sign in in the browser (or use GitHub Desktop).
Never paste your password or tokens into chats or code.
