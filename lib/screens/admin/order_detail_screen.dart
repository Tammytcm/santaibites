import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/fulfilment.dart';
import '../../models/order.dart';
import '../../models/order_status.dart';
import '../../models/payment.dart';
import '../../services/admin_repository.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../utils/validators.dart';
import '../../utils/whatsapp.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/states.dart';
import 'order_actions.dart';

/// Order details – FR-12, FR-13. The customer sees every change at once.
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  bool _busy = false;

  Future<void> _do(Future<void> Function() action) async {
    setState(() => _busy = true);
    await action();
    if (mounted) setState(() => _busy = false);
  }

  /// Saves something small and says so.
  Future<void> _save(Future<void> Function(AdminRepository) action, String done) => _do(() async {
        try {
          await action(context.read<AdminData>().repo);
          if (mounted) showMessage(context, done);
        } catch (e) {
          if (mounted) showMessage(context, friendlyError(e), error: true);
        }
      });

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    final wait = waitingFor(data, 'Loading order…');
    if (wait != null) return wait;
    final o = data.order(widget.orderId);
    void back() => context.go('/admin/orders');
    if (o == null) {
      return AdminPage(backLabel: 'Back to orders', onBack: back, children: const [
        EmptyView(icon: Icons.search_off, title: 'Order not found', message: 'It may be older than the newest orders, or it was sample data.'),
      ]);
    }
    final isNew = o.status == OrderStatus.submitted;
    final open = !isNew && !o.status.isFinal;

    return AdminPage(backLabel: 'Back to orders', onBack: back, children: [
      AdminTitle(
        'Order ${o.ref}',
        label: isNew ? AdminStatusLabel(o.status) : null,
        trailing: isNew
            ? Wrap(spacing: 12, runSpacing: 8, children: [
                FilledButton(
                  onPressed: _busy ? null : () => _do(() => moveOrder(context, o, OrderStatus.accepted)),
                  child: const Text('Accept order'),
                ),
                OutlinedButton(
                  style: dangerButton,
                  onPressed: _busy ? null : () => _do(() => stopOrder(context, o)),
                  child: const Text('Reject'),
                ),
              ])
            : o.status.isEndedEarly
                ? Align(alignment: Alignment.centerLeft, widthFactor: 1, child: AdminStatusLabel(o.status))
                : const SizedBox(height: 48),
      ),
      AdminColumns(leftFlex: 115, rightFlex: 100, left: [
        CustomerCard(title: 'Customer', children: [
          ...customerRows(o, Validators.displayPhone(o.customerPhone)),
          Align(
            alignment: Alignment.centerRight,
            child: LinkButton(
              label: 'WhatsApp customer',
              onPressed: () => WhatsApp.open(phone: o.customerPhone, message: WhatsApp.toCustomer(o)),
            ),
          ),
        ]),
        CustomerCard(title: 'Food', children: [
          for (final l in o.lines)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: AdminItemLine(l)),
              const SizedBox(width: 16),
              Text(Money.format(l.lineTotalSen), style: const TextStyle(fontWeight: FontWeight.w500)),
            ]),
          if (o.fulfilment == Fulfilment.delivery)
            PriceRow('Delivery', o.deliveryFeeSen == 0 ? 'Free' : Money.format(o.deliveryFeeSen)),
          const Divider(),
          PriceRow('Total', Money.format(o.totalSen), total: true),
        ]),
        _payment(o),
      ], right: [
        _status(o),
        if (open) _time(o),
        if (open)
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton(
              style: dangerButton.copyWith(
                minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
                textStyle: const WidgetStatePropertyAll(
                    TextStyle(fontFamily: 'Fredoka', fontSize: 16, fontWeight: FontWeight.w600)),
                padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 18)),
              ),
              onPressed: _busy ? null : () => _do(() => stopOrder(context, o)),
              child: const Text('Cancel order'),
            ),
          ),
      ]),
    ]);
  }

  Widget _payment(Order o) {
    final paid = o.paymentStatus == PaymentStatus.paid;
    return CustomerCard(children: [
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const CardTitle('Payment'),
            const SizedBox(height: 2),
            Text(paymentText(o)),
          ]),
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
              minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 18)),
          onPressed: _busy
              ? null
              : () => _save((r) => r.setPayment(o.id, paid ? PaymentStatus.pending : PaymentStatus.paid),
                  paid ? 'Payment changed to not paid.' : 'Payment saved as paid.'),
          child: Text(paid ? 'Change to not paid' : 'Mark as paid'),
        ),
      ]),
    ]);
  }

  Widget _status(Order o) {
    if (o.status == OrderStatus.submitted) {
      return const CustomerCard(title: 'Order status', children: [Text('Accept the order first.')]);
    }
    if (o.status.isEndedEarly) {
      return CustomerCard(title: 'Order status', children: [
        Align(alignment: Alignment.centerLeft, child: AdminStatusLabel(o.status)),
        if (o.statusReason.isNotEmpty) Text('Reason: ${o.statusReason}'),
      ]);
    }
    final steps = OrderStatus.track(o.fulfilment).skip(1).toList();
    final now = steps.indexOf(o.status);
    return CustomerCard(title: 'Order status', children: [
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, s) in steps.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          _StepButton(
            label: s.label,
            selected: i == now,
            done: i < now,
            onTap: i > now && !_busy ? () => _do(() => moveOrder(context, o, s)) : null,
          ),
        ],
      ]),
      if (o.status == OrderStatus.readyForDelivery) RunnerButton(order: o),
    ]);
  }

  Widget _time(Order o) {
    final time = orderTime(o).$2;
    final late = o.lateMinutes == 0 ? '' : ' (${o.lateMinutes} min late)';
    return CustomerCard(title: 'Estimated time', children: [
      Text('Customer sees: ${time[0].toLowerCase()}${time.substring(1)}$late',
          style: adminStrong.copyWith(fontSize: 18)),
      const Text('Running late? Add time and we tell the customer.'),
      Row(children: [
        for (final (i, m) in const [10, 15, 30].indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(44, 46),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: _busy
                  ? null
                  : () => _save((r) => r.addDelay(o.id, m), '$m minutes added. The customer can see it.'),
              child: Text('+$m min'),
            ),
          ),
        ],
      ]),
    ]);
  }
}

/// One step of the order. Earlier steps are shown, but cannot be tapped.
class _StepButton extends StatelessWidget {
  const _StepButton({required this.label, required this.selected, required this.done, required this.onTap});
  final String label;
  final bool selected;
  final bool done;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        enabled: onTap != null,
        label: selected ? '$label, now' : (done ? '$label, done' : label),
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          color: selected ? AppColors.sage : (done ? Colors.transparent : AppColors.card),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            side: BorderSide(color: selected ? AppColors.olive : AppColors.line, width: selected ? 2 : AppSpacing.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
              alignment: Alignment.centerLeft,
              child: Row(children: [
                Expanded(
                  child: Text(label, style: adminStrong.copyWith(color: done ? AppColors.muted : null)),
                ),
                if (done) const Icon(Icons.check, size: 20, color: AppColors.muted),
              ]),
            ),
          ),
        ),
      );
}
