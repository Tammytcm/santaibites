import 'package:firebase_core/firebase_core.dart';

/// Fake settings for the local emulator. Project IDs that start with "demo-"
/// never connect to real Google servers, so nothing here is secret.
class DemoFirebaseOptions {
  DemoFirebaseOptions._();

  static const projectId = 'demo-santai-bites';

  static const web = FirebaseOptions(
    apiKey: 'demo-api-key',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: projectId,
    authDomain: '$projectId.firebaseapp.com',
  );
}
