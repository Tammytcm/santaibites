import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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
import '../theme/app_colors.dart';
import '../utils/page_reload.dart';
import '../widgets/layout.dart';
import '../widgets/shells.dart';
import '../widgets/states.dart';
import 'admin_area.dart' deferred as admin;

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
      // _AccessGate shows "Checking access…" or "The connection is slow".
      if (operator.state == OperatorState.loading || operator.state == OperatorState.unreachable) return null;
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
          GoRoute(path: '/orders', redirect: (c, s) => '/my-order'),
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
        builder: (context, state, child) => _AdminCode(() => admin.publicShell(child)),
        routes: [
          GoRoute(
            path: '/admin/login',
            pageBuilder: (c, s) => page(s, _AccessGate(child: _AdminCode(() => admin.login(s.uri.queryParameters['from'])))),
          ),
          GoRoute(path: '/admin/forgot-password', pageBuilder: (c, s) => page(s, _AdminCode(() => admin.forgotPassword()))),
        ],
      ),

      // ---------------- admin portal (operators only) ----------------
      ShellRoute(
        builder: (context, state, child) => _AdminCode(() => admin.portalShell(state.uri.path, _AccessGate(child: child))),
        routes: [
          GoRoute(path: '/admin', pageBuilder: (c, s) => page(s, _AdminCode(() => admin.dashboard()))),
          GoRoute(
            path: '/admin/orders',
            pageBuilder: (c, s) => page(s, _AdminCode(() => admin.orders(s.uri))),
            routes: [
              GoRoute(path: ':orderId', pageBuilder: (c, s) => page(s, _AdminCode(() => admin.orderDetail(s.pathParameters['orderId']!)))),
            ],
          ),
          GoRoute(
            path: '/admin/menu',
            pageBuilder: (c, s) => page(s, _AdminCode(() => admin.menu())),
            routes: [
              GoRoute(path: 'new', pageBuilder: (c, s) => page(s, _AdminCode(() => admin.menuItem(null)))),
              GoRoute(path: ':itemId', pageBuilder: (c, s) => page(s, _AdminCode(() => admin.menuItem(
                  s.pathParameters['itemId'], markAvailable: s.uri.queryParameters['available'] == '1')))),
            ],
          ),
          GoRoute(path: '/admin/business', pageBuilder: (c, s) => page(s, _AdminCode(() => admin.business()))),
          GoRoute(path: '/admin/delivery', redirect: (c, s) => '/admin/orders'),
          GoRoute(path: '/admin/records', pageBuilder: (c, s) => page(s, _AdminCode(() => admin.records()))),
          GoRoute(path: '/admin/settings', pageBuilder: (c, s) => page(s, _AdminCode(() => admin.settings()))),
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
    if (state == OperatorState.unreachable) return Center(child: SlowView(onRetry: context.read<OperatorSession>().retry));
    return child;
  }
}

/// Downloads the admin code the first time an /admin page is opened, then
/// shows [builder]. Customers never download it.
class _AdminCode extends StatefulWidget {
  const _AdminCode(this.builder);
  final Widget Function() builder;

  @override
  State<_AdminCode> createState() => _AdminCodeState();
}

class _AdminCodeState extends State<_AdminCode> {
  static bool _loaded = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (!_loaded) _load();
  }

  Future<void> _load() async {
    try {
      await admin.loadLibrary();
      _loaded = true;
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_loaded) return widget.builder();
    // "Try again" reloads the page: after a deploy an old page cannot find its
    // old admin file any more, and a reload fetches the new version.
    return Material(
      color: AppColors.paper,
      child: Center(child: _failed ? const SlowView(onRetry: reloadPage) : const LoadingView()),
    );
  }
}
