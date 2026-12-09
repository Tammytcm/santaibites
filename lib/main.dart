import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'config/app_config.dart';
import 'firebase/firebase_setup.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

/// Entry point. Starts Firebase, then the app.
/// Demo mode:      flutter run -d chrome --dart-define=USE_EMULATOR=true
/// Connected mode: flutter run -d chrome
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy(); // clean links like /menu instead of /#/menu

  try {
    final firebase = await FirebaseServices.initialise();
    final prefs = await SharedPreferences.getInstance();
    runApp(SantaiBitesApp(firebase: firebase, prefs: prefs));
  } catch (e) {
    runApp(SetupProblemApp(error: e.toString()));
  }
}

/// Shown instead of a blank page when Firebase cannot start.
class SetupProblemApp extends StatelessWidget {
  const SetupProblemApp({super.key, required this.error});
  final String error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Santai Bites – setup needed',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.build_circle_outlined, size: 48, color: AppColors.primary),
                const SizedBox(height: 12),
                const Text('Santai Bites is not connected yet', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(
                  AppConfig.useEmulator
                      ? 'Demo mode could not start. Is the Firebase Emulator running? (firebase emulators:start)'
                      : 'Run "flutterfire configure" (see docs/FIREBASE_SETUP.md), or start demo mode with '
                          '--dart-define=USE_EMULATOR=true.',
                ),
                const SizedBox(height: 12),
                SelectableText('Details: $error', style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
