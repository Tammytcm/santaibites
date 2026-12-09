import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/fulfilment.dart';
import '../../models/order.dart';
import '../../models/order_status.dart';
import '../../models/payment.dart';
import '../../state/shop_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/money.dart';
import '../../utils/time_format.dart';
import '../../utils/whatsapp.dart';
import '../../widgets/badges.dart';
import '../../widgets/layout.dart';
import '../../widgets/order_widgets.dart';
import 'order_view.dart';

/// My order / order tracking (Figure 25) – FR-06, FR-07, FR-08.
/// Updates automatically when an operator changes the order.
class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return CustomerOrderLoader(
      orderId: orderId,
      builder: (context, o) => PageBody(children: [
        PageHeader(
          eyebrow: 'Order tracking',
          title: 'My order',
          subtitle: 'Order updates are entered by the Santai Bites team and appear here automatically.',
          trailing: TextButton(onPressed: () => context.go('/orders'), child: const Text('All orders')),
        ),
        OrderTrackingBody(order: o),
      ]),
    );
  }
}

/// The tracking content (also used inside the "My order" tab).
class OrderTrackingBody extends StatelessWidget {
  const OrderTrackingBody({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final settings = context.watch<ShopData>().settings;
    final ended = o.status.isEndedEarly;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ORDER NUMBER', style: TextStyle(fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
            SelectableText(o.ref, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primary)),
            Text('${MyTime.friendly(o.createdAt)} · ${o.fulfilment.label}', style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            gap8,
            OrderStatusBadge(o.status),
            gap8,
            Semantics(
              liveRegion: true,
              child: Text(o.status.customerDescription, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            const Divider(height: 24),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    o.fulfilment == Fulfilment.delivery ? 'CURRENT ESTIMATE (DELIVERY)' : 'CURRENT ESTIMATE (PICKUP)',
                    style: const TextStyle(fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                  ),
                  Semantics(
                    liveRegion: true,
                    child: Text(o.customerEstimate,
                        style: const TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                const Text('ORDER TOTAL', style: TextStyle(fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
                Text(Money.format(o.totalSen), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ]),
            ]),
            gap8,
            Text('Last updated: ${MyTime.friendly(o.updatedAt ?? o.createdAt)}',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
          ]),
        ),
      ),
      if (o.delayMessage.isNotEmpty && !o.status.isFinal) ...[
        gap12,
        NoticeBox(tone: NoticeTone.warning, title: 'Update from Santai Bites', message: o.delayMessage, icon: Icons.schedule),
      ],
      if (ended) ...[
        gap12,
        NoticeBox(
          tone: NoticeTone.danger,
          title: o.status == OrderStatus.rejected ? 'Order not accepted' : 'Order cancelled',
          message: '${o.statusReason.isNotEmpty ? 'Reason: ${o.statusReason}\n' : ''}'
              'You have not been charged by this website. If you already paid by transfer, please contact Santai Bites on WhatsApp.',
        ),
      ],
      if (o.status == OrderStatus.submitted) ...[
        gap12,
        const NoticeBox(
          message: 'Submitted means we have RECEIVED your order. It becomes "Accepted" when Santai Bites confirms it.',
        ),
      ],
      gap12,
      SectionCard(title: 'Order progress', child: OrderTimeline(order: o)),
      gap12,
      SectionCard(title: 'Order details', child: OrderSummary(order: o)),
      gap12,
      SectionCard(
        title: o.fulfilment == Fulfilment.delivery ? 'Delivery' : 'Pickup',
        child: Column(children: [
          InfoRow(label: 'Name', value: o.customerName),
          InfoRow(label: 'Contact', value: o.customerPhone),
          InfoRow(
            label: o.fulfilment == Fulfilment.delivery ? 'Deliver to' : 'Pickup at',
            value: o.fulfilment == Fulfilment.delivery ? o.address : o.pickupLocation,
          ),
          if (o.orderNote.isNotEmpty) InfoRow(label: 'Instructions', value: o.orderNote),
        ]),
      ),
      gap12,
      SectionCard(
        title: 'Payment',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InfoRow(label: 'Method', value: o.paymentMethod.label),
          Row(children: [
            const Expanded(child: Text('Status', style: TextStyle(color: AppColors.textMuted))),
            PaymentStatusBadge(o.paymentStatus),
          ]),
          if (o.paymentMethod == PaymentMethod.duitNow && o.paymentStatus == PaymentStatus.pending && settings.duitNowDetails.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(settings.duitNowDetails, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
            ),
        ]),
      ),
      gap16,
      FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E7E34)),
        onPressed: settings.whatsappNumber.isEmpty
            ? null
            : () => WhatsApp.open(phone: settings.whatsappNumber, message: WhatsApp.customerEnquiry(o)),
        icon: const Icon(Icons.chat_outlined),
        label: const Text('Contact Santai Bites on WhatsApp'),
      ),
      gap8,
      OutlinedButton(onPressed: () => context.go('/menu'), child: const Text('Start a new order')),
    ]);
  }
}
