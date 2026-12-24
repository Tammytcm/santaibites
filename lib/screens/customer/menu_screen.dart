import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/menu_category.dart';
import '../../models/menu_item.dart';
import '../../state/cart_controller.dart';
import '../../state/shop_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/money.dart';
import '../../widgets/business_status_panel.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/product_image.dart';
import '../../widgets/states.dart';
import 'add_to_cart.dart';

/// Customer Menu – FR-01, FR-02.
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
    final chosen = categories.contains(_chosen) ? _chosen : null;
    return CustomerPage(children: [
      const PageTitle('Our menu'),
      if (!shop.settings.acceptsOrders) BusinessStatusPanel(settings: shop.settings),
      if (shop.menu.isEmpty)
        const EmptyView(icon: Icons.no_food_outlined, title: 'Menu coming soon', message: 'No items are listed yet.')
      else ...[
        _Tabs(options: [null, ...categories], selected: chosen, onSelected: (c) => setState(() => _chosen = c)),
        for (final c in categories)
          if (chosen == null || c == chosen) _Group(category: c, items: shop.menu.where((m) => m.category == c).toList()),
      ],
    ]);
  }
}

/// All / Lokching / Potato / Mojito. Scrolls sideways when there are more.
class _Tabs extends StatelessWidget {
  const _Tabs({required this.options, required this.selected, required this.onSelected});
  final List<MenuCategory?> options;
  final MenuCategory? selected;
  final ValueChanged<MenuCategory?> onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: box.maxWidth),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (var i = 0; i < options.length; i++)
                Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                  child: Semantics(
                    selected: options[i] == selected,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
                        backgroundColor: options[i] == selected ? AppColors.darkGreen : AppColors.card,
                        foregroundColor: options[i] == selected ? Colors.white : AppColors.darkGreen,
                      ),
                      onPressed: () => onSelected(options[i]),
                      child: Text(options[i]?.label ?? 'All'),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}

class _Group extends StatelessWidget {
  const _Group({required this.category, required this.items});
  final MenuCategory category;
  final List<MenuItem> items;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.only(bottom: 6),
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.darkGreen, width: AppSpacing.border))),
          child: Semantics(
            header: true,
            child: Text(category.label,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.darkGreen)),
          ),
        ),
        const SizedBox(height: 12),
        EqualGrid(children: [for (final m in items) _ItemCard(item: m)]),
      ]);
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item});
  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    void open() => context.go('/menu/${item.id}');
    final line = context.watch<CartController>().plainLineOf(item.id);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ExcludeSemantics(
          child: GestureDetector(
            onTap: open,
            child: ProductImage(
              name: item.name, category: item.category, imageAsset: item.imageAsset, imageUrl: item.imageUrl,
              height: 130, radius: 0,
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Semantics(
                link: true,
                child: InkWell(
                  onTap: open,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(item.name,
                          style: const TextStyle(
                              fontSize: 17, height: 1.25, fontWeight: FontWeight.w600, color: AppColors.darkGreen,
                              decoration: TextDecoration.underline)),
                      Text(Money.format(item.priceSen),
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500)),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Spacer(),
              if (!item.canOrder)
                const SoldOutBox()
              else if (line == null)
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    textStyle: Theme.of(context).textTheme.labelLarge,
                  ),
                  onPressed: () => addToCart(context, item, 1),
                  child: Text('Add', semanticsLabel: 'Add ${item.name}'),
                )
              else
                Container(
                  decoration: BoxDecoration(
                      color: AppColors.sage, borderRadius: BorderRadius.circular(AppSpacing.radiusSm)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    SquareButton(
                      icon: Icons.remove, label: 'Remove one ${item.name}', plain: true,
                      onPressed: () => context.read<CartController>().setQty(line, line.qty - 1),
                    ),
                    Semantics(
                      liveRegion: true,
                      label: '${line.qty} ${item.name} in cart',
                      excludeSemantics: true,
                      child: Text('${line.qty}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    SquareButton(
                      icon: Icons.add, label: 'Add ${item.name}', plain: true,
                      onPressed: () => addToCart(context, item, 1),
                    ),
                  ]),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}
