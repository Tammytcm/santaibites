import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/menu_category.dart';
import '../../models/menu_item.dart';
import '../../state/shop_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/money.dart';
import '../../widgets/badges.dart';
import '../../widgets/business_status_panel.dart';
import '../../widgets/inputs.dart';
import '../../widgets/layout.dart';
import '../../widgets/product_image.dart';
import '../../widgets/states.dart';

/// Customer Menu (Figure 20) – FR-01, FR-02.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, this.initialCategory});
  final String? initialCategory;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  MenuCategory? _chosen; // null = All

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null) _chosen = MenuCategory.fromId(widget.initialCategory);
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopData>();
    if (shop.loading) return const LoadingView(message: 'Loading menu…');
    if (shop.menuError != null) return ErrorView(message: shop.menuError!);

    // Only categories with at least one visible item (shop.menu has only those).
    final categories = MenuCategory.inUse(shop.menu.map((m) => m.category));
    final category = categories.contains(_chosen) ? _chosen : null;
    final items = shop.menu.where((m) => category == null || m.category == category).toList();
    return PageBody(children: [
      const PageHeader(
        eyebrow: 'Menu & prices',
        title: 'Our menu',
        subtitle: 'Choose your favourites. Sold-out items are marked clearly.',
      ),
      if (!shop.settings.acceptsOrders) ...[
        BusinessStatusPanel(settings: shop.settings, compact: true),
        gap12,
      ],
      FilterPills<MenuCategory?>(
        options: [null, ...categories],
        selected: category,
        labelOf: (c) => c?.label ?? 'All',
        onSelected: (c) => setState(() => _chosen = c),
      ),
      gap12,
      Semantics(
        liveRegion: true,
        child: Text('${items.length} ${items.length == 1 ? 'item' : 'items'}${category != null ? ' in ${category.label}' : ''}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
      ),
      gap8,
      if (items.isEmpty)
        const EmptyView(icon: Icons.no_food_outlined, title: 'Nothing here yet', message: 'No items in this category right now.')
      else
        Card(
          child: Column(children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const Divider(),
              ProductRow(item: items[i]),
            ],
          ]),
        ),
    ]);
  }
}

/// One menu product row (reused by the menu page).
class ProductRow extends StatelessWidget {
  const ProductRow({super.key, required this.item});
  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    final canOrder = item.canOrder;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ProductImage(
          name: item.name, category: item.category, imageAsset: item.imageAsset, imageUrl: item.imageUrl,
          size: MediaQuery.sizeOf(context).width < 380 ? 76 : 92, greyedOut: !canOrder,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.textMuted)),
            const SizedBox(height: 2),
            Text(item.description, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(Money.format(item.priceSen),
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 15)),
              AvailabilityBadge(item),
            ]),
            const SizedBox(height: 8),
            canOrder
                ? FilledButton(
                    onPressed: () => context.go('/menu/${item.id}'),
                    child: Text('Choose item', semanticsLabel: 'Choose ${item.name}'),
                  )
                : OutlinedButton(
                    onPressed: null,
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.border)),
                    child: Text('Sold out', semanticsLabel: '${item.name} is sold out'),
                  ),
          ]),
        ),
      ]),
    );
  }
}
