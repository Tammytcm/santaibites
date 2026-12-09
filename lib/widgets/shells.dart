import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../state/cart_controller.dart';
import '../state/shop_data.dart';
import '../theme/app_colors.dart';
import 'brand_logo.dart';

class NavTab {
  const NavTab(this.label, this.path, this.icon, {this.matchPrefixes = const []});
  final String label;
  final String path;
  final IconData icon;
  final List<String> matchPrefixes;

  bool matches(String location) =>
      location == path || matchPrefixes.any((p) => location == p || location.startsWith('$p/'));
}

/// Thin top strip + logo row + optional "Customer site | Admin portal" switch.
class _Header extends StatelessWidget {
  const _Header({required this.trailing, required this.isAdmin, this.notice});
  final Widget trailing;
  final bool isAdmin;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: double.infinity,
        color: AppColors.cream,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        child: Text(
          notice ?? '● ONLINE ORDERING · GHEDUP / UUM',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10.5, letterSpacing: 1, fontWeight: FontWeight.w600, color: AppColors.textMuted),
        ),
      ),
      Container(
        color: AppColors.surface,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: () => context.go(isAdmin ? '/admin' : '/'),
                child: const FittedBox(fit: BoxFit.scaleDown, child: BrandLogo()),
              ),
            ),
          ),
          trailing,
        ]),
      ),
      if (AppConfig.showPreviewSwitch)
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(children: [
            const Expanded(
              child: Text('PREVIEW SIDE',
                  style: TextStyle(fontSize: 10.5, letterSpacing: 1, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
            ),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: AppColors.primary,
                selectedForegroundColor: Colors.white,
                foregroundColor: AppColors.textDark,
                side: const BorderSide(color: AppColors.border),
                visualDensity: VisualDensity.compact,
                textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              segments: const [
                ButtonSegment(value: false, label: Text('Customer site')),
                ButtonSegment(value: true, label: Text('Admin portal')),
              ],
              selected: {isAdmin},
              onSelectionChanged: (s) => context.go(s.first ? '/admin' : '/'),
            ),
          ]),
        ),
    ]);
  }
}

/// Horizontal tab bar (Home · Menu · My order · Help / admin sections).
/// On narrow phones it scrolls sideways and keeps the active tab in view.
class _TabBar extends StatefulWidget {
  const _TabBar({required this.tabs, required this.location});
  final List<NavTab> tabs;
  final String location;

  @override
  State<_TabBar> createState() => _TabBarState();
}

class _TabBarState extends State<_TabBar> {
  final _activeKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _revealActive();
  }

  @override
  void didUpdateWidget(_TabBar old) {
    super.didUpdateWidget(old);
    if (old.location != widget.location) _revealActive();
  }

  void _revealActive() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _activeKey.currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(ctx, alignment: 0.5, duration: const Duration(milliseconds: 200));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeIndex = widget.tabs.indexWhere((t) => t.matches(widget.location));
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border), bottom: BorderSide(color: AppColors.border)),
      ),
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: [
          for (var i = 0; i < widget.tabs.length; i++)
            _TabButton(key: i == activeIndex ? _activeKey : null, tab: widget.tabs[i], active: i == activeIndex),
        ]),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({super.key, required this.tab, required this.active});
  final NavTab tab;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: active,
      button: true,
      label: tab.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => context.go(tab.path),
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: active ? AppColors.primary : Colors.transparent, width: 3)),
          ),
          alignment: Alignment.center,
          child: Text(tab.label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: active ? AppColors.primary : AppColors.textDark,
              )),
        ),
      ),
    );
  }
}

/// Layout for all customer pages.
class CustomerShell extends StatelessWidget {
  const CustomerShell({super.key, required this.child, required this.location});
  final Widget child;
  final String location;

  static const tabs = [
    NavTab('Home', '/', Icons.home_outlined),
    NavTab('Menu', '/menu', Icons.restaurant_menu, matchPrefixes: ['/menu']),
    NavTab('My order', '/my-order', Icons.receipt_long, matchPrefixes: ['/my-order', '/order', '/orders']),
    NavTab('Help', '/help', Icons.help_outline),
  ];

  @override
  Widget build(BuildContext context) {
    final count = context.select<CartController, int>((c) => c.itemCount);
    final isDemo = context.select<ShopData, bool>((s) => s.settings.isDemo);
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          _Header(
            isAdmin: false,
            notice: isDemo ? '● PROTOTYPE · DEMO MENU & PRICES · GHEDUP / UUM' : null,
            trailing: Semantics(
              button: true,
              label: 'Shopping cart, $count ${count == 1 ? 'item' : 'items'}',
              excludeSemantics: true,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.cream,
                  side: const BorderSide(color: AppColors.borderWarm),
                  foregroundColor: AppColors.textDark,
                ),
                onPressed: () => context.go('/cart'),
                icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                label: Text('Cart ($count)'),
              ),
            ),
          ),
          _TabBar(tabs: tabs, location: location),
          Expanded(child: child),
        ]),
      ),
    );
  }
}

/// Layout for all admin pages (after sign-in).
class AdminShell extends StatelessWidget {
  const AdminShell({super.key, required this.child, required this.location, required this.onAccount});
  final Widget child;
  final String location;
  final VoidCallback onAccount;

  static const tabs = [
    NavTab('Dashboard', '/admin', Icons.dashboard_outlined),
    NavTab('Orders', '/admin/orders', Icons.receipt_long, matchPrefixes: ['/admin/orders']),
    NavTab('Menu', '/admin/menu', Icons.restaurant_menu, matchPrefixes: ['/admin/menu']),
    NavTab('Business', '/admin/business', Icons.storefront),
    NavTab('Delivery', '/admin/delivery', Icons.delivery_dining),
    NavTab('Records', '/admin/records', Icons.table_chart_outlined),
    NavTab('Settings', '/admin/settings', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          _Header(
            isAdmin: true,
            notice: '● ADMIN PORTAL · SANTAI BITES OPERATORS ONLY',
            trailing: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.cream,
                side: const BorderSide(color: AppColors.borderWarm),
                foregroundColor: AppColors.textDark,
              ),
              onPressed: onAccount,
              icon: const Icon(Icons.person_outline, size: 18),
              label: const Text('Account'),
            ),
          ),
          _TabBar(tabs: tabs, location: location),
          Expanded(child: child),
        ]),
      ),
    );
  }
}

/// Layout for admin login / password reset (no admin tabs).
class AdminPublicShell extends StatelessWidget {
  const AdminPublicShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          _Header(
            isAdmin: true,
            notice: '● ADMIN PORTAL · SANTAI BITES OPERATORS ONLY',
            trailing: OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.cream,
                side: const BorderSide(color: AppColors.borderWarm),
                foregroundColor: AppColors.textDark,
              ),
              onPressed: () => context.go('/'),
              child: const Text('Customer site'),
            ),
          ),
          const Divider(),
          Expanded(child: child),
        ]),
      ),
    );
  }
}
