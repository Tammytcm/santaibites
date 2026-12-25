import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'firebase/firebase_setup.dart';
import 'theme/app_theme.dart';
import 'utils/page_reload.dart';
import 'widgets/states.dart';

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
    debugPrint('Santai Bites could not start: $e');
    runApp(const StartProblemApp());
  }
}

/// Shown instead of a blank page when Firebase cannot start, usually because
/// its files could not be downloaded. The technical reason is only printed in
/// the browser console (F12).
class StartProblemApp extends StatelessWidget {
  const StartProblemApp({super.key, this.onRetry = reloadPage});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Santai Bites',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: Scaffold(body: Center(child: SingleChildScrollView(child: SlowView(onRetry: onRetry)))),
      );
}
