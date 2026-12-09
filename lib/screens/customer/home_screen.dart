import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/business_status.dart';
import '../../models/menu_item.dart';
import '../../state/shop_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/money.dart';
import '../../widgets/badges.dart';
import '../../widgets/business_status_panel.dart';
import '../../widgets/layout.dart';
import '../../widgets/product_image.dart';
import '../../widgets/states.dart';

/// Customer Home (Figure 19) – FR-01, FR-02, FR-03, FR-04, FR-08.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopData>();
    if (shop.loading) return const LoadingView(message: 'Loading Santai Bites…');
    if (shop.settingsError != null) {
      return ErrorView(message: shop.settingsError!);
    }
    final s = shop.settings;
    if (!s.exists) {
      return const EmptyView(
        icon: Icons.storefront,
        title: 'Shop not set up yet',
        message: 'The operator needs to sign in to the admin portal and load or enter the business settings.',
      );
    }
    final open = s.status == BusinessStatus.open;

    return PageBody(children: [
      PageHeader(
        eyebrow: 'Welcome to ${s.businessName}',
        title: 'Order something good.',
        subtitle: s.aboutText.isNotEmpty ? s.aboutText : 'Freshly grilled lokching, potato snacks and cool drinks.',
      ),
      BusinessStatusPanel(settings: s),
      gap16,
      _Hero(open: open),
      if (s.announcement.isNotEmpty) ...[
        gap16,
        NoticeBox(title: 'Notice', message: s.announcement, icon: Icons.campaign_outlined),
      ],
      gap16,
      ResponsiveGrid(minItemWidth: 200, children: [
        _InfoTile(
          icon: Icons.timer_outlined,
          label: 'Est. preparation',
          value: s.prepTime.isEmpty ? 'Ask us' : s.prepTime,
          caption: 'Updated by Santai Bites',
        ),
        _InfoTile(
          icon: Icons.delivery_dining,
          label: 'Delivery',
          value: s.deliveryEnabled ? Money.format(s.deliveryFeeSen) : 'Not available now',
          caption: s.deliveryEnabled ? s.serviceAreas : 'Self-pickup only at the moment',
        ),
        _InfoTile(
          icon: Icons.storefront_outlined,
          label: 'Self-pickup',
          value: s.pickupEnabled ? 'Free' : 'Not available now',
          caption: s.pickupEnabled ? s.pickupLocation : 'Delivery only at the moment',
        ),
      ]),
      gap24,
      Row(children: [
        Expanded(child: Semantics(header: true, child: Text('Popular right now', style: Theme.of(context).textTheme.titleMedium))),
        TextButton(onPressed: () => context.go('/menu'), child: const Text('View full menu')),
      ]),
      gap8,
      if (shop.menu.isEmpty)
        const EmptyView(icon: Icons.restaurant_menu, title: 'Menu coming soon', message: 'No items are listed yet.')
      else
        for (final m in shop.featured) ...[_FeaturedRow(item: m), gap8],
    ]);
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.open});
  final bool open;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFBE3D3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderWarm),
      ),
      padding: const EdgeInsets.all(20),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('GHEDUP · UUM AREA',
                style: TextStyle(fontSize: 11, letterSpacing: 1.3, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
            const SizedBox(height: 8),
            const Text('Good food.\nGood times.',
                style: TextStyle(fontSize: 28, height: 1.1, fontWeight: FontWeight.w800, color: AppColors.textDark)),
            const SizedBox(height: 8),
            const Text('Skewers off the grill and easy favourites, made for your santai.',
                style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => context.go('/menu'),
              icon: Icon(open ? Icons.arrow_forward : Icons.menu_book, size: 18),
              label: Text(open ? 'Order now' : 'Browse menu'),
            ),
            if (!open)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Ordering is not available right now.', style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
              ),
          ]),
        ),
        if (MediaQuery.sizeOf(context).width > 420) ...[
          const SizedBox(width: 12),
          const Icon(Icons.kebab_dining, size: 96, color: AppColors.primary),
        ],
      ]),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.label, required this.value, required this.caption});
  final IconData icon;
  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.w800)),
          if (caption.isNotEmpty)
            Text(caption, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
        ]),
      ),
    );
  }
}

class _FeaturedRow extends StatelessWidget {
  const _FeaturedRow({required this.item});
  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => context.go('/menu/${item.id}'),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            ProductImage(
              name: item.name, category: item.category, imageAsset: item.imageAsset, imageUrl: item.imageUrl,
              size: 64, greyedOut: !item.canOrder,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(item.description, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                const SizedBox(height: 4),
                Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(Money.format(item.priceSen), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
                  AvailabilityBadge(item),
                ]),
              ]),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ]),
        ),
      ),
    );
  }
}
