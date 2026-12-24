import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/fulfilment.dart';
import '../../models/order.dart';
import '../../models/order_status.dart';
import '../../theme/app_colors.dart';
import '../../widgets/customer_ui.dart';
import 'order_view.dart';

/// "Thank you" page – FR-06, FR-08. Shown only after the database confirmed the
/// save. "New" is not "Accepted": the text says that Santai Bites must accept it.
class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) => CustomerOrderLoader(orderId: orderId, builder: _build);

  Widget _build(BuildContext context, Order o) {
    final delivery = o.fulfilment == Fulfilment.delivery;
    final place = delivery ? o.address : o.pickupLocation;
    return CustomerPage(children: [
      Column(children: [
        const TickCircle(size: 64),
        const SizedBox(height: 8),
        PageTitle('Thank you, ${o.customerName.trim().split(RegExp(r'\s+')).first}!', centred: true),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            o.status == OrderStatus.submitted
                ? 'Santai Bites has your order. Wait for them to accept it.'
                : '${o.status.customerDescription}.',
            textAlign: TextAlign.center,
          ),
        ),
      ]),
      CustomerCard(children: [
        Column(children: [
          const Text('Your order number', style: TextStyle(fontSize: 14, color: AppColors.muted)),
          const SizedBox(height: 4),
          SelectableText(o.ref,
              style: const TextStyle(fontSize: 32, height: 1.2, fontWeight: FontWeight.w600, color: AppColors.darkGreen)),
          const SizedBox(height: 4),
          StatusLabel.order(o.status),
        ]),
      ]),
      FilledButton(onPressed: () => context.go('/order/${o.id}'), child: const Text('See my order')),
      OutlinedButton(
        style: OutlinedButton.styleFrom(textStyle: Theme.of(context).textTheme.labelLarge!.copyWith(fontSize: 17)),
        onPressed: () => context.go('/menu'),
        child: const Text('Back to menu'),
      ),
      CustomerCard(title: 'Your order', children: [
        ...orderRows(o),
        const Divider(),
        PriceRow('Pay by', o.paymentMethod.customerLabel),
        if (place.isNotEmpty) PriceRow(delivery ? 'Deliver to' : 'Pick up at', capitalised(place)),
        if (o.orderNote.isNotEmpty) PriceRow('Note', o.orderNote),
      ]),
    ]);
  }
}
