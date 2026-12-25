import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/admin_data.dart';
import '../state/cart_controller.dart';
import '../state/shop_data.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'brand_logo.dart';
import 'layout.dart';

class NavTab {
  const NavTab(this.label, this.path, {this.matchPrefixes = const []});
  final String label;
  final String path;
  final List<String> matchPrefixes;

  bool matches(String location) =>
      location == path || matchPrefixes.any((p) => location == p || location.startsWith('$p/'));
}

const _greenEdge = BorderSide(color: AppColors.darkGreen, width: 2);

/// Tan bar at the top: logo, brand name, optional button, and the tabs below.
class _Header extends StatelessWidget {
  const _Header({required this.homePath, required this.maxWidth, this.trailing, this.tabs});
  final String homePath;
  final double maxWidth;
  final Widget? trailing;
  final Widget? tabs;

  @override
  Widget build(BuildContext context) {
    final pad = pagePadding(context);
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(color: AppColors.tan, border: Border(bottom: _greenEdge)),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: EdgeInsets.fromLTRB(pad, 12, pad, tabs == null ? 12 : 6),
            child: Row(children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Semantics(
                    button: true,
                    label: 'Santai Bites home',
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: () => context.go(homePath),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          BrandLogo(width: 60),
                          SizedBox(width: 12),
                          BrandName(fontSize: 30),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 12), trailing!],
            ]),
          ),
          ?tabs,
        ]),
      ),
    );
  }
}

/// One tab of the top bar: the selected tab has a thick line below it.
class _TopTab extends StatelessWidget {
  const _TopTab({super.key, required this.tab, required this.active});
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
          constraints: const BoxConstraints(minHeight: 46, minWidth: AppSpacing.minTouch),
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 7),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: active ? AppColors.olive : Colors.transparent, width: 4)),
          ),
          child: Text(tab.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: AppColors.darkGreen,
              )),
        ),
      ),
    );
  }
}

/// Admin tabs on small screens. They scroll sideways, and the selected tab
/// stays in view.
class _ScrollingTabs extends StatefulWidget {
  const _ScrollingTabs({required this.tabs, required this.location});
  final List<NavTab> tabs;
  final String location;

  @override
  State<_ScrollingTabs> createState() => _ScrollingTabsState();
}

class _ScrollingTabsState extends State<_ScrollingTabs> {
  final _activeKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _revealActive();
  }

  @override
  void didUpdateWidget(_ScrollingTabs old) {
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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: pagePadding(context) - 6),
      child: Row(children: [
        for (var i = 0; i < widget.tabs.length; i++) ...[
          if (i > 0) const SizedBox(width: 14),
          _TopTab(key: i == activeIndex ? _activeKey : null, tab: widget.tabs[i], active: i == activeIndex),
        ],
      ]),
    );
  }
}

/// Layout for all customer pages.
class CustomerShell extends StatelessWidget {
  const CustomerShell({super.key, required this.child, required this.location});
  final Widget child;
  final String location;

  static const tabs = [
    NavTab('Home', '/'),
    NavTab('Menu', '/menu', matchPrefixes: ['/menu']),
    NavTab('My order', '/my-order', matchPrefixes: ['/my-order', '/order', '/orders']),
    NavTab('Help', '/help'),
  ];

  @override
  Widget build(BuildContext context) {
    final count = context.select<CartController, int>((c) => c.itemCount);
    final isDemo = context.select<ShopData, bool>((s) => s.settings.isDemo);
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          _Header(
            homePath: '/',
            maxWidth: AppSpacing.customerMaxWidth,
            trailing: Semantics(
              button: true,
              label: 'Cart, $count ${count == 1 ? 'item' : 'items'}',
              excludeSemantics: true,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.paper,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: () => context.go('/cart'),
                icon: const Icon(Icons.shopping_bag_outlined, size: 24),
                label: Text('$count'),
              ),
            ),
            tabs: Padding(
              padding: EdgeInsets.symmetric(horizontal: pagePadding(context)),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                for (final t in tabs) // No tab is selected on the "Thank you" page.
                  _TopTab(tab: t, active: t.matches(location) && !location.endsWith('/confirmation')),
              ]),
            ),
          ),
          Expanded(child: PageFooter(text: isDemo ? 'Prototype. Demo menu and prices.' : null, child: child)),
        ]),
      ),
    );
  }
}

/// Layout for all admin pages (after sign-in): sidebar on iPad and larger,
/// tabs at the top on smaller screens.
class AdminShell extends StatelessWidget {
  const AdminShell({super.key, required this.child, required this.location});
  final Widget child;
  final String location;

  static const tabs = [
    NavTab('Dashboard', '/admin'),
    NavTab('Orders', '/admin/orders', matchPrefixes: ['/admin/orders']),
    NavTab('Menu', '/admin/menu', matchPrefixes: ['/admin/menu']),
    NavTab('Business', '/admin/business'),
    NavTab('Records', '/admin/records'),
    NavTab('Settings', '/admin/settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppSpacing.sidebarFrom;
    final isDemo = context.select<AdminData, bool>((d) => d.settings.isDemo);
    final page = PageFooter(text: isDemo ? 'Prototype. Demo menu and prices.' : null, child: child);
    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _Sidebar(tabs: tabs, location: location),
                Expanded(child: page),
              ])
            : Column(children: [
                _Header(
                  homePath: '/admin',
                  maxWidth: AppSpacing.adminMaxWidth,
                  tabs: _ScrollingTabs(tabs: tabs, location: location),
                ),
                Expanded(child: page),
              ]),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.tabs, required this.location});
  final List<NavTab> tabs;
  final String location;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSpacing.sidebarWidth,
      decoration: const BoxDecoration(color: AppColors.tan, border: Border(right: _greenEdge)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Center(child: BrandLogo(width: 92)),
          const SizedBox(height: 8),
          const Center(child: BrandName(fontSize: 25)),
          const SizedBox(height: 16),
          for (final t in tabs)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: _SideLink(tab: t, active: t.matches(location)),
            ),
        ]),
      ),
    );
  }
}

class _SideLink extends StatelessWidget {
  const _SideLink({required this.tab, required this.active});
  final NavTab tab;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSpacing.radiusSm);
    return Semantics(
      selected: active,
      button: true,
      label: tab.label,
      excludeSemantics: true,
      child: Material(
        color: active ? AppColors.darkGreen : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => context.go(tab.path),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Text(tab.label,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? Colors.white : AppColors.darkGreen,
                )),
          ),
        ),
      ),
    );
  }
}

/// Layout for admin sign-in and password reset (no admin tabs).
class AdminPublicShell extends StatelessWidget {
  const AdminPublicShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppSpacing.sidebarFrom;
    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  flex: 41,
                  child: Container(
                    decoration: const BoxDecoration(color: AppColors.tan, border: Border(right: _greenEdge)),
                    child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      BrandLogo(width: 216),
                      SizedBox(height: 18),
                      BrandName(fontSize: 48),
                    ]),
                  ),
                ),
                Expanded(flex: 59, child: Center(child: child)),
              ])
            : Column(children: [
                const _Header(homePath: '/admin/login', maxWidth: AppSpacing.customerMaxWidth),
                Expanded(child: child),
              ]),
      ),
    );
  }
}
