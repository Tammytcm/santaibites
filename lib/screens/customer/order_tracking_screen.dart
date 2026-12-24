import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/fulfilment.dart';
import '../../models/order.dart';
import '../../models/order_status.dart';
import '../../state/shop_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/whatsapp.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/layout.dart';
import 'order_view.dart';

/// Order details – FR-06, FR-07, FR-08.
/// Updates automatically when an operator changes the order.
class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) => CustomerOrderLoader(orderId: orderId, builder: _build);

  Widget _build(BuildContext context, Order o) {
    return CustomerPage(backLabel: 'Back to my order', backPath: '/my-order', children: [
      PageTitle('Order ${o.ref}'),
      if (o.status.isEndedEarly)
        NoticeBox(
          tone: NoticeTone.danger,
          title: '${o.status.customerDescription}.',
          message: [
            if (o.statusReason.isNotEmpty) 'Reason: ${o.statusReason}',
            'If you already paid, message us on WhatsApp.',
          ].join('\n'),
        )
      else
        _TimeBox(order: o),
      CustomerCard(children: [OrderSteps(order: o)]),
      CustomerCard(title: 'Your order', children: [
        ...orderRows(o),
        // The customer has to come to the stall, so say where it is.
        if (o.fulfilment == Fulfilment.pickup && o.pickupLocation.isNotEmpty)
          PriceRow('Pick up at', capitalised(o.pickupLocation)),
        if (o.orderNote.isNotEmpty) PriceRow('Note', o.orderNote),
      ]),
      WhatsAppButton(message: WhatsApp.customerEnquiry(o)),
    ]);
  }
}

/// "Your food should arrive / About 5:35 PM", with the delay message.
class _TimeBox extends StatelessWidget {
  const _TimeBox({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final delivery = o.fulfilment == Fulfilment.delivery;
    final waiting = o.status == OrderStatus.submitted;
    final (label, time, small) = switch (o.status) {
      OrderStatus.submitted => ('Your order is new', 'Waiting for Santai Bites', 'You will see the time here after we accept it.'),
      OrderStatus.delivered || OrderStatus.collected => ('Your order is finished', o.status.label, 'Enjoy your food.'),
      OrderStatus.readyForPickup => ('Your food is ready', 'You can collect it now', ''),
      _ => (
          delivery ? 'Your food should arrive' : 'Your food should be ready',
          o.estimate.isEmpty ? 'Waiting for Santai Bites' : o.estimate,
          'This is an estimate. We will change it here if we are running late.',
        ),
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: AppColors.sage, borderRadius: BorderRadius.circular(AppSpacing.radius)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(label),
          Text(time,
              style: TextStyle(
                  fontSize: waiting || o.status == OrderStatus.readyForPickup ? 24 : 30,
                  height: 1.2, fontWeight: FontWeight.w600, color: AppColors.darkGreen)),
          if (o.delayMessage.isNotEmpty && !o.status.isCompleted)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(o.delayMessage, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          if (small.isNotEmpty) Text(small, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
        ]),
      ),
    );
  }
}

/// "WhatsApp Santai Bites": opens WhatsApp with a message the customer can edit.
class WhatsAppButton extends StatelessWidget {
  const WhatsAppButton({super.key, required this.message, this.main = false});
  final String message;

  /// Olive main button (Help) or white button (Order details).
  final bool main;

  @override
  Widget build(BuildContext context) {
    final number = context.select<ShopData, String>((s) => s.settings.whatsappNumber);
    final onPressed = number.isEmpty ? null : () => WhatsApp.open(phone: number, message: message);
    const child = Text('WhatsApp Santai Bites');
    if (main) return FilledButton(onPressed: onPressed, child: child);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(textStyle: Theme.of(context).textTheme.labelLarge!.copyWith(fontSize: 17)),
      onPressed: onPressed,
      child: child,
    );
  }
}
