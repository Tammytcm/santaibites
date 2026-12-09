# Maintenance instructions

## Everyday operation (no coding)

| Task | Where |
|---|---|
| Open / pause / close ordering | Admin → Business → Operating status |
| Change hours, prep time, delivery fee, areas, pickup point, announcement | Admin → Business |
| Mark an item sold out / available, hide / show it | Admin → Menu ("Mark sold out", "Mark available", "Hide" / "Show" buttons on each item) |
| Change price, name, description, stock, photo | Admin → Menu → Edit |
| Add an operator | Firebase Console (FIREBASE_SETUP.md §3.7) |
| Remove an operator | Console → Firestore → `operators/{uid}` → `active: false` |
| Export records | Admin → Records → Export CSV |

**Price changes never alter old orders.** Each order stores a copy of the
name and price at the time it was placed.

## Periodic tasks

- **Weekly:** Export CSV from Records and store it somewhere **private**. It
  contains customer phone numbers and addresses, so it must not be uploaded to
  a public place. `*.csv` is in `.gitignore` for this reason.
- **Each semester:** remove operators who left the team, and change shared
  passwords.
- **Before a demo / presentation:** Settings → Load / reset demo data. Afterwards,
  use **Remove demo data**, which deletes only records marked as demo.

## Updating the code

1. Pull the latest code and run `flutter pub get`.
2. Make the change. Keep money in **sen (integers)**, never decimals.
3. Run the checks:

```bash
flutter analyze
```

```bash
flutter test
```

```bash
cd rules_test && npm test
```

4. If you changed `firestore.rules`, add or adjust a test in
   `rules_test/firestore.rules.test.js` and keep `limits.test.js` passing.
5. Build and deploy (DEPLOYMENT.md). Deploy **rules and hosting together**
   when both changed, so the app and rules match.

### Where things live

| To change… | Edit |
|---|---|
| Colours, fonts, spacing | `lib/theme/` |
| Wording on a screen | `lib/screens/customer/…` or `lib/screens/admin/…` |
| Order statuses and allowed moves | `lib/models/order_status.dart` **and** `firestore.rules` (`validOperatorUpdate`) |
| Max items per order / qty | `lib/utils/order_calculator.dart` **and** `firestore.rules` (must match) |
| Categories | `lib/models/menu_category.dart` **and** `firestore.rules` (`validMenuItem`) |
| Demo data | `lib/services/demo_data_service.dart` |
| Routes / URLs | `lib/routing/app_router.dart` |

### Updating packages

```bash
flutter pub outdated
```

```bash
flutter pub upgrade
```

Upgrade one major version at a time, then re-run all checks and the manual
TESTING_CHECKLIST items 1–12.
