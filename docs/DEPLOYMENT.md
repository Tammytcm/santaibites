# Deployment (Firebase Hosting, free Spark plan)

Before you start, finish [FIREBASE_SETUP.md](FIREBASE_SETUP.md): the project
must exist, `flutterfire configure` must have run, `firebase use --add` must
be done, and at least one operator must exist.

## 1. Build the website

Run in the project folder:

```bash
flutter build web --release
```

- **Do not** add `--dart-define=USE_EMULATOR=true`. That build talks to the
  local emulators, not your real project.
- **Do not** add `--no-web-resources-cdn` (older versions of this guide did).
  Without it, the browser takes Flutter's rendering engine (CanvasKit, about
  1.5 MB) from Google's server `www.gstatic.com`, which was much faster than
  Firebase Hosting when we measured it. The Firebase files already come from
  the same server. If a network blocks `www.gstatic.com`, the site cannot start.
- Customers see no link to the admin site. Operators open `/admin`. The admin
  code is a separate file (`main.dart.js_1.part.js`) that is downloaded only there.
- `build/web` may still hold a **demo** build. Always build again before a deploy.

The result is in `build/web/`.

## 2. Deploy rules and website

```bash
firebase deploy --only firestore,hosting
```

When it finishes, the CLI prints a **Hosting URL** such as
`https://santai-bites-ucd.web.app`. This is the shareable link:

- Customers: `https://<your-project>.web.app/`
- Operators: `https://<your-project>.web.app/admin`

Both addresses also work with `.firebaseapp.com`.

## 3. Check after every deployment

1. Open the URL in a private/incognito window. The home page loads.
2. Sign in at `/admin` and confirm the dashboard shows the correct business status.
3. Place one test order and accept it in the admin portal, then cancel it with
   reason "Deployment test". Cancelled orders stay in Records, so they are
   easy to recognise.
4. Refresh the browser on a deep link such as `/menu`. It must not show a 404.
   `firebase.json` rewrites all paths to `index.html`.
5. Open the site on a **phone with mobile data**, in a private window, and write
   down how long the first screen takes. The times in
   [TESTING_CHECKLIST.md](TESTING_CHECKLIST.md) were measured in a test, not on the live site.
6. In Chrome DevTools (F12) → **Network**, check the `Cache-Control` header:
   `no-cache` on `main.dart.js`, `public, max-age=2592000` on `logo.webp`.
   The local Hosting emulator does not show these headers, so this can only
   be confirmed on the live site.

## 4. Updating the site

Repeat steps 1–2. Deploy **rules and hosting together**: the redesigned app
writes fields that the old rules refuse. What the browser may keep is set in
`firebase.json`:

| Files | `Cache-Control` | Result |
|---|---|---|
| Pages, `index.html`, `main.dart.js`, other code, `MaterialIcons-Regular.otf` | `no-cache` | The browser asks every time, so visitors get the newest version |
| Photos, logo, icons, the Fredoka and Berkshire Swash fonts | 30 days | Not downloaded again |

**A changed photo needs a new file name** (for example `potato_spring_2.jpg`).
With the same name, visitors may see the old photo for up to 30 days. If you
add a new page address in `app_router.dart`, add it to the `no-cache` list too.

After the first deploy of the redesign, open `/admin` → **Settings → Load /
reset demo data**, so that the new menu appears.

To roll back: Firebase Console → **Hosting → Release history** → ⋮ → **Rollback**.

## 5. Free-tier notes

The Spark plan has daily free quotas for Firestore reads and writes, plus
Hosting storage and transfer limits. A small food stall and a class usability
test normally stay far below them, but the exact numbers are set by Google
and can change. Check the current quota table at
<https://firebase.google.com/pricing>. If a quota is reached, Firebase pauses
that service until the next day. It does **not** charge you on Spark.
Usage is shown under **Usage and billing** in the Console.
