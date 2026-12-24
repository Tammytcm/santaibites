import 'package:flutter/services.dart';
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
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../utils/time_format.dart';
import '../../utils/whatsapp.dart';
import '../../widgets/badges.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/layout.dart';
import '../../widgets/order_widgets.dart';
import '../../widgets/states.dart';

const estimateSuggestions = ['10–15 min', '15–25 min', '20–30 min', '30–45 min', 'Ready by 9:00 PM'];
const delaySuggestions = [
  'Sorry, we are busy – your order will take about 15 minutes longer.',
  'Runner delayed by rain. Thank you for waiting!',
  'Waiting for a runner – will be on the way soon.',
];

/// Order details (Figure 11) – FR-12, FR-13. Every change here updates the
/// customer's order page in real time.
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    if (data.loading) return const LoadingView(message: 'Loading order…');
    final o = data.order(orderId);
    final back = Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => context.go('/admin/orders'),
        icon: const Icon(Icons.arrow_back, size: 18),
        label: const Text('All orders'),
      ),
    );
    if (o == null) {
      return PageBody(maxWidth: 1000, children: [
        back,
        const EmptyView(icon: Icons.search_off, title: 'Order not found', message: 'It may be older than the loaded list or was deleted (demo data).'),
      ]);
    }
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final left = [
      _StatusCard(key: ValueKey('status-${o.id}-${o.status.id}'), order: o),
      gap12,
      _EstimateCard(key: ValueKey('est-${o.id}-${o.estimate}-${o.delayMessage}'), order: o),
      gap12,
      SectionCard(title: 'Status history', child: OrderTimeline(order: o)),
    ];
    final right = [
      _CustomerCard(order: o),
      gap12,
      SectionCard(title: 'Items & totals', child: OrderSummary(order: o)),
      gap12,
      _PaymentCard(order: o),
      gap12,
      _RunnerCard(order: o),
    ];
    return PageBody(maxWidth: 1100, children: [
      back,
      PageHeader(
        eyebrow: 'Order details',
        title: 'Order ${o.ref}',
        subtitle: 'Received ${MyTime.friendly(o.createdAt)} · ${o.fulfilment.label}${o.isDemo ? ' · DEMO ORDER' : ''}',
      ),
      if (wide)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: left)),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: right)),
        ])
      else ...[
        ...left.take(3),
        gap12,
        ...right,
        gap12,
        left.last,
      ],
    ]);
  }
}

AdminRepository _repo(BuildContext context) => context.read<AdminData>().repo;

Future<void> _run(BuildContext context, Future<void> Function() action, String success) async {
  try {
    await action();
    if (context.mounted) showMessage(context, success);
  } catch (e) {
    if (context.mounted) showMessage(context, friendlyError(e), error: true);
  }
}

/// Current status, quick accept/reject and the status selector.
class _StatusCard extends StatefulWidget {
  const _StatusCard({super.key, required this.order});
  final Order order;

  @override
  State<_StatusCard> createState() => _StatusCardState();
}

class _StatusCardState extends State<_StatusCard> {
  OrderStatus? _next;
  bool _busy = false;

