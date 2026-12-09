import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../screens/admin/business_screen.dart';
import '../screens/admin/dashboard_screen.dart';
import '../screens/admin/delivery_screen.dart';
import '../screens/admin/forgot_password_screen.dart';
import '../screens/admin/login_screen.dart';
import '../screens/admin/menu_item_form_screen.dart';
import '../screens/admin/menu_management_screen.dart';
import '../screens/admin/order_detail_screen.dart';
import '../screens/admin/orders_screen.dart';
import '../screens/admin/records_screen.dart';
import '../screens/admin/settings_screen.dart';
import '../screens/customer/cart_screen.dart';
import '../screens/customer/checkout_screen.dart';
import '../screens/customer/confirmation_screen.dart';
import '../screens/customer/help_screen.dart';
import '../screens/customer/home_screen.dart';
import '../screens/customer/item_detail_screen.dart';
import '../screens/customer/menu_screen.dart';
import '../screens/customer/my_orders_screens.dart';
import '../screens/customer/order_tracking_screen.dart';
import '../state/operator_session.dart';
import '../widgets/layout.dart';
import '../widgets/shells.dart';
import '../widgets/states.dart';

/// All pages and their web addresses (URLs). Every page can be refreshed or
/// opened directly from a link.
GoRouter buildRouter(OperatorSession operator) {
  NoTransitionPage<void> page(GoRouterState s, Widget child) => NoTransitionPage(key: s.pageKey, child: child);

  return GoRouter(
    refreshListenable: operator,
    redirect: (context, state) {
      final path = state.uri.path;
      if (!path.startsWith('/admin')) return null;
      final public = path == '/admin/login' || path == '/admin/forgot-password';
      if (operator.state == OperatorState.loading) return null; // the shell shows "Checking access…"
      if (public) {
        if (path == '/admin/login' && operator.isOperator) return state.uri.queryParameters['from'] ?? '/admin';
        return null;
      }
      if (!operator.isOperator) return Uri(path: '/admin/login', queryParameters: {'from': state.uri.toString()}).toString();
      return null;
    },
    errorPageBuilder: (context, state) => NoTransitionPage(
      child: CustomerShell(
        location: state.uri.path,
        child: PageBody(children: [
          EmptyView(
            icon: Icons.explore_off_outlined,
            title: 'Page not found',
            message: 'The link may be wrong or outdated.',
            action: FilledButton(onPressed: () => context.go('/'), child: const Text('Go to home')),
          ),
        ]),
      ),
    ),
    routes: [
      // ---------------- customer site ----------------
      ShellRoute(
        builder: (context, state, child) => CustomerShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/', pageBuilder: (c, s) => page(s, const HomeScreen())),
          GoRoute(
            path: '/menu',
            pageBuilder: (c, s) => page(s, MenuScreen(key: ValueKey(s.uri.toString()), initialCategory: s.uri.queryParameters['category'])),
            routes: [
              GoRoute(path: ':itemId', pageBuilder: (c, s) => page(s, ItemDetailScreen(itemId: s.pathParameters['itemId']!))),
            ],
          ),
          GoRoute(path: '/cart', pageBuilder: (c, s) => page(s, const CartScreen())),
          GoRoute(path: '/checkout', pageBuilder: (c, s) => page(s, const CheckoutScreen())),
          GoRoute(path: '/my-order', pageBuilder: (c, s) => page(s, const MyOrderScreen())),
          GoRoute(path: '/orders', pageBuilder: (c, s) => page(s, const OrderHistoryScreen())),
          GoRoute(
            path: '/order/:orderId',
            pageBuilder: (c, s) => page(s, OrderTrackingScreen(orderId: s.pathParameters['orderId']!)),
            routes: [
              GoRoute(
                path: 'confirmation',
                pageBuilder: (c, s) => page(s, ConfirmationScreen(orderId: s.pathParameters['orderId']!)),
              ),
            ],
          ),
          GoRoute(path: '/help', pageBuilder: (c, s) => page(s, const HelpScreen())),
        ],
      ),

      // ---------------- admin: sign-in pages ----------------
      ShellRoute(
        builder: (context, state, child) => AdminPublicShell(child: child),
        routes: [
          GoRoute(
            path: '/admin/login',
            pageBuilder: (c, s) => page(s, _AccessGate(child: AdminLoginScreen(redirectTo: s.uri.queryParameters['from']))),
          ),
          GoRoute(path: '/admin/forgot-password', pageBuilder: (c, s) => page(s, const ForgotPasswordScreen())),
        ],
      ),

      // ---------------- admin portal (operators only) ----------------
      ShellRoute(
        builder: (context, state, child) => AdminShell(
          location: state.uri.path,
          onAccount: () => context.go('/admin/settings'),
          child: _AccessGate(child: child),
        ),
        routes: [
          GoRoute(path: '/admin', pageBuilder: (c, s) => page(s, const DashboardScreen())),
          GoRoute(
            path: '/admin/orders',
            pageBuilder: (c, s) => page(s, OrdersScreen(key: ValueKey(s.uri.toString()), initialStatus: s.uri.queryParameters['status'])),
            routes: [
              GoRoute(path: ':orderId', pageBuilder: (c, s) => page(s, OrderDetailScreen(orderId: s.pathParameters['orderId']!))),
            ],
          ),
          GoRoute(
            path: '/admin/menu',
            pageBuilder: (c, s) => page(s, const MenuManagementScreen()),
            routes: [
              GoRoute(path: 'new', pageBuilder: (c, s) => page(s, const MenuItemFormScreen())),
              GoRoute(path: ':itemId', pageBuilder: (c, s) => page(s, MenuItemFormScreen(itemId: s.pathParameters['itemId']))),
            ],
          ),
          GoRoute(path: '/admin/business', pageBuilder: (c, s) => page(s, const BusinessScreen())),
          GoRoute(path: '/admin/delivery', pageBuilder: (c, s) => page(s, const DeliveryScreen())),
          GoRoute(path: '/admin/records', pageBuilder: (c, s) => page(s, const RecordsScreen())),
          GoRoute(path: '/admin/settings', pageBuilder: (c, s) => page(s, const SettingsScreen())),
        ],
      ),
    ],
  );
}

/// Shows a loading state while the operator login is being checked.
class _AccessGate extends StatelessWidget {
  const _AccessGate({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final state = context.select<OperatorSession, OperatorState>((s) => s.state);
    if (state == OperatorState.loading) return const LoadingView(message: 'Checking access…');
    return child;
  }
}
