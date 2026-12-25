import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/admin_data.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'brand_logo.dart';
import 'layout.dart';
import 'shells.dart';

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
          TopTab(key: i == activeIndex ? _activeKey : null, tab: widget.tabs[i], active: i == activeIndex),
        ],
      ]),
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
                AppHeader(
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
      decoration: const BoxDecoration(color: AppColors.tan, border: Border(right: greenEdge)),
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
                    decoration: const BoxDecoration(color: AppColors.tan, border: Border(right: greenEdge)),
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
                const AppHeader(homePath: '/admin/login', maxWidth: AppSpacing.customerMaxWidth),
                Expanded(child: child),
              ]),
      ),
    );
  }
}
