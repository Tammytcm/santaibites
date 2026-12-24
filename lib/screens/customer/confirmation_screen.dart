import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/fulfilment.dart';
import '../../models/order.dart';
import '../../models/order_status.dart';
import '../../theme/app_colors.dart';
import '../../utils/money.dart';
import '../../utils/time_format.dart';
import '../../widgets/badges.dart';
import '../../widgets/layout.dart';
import 'order_view.dart';

/// Order confirmation (Figure 24) – FR-06, FR-08.
/// Shown only after the database confirmed the save. It clearly separates
/// "submitted" (received) from "accepted" (confirmed by Santai Bites).
class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return CustomerOrderLoader(
      orderId: orderId,
      builder: (context, o) => PageBody(children: [
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Container(
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.primary, width: 4))),
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Semantics(
                liveRegion: true,
                label: 'Order submitted successfully',
                child: const Icon(Icons.check_circle, color: AppColors.success, size: 48),
              ),
              gap8,
              Text('ORDER SUBMITTED', style: Theme.of(context).textTheme.labelSmall),
              gap4,
              Text('Thanks, ${o.customerName.split(' ').first}!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.textMuted)),
              gap8,
              Text(
                o.status == OrderStatus.submitted
                    ? 'Your order has reached Santai Bites. It is NOT accepted yet – we will update its status here once it is reviewed.'
                    : o.status.customerDescription,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted),
              ),
              const Divider(height: 28),
              const Text('YOUR ORDER REFERENCE',
                  style: TextStyle(fontSize: 12, letterSpacing: 1, fontWeight: FontWeight.w800, color: AppColors.textDark)),
              SelectableText(o.ref, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.primary)),
              gap4,
              OrderStatusBadge(o.status),
              gap8,
              Text('Estimated fulfilment: ${o.customerEstimate}',
                  textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600)),
              gap16,
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => context.go('/order/${o.id}'),
                  icon: const Icon(Icons.track_changes),
                  label: const Text('View my order status'),
                ),
              ),
              gap8,
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(onPressed: () => context.go('/menu'), child: const Text('Order something else')),
              ),
            ]),
          ),
        ),
        gap12,
        _RecordedDetails(order: o),
      ]),
    );
  }
}

/// "What we recorded" – lets the customer verify their order (FR-06).
class _RecordedDetails extends StatelessWidget {
  const _RecordedDetails({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    return SectionCard(
      title: 'Order summary – please check',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final l in o.lines) ...[
          InfoRow(label: '${l.qty} × ${l.name}', value: Money.format(l.lineTotalSen)),
          if (l.note.isNotEmpty)
            Text('Note: ${l.lineNote.text}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5, fontStyle: FontStyle.italic)),
        ],
        InfoRow(label: 'Delivery fee', value: Money.format(o.deliveryFeeSen)),
        const Divider(height: 16),
        InfoRow(label: 'Total', value: Money.format(o.totalSen), bold: true),
        const Divider(height: 16),
        InfoRow(label: 'Name', value: o.customerName),
        InfoRow(label: 'Contact', value: o.customerPhone),
        InfoRow(label: 'Receive by', value: o.fulfilment.label),
        InfoRow(
          label: o.fulfilment == Fulfilment.delivery ? 'Deliver to' : 'Pickup at',
          value: o.fulfilment == Fulfilment.delivery ? o.address : o.pickupLocation,
        ),
        if (o.orderNote.isNotEmpty) InfoRow(label: 'Instructions', value: o.orderNote),
        InfoRow(label: 'Payment', value: '${o.paymentMethod.label} · ${o.paymentStatus.label}'),
        InfoRow(label: 'Order placed', value: MyTime.friendly(o.createdAt)),
        gap8,
        const Text('Something wrong? Contact Santai Bites on WhatsApp with your order reference.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
      ]),
    );
  }
}
