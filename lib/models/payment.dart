import 'fulfilment.dart';

/// Manual payment arrangements. No online payment gateway (FR-16 is out of scope).
enum PaymentMethod {
  cashOnDelivery('cash_on_delivery', 'Cash on delivery'),
  cashOnPickup('cash_on_pickup', 'Cash on pickup'),
  duitNow('duitnow', 'DuitNow QR / bank transfer');

  const PaymentMethod(this.id, this.label);
  final String id;
  final String label;

  static PaymentMethod fromId(String? id) =>
      PaymentMethod.values.firstWhere((p) => p.id == id, orElse: () => PaymentMethod.cashOnDelivery);

  /// Short name on the customer pages.
  String get customerLabel => this == duitNow ? 'DuitNow QR' : 'Cash';

  /// Cash on delivery only makes sense for delivery, cash on pickup only for pickup.
  bool supports(Fulfilment f) => switch (this) {
        PaymentMethod.cashOnDelivery => f == Fulfilment.delivery,
        PaymentMethod.cashOnPickup => f == Fulfilment.pickup,
        PaymentMethod.duitNow => true,
      };
}

/// Payment status is recorded manually by operators.
enum PaymentStatus {
  pending('pending', 'Pending'),
  paid('paid', 'Paid');

  const PaymentStatus(this.id, this.label);
  final String id;
  final String label;

  static PaymentStatus fromId(String? id) =>
      PaymentStatus.values.firstWhere((p) => p.id == id, orElse: () => PaymentStatus.pending);
}