  Future<void> _change(OrderStatus to) async {
    final o = widget.order;
    String reason = '';
    if (to == OrderStatus.rejected || to == OrderStatus.cancelled) {
      final r = await askReason(
        context,
        title: to == OrderStatus.rejected ? 'Reject ${o.ref}?' : 'Cancel ${o.ref}?',
        message: 'The customer will see this reason on their order page.',
        confirmLabel: to == OrderStatus.rejected ? 'Reject order' : 'Cancel order',
        suggestions: const ['Item sold out', 'Outside delivery area', 'Shop closing soon', 'Customer requested cancellation'],
      );
      if (r == null) return;
      reason = r;
    } else if (to.isFinal) {
      final ok = await confirmAction(context,
          title: 'Mark as ${to.label.toLowerCase()}?',
          message: 'This completes ${o.ref}. Completed orders cannot be moved back. Payment is set to paid; you can correct it here.',
          confirmLabel: 'Mark ${to.label.toLowerCase()}');
      if (!ok) return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    await _run(context, () => _repo(context).changeStatus(o, to, reason: reason),
        '${o.ref} is now "${to.label}". The customer can see it.');
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final options = o.status.nextOptions(o.fulfilment).where((s) => !s.isEndedEarly).toList();
    if (_next != null && !options.contains(_next)) _next = null;
    _next ??= options.isEmpty ? null : options.first;

    return SectionCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('CURRENT STATUS', style: TextStyle(fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
              gap4,
              OrderStatusBadge(o.status),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const Text('ORDER TOTAL', style: TextStyle(fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
            Text(Money.format(o.totalSen), style: const TextStyle(color: AppColors.primary, fontSize: 20, fontWeight: FontWeight.w800)),
          ]),
        ]),
        if (o.statusReason.isNotEmpty) ...[gap8, Text('Reason: ${o.statusReason}', style: const TextStyle(color: AppColors.danger))],
        if (o.status.isFinal) ...[
          gap12,
          Text('This order is ${o.status.label.toLowerCase()} and can no longer be changed.',
              style: const TextStyle(color: AppColors.textMuted)),
        ] else ...[
          if (o.status == OrderStatus.submitted) ...[
            gap12,
            const NoticeBox(message: 'New order – please accept or reject it so the customer knows.'),
            gap12,
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : () => _change(OrderStatus.accepted),
                  icon: const Icon(Icons.check),
                  label: const Text('Accept order'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    backgroundColor: AppColors.dangerBg,
                    side: const BorderSide(color: AppColors.dangerBorder),
                  ),
                  onPressed: _busy ? null : () => _change(OrderStatus.rejected),
                  icon: const Icon(Icons.close),
                  label: const Text('Reject'),
                ),
              ),
            ]),
          ],
          if (options.isNotEmpty) ...[
            gap16,
            const Text('Update order status', style: TextStyle(fontWeight: FontWeight.w700)),
            gap8,
            DropdownButtonFormField<OrderStatus>(
              initialValue: _next,
              isExpanded: true,
              items: [for (final s in options) DropdownMenuItem(value: s, child: Text(s.label))],
              onChanged: _busy ? null : (v) => setState(() => _next = v),
            ),
            gap8,
            FilledButton(
              onPressed: _busy || _next == null ? null : () => _change(_next!),
              child: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Save status & sync customer view'),
            ),
          ],
          gap8,
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: _busy ? null : () => _change(OrderStatus.cancelled),
              child: const Text('Cancel this order…'),
            ),
          ),
          if (o.stockDeducted)
            Text(o.status == OrderStatus.accepted
                ? 'Stock was taken when the order was accepted. It goes back if you cancel now.'
                : 'The food is already being made, so the stock will not go back if you cancel.',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ],
      ]),
    );
  }
}

/// Estimate + delay message (FR-08, FR-13).
class _EstimateCard extends StatefulWidget {
  const _EstimateCard({super.key, required this.order});
  final Order order;

  @override
  State<_EstimateCard> createState() => _EstimateCardState();
}

class _EstimateCardState extends State<_EstimateCard> {
  late final _estimate = TextEditingController(text: widget.order.estimate);
  late final _delay = TextEditingController(text: widget.order.delayMessage);
  bool _busy = false;

