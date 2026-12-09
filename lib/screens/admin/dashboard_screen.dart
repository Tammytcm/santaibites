import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/money.dart';
import '../../widgets/badges.dart';
import '../../widgets/layout.dart';
import '../../widgets/order_widgets.dart';
import '../../widgets/states.dart';
import 'admin_common.dart';

/// Admin dashboard (Figure 9) – FR-03, FR-10, FR-11, FR-13, FR-14.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    if (data.loading) return const LoadingView(message: 'Loading dashboard…');
    if (data.error != null) return ErrorView(message: data.error!);
    final s = data.settings;
    final soldOut = data.menu.where((m) => m.visible && !m.canOrder).toList();
    final lowStock = data.menu.where((m) => m.visible && m.canOrder && m.stock != null && m.stock! <= 5).toList();
    final delayed = data.active.where((o) => o.delayMessage.isNotEmpty).length;

    return PageBody(maxWidth: 1000, children: [
      const PageHeader(eyebrow: 'Admin portal', title: 'Dashboard', subtitle: 'Order overview and operational controls.'),
      if (!s.exists)
        const SetupNotice()
      else if (s.isDemo || data.orders.any((o) => o.isDemo)) ...[
        const NoticeBox(message: 'Demo workspace · Sample orders and prices are fictional. Updates made here are reflected on the customer site.'),
        gap12,
      ],
      if (s.exists)
        SectionCard(
          title: 'BUSINESS STATUS',
          trailing: OutlinedButton(onPressed: () => context.go('/admin/business'), child: const Text('Manage')),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.status.label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text('${s.operatingHours} · Prep ${s.prepTime}', style: const TextStyle(color: AppColors.textMuted)),
            gap8,
            Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              BusinessStatusBadge(s.status),
              Text('Delivery fee: ${s.deliveryEnabled ? Money.format(s.deliveryFeeSen) : 'off'}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
              Text('Pickup: ${s.pickupEnabled ? 'on' : 'off'}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
            ]),
          ]),
        ),
      gap12,
      ResponsiveGrid(minItemWidth: 170, children: [
        StatTile(label: 'New orders', value: '${data.newOrders.length}', caption: 'Need review', icon: Icons.fiber_new_outlined,
            onTap: () => context.go('/admin/orders?status=submitted')),
        StatTile(label: 'Accepted / preparing', value: '${data.inKitchen.length}', caption: 'In the kitchen', icon: Icons.outdoor_grill_outlined,
            onTap: () => context.go('/admin/orders?status=preparing')),
        StatTile(label: 'Awaiting delivery / pickup', value: '${data.awaitingFulfilment.length}', caption: 'Ready to go', icon: Icons.inventory_2_outlined,
            onTap: () => context.go('/admin/delivery')),
        StatTile(label: 'Out for delivery', value: '${data.outForDelivery.length}', caption: 'Update when complete', icon: Icons.delivery_dining,
            onTap: () => context.go('/admin/delivery')),
      ]),
      gap16,
      if (soldOut.isNotEmpty || lowStock.isNotEmpty || delayed > 0 || data.paymentPending.isNotEmpty) ...[
        SectionCard(
          title: 'Important notices',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (soldOut.isNotEmpty)
              _Notice(Icons.block, 'Sold out: ${soldOut.map((m) => m.name).join(', ')}', () => context.go('/admin/menu')),
            if (lowStock.isNotEmpty)
              _Notice(Icons.inventory_2_outlined, 'Low stock: ${lowStock.map((m) => '${m.name} (${m.stock})').join(', ')}',
                  () => context.go('/admin/menu')),
            if (delayed > 0) _Notice(Icons.schedule, '$delayed active ${delayed == 1 ? 'order has' : 'orders have'} a delay message', () => context.go('/admin/delivery')),
            if (data.paymentPending.isNotEmpty)
              _Notice(Icons.payments_outlined, '${data.paymentPending.length} payments pending confirmation', () => context.go('/admin/records')),
          ]),
        ),
        gap16,
      ],
      Row(children: [
        Expanded(child: Text('New orders', style: Theme.of(context).textTheme.titleMedium)),
        TextButton(onPressed: () => context.go('/admin/orders'), child: const Text('View all')),
      ]),
      gap8,
      if (data.newOrders.isEmpty)
        const SectionCard(child: Text('No new orders waiting. New orders appear here instantly.', style: TextStyle(color: AppColors.textMuted)))
      else
        for (final o in data.newOrders.take(5)) ...[
          OrderCard(order: o, showCustomer: true, openLabel: 'Open order', onOpen: () => context.go('/admin/orders/${o.id}')),
          gap8,
        ],
      gap16,
      Text('Recent orders', style: Theme.of(context).textTheme.titleMedium),
      gap8,
      if (data.orders.isEmpty)
        const SectionCard(child: Text('No orders yet.', style: TextStyle(color: AppColors.textMuted)))
      else
        for (final o in data.orders.where((o) => o.status.id != 'submitted').take(5)) ...[
          OrderCard(order: o, showCustomer: true, openLabel: 'Open order', onOpen: () => context.go('/admin/orders/${o.id}')),
          gap8,
        ],
      gap16,
      Text('Quick access', style: Theme.of(context).textTheme.titleMedium),
      gap8,
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(onPressed: () => context.go('/admin/menu/new'), icon: const Icon(Icons.add), label: const Text('Add menu item')),
        OutlinedButton.icon(onPressed: () => context.go('/admin/business'), icon: const Icon(Icons.storefront), label: const Text('Open / pause / close')),
        OutlinedButton.icon(onPressed: () => context.go('/admin/delivery'), icon: const Icon(Icons.delivery_dining), label: const Text('Delivery status')),
        OutlinedButton.icon(onPressed: () => context.go('/admin/records'), icon: const Icon(Icons.download), label: const Text('Export records')),
      ]),
    ]);
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.icon, this.text, this.onTap);
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Icon(icon, size: 18, color: AppColors.warning),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ]),
        ),
      );
}
