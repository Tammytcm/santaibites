# Troubleshooting

Each entry gives the symptom, the likely cause, and the fix.

### 1. `npm install -g firebase-tools` fails with EACCES (macOS)
npm is trying to write to a system folder. Either install Node with
**nvm** (<https://github.com/nvm-sh/nvm>), or set a user folder for global packages:
```bash
mkdir -p ~/.npm-global && npm config set prefix ~/.npm-global
```
Then add `export PATH="$HOME/.npm-global/bin:$PATH"` to `~/.zshrc` and open a new Terminal.

### 2. `firebase` / `flutter` is "not recognized" (Windows)
The tool's `bin` folder is not on **Path**, or the terminal was opened before
you installed it. Close **all** terminals and VS Code, then open them again.

### 3. Emulator error: "Could not spawn `java -version`"
Java is missing or not on Path. Install Temurin 21 (INSTALLATION.md §A5).

### 4. Emulator error: "port 8080 (or 9099/4000/5000) is not open / already in use"
Another program, or an old emulator, is using the port. Stop the old one
with Ctrl+C. If needed, restart the computer. You can also change the port in
`firebase.json`. If you change 8080 or 9099, also change them in
`lib/config/app_config.dart`. For 9099, change it in `web/index.html` as well.

### 5. The app never starts and only shows "The connection is slow"
Often it is the network, see 11c. If the network is fine, open the browser
console (F12); the technical reason is printed there. For developers: maybe you ran without `--dart-define=USE_EMULATOR=true` but `lib/firebase_options.dart`
is still the placeholder. Either add the flag (demo mode) or run
`flutterfire configure` (FIREBASE_SETUP.md Step 4).

### 6. Admin login: "This account cannot open the admin site"
The email/password is correct, but there is no `operators/{uid}` document with
`active: true` for that user. Check that the document ID is exactly the user's
UID (FIREBASE_SETUP.md §3.7). In demo mode, run `node tools/create_demo_operator.mjs` again.
Emulator data is wiped every time the emulator stops.

### 7. Admin login: "Email or password is incorrect." in demo mode
The demo operator exists only while the emulator runs. Run
`node tools/create_demo_operator.mjs` again after each emulator start.

### 8. Customer checkout: "The ordering system is not set up yet"
The order counter does not exist yet. Sign in to the admin portal and press
**Save changes** in Settings once, or load the demo data. Either action creates it.

### 9. "Order not available on this device"
Guest orders belong to the browser that placed them (anonymous sign-in). A
different browser, a private window or cleared site data cannot see the order.
This protects customers' details. The customer should contact the business
on WhatsApp with the order reference (e.g. SB-1025). The operator can see
every order in the admin portal.

### 10. Order history: "The database needs an index or setup step"
(Shown in My order.) The index in `firestore.indexes.json` was not deployed, or is still building.
Run `firebase deploy --only firestore` and wait a few minutes.

### 11. Cart shows "price updated", or checkout says "The request was refused by the security rules"
The menu, stock or shop status changed while the customer was ordering. The
cart updates itself from the live menu (e.g. "Original Lokching: price updated
to RM 1.20."). Review the cart and place the order again. The security rules
reject any order whose prices, stock or shop status do not match the database.

### 11b. "This sign-in method is not enabled in Firebase"
Anonymous or Email/Password sign-in is off. Turn both on in FIREBASE_SETUP.md Step 2.

### 11c. "The connection is slow. Please check your internet and try again."
The site could not get an answer from the database or could not download a
file. It does not mean that the shop is closed or that the account is wrong.
Check the internet and press **Try again**. In demo mode, check that the
emulators are running. If it stays, a network may block `www.gstatic.com` or
`firestore.googleapis.com`; try another network.

### 11d. Home shows "Shop not set up yet"
The database answered, but has no shop settings. Sign in at `/admin` and load
the demo data or save Settings once.

### 11e. Customers still see an old photo
Browsers keep photos for 30 days. Give the new photo a new file name
(DEPLOYMENT.md §4).

### 12. Page is blank or stuck on "Loading..."
- On a slow connection the first visit can take a minute. The logo and
  "Loading..." are shown while the app downloads.
- Open Chrome DevTools (F12) → **Console** and read the first red error.
- In demo mode, check the emulators are still running (Terminal 1).
- After a deployment, hard refresh (Ctrl+Shift+R / Cmd+Shift+R).

### 13. Refreshing `/menu` on the live site shows 404
`firebase.json` must keep the `rewrites` rule (`"source": "**"` → `/index.html`).
Redeploy hosting.

### 14. Phone cannot open the demo on Wi-Fi
Use the computer's LAN IP, not `localhost`. Make the emulators listen on
`0.0.0.0` and allow Node/Java through the firewall for private networks
(INSTALLATION.md, "Test on your phone").

### 15. Grey banner at the bottom: "Running in emulator mode…"
The Firebase Auth SDK adds this banner in demo mode only. It can cover the
bottom few pixels of the page. Scroll a little to reach buttons under it.
The banner never appears in connected mode.

### 16. WhatsApp button does nothing
The business WhatsApp number is empty or invalid. Set it in
**Admin → Settings** (Malaysian mobile, e.g. 012-345 6789). On a computer
without WhatsApp installed, wa.me opens WhatsApp Web instead.
