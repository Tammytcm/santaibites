import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../firebase/firebase_setup.dart';
import '../screens/admin/business_screen.dart';
import '../screens/admin/dashboard_screen.dart';
import '../screens/admin/forgot_password_screen.dart';
import '../screens/admin/login_screen.dart';
import '../screens/admin/menu_item_form_screen.dart';
import '../screens/admin/menu_management_screen.dart';
import '../screens/admin/order_detail_screen.dart';
import '../screens/admin/orders_screen.dart';
import '../screens/admin/records_screen.dart';
import '../screens/admin/settings_screen.dart';
import '../services/admin_repository.dart';
import '../services/demo_data_service.dart';
import '../state/admin_data.dart';
import '../state/operator_session.dart';
import '../widgets/admin_shells.dart';

// Everything that only the admin site needs. app_router.dart loads this file
// "deferred": the browser downloads it when /admin is opened, so customers
// never wait for it. Do not import admin screens anywhere else.

Widget publicShell(Widget child) => AdminPublicShell(child: child);

/// The admin pages with their live data.
Widget portalShell(String location, Widget child) => MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (c) => AdminData(AdminRepository(c.read<FirebaseServices>().adminDb), c.read<OperatorSession>()),
        ),
        Provider(create: (c) => DemoDataService(c.read<FirebaseServices>().adminDb)),
      ],
      child: AdminShell(location: location, child: child),
    );

Widget login(String? from) => AdminLoginScreen(redirectTo: from);
Widget forgotPassword() => const ForgotPasswordScreen();
Widget dashboard() => const DashboardScreen();
Widget orders(Uri uri) => OrdersScreen(key: ValueKey(uri.toString()), initialStatus: uri.queryParameters['status']);
Widget orderDetail(String id) => OrderDetailScreen(orderId: id);
Widget menu() => const MenuManagementScreen();
Widget menuItem(String? id, {bool markAvailable = false}) => MenuItemFormScreen(itemId: id, markAvailable: markAvailable);
Widget business() => const BusinessScreen();
Widget records() => const RecordsScreen();
Widget settings() => const SettingsScreen();
