import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/menu_category.dart';
import '../../models/menu_item.dart';
import '../../state/shop_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/money.dart';
import '../../widgets/business_status_panel.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/product_image.dart';
import '../../widgets/states.dart';

/// Customer Home – FR-01, FR-02, FR-03, FR-04, FR-08.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _categoryPhotos = [
    (MenuCategory.lokching, 'category_lokching.jpg', Alignment.center),
    (MenuCategory.potato, 'category_potato.jpg', Alignment.center),
    (MenuCategory.drinks, 'category_mojito.jpg', Alignment(-0.6, 0)),
  ];

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopData>();
    if (shop.loading) return const LoadingView(message: 'Loading Santai Bites…');
    if (shop.settingsError != null) return ErrorView(message: shop.settingsError!);
    if (!shop.settings.exists) {
      return const EmptyView(
        icon: Icons.storefront,
        title: 'Shop not set up yet',
        message: 'The operator needs to sign in to the admin portal and load or enter the business settings.',
      );
    }
    final inUse = shop.menu.map((m) => m.category).toSet();
    final photos = _categoryPhotos.where((c) => inUse.contains(c.$1)).toList();

    return CustomerPage(children: [
      BusinessStatusPanel(settings: shop.settings),
      if (shop.menu.isEmpty)
        const EmptyView(icon: Icons.restaurant_menu, title: 'Menu coming soon', message: 'No items are listed yet.')
      else
        _Section(
          title: 'Best sellers',
          child: EqualGrid(children: [for (final m in shop.featured) _BestSeller(item: m)]),
        ),
      if (photos.isNotEmpty)
        _Section(
          title: 'Browse the menu',
          child: EqualGrid(columns: 3, gap: 10, children: [
            for (final (category, photo, alignment) in photos)
              _CategoryPhoto(category: category, photo: photo, alignment: alignment),
          ]),
        ),
    ]);
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.headlineSmall)),
        const SizedBox(height: 12),
        child,
      ]);
}

class _BestSeller extends StatelessWidget {
  const _BestSeller({required this.item});
  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    void open() => context.go('/menu/${item.id}');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ExcludeSemantics(
          child: GestureDetector(
            onTap: open,
            child: ProductImage(
              name: item.name, category: item.category, imageAsset: item.imageAsset, imageUrl: item.imageUrl,
              height: 160, radius: 0,
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(item.name,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.darkGreen)),
              Text(Money.format(item.priceSen), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              const Spacer(),
              if (item.canOrder)
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(44, 44)),
                  onPressed: open,
                  child: Text('Order', semanticsLabel: 'Order ${item.name}'),
                )
              else
                const SoldOutBox(),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _CategoryPhoto extends StatelessWidget {
  const _CategoryPhoto({required this.category, required this.photo, required this.alignment});
  final MenuCategory category;
  final String photo;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: '${category.label} menu',
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          onTap: () => context.go(Uri(path: '/menu', queryParameters: {'category': category.id}).toString()),
          child: Column(children: [
            Container(
              height: 104,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: AppColors.photoBackground, borderRadius: BorderRadius.circular(AppSpacing.radius)),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSpacing.radius),
                border: Border.all(color: AppColors.darkGreen, width: AppSpacing.border),
              ),
              child: Image.asset('assets/images/$photo', fit: BoxFit.cover, alignment: alignment),
            ),
            const SizedBox(height: 6),
            Text(category.label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.darkGreen)),
          ]),
        ),
      );
}
