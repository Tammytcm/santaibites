import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/fulfilment.dart';
import '../../models/order.dart';
import '../../models/order_status.dart';
import '../../models/payment.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/admin_orders.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../utils/time_format.dart';
import '../../utils/whatsapp.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/states.dart';

/// What an operator can do with an order. Used by the cards and Order details.

const _quickReasons = ['Item sold out', 'Outside delivery area', 'Shop closing soon', 'Customer requested cancellation'];

/// Moves the order to its next status. The runner pop-up opens by itself when
/// a delivery order becomes ready. Asks first when steps are left out.
Future<void> moveOrder(BuildContext context, Order o, OrderStatus to, {String reason = ''}) async {
  // The card that was tapped can disappear, so use the page below everything.
  final page = Navigator.of(context, rootNavigator: true).context;
  final data = context.read<AdminData>();
  if (o.status.skipsTo(to, o.fulfilment)) {
    final yes = await confirmDanger(
      page,
      title: 'Skip to ${to.label}?',
      message: 'You cannot go back to an earlier step.',
      yes: 'Yes, skip',
      no: 'No, go back',
    );
    if (!yes || !page.mounted) return;
  }
  try {
    await data.repo.changeStatus(o, to, reason: reason);
    if (!page.mounted) return;
    showMessage(page, '${o.ref} is now ${to.label.toLowerCase()}. The customer can see it.');
    if (to == OrderStatus.readyForDelivery) await showRunnerPopup(page, o, data);
  } catch (e) {
    if (page.mounted) showMessage(page, friendlyError(e), error: true);
  }
}

/// Reject (a new order) or cancel. A reason is always needed.
Future<void> stopOrder(BuildContext context, Order o) async {
  final isNew = o.status == OrderStatus.submitted;
  final reason = await askReason(
    context,
    title: isNew ? 'Reject this order?' : 'Cancel this order?',
    message: isNew
        ? 'The customer will be told. Your stock does not change.'
        : o.status == OrderStatus.accepted
            ? 'The food is not made yet, so the stock will go back to the menu.'
            : 'The food is already being made, so the stock will not go back.',
    yes: isNew ? 'Yes, reject' : 'Yes, cancel',
    suggestions: _quickReasons,
  );
  if (reason == null || !context.mounted) return;
  await moveOrder(context, o, isNew ? OrderStatus.rejected : OrderStatus.cancelled, reason: reason);
}

/// "Send this order to the runner". Nothing is sent automatically.
Future<void> showRunnerPopup(BuildContext context, Order order, AdminData data) => showPopup<void>(
      context,
      // The payment can change while the pop-up is open.
      (_) => ListenableBuilder(listenable: data, builder: (ctx, _) => _runnerPopup(context, ctx, data.order(order.id) ?? order)),
    );

Widget _runnerPopup(BuildContext context, BuildContext ctx, Order o) {
      return Popup(title: 'Send this order to the runner', children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: AppColors.sage, borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Order ${o.ref}', style: adminStrong.copyWith(fontSize: 18)),
            for (final line in WhatsApp.runnerDetails(o))
              Padding(padding: const EdgeInsets.only(top: 3), child: Text(line)),
            const SizedBox(height: 9),
            Text(WhatsApp.runnerPayment(o), style: adminStrong),
          ]),
        ),
        FilledButton(
          onPressed: () async {
            final opened = await WhatsApp.open(message: WhatsApp.runnerMessage(o));
            if (!ctx.mounted) return;
            Navigator.pop(ctx);
            if (!opened && context.mounted) showMessage(context, 'WhatsApp could not be opened.', error: true);
          },
          child: const Text('Share on WhatsApp'),
        ),
        OutlinedButton(style: bigOutlined, onPressed: () => Navigator.pop(ctx), child: const Text('Not now')),
      ]);
}

/// Order card on the Dashboard and Orders pages.
class AdminOrderCard extends StatefulWidget {
  const AdminOrderCard({super.key, required this.order});
  final Order order;

  @override
  State<AdminOrderCard> createState() => _AdminOrderCardState();
}

class _AdminOrderCardState extends State<AdminOrderCard> {
  bool _busy = false;

  Future<void> _next(OrderStatus to) async {
    setState(() => _busy = true);
    await moveOrder(context, widget.order, to);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final next = AdminOrders.nextStep(o);
    final lines = AdminOrders.requestsFirst(o.lines);
    final hidden = AdminOrders.moreText(lines.skip(AdminOrders.maxItemsOnCard).toList());
    void open() => context.go('/admin/orders/${o.id}');
    const tight = Size(44, 44);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(o.ref, style: adminStrong.copyWith(fontSize: 19))),
            const SizedBox(width: 8),
            AdminStatusLabel(o.status, short: true),
          ]),
          const SizedBox(height: 10),
          Text('${o.customerName}, ${o.fulfilment.label.toLowerCase()}', style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(MyTime.short(o.createdAt), style: adminSmall),
          const SizedBox(height: 10),
          for (final (i, l) in lines.take(AdminOrders.maxItemsOnCard).indexed) ...[
            if (i > 0) const SizedBox(height: 5),
            AdminItemLine(l),
          ],
          if (hidden.isNotEmpty)
            Align(alignment: Alignment.centerLeft, child: LinkButton(label: hidden, bold: true, onPressed: open)),
          if (o.orderNote.isNotEmpty) ...[
            SizedBox(height: hidden.isEmpty ? 10 : 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: AppColors.lightYellow, borderRadius: BorderRadius.circular(6)),
              child: Text('Note: ${o.orderNote}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            ),
          ],
          const SizedBox(height: 10),
          const Spacer(),
          Text('${Money.format(o.totalSen)}, ${o.paymentMethod.customerLabel}', style: adminStrong.copyWith(fontSize: 18)),
          if (next != null) ...[
            const SizedBox(height: 10),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(44, 46),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: _busy ? null : () => _next(next.$1),
              child: Text(next.$2, semanticsLabel: '${next.$2}, ${o.ref}'),
            ),
          ],
          if (o.status == OrderStatus.readyForDelivery) ...[
            const SizedBox(height: 10),
            RunnerButton(order: o, height: 44),
          ],
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: tight, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            onPressed: open,
            child: Text('Details', semanticsLabel: 'Details, ${o.ref}'),
          ),
        ]),
      ),
    );
  }
}

/// Sage "Send to runner" button.
class RunnerButton extends StatelessWidget {
  const RunnerButton({super.key, required this.order, this.height = 48});
  final Order order;
  final double height;

  @override
  Widget build(BuildContext context) => FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.sage,
          foregroundColor: AppColors.darkGreen,
          minimumSize: Size(44, height),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: TextStyle(fontFamily: 'Fredoka', fontSize: height < 48 ? 16 : 17, fontWeight: FontWeight.w600),
        ),
        onPressed: () => showRunnerPopup(context, order, context.read<AdminData>()),
        child: const Text('Send to runner'),
      );
}

/// Name, value rows for the customer card.
List<Widget> customerRows(Order o, String phone) => [
      PriceRow('Name', o.customerName),
      PriceRow('Phone', phone),
      if (o.fulfilment == Fulfilment.delivery)
        PriceRow('Deliver to', o.address)
      else
        PriceRow('Pick up at', capitalised(o.pickupLocation)),
      if (o.orderNote.isNotEmpty) PriceRow('Note', o.orderNote),
    ];

String paymentText(Order o) =>
    '${o.paymentMethod.customerLabel}, ${o.paymentStatus == PaymentStatus.paid ? 'paid' : 'not paid yet'}';
