# Deployment (Firebase Hosting, free Spark plan)

Before you start, finish [FIREBASE_SETUP.md](FIREBASE_SETUP.md): the project
must exist, `flutterfire configure` must have run, `firebase use --add` must
be done, and at least one operator must exist.

## 1. Build the website

Run in the project folder:

```bash
flutter build web --release --no-web-resources-cdn
```

- **Do not** add `--dart-define=USE_EMULATOR=true`. That build talks to the
  local emulators, not your real project.
- `--no-web-resources-cdn` puts Flutter's rendering engine (CanvasKit) inside
  the build instead of loading it from Google's CDN. The site then depends only
  on your own Hosting domain.
- For a customer-only public launch without the storyboard's
  "Customer site | Admin portal" switch, add
  `--dart-define=SHOW_PREVIEW_SWITCH=false`. The admin portal is still
  reachable at `/admin`.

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

## 4. Updating the site

Repeat steps 1–2. `index.html` is served with `Cache-Control: no-cache`, so
visitors get the new version on their next visit. Other files are cached for
one hour.

To roll back: Firebase Console → **Hosting → Release history** → ⋮ → **Rollback**.

## 5. Free-tier notes

The Spark plan has daily free quotas for Firestore reads and writes, plus
Hosting storage and transfer limits. A small food stall and a class usability
test normally stay far below them, but the exact numbers are set by Google
and can change. Check the current quota table at
<https://firebase.google.com/pricing>. If a quota is reached, Firebase pauses
that service until the next day. It does **not** charge you on Spark.
Usage is shown under **Usage and billing** in the Console.
