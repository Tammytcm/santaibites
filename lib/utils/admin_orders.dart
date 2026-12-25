import '../models/fulfilment.dart';
import '../models/order.dart';
import '../models/order_status.dart';
import '../models/payment.dart';
import 'time_format.dart';
import 'validators.dart';

/// Rules for the order lists and records in the admin site (pure functions,
/// see test/admin_screens_test.dart).
class AdminOrders {
  AdminOrders._();

  /// Items on one order card. The others are behind "+ 2 more items".
  static const maxItemsOnCard = 3;

  /// The one next step of an order and the text of its button.
  static (OrderStatus, String)? nextStep(Order o) => switch (o.status) {
        OrderStatus.submitted => (OrderStatus.accepted, 'Accept'),
        OrderStatus.accepted => (OrderStatus.preparing, 'Start preparing'),
        OrderStatus.preparing => (
            o.fulfilment == Fulfilment.delivery ? OrderStatus.readyForDelivery : OrderStatus.readyForPickup,
            'Mark as ready',
          ),
        OrderStatus.readyForDelivery => (OrderStatus.outForDelivery, 'Out for delivery'),
        OrderStatus.outForDelivery => (OrderStatus.delivered, 'Mark as delivered'),
        OrderStatus.readyForPickup => (OrderStatus.collected, 'Mark as collected'),
        _ => null,
      };

  /// Items with a choice or request first, so the kitchen does not miss them.
  static List<OrderLine> requestsFirst(List<OrderLine> lines) => [
        ...lines.where((l) => l.lineNote.isNotEmpty),
        ...lines.where((l) => l.lineNote.isEmpty),
      ];

  /// "+ 2 more items, 1 with a request". Empty when nothing is hidden.
  static String moreText(List<OrderLine> hidden) {
    if (hidden.isEmpty) return '';
    final asks = hidden.where((l) => l.lineNote.isNotEmpty).length;
    return '+ ${hidden.length} more ${hidden.length == 1 ? 'item' : 'items'}${asks == 0 ? '' : ', $asks with a request'}';
  }

  /// An order that is still being saved has no time yet: it is the newest.
  static List<Order> oldestFirst(Iterable<Order> orders) {
    final now = DateTime.now();
    return orders.toList()..sort((a, b) => (a.createdAt ?? now).compareTo(b.createdAt ?? now));
  }

  /// Placed in the last [days] days. 1 = today. Malaysian time.
  static bool placedWithin(Order o, int days, {DateTime? now}) {
    if (o.createdAt == null) return true;
    DateTime day(DateTime t) {
      final m = MyTime.toMalaysia(t);
      return DateTime.utc(m.year, m.month, m.day);
    }

    return day(now ?? DateTime.now()).difference(day(o.createdAt!)).inDays < days;
  }

  /// "3 finished and 1 cancelled today" (rejected orders only when there are any).
  static String todayText(Iterable<Order> orders, {DateTime? now}) {
    final today = orders.where((o) => placedWithin(o, 1, now: now)).toList();
    final finished = today.where((o) => o.status.isCompleted).length;
    final cancelled = today.where((o) => o.status == OrderStatus.cancelled).length;
    final rejected = today.where((o) => o.status == OrderStatus.rejected).length;
    return rejected == 0
        ? '$finished finished and $cancelled cancelled today'
        : '$finished finished, $cancelled cancelled and $rejected rejected today';
  }

  /// Search by order number, name or phone.
  static bool matches(Order o, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final digits = Validators.normalisePhone(q);
    return o.ref.toLowerCase().contains(q) ||
        o.refNumber.toString() == q ||
        o.customerName.toLowerCase().contains(q) ||
        (digits.length >= 3 && Validators.normalisePhone(o.customerPhone).contains(digits));
  }
}

/// Totals on the Records page.
class RecordsSummary {
  const RecordsSummary({required this.finished, required this.earnedSen, required this.items});

  /// Delivered + collected orders.
  final int finished;

  /// Finished orders that are paid, including the delivery fee.
  final int earnedSen;

  /// Item name and quantity in finished orders, most sold first.
  final List<(String, int)> items;

  int get itemsSold => items.fold(0, (s, i) => s + i.$2);

  static RecordsSummary of(Iterable<Order> orders) {
    final finished = orders.where((o) => o.status.isCompleted).toList();
    final sold = <String, int>{};
    for (final l in finished.expand((o) => o.lines)) {
      sold[l.name] = (sold[l.name] ?? 0) + l.qty;
    }
    final items = [for (final e in sold.entries) (e.key, e.value)]
      ..sort((a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$1.compareTo(b.$1));
    return RecordsSummary(
      finished: finished.length,
      earnedSen: finished
          .where((o) => o.paymentStatus == PaymentStatus.paid)
          .fold(0, (s, o) => s + o.totalSen),
      items: items,
    );
  }
}
