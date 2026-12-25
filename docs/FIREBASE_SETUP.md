# Firebase setup (connected mode)

This guide connects the app to **your own** Firebase project. You only need it
for *connected mode* (a real, shareable website). For local demo mode, see
[INSTALLATION.md](INSTALLATION.md). That mode needs no Firebase account.

> **Cost.** Everything here works on the free **Spark** plan: Authentication
> (anonymous and email/password), Cloud Firestore and Hosting. The app does
> **not** use Cloud Functions, Cloud Storage or any paid API.
> **Do not** click "Upgrade" or add a billing account. If a screen asks you to
> upgrade to Blaze, stop and check this guide again.

> **Never share** your Google password, and never commit service-account keys.
> This guide does not need any service-account key.

---

## Step 1: Create the project

1. Open <https://console.firebase.google.com> and sign in with your Google account.
2. Click **Create a project** (or **Add project**).
3. Name it, for example `santai-bites-ucd`. Firebase adds a suffix to make the project ID unique.
4. Google Analytics is not needed. You can switch it off.
5. Wait for the project to finish, then click **Continue**.
6. In the bottom-left corner, confirm the plan says **Spark (No-cost)**.

## Step 2: Turn on Authentication

1. Go to **Build → Authentication → Get started**.
2. Open the **Sign-in method** tab and enable:
   - **Anonymous**. Customers order as guests without registering.
   - **Email/Password**. This is the operator (admin) login. Leave "Email link" off.
3. Go to **Settings → Authorized domains**. `localhost` and your
   `*.web.app` / `*.firebaseapp.com` domains are listed by default. Keep them.

## Step 3: Create Cloud Firestore

1. Go to **Build → Firestore Database → Create database**.
2. Choose **Standard edition** if asked.
3. Location: `asia-southeast1 (Singapore)` is closest to Malaysia.
   **The location cannot be changed later.**
4. Start in **production mode**. Do **not** pick "test mode". The project's
   own rules are deployed in Step 5 and replace the defaults.

### 3.7 Create the first operator (admin) account

Operators are not created inside the app. A customer must never be able to
make themselves an admin.

1. **Authentication → Users → Add user**. Enter the operator's email and a
   strong password (at least 8 characters, not reused anywhere else).
2. Copy the new user's **User UID** (a long code such as `Xb3k…`).
3. **Firestore Database → Data → Start collection**. Collection ID: `operators`.
4. Document ID: paste the **User UID** exactly.
5. Add these fields:

   | Field | Type | Value |
   |---|---|---|
   | `active` | boolean | `true` |
   | `displayName` | string | e.g. `Santai Bites Operator` (optional, shown in Settings) |

6. Save. To remove someone's access later, set `active` to `false`. Their
   login then stops working in the admin portal at once.

Repeat this for each team member who needs the admin portal.

## Step 4: Connect the Flutter app (`flutterfire configure`)

Run these in a terminal **inside the project folder** (`santai_bites`).

```bash
npm install -g firebase-tools
```

```bash
firebase login
```

A browser window opens. Sign in to Google **there**, not in the terminal and
not in a chat.

```bash
dart pub global activate flutterfire_cli
```

```bash
flutterfire configure --platforms=web
```

Choose your project from the list. This **replaces** `lib/firebase_options.dart`
with your project's web settings.

> The values in `firebase_options.dart` (apiKey, appId, projectId) are **not
> secrets**. Every visitor's browser receives them. Your data is protected by
> the security rules in `firestore.rules`. Committing this file is normal.

Link the folder to your project for the Firebase CLI:

```bash
firebase use --add
```

Pick the project and give it the alias `default`.

## Step 5: Deploy the security rules and index

```bash
firebase deploy --only firestore
```

This uploads:

- `firestore.rules`: who may read and write each collection. Customers can
  only read their own orders, and the rules check prices and totals.
- `firestore.indexes.json`: the index for "my orders, newest first".

Building the index can take a few minutes. Until it is ready, *Order history*
may show an error such as "The query requires an index". Wait and refresh.

## Step 6: Run the app against your project

```bash
flutter run -d chrome
```

Note: there is **no** `--dart-define=USE_EMULATOR=true`. The app now uses
your real project.

1. Open `/admin` and sign in with the operator from Step 3.7.
2. **Settings → For testing → Load / reset demo data** loads the sample menu,
   settings and orders. Everything it creates is marked as demo data. A later
   reset replaces only those documents; orders placed by people always stay.
3. For your own business: change **Settings** and **Business**, and add the
   menu in **Menu → Add item**. The app has no button any more to remove the
   demo data or to mark the settings as "not demo"; do that in the Firebase
   Console (`isDemo` in `settings/business`) if you ever need it.

## Step 7: Publish

See [DEPLOYMENT.md](DEPLOYMENT.md).

---

## Collections created by the app

| Collection | Who can read | Who can write |
|---|---|---|
| `settings/business` | everyone | operators |
| `menu_items/{id}` | everyone (only visible items); operators see all | operators |
| `orders/{id}` | the customer who placed it; operators | customer *creates* (checked by rules); operators update status/payment |
| `counters/orders` | everyone (only the next order number) | updated together with each new order |
| `operators/{uid}` | that operator only | nobody from the app (Console only) |
