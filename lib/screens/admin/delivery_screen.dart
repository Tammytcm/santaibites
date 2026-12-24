import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/fulfilment.dart';
import '../../models/order.dart';
import '../../models/order_status.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/whatsapp.dart';
import '../../widgets/badges.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/layout.dart';
import '../../widgets/order_widgets.dart';
import '../../widgets/states.dart';

/// Delivery status (Figure 15) – FR-08, FR-12, FR-13.
/// No runner portal, no live map: operators keep the status current here.
class DeliveryScreen extends StatelessWidget {
  const DeliveryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    if (data.loading) return const LoadingView();
    final awaiting = data.awaitingFulfilment;
    final out = data.outForDelivery;
    final recent = data.completed.take(5).toList();
    return PageBody(maxWidth: 1000, children: [
      const PageHeader(eyebrow: 'Admin portal', title: 'Delivery status',
          subtitle: 'Update fulfilment progress; customers see these updates on My order.'),
      const NoticeBox(message: 'There is no separate runner dashboard, delivery assignment or live map. '
          'Keep the status and estimate current from this page, and share details with the runner via WhatsApp.'),
      gap16,
      _Section(title: 'Awaiting delivery / pickup', orders: awaiting),
      gap16,
      _Section(title: 'Out for delivery', orders: out),
      gap16,
      Text('Recently completed', style: Theme.of(context).textTheme.titleMedium),
      gap8,
      if (recent.isEmpty)
        const Text('Nothing completed yet.', style: TextStyle(color: AppColors.textMuted))
      else
        for (final o in recent) ...[
          OrderCard(order: o, showCustomer: true, openLabel: 'Open order', onOpen: () => context.go('/admin/orders/${o.id}')),
          gap8,
        ],
    ]);
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.orders});
  final String title;
  final List<Order> orders;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        AppBadge(label: '${orders.length} ${orders.length == 1 ? 'order' : 'orders'}', tone: BadgeTone.warning, icon: Icons.notifications_none),
      ]),
      gap8,
      if (orders.isEmpty)
        const Text('No orders here right now.', style: TextStyle(color: AppColors.textMuted))
      else
        ResponsiveGrid(minItemWidth: 420, children: [for (final o in orders) _DeliveryCard(key: ValueKey(o.id), order: o)]),
    ]);
  }
}

class _DeliveryCard extends StatefulWidget {
  const _DeliveryCard({super.key, required this.order});
  final Order order;

  @override
  State<_DeliveryCard> createState() => _DeliveryCardState();
}

class _DeliveryCardState extends State<_DeliveryCard> {
  late final _estimate = TextEditingController(text: widget.order.estimate);
  bool _busy = false;

  @override
  void dispose() {
    _estimate.dispose();
    super.dispose();
  }

  Future<void> _do(Future<void> Function() f, String ok) async {
    setState(() => _busy = true);
    try {
      await f();
      if (mounted) showMessage(context, ok);
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final repo = context.read<AdminData>().repo;
    final isDelivery = o.fulfilment == Fulfilment.delivery;
    // Next step for the main button.
    final OrderStatus next = switch (o.status) {
      OrderStatus.readyForDelivery => OrderStatus.outForDelivery,
      OrderStatus.outForDelivery => OrderStatus.delivered,
      _ => OrderStatus.collected,
    };
    final nextLabel = switch (next) {
      OrderStatus.outForDelivery => 'Mark out for delivery',
      OrderStatus.delivered => 'Mark delivered',
      _ => 'Mark collected',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(o.ref, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
                Text('${o.fulfilment.label} · ${o.customerName} · ${o.customerPhone}',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
              ]),
            ),
            OrderStatusBadge(o.status),
          ]),
          gap8,
          Text(isDelivery ? o.address : 'Pickup: ${o.pickupLocation}', style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(o.itemsSummary, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
          if (o.delayMessage.isNotEmpty) ...[
            gap4,
            Text('Delay: ${o.delayMessage}', style: const TextStyle(color: AppColors.warning, fontSize: 12.5, fontWeight: FontWeight.w600)),
          ],
          gap8,
          const Text('Estimated arrival / completion', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          gap4,
          Row(children: [
            Expanded(
              child: TextField(controller: _estimate, maxLength: 80, decoration: const InputDecoration(hintText: 'e.g. 5–10 min', counterText: '')),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: _busy ? null : () => _do(() => repo.updateOrderInfo(o.id, estimate: _estimate.text), 'Estimate saved for ${o.ref}.'),
              child: const Text('Save'),
            ),
          ]),
          gap8,
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(
              style: next.isCompleted ? FilledButton.styleFrom(backgroundColor: AppColors.success) : null,
              onPressed: _busy
                  ? null
                  : () async {
                      if (next.isCompleted) {
                        final ok = await confirmAction(context,
                            title: '$nextLabel?', message: '${o.ref} will be marked as ${next.label.toLowerCase()} and paid.', confirmLabel: nextLabel);
                        if (!ok) return;
                      }
                      await _do(() => repo.changeStatus(o, next), '${o.ref}: ${next.label}.');
                    },
              child: Text(nextLabel),
            ),
            if (isDelivery)
              OutlinedButton.icon(
                onPressed: () => WhatsApp.open(message: WhatsApp.runnerMessage(o)),
                icon: const Icon(Icons.share, size: 18),
                label: const Text('Send to runner'),
              ),
            OutlinedButton(onPressed: () => context.go('/admin/orders/${o.id}'), child: const Text('Order details')),
          ]),
        ]),
      ),
    );
  }
}
