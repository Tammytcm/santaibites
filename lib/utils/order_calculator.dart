import '../models/cart_line.dart';

/// Pure price calculation used by the cart, checkout and tests.
/// Firestore rules repeat the same calculation as the trusted check.
class OrderTotals {
  const OrderTotals({required this.subtotalSen, required this.deliveryFeeSen});
  final int subtotalSen;
  final int deliveryFeeSen;
  int get totalSen => subtotalSen + deliveryFeeSen;

  static OrderTotals of(List<CartLine> lines, {required int deliveryFeeSen}) {
    final subtotal = lines.fold<int>(0, (s, l) => s + l.lineTotalSen);
    return OrderTotals(subtotalSen: subtotal, deliveryFeeSen: lines.isEmpty ? 0 : deliveryFeeSen);
  }
}

/// Limits shared with firestore.rules.
class OrderLimits {
  OrderLimits._();

  /// Lines per order (the same item with another choice is its own line). Firestore rules can only look up a limited
  /// number of documents per request, so this cannot be much higher.
  static const maxLines = 8;

  /// Units of one item per order, over all its lines.
  static const maxQtyPerItem = 20;
}
