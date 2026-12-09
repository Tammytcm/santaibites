/// App-wide switches, set with --dart-define when running or building.
///
///   flutter run -d chrome --dart-define=USE_EMULATOR=true
///     -> "Demo mode": uses the local Firebase Emulator Suite with the fake
///        project "demo-santai-bites". No Firebase account or internet needed.
///
///   flutter run -d chrome
///     -> "Connected mode": uses your real Firebase project
///        (lib/firebase_options.dart, created by `flutterfire configure`).
class AppConfig {
  AppConfig._();

  static const bool useEmulator = bool.fromEnvironment('USE_EMULATOR');

  /// Host where the emulators run. Use your computer's LAN IP to test the
  /// emulator from a phone on the same Wi-Fi.
  static const String emulatorHost = String.fromEnvironment('EMULATOR_HOST', defaultValue: 'localhost');
  static const int authEmulatorPort = 9099;
  static const int firestoreEmulatorPort = 8080;

  /// Shows the "Customer site | Admin portal" switch from the storyboard.
  /// Useful for demonstrations and usability testing. Set to false for a
  /// customer-only public launch: --dart-define=SHOW_PREVIEW_SWITCH=false
  static const bool showPreviewSwitch = bool.fromEnvironment('SHOW_PREVIEW_SWITCH', defaultValue: true);

  /// How many recent orders the admin screens load (newest first).
  static const int adminOrderLimit = 300;
}
