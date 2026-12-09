import 'package:material_ui/material_ui.dart';

import '../models/fulfilment.dart';
import '../models/order.dart';
import '../models/order_status.dart';
import '../theme/app_colors.dart';
import '../utils/money.dart';
import '../utils/time_format.dart';
import 'badges.dart';
import 'layout.dart';

/// Compact order card used in lists (customer history and admin lists).
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.onOpen,
    this.showCustomer = false,
    this.openLabel = 'View order',
    this.extra,
  });

  final Order order;
  final VoidCallback onOpen;
  final bool showCustomer;
  final String openLabel;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(order.ref, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text('${MyTime.friendly(order.createdAt)} · ${order.fulfilment.label}',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                ]),
              ),
              const SizedBox(width: 8),
              Flexible(child: Align(alignment: Alignment.topRight, child: OrderStatusBadge(order.status))),
            ]),
            const SizedBox(height: 8),
            if (showCustomer)
              Text(order.customerName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            Text(order.itemsSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 13.5,
                    color: showCustomer ? AppColors.textMuted : AppColors.textDark,
                    fontWeight: showCustomer ? FontWeight.w400 : FontWeight.w600)),
            ?extra,
            const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider()),
            Row(children: [
              Expanded(
                child: Text(Money.format(order.totalSen),
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 15)),
              ),
              OutlinedButton(onPressed: onOpen, child: Text('$openLabel  →')),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Items, fees and total of an order (snapshot stored with the order).
class OrderSummary extends StatelessWidget {
  const OrderSummary({super.key, required this.order, this.showNotes = true});
  final Order order;
  final bool showNotes;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final l in order.lines) ...[
        InfoRow(label: '${l.qty} × ${l.name}', value: Money.format(l.lineTotalSen)),
        if (showNotes && l.note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('Note: ${l.note}', style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted, fontStyle: FontStyle.italic)),
          ),
      ],
      InfoRow(label: 'Subtotal', value: Money.format(order.subtotalSen)),
      InfoRow(
        label: order.fulfilment == Fulfilment.delivery ? 'Delivery fee' : 'Delivery fee (pickup)',
        value: Money.format(order.deliveryFeeSen),
      ),
      const Divider(height: 16),
      InfoRow(label: 'Total', value: Money.format(order.totalSen), bold: true),
    ]);
  }
}

/// Vertical progress timeline (Figure 25). Completed steps use solid icons
/// with a tick and time; remaining steps use outline icons and
/// "Waiting for update". Rejected/cancelled orders show where it stopped.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final track = OrderStatus.track(order.fulfilment);
    final current = order.status;
    final ended = current.isEndedEarly;

    // Index reached in the normal track.
    var reached = track.indexOf(current);
    if (ended) {
      // Last normal step that has a time recorded.
      reached = 0;
      for (var i = 0; i < track.length; i++) {
        if (order.statusTimes.containsKey(track[i].id)) reached = i;
      }
    }

    final steps = <_Step>[
      for (var i = 0; i < track.length; i++)
        _Step(
          title: track[i] == OrderStatus.submitted ? 'Submitted' : track[i].label,
          done: i <= reached,
          isCurrent: !ended && i == reached,
          time: order.statusTimes[track[i].id],
        ),
    ];
    if (ended) {
      steps.insert(
        reached + 1,
        _Step(title: current.label, done: true, isCurrent: true, time: order.statusTimes[current.id], isStop: true),
      );
      steps.removeRange(reached + 2, steps.length);
    }

    return Column(children: [
      for (var i = 0; i < steps.length; i++) _TimelineRow(step: steps[i], isLast: i == steps.length - 1),
    ]);
  }
}

class _Step {
  const _Step({required this.title, required this.done, required this.isCurrent, this.time, this.isStop = false});
  final String title;
  final bool done;
  final bool isCurrent;
  final DateTime? time;
  final bool isStop;
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.step, required this.isLast});
  final _Step step;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colour = step.isStop ? AppColors.danger : (step.done ? AppColors.primary : AppColors.textMuted);
    final icon = step.isStop
        ? Icons.cancel
        : step.done
            ? (step.isCurrent ? Icons.radio_button_checked : Icons.check_circle)
            : Icons.radio_button_unchecked;
    final subtitle = step.isStop
        ? (step.time != null ? MyTime.friendly(step.time) : 'Stopped')
        : step.done
            ? (step.isCurrent ? 'Current status${step.time != null ? ' · ${MyTime.time(step.time!)}' : ''}' : 'Completed${step.time != null ? ' · ${MyTime.time(step.time!)}' : ''}')
            : 'Waiting for update';
    return Semantics(
      label: '${step.title}: $subtitle',
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 28,
            child: Column(children: [
              Icon(icon, color: colour, size: 22),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: step.done ? AppColors.timelineLine : AppColors.border),
                ),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(step.title,
                    style: TextStyle(
                      fontWeight: step.isCurrent ? FontWeight.w800 : FontWeight.w700,
                      color: step.done ? AppColors.textDark : AppColors.textMuted,
                      fontSize: 14.5,
                    )),
                Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Number tile used on the dashboard and records page.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.caption, this.onTap, this.icon});
  final String label;
  final String value;
  final String? caption;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.cream,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (icon != null) ...[Icon(icon, size: 16, color: AppColors.textMuted), const SizedBox(width: 6)],
              Expanded(child: Text(label, style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600, fontSize: 13.5))),
            ]),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 26)),
            if (caption != null) Text(caption!, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}
