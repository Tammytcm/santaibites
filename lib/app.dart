import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase/firebase_setup.dart';
import 'routing/app_router.dart';
import 'services/admin_repository.dart';
import 'services/demo_data_service.dart';
import 'services/order_repository.dart';
import 'state/admin_data.dart';
import 'state/cart_controller.dart';
import 'state/customer_session.dart';
import 'state/operator_session.dart';
import 'state/shop_data.dart';
import 'theme/app_theme.dart';

/// Root widget: creates the shared services/state once and provides them to
/// every screen (package:provider).
class SantaiBitesApp extends StatefulWidget {
  const SantaiBitesApp({super.key, required this.firebase, required this.prefs});
  final FirebaseServices firebase;
  final SharedPreferences prefs;

  @override
  State<SantaiBitesApp> createState() => _SantaiBitesAppState();
}

class _SantaiBitesAppState extends State<SantaiBitesApp> {
  late final OperatorSession _operator = OperatorSession(widget.firebase.adminAuth, widget.firebase.adminDb);
  late final GoRouter _router = buildRouter(_operator);

  @override
  Widget build(BuildContext context) {
    final fb = widget.firebase;
    return MultiProvider(
      providers: [
        // customer side
        ChangeNotifierProvider(create: (_) => CustomerSession(fb.customerAuth)),
        ChangeNotifierProvider(create: (_) => ShopData(fb.customerDb)),
        ChangeNotifierProvider(create: (_) => CartController(widget.prefs)),
        Provider(create: (_) => OrderRepository(fb.customerDb)),
        // admin side
        ChangeNotifierProvider.value(value: _operator),
        ChangeNotifierProvider(create: (_) => AdminData(AdminRepository(fb.adminDb), _operator)),
        Provider(create: (_) => DemoDataService(fb.adminDb)),
      ],
      child: MaterialApp.router(
        title: 'Santai Bites',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: _router,
      ),
    );
  }
}
