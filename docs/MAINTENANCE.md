# Maintenance instructions

## Everyday operation (no coding)

| Task | Where |
|---|---|
| Open / pause / close ordering | Admin → Business → "Are you open?" |
| Change hours, preparation duration, delivery fee, delivery area, message to customers | Admin → Business |
| Change WhatsApp number, pick up place, DuitNow text | Admin → Settings → More details |
| Mark an item sold out | Admin → Menu → "Mark sold out" (also sets a counted stock to 0) |
| Make it available again | Admin → Menu → "Mark available" → enter the quantity → Save |
| Hide / show an item | Admin → Menu → Edit → "Active" switch |
| Change price, name, description, stock, choices, ingredients, photo; add a category; delete an item | Admin → Menu → Edit |
| Add an operator | Firebase Console (FIREBASE_SETUP.md §3.7) |
| Remove an operator | Console → Firestore → `operators/{uid}` → `active: false` |
| Export records | Admin → Records → "Download this list" |

**Price changes never alter old orders.** Each order stores a copy of the
name and price at the time it was placed.

## Periodic tasks

- **Weekly:** use "Download this list" in Records and store the file somewhere **private**. It
  contains customer phone numbers and addresses, so it must not be uploaded to
  a public place. `*.csv` is in `.gitignore` for this reason.
- **Each semester:** remove operators who left the team, and change shared
  passwords.
- **Before a demo / presentation:** Settings → For testing → Load / reset demo data.
  It replaces only records marked as demo. Orders placed by people always stay.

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
| Categories | No code needed: Admin → Menu → Edit item → "+ New category". The three default ones are in `lib/models/menu_category.dart` |
| Choice and request limits (6 choices, 60 letters) | `lib/models/line_note.dart` **and** `firestore.rules` (`validMenuItem`) |
| "Loading..." page before the app starts | `web/index.html` |
| How long browsers keep files | `firebase.json` → `headers` (see DEPLOYMENT.md §4) |
| Demo data | `lib/services/demo_data_service.dart` |
| Routes / URLs | `lib/routing/app_router.dart` **and** the `no-cache` page list in `firebase.json`. Admin screens are listed in `lib/routing/admin_area.dart`; do not import them from customer code, or customers download them too |

### Updating packages

```bash
flutter pub outdated
```

```bash
flutter pub upgrade
```

Upgrade one major version at a time, then re-run all checks and the manual
TESTING_CHECKLIST items R-01 to R-23.
