# Installation guide (Windows and macOS, beginner level)

This guide takes you from an empty computer to the app running in **demo mode**.
Demo mode runs entirely on your own computer, using the Firebase Emulator Suite
and a fake project called `demo-santai-bites`. It needs no Firebase account,
and no billing. It does need internet: the browser takes the Flutter engine and
the Firebase files from Google.

When demo mode works, follow [FIREBASE_SETUP.md](FIREBASE_SETUP.md) to connect
a real Firebase project.

Versions used to build and test this project:

| Tool | Version used |
|---|---|
| Flutter | 3.50.2 (stable channel) |
| Dart | bundled with Flutter |
| Node.js | 22 LTS |
| Java | 21 (needed by the Firestore emulator) |
| Firebase CLI (`firebase-tools`) | latest from npm |

Newer versions will *probably* work. If something breaks, compare with this table first.

---

## Part A: Install the tools

### A1. Git

- **Windows:** download from <https://git-scm.com/download/win> and keep the default options.
- **macOS:** open **Terminal** and run `xcode-select --install`. This installs Git.

Check it worked:

```bash
git --version
```

### A2. Flutter SDK

Follow the official guide for your system:
<https://docs.flutter.dev/get-started/install>. Choose **Web** as the target.

- **Windows:** unzip Flutter to a simple path **without spaces**, such as
  `C:\src\flutter`. Add `C:\src\flutter\bin` to your **Path** environment
  variable. Search the Start menu for "Edit the system environment variables",
  then Environment Variables → Path → New.
- **macOS:** unzip to e.g. `~/development/flutter` and add
  `export PATH="$HOME/development/flutter/bin:$PATH"` to `~/.zshrc`. Then open
  a new Terminal.

Check:

```bash
flutter doctor
```

You need a ✓ next to **Flutter** and **Chrome**. Android Studio and Xcode
warnings can be ignored, because this project is web-only.

### A3. Google Chrome

Install from <https://www.google.com/chrome/> if you don't have it.

### A4. Node.js (LTS)

Download the **LTS** installer from <https://nodejs.org>. Check:

```bash
node --version
```

### A5. Java (for the Firestore emulator)

Install **Temurin 21 (LTS)** from <https://adoptium.net>.

- Windows: tick "Set JAVA_HOME" and "Add to PATH" in the installer.
- macOS: use the `.pkg` installer.

Check:

```bash
java -version
```

### A6. Firebase CLI

```bash
npm install -g firebase-tools
```

On macOS, if you get `EACCES` permission errors, see TROUBLESHOOTING.md §1.
Check:

```bash
firebase --version
```

You do **not** need `firebase login` for demo mode.

### A7. A code editor (optional)

Visual Studio Code (<https://code.visualstudio.com>) with the **Flutter** extension.

---

## Part B: Get the project and its packages

1. Put the `santai_bites` folder somewhere simple, e.g. `Documents\santai_bites`.
   You can also clone it from your GitHub repository (see README → Git and GitHub).
2. Open a terminal **in that folder**. In VS Code: *Terminal → New Terminal*.
3. Download the Flutter packages:

```bash
flutter pub get
```

4. Optional, only for running the security-rules tests:

```bash
cd rules_test
npm install
cd ..
```

---

## Part C: Run in demo mode

You need **two terminals**, both opened in the project folder.

**Terminal 1: start the emulators** (leave it running):

```bash
firebase emulators:start --project demo-santai-bites
```

Wait until you see `All emulators ready!`. The Emulator UI is at
<http://localhost:4000>, where you can look at the data.

**Terminal 2: create the demo operator account** (once per emulator start,
because emulator data is cleared when it stops):

```bash
node tools/create_demo_operator.mjs
```

This creates `operator@santaibites.demo` with password `demo-only-123`
**inside the local emulator only**. To choose your own:

```bash
node tools/create_demo_operator.mjs you@example.com YourOwnPassw0rd
```

**Terminal 2: start the app:**

```bash
flutter run -d chrome --dart-define=USE_EMULATOR=true
```

Chrome opens the customer site. Then:

1. Open `/admin` (add it to the address in the browser) and sign in with the demo operator.
2. Go to **Settings → Load / reset demo data → Load demo data**.
3. Open the customer site in a second tab (the same address without `/admin`)
   and place an order. Accept it in the admin tab. The customer page updates
   by itself.

Tip: to see the customer and operator side by side, open the customer site in
a normal window and the admin portal in a second window.

### Keep demo data between emulator restarts (optional)

```bash
firebase emulators:start --project demo-santai-bites --import=./emulator-data --export-on-exit
```

`emulator-data/` is listed in `.gitignore`, so it is never committed.

### Test on your phone (same Wi-Fi, demo mode)

1. Find your computer's LAN IP address. On Windows run `ipconfig`; on macOS go
   to *System Settings → Wi-Fi → Details*. Example: `192.168.1.20`.
2. Make the emulators listen on the network. Add `"host": "0.0.0.0"` to the
   `auth`, `firestore` and `hosting` entries in `firebase.json` **on your
   computer only**, and do not commit that change.
3. Build and serve:

```bash
flutter build web --dart-define=USE_EMULATOR=true --dart-define=EMULATOR_HOST=192.168.1.20
```

```bash
firebase emulators:start --project demo-santai-bites
```

4. On the phone, open `http://192.168.1.20:5000`. Windows may ask to allow
   Node.js and Java through the firewall. Allow it for **private** networks only.

---

## Part D: Run the automated checks

```bash
flutter analyze
```

```bash
flutter test
```

Security rules tests. Run these in the `rules_test` folder; they start and
stop their own Firestore emulator, so stop Terminal 1 first:

```bash
cd rules_test
npm test
```
