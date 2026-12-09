import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../config/app_config.dart';
import '../firebase_options.dart';
import 'demo_firebase_options.dart';

/// Everything the app needs from Firebase.
///
/// We start TWO Firebase "app instances" with the same settings:
///  * customer – signs in anonymously (guest ordering, no registration);
///  * admin    – signs in with operator email + password.
/// Each keeps its own login in the browser, so the same browser can show the
/// customer site and the admin portal without one logging the other out.
class FirebaseServices {
  FirebaseServices({
    required this.customerAuth,
    required this.customerDb,
    required this.adminAuth,
    required this.adminDb,
  });

  final FirebaseAuth customerAuth;
  final FirebaseFirestore customerDb;
  final FirebaseAuth adminAuth;
  final FirebaseFirestore adminDb;

  static Future<FirebaseServices> initialise() async {
    final options = AppConfig.useEmulator ? DemoFirebaseOptions.web : DefaultFirebaseOptions.currentPlatform;

    // In demo mode each app is pointed at the emulators straight after it is
    // created. Note: on the web, Auth restores a saved login while
    // initializeApp runs, before this line. web/index.html therefore sends
    // requests made with the fake "demo-api-key" to the local Auth emulator.
    final customerApp = await Firebase.initializeApp(options: options);
    final customerAuth = FirebaseAuth.instanceFor(app: customerApp);
    if (AppConfig.useEmulator) await _connectAuth(customerAuth);

    final adminApp = await Firebase.initializeApp(name: 'admin', options: options);
    final adminAuth = FirebaseAuth.instanceFor(app: adminApp);
    if (AppConfig.useEmulator) await _connectAuth(adminAuth);

    final services = FirebaseServices(
      customerAuth: customerAuth,
      customerDb: FirebaseFirestore.instanceFor(app: customerApp),
      adminAuth: adminAuth,
      adminDb: FirebaseFirestore.instanceFor(app: adminApp),
    );
    if (AppConfig.useEmulator) {
      for (final db in [services.customerDb, services.adminDb]) {
        db.useFirestoreEmulator(AppConfig.emulatorHost, AppConfig.firestoreEmulatorPort);
      }
    }
    return services;
  }

  static Future<void> _connectAuth(FirebaseAuth auth) =>
      auth.useAuthEmulator(AppConfig.emulatorHost, AppConfig.authEmulatorPort);
}
