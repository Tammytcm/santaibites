import 'package:material_ui/material_ui.dart';

import '../models/business_status.dart';
import '../models/menu_item.dart';
import '../models/order_status.dart';
import '../models/payment.dart';
import '../theme/app_colors.dart';

/// Label colours of the final design.
enum BadgeTone { neutral, success, warning, isNew, ready, done, danger }

/// Small rounded label with a dot/icon AND text, so meaning never depends on
/// colour alone (accessibility).
class AppBadge extends StatelessWidget {
  const AppBadge({super.key, required this.label, this.tone = BadgeTone.neutral, this.icon});

  final String label;
  final BadgeTone tone;
  final IconData? icon;

  static (Color, Color) colours(BadgeTone tone) => switch (tone) {
        BadgeTone.neutral => (AppColors.tan, AppColors.text),
        BadgeTone.success => (AppColors.sage, AppColors.darkGreen),
        BadgeTone.warning => (AppColors.lightYellow, AppColors.text),
        BadgeTone.isNew => (AppColors.yellow, AppColors.text),
        BadgeTone.ready => (AppColors.olive, Colors.white),
        BadgeTone.done => (AppColors.darkGreen, Colors.white),
        BadgeTone.danger => (AppColors.red, Colors.white),
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = colours(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon != null
              ? Icon(icon, size: 16, color: fg)
              : Container(width: 7, height: 7, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Flexible(
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge(this.status, {super.key});
  final OrderStatus status;

  static BadgeTone toneOf(OrderStatus s) => switch (s) {
        OrderStatus.submitted => BadgeTone.isNew,
        OrderStatus.accepted => BadgeTone.warning,
        OrderStatus.preparing => BadgeTone.success,
        OrderStatus.readyForDelivery || OrderStatus.readyForPickup => BadgeTone.ready,
        OrderStatus.outForDelivery => BadgeTone.neutral,
        OrderStatus.delivered || OrderStatus.collected => BadgeTone.done,
        OrderStatus.rejected || OrderStatus.cancelled => BadgeTone.danger,
      };

  static IconData iconOf(OrderStatus s) => switch (s) {
        OrderStatus.submitted => Icons.schedule,
        OrderStatus.accepted => Icons.thumb_up_alt_outlined,
        OrderStatus.preparing => Icons.outdoor_grill_outlined,
        OrderStatus.readyForDelivery || OrderStatus.readyForPickup => Icons.inventory_2_outlined,
        OrderStatus.outForDelivery => Icons.delivery_dining,
        OrderStatus.delivered || OrderStatus.collected => Icons.check_circle,
        OrderStatus.rejected || OrderStatus.cancelled => Icons.cancel_outlined,
      };

  @override
  Widget build(BuildContext context) =>
      AppBadge(label: status.label, tone: toneOf(status), icon: iconOf(status));
}

class PaymentStatusBadge extends StatelessWidget {
  const PaymentStatusBadge(this.status, {super.key});
  final PaymentStatus status;

  @override
  Widget build(BuildContext context) => AppBadge(
        label: status == PaymentStatus.paid ? 'Paid' : 'Payment pending',
        tone: status == PaymentStatus.paid ? BadgeTone.success : BadgeTone.warning,
        icon: status == PaymentStatus.paid ? Icons.check : Icons.hourglass_empty,
      );
}

class AvailabilityBadge extends StatelessWidget {
  const AvailabilityBadge(this.item, {super.key});
  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    final label = item.availabilityLabel;
    if (label == 'Hidden') return const AppBadge(label: 'Hidden', tone: BadgeTone.neutral, icon: Icons.visibility_off);
    if (label == 'Sold out') return const AppBadge(label: 'Sold out', tone: BadgeTone.danger, icon: Icons.block);
    if (label.startsWith('Only')) return AppBadge(label: label, tone: BadgeTone.warning, icon: Icons.inventory_2_outlined);
    return const AppBadge(label: 'Available', tone: BadgeTone.success, icon: Icons.check);
  }
}

class BusinessStatusBadge extends StatelessWidget {
  const BusinessStatusBadge(this.status, {super.key});
  final BusinessStatus status;

  @override
  Widget build(BuildContext context) => switch (status) {
        BusinessStatus.open => const AppBadge(label: 'Accepting orders', tone: BadgeTone.success, icon: Icons.storefront),
        BusinessStatus.paused => const AppBadge(label: 'Orders paused', tone: BadgeTone.warning, icon: Icons.pause_circle_outline),
        BusinessStatus.closed => const AppBadge(label: 'Closed', tone: BadgeTone.danger, icon: Icons.do_not_disturb_on_outlined),
      };
}
