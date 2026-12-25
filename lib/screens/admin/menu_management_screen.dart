import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/menu_category.dart';
import '../../models/menu_item.dart';
import '../../state/admin_data.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/badges.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/product_image.dart';
import '../../widgets/states.dart';

/// Menu items with their stock – FR-09, FR-10.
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
    if (data.error != null) return ErrorView(message: data.error!);
    final categories = MenuCategory.inUse(data.menu.map((m) => m.category));
    // The last item of a category can be deleted or moved.
    final selected = categories.contains(_category) ? _category : null;
    final items = data.menu.where((m) => selected == null || m.category == selected).toList();

    return AdminPage(children: [
      AdminTitle('Menu',
          trailing: FilledButton(onPressed: () => context.go('/admin/menu/new'), child: const Text('Add item'))),
      AdminTabs<MenuCategory?>(
        options: [null, ...categories],
        selected: selected,
        labelOf: (c) => c?.label ?? 'All',
        onSelected: (c) => setState(() => _category = c),
      ),
      const Text('Stock goes down when you accept an online order. Walk-in sales are not counted here.', style: adminSmall),
      if (items.isEmpty)
        const CustomerCard(children: [Text('No items yet. Tap "Add item" to add the first one.')])
      else
        AdminCardGrid(children: [for (final m in items) _ItemCard(key: ValueKey(m.id), item: m)]),
    ]);
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({super.key, required this.item});
  final MenuItem item;

  Future<void> _soldOut(BuildContext context) async {
    try {
      await context.read<AdminData>().repo.markSoldOut(item);
      if (context.mounted) showMessage(context, '${item.name} is sold out. Customers see it now.');
    } catch (e) {
      if (context.mounted) showMessage(context, friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = item.stockLabel;
    final wide = OutlinedButton.styleFrom(
      minimumSize: const Size(44, 44),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: const TextStyle(fontFamily: 'Fredoka', fontSize: 15, fontWeight: FontWeight.w600),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            ProductImage(
              name: item.name, category: item.category, imageAsset: item.imageAsset, imageUrl: item.imageUrl,
              size: 76, radius: 10, smallPlaceholder: true,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.name, style: adminStrong.copyWith(fontSize: 17, height: 1.25)),
                const SizedBox(height: 3),
                Text(Money.format(item.priceSen)),
                const SizedBox(height: 3),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  if (item.inStock) StatusLabel(label, BadgeTone.success) else RedLabel(label),
                  if (!item.visible) const StatusLabel('Not active', BadgeTone.neutral),
                ]),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          const Spacer(),
          Row(children: [
            Expanded(
              flex: 9,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => context.go('/admin/menu/${item.id}'),
                child: Text('Edit', semanticsLabel: 'Edit ${item.name}'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 12,
              child: item.inStock
                  ? OutlinedButton(
                      style: wide,
                      onPressed: () => _soldOut(context),
                      child: Text('Mark sold out', semanticsLabel: 'Mark ${item.name} sold out'),
                    )
                  : FilledButton(
                      style: wide.copyWith(side: const WidgetStatePropertyAll(BorderSide.none)),
                      onPressed: () => context.go('/admin/menu/${item.id}?available=1'),
                      child: Text('Mark available', semanticsLabel: 'Mark ${item.name} available'),
                    ),
            ),
          ]),
        ]),
      ),
    );
  }
}
