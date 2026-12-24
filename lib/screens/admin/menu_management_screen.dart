import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/menu_category.dart';
import '../../models/menu_item.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../widgets/badges.dart';
import '../../widgets/inputs.dart';
import '../../widgets/layout.dart';
import '../../widgets/product_image.dart';
import '../../widgets/states.dart';

/// Menu management (Figure 12) – FR-09, FR-10.
/// Items are hidden instead of deleted so old orders keep their history.
class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  State<MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<MenuManagementScreen> {
  MenuCategory? _category;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    if (data.loading) return const LoadingView(message: 'Loading menu…');
    final categories = MenuCategory.all(data.menu.map((m) => m.category));
    final items = data.menu.where((m) => _category == null || m.category == _category).toList();
    return PageBody(maxWidth: 1000, children: [
      const PageHeader(eyebrow: 'Admin portal', title: 'Menu management', subtitle: 'Maintain prices, stock availability and what customers can see.'),
      Row(children: [
        Expanded(
          child: Text('${data.menu.length} menu items · ${categories.length} categories',
              style: const TextStyle(color: AppColors.textMuted)),
        ),
        FilledButton.icon(onPressed: () => context.go('/admin/menu/new'), icon: const Icon(Icons.add), label: const Text('Add item')),
      ]),
      gap12,
      FilterPills<MenuCategory?>(
        options: [null, ...categories],
        selected: _category,
        labelOf: (c) => c?.label ?? 'All',
        onSelected: (c) => setState(() => _category = c),
      ),
      gap12,
      if (items.isEmpty)
        EmptyView(
          icon: Icons.restaurant_menu,
          title: 'No menu items',
          message: 'Add your first item, or load the demo data in Settings.',
          action: FilledButton(onPressed: () => context.go('/admin/menu/new'), child: const Text('Add item')),
        )
      else
        Card(
          child: Column(children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const Divider(),
              _AdminMenuRow(item: items[i]),
            ],
          ]),
        ),
    ]);
  }
}

class _AdminMenuRow extends StatelessWidget {
  const _AdminMenuRow({required this.item});
  final MenuItem item;

  Future<void> _set(BuildContext context, {bool? available, bool? visible, required String done}) async {
    try {
      await context.read<AdminData>().repo.setMenuFlags(item.id, available: available, visible: visible);
      if (context.mounted) showMessage(context, done);
    } catch (e) {
      if (context.mounted) showMessage(context, friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final soldOut = !item.available || (item.stock != null && item.stock! <= 0);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ProductImage(name: item.name, category: item.category, imageAsset: item.imageAsset, imageUrl: item.imageUrl, size: 72, greyedOut: !item.canOrder),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.textMuted)),
            Text('${item.category.label} · ${Money.format(item.priceSen)} · Stock: ${item.stock ?? 'not tracked'}${item.isDemo ? ' · demo' : ''}',
                style: const TextStyle(fontSize: 13)),
            gap4,
            Wrap(spacing: 6, runSpacing: 6, children: [
              soldOut
                  ? const AppBadge(label: 'Sold out', tone: BadgeTone.danger, icon: Icons.block)
                  : const AppBadge(label: 'Available', tone: BadgeTone.success, icon: Icons.check),
              item.visible
                  ? const AppBadge(label: 'Visible', tone: BadgeTone.neutral, icon: Icons.visibility)
                  : const AppBadge(label: 'Hidden', tone: BadgeTone.warning, icon: Icons.visibility_off),
              if (item.featured) const AppBadge(label: 'Popular', tone: BadgeTone.brand, icon: Icons.star),
            ]),
            gap8,
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(onPressed: () => context.go('/admin/menu/${item.id}'), child: Text('Edit', semanticsLabel: 'Edit ${item.name}')),
              if (item.stock != null && item.stock! <= 0)
                OutlinedButton(onPressed: () => context.go('/admin/menu/${item.id}'), child: const Text('Restock'))
              else
                OutlinedButton(
                  style: OutlinedButton.styleFrom(backgroundColor: soldOut ? AppColors.successBg : AppColors.cream),
                  onPressed: () => _set(context,
                      available: soldOut,
                      done: soldOut ? '${item.name} is available again.' : '${item.name} marked sold out. Customers see it immediately.'),
                  child: Text(soldOut ? 'Mark available' : 'Mark sold out'),
                ),
              OutlinedButton(
                onPressed: () => _set(context,
                    visible: !item.visible,
                    done: item.visible ? '${item.name} hidden from customers.' : '${item.name} is visible to customers.'),
                child: Text(item.visible ? 'Hide' : 'Show'),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}
