import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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

const greenEdge = BorderSide(color: AppColors.darkGreen, width: 2);

/// Tan bar at the top: logo, brand name, optional button, and the tabs below.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.homePath, required this.maxWidth, this.trailing, this.tabs});
  final String homePath;
  final double maxWidth;
  final Widget? trailing;
  final Widget? tabs;

  @override
  Widget build(BuildContext context) {
    final pad = pagePadding(context);
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(color: AppColors.tan, border: Border(bottom: greenEdge)),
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
class TopTab extends StatelessWidget {
  const TopTab({super.key, required this.tab, required this.active});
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
          AppHeader(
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
                  TopTab(tab: t, active: t.matches(location) && !location.endsWith('/confirmation')),
              ]),
            ),
          ),
          Expanded(child: PageFooter(text: isDemo ? 'Prototype. Demo menu and prices.' : null, child: child)),
        ]),
      ),
    );
  }
}
