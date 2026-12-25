import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/business_settings.dart';
import '../../models/business_status.dart';
import '../../models/order_status.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/admin_orders.dart';
import '../../utils/money.dart';
import '../../utils/opening_hours.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/business_status_panel.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/states.dart';
import 'order_actions.dart';

/// Admin dashboard: what needs attention now – FR-03, FR-10, FR-11, FR-13.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    if (data.loading) return const LoadingView(message: 'Loading dashboard…');
    if (data.error != null) return ErrorView(message: data.error!);
    final newOrders = data.count([OrderStatus.submitted]);
    final finished = data.orders.where((o) => o.status.isCompleted && AdminOrders.placedWithin(o, 1)).length;
    final inProgress = AdminOrders.oldestFirst(data.active.where((o) => o.status != OrderStatus.submitted));
    final wide = MediaQuery.sizeOf(context).width >= 700;

    return AdminPage(children: [
      const AdminTitle('Dashboard'),
      if (!data.settings.exists) const SetupNotice(),
      if (newOrders > 0) _NewOrders(count: newOrders),
      EqualGrid(columns: wide ? 4 : 2, children: [
        _Count(data.count([OrderStatus.preparing]), 'Preparing', '/admin/orders?status=preparing'),
        _Count(data.count([OrderStatus.readyForDelivery, OrderStatus.readyForPickup]), 'Ready', '/admin/orders?status=ready'),
        _Count(data.count([OrderStatus.outForDelivery]), 'Out for delivery', '/admin/orders?status=out_for_delivery'),
        _Count(finished, 'Finished today', '/admin/records'),
      ]),
      if (data.settings.exists) _OpenBox(settings: data.settings),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.end, children: const [
          CardTitle('Orders in progress'),
          Padding(padding: EdgeInsets.only(bottom: 2), child: Text('Oldest order first', style: adminSmall)),
        ]),
        const SizedBox(height: 20),
        if (inProgress.isEmpty)
          const CustomerCard(children: [Text('No orders in progress.')])
        else
          AdminCardGrid(children: [for (final o in inProgress) AdminOrderCard(key: ValueKey(o.id), order: o)]),
      ]),
    ]);
  }
}

class _NewOrders extends StatelessWidget {
  const _NewOrders({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.sage,
          border: Border.all(color: AppColors.olive, width: 2),
          borderRadius: BorderRadius.circular(AppSpacing.radius),
        ),
        child: LayoutBuilder(builder: (context, c) {
          final text = Row(children: [
            Text('$count', style: adminStrong.copyWith(fontSize: 52, height: 1)),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(count == 1 ? 'New order' : 'New orders', style: Theme.of(context).textTheme.titleLarge),
                const Text('Waiting for you to accept'),
              ]),
            ),
          ]);
          final button = FilledButton(
            onPressed: () => context.go('/admin/orders?status=new'),
            child: const Text('See new orders'),
          );
          return c.maxWidth < 460
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [text, const SizedBox(height: 14), button])
              : Row(children: [Expanded(child: text), const SizedBox(width: 18), button]);
        }),
      );
}

class _Count extends StatelessWidget {
  const _Count(this.count, this.label, this.path);
  final int count;
  final String label;
  final String path;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            onTap: () => context.go(path),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(17, 15, 17, 15),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$count', style: adminStrong.copyWith(fontSize: 32, height: 1.1)),
                Text(label),
              ]),
            ),
          ),
        ),
      );
}

class _OpenBox extends StatelessWidget {
  const _OpenBox({required this.settings});
  final BusinessSettings settings;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final open = s.status == BusinessStatus.open;
    final closing = OpeningHours.closingTime(s.operatingHours);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Row(children: [
          if (open)
            const TickCircle()
          else
            Icon(s.status == BusinessStatus.paused ? Icons.pause_circle : Icons.do_not_disturb_on,
                size: 28, color: s.status == BusinessStatus.paused ? AppColors.text : AppColors.red),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(open && closing != null ? 'Open until $closing' : s.status.label, style: adminStrong.copyWith(fontSize: 19)),
              Text(open
                  ? [
                      if (s.prepTime.isNotEmpty) 'Food takes about ${s.prepTime}.',
                      if (s.deliveryEnabled)
                        s.deliveryFeeSen == 0 ? 'Delivery is free.' : 'Delivery is ${Money.format(s.deliveryFeeSen)}.',
                    ].join(' ')
                  : 'Customers see: ${BusinessStatusPanel.customersSee(s)}'),
            ]),
          ),
          const SizedBox(width: 12),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
            onPressed: () => context.go('/admin/business'),
            child: const Text('Change'),
          ),
        ]),
      ),
    );
  }
}