  @override
  void dispose() {
    _estimate.dispose();
    _delay.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final dirty = _estimate.text.trim() != o.estimate || _delay.text.trim() != o.delayMessage;
    return SectionCard(
      title: 'Estimated time & delay message',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(
          o.fulfilment == Fulfilment.delivery ? 'Estimated delivery time' : 'Estimated pickup time',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        gap4,
        TextField(
          controller: _estimate,
          maxLength: 80,
          enabled: !o.status.isFinal,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: 'e.g. 15–25 min', counterText: ''),
        ),
        gap4,
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final s in estimateSuggestions)
            ActionChip(label: Text(s), onPressed: o.status.isFinal ? null : () => setState(() => _estimate.text = s)),
        ]),
        gap12,
        const Text('Delay / update message for the customer (optional)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        gap4,
        TextField(
          controller: _delay,
          maxLength: 200,
          maxLines: 2,
          enabled: !o.status.isFinal,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: 'Leave empty if there is no delay'),
        ),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final s in delaySuggestions)
            ActionChip(label: Text(s, overflow: TextOverflow.ellipsis), onPressed: o.status.isFinal ? null : () => setState(() => _delay.text = s)),
        ]),
        gap12,
        Row(children: [
          Expanded(
            child: FilledButton(
              onPressed: _busy || !dirty || o.status.isFinal
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      await _run(context,
                          () => _repo(context).updateOrderInfo(o.id, estimate: _estimate.text, delayMessage: _delay.text),
                          'Estimate updated. The customer can see it now.');
                      if (mounted) setState(() => _busy = false);
                    },
              child: const Text('Save & update customer'),
            ),
          ),
          if (_delay.text.isNotEmpty && !o.status.isFinal) ...[
            const SizedBox(width: 8),
            OutlinedButton(onPressed: () => setState(() => _delay.clear()), child: const Text('Clear delay')),
          ],
        ]),
      ]),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    return SectionCard(
      title: 'Customer information',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InfoRow(label: 'Name', value: o.customerName),
        InfoRow(label: 'Contact', value: o.customerPhone),
        InfoRow(label: 'Fulfilment', value: o.fulfilment.label),
        InfoRow(label: o.fulfilment == Fulfilment.delivery ? 'Address' : 'Pickup', value: o.fulfilment == Fulfilment.delivery ? o.address : o.pickupLocation),
        InfoRow(label: 'Customer instructions', value: o.orderNote),
        InfoRow(label: 'Internal note', value: o.operatorNote),
        gap8,
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            onPressed: () => WhatsApp.open(phone: o.customerPhone, message: 'Hi ${o.customerName}, this is Santai Bites about your order ${o.ref}.'),
            icon: const Icon(Icons.chat_outlined, size: 18),
            label: const Text('WhatsApp customer'),
          ),
          OutlinedButton.icon(
            onPressed: () => _editNote(context),
            icon: const Icon(Icons.edit_note, size: 18),
            label: const Text('Edit internal note'),
          ),
        ]),
      ]),
    );
  }

  Future<void> _editNote(BuildContext context) async {
    final c = TextEditingController(text: order.operatorNote);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Internal note'),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: c,
            maxLength: 300,
            maxLines: 3,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Only operators see this (e.g. "sambal packed separately").'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Save')),
        ],
      ),
    );
    if (result != null && context.mounted) {
      await _run(context, () => _repo(context).updateOrderInfo(order.id, operatorNote: result), 'Note saved.');
    }
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final paid = o.paymentStatus == PaymentStatus.paid;
    return SectionCard(
      title: 'Payment (recorded manually)',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InfoRow(label: 'Method', value: o.paymentMethod.label),
        Row(children: [
          const Expanded(child: Text('Status', style: TextStyle(color: AppColors.textMuted))),
          PaymentStatusBadge(o.paymentStatus),
        ]),
        gap8,
        OutlinedButton(
          onPressed: () async {
            final ok = await confirmAction(context,
                title: paid ? 'Mark as payment pending?' : 'Mark ${o.ref} as paid?',
                message: paid
                    ? 'Use this only if the payment was recorded by mistake.'
                    : 'Confirm that ${Money.format(o.totalSen)} was received (${o.paymentMethod.label}).',
                confirmLabel: paid ? 'Mark pending' : 'Mark paid');
            if (ok && context.mounted) {
              await _run(context,
                  () => _repo(context).updateOrderInfo(o.id, paymentStatus: paid ? PaymentStatus.pending : PaymentStatus.paid),
                  paid ? 'Payment set to pending.' : 'Payment recorded as paid.');
            }
          },
          child: Text(paid ? 'Undo: mark as pending' : 'Mark paid'),
        ),
      ]),
    );
  }
}

/// Prepares a WhatsApp message for the runner (no runner portal – out of scope).
class _RunnerCard extends StatelessWidget {
  const _RunnerCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final msg = WhatsApp.runnerMessage(order);
    return SectionCard(
      title: 'Share with runner',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(8)),
          child: SelectableText(msg, style: const TextStyle(fontSize: 13)),
        ),
        gap8,
        const Text('WhatsApp opens with this message. You choose the runner and press send – nothing is sent automatically.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        gap8,
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            onPressed: () => WhatsApp.open(message: msg),
            icon: const Icon(Icons.share, size: 18),
            label: const Text('Share via WhatsApp'),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: msg));
              if (context.mounted) showMessage(context, 'Delivery details copied.');
            },
            icon: const Icon(Icons.copy, size: 18),
            label: const Text('Copy'),
          ),
        ]),
      ]),
    );
  }
}
