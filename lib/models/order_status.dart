import 'fulfilment.dart';

/// The single status model used by customer and admin screens (FR-07, FR-13).
///
/// Delivery:  submitted → accepted → preparing → readyForDelivery → outForDelivery → delivered
/// Pickup:    submitted → accepted → preparing → readyForPickup → collected
/// Ending early: rejected (only from submitted) or cancelled (from any non-final status).
///
/// IMPORTANT: firestore.rules contains the same rules. If you change the
/// transitions here, change them there too.
enum OrderStatus {
  // Shown as "New" to match the storyboard (Fig. 10, Fig. 25); stored as 'submitted'.
  submitted('submitted', 'New', 'We have your order'),
  accepted('accepted', 'Accepted', 'Santai Bites accepted it'),
  preparing('preparing', 'Preparing', 'Your food is being made'),
  readyForDelivery('ready_for_delivery', 'Ready for delivery', 'Your food is packed'),
  outForDelivery('out_for_delivery', 'Out for delivery', 'Your food is on the way'),
  delivered('delivered', 'Delivered', 'Enjoy your food'),
  readyForPickup('ready_for_pickup', 'Ready for pick up', 'You can collect it now'),
  collected('collected', 'Collected', 'Enjoy your food'),
  rejected('rejected', 'Rejected', 'Santai Bites could not accept it'),
  cancelled('cancelled', 'Cancelled', 'This order was cancelled');

  const OrderStatus(this.id, this.label, this.customerDescription);

  /// Value stored in Firestore.
  final String id;
  final String label;
  final String customerDescription;

  static OrderStatus fromId(String? id) =>
      OrderStatus.values.firstWhere((s) => s.id == id, orElse: () => OrderStatus.submitted);

  /// The normal progress track for a fulfilment method.
  static List<OrderStatus> track(Fulfilment f) => f == Fulfilment.delivery
      ? const [submitted, accepted, preparing, readyForDelivery, outForDelivery, delivered]
      : const [submitted, accepted, preparing, readyForPickup, collected];

  bool get isFinal => this == delivered || this == collected || this == rejected || this == cancelled;
  bool get isEndedEarly => this == rejected || this == cancelled;
  bool get isCompleted => this == delivered || this == collected;

  /// True when the order has been accepted (or progressed further) by the business.
  bool get isAccepted => !isEndedEarly && this != submitted;

  /// Statuses an operator may move to from this status.
  List<OrderStatus> nextOptions(Fulfilment f) {
    if (isFinal) return const [];
    final t = track(f);
    final i = t.indexOf(this);
    final forward = i < 0 ? <OrderStatus>[] : t.sublist(i + 1);
    return [
      ...forward,
      if (this == submitted) rejected,
      cancelled,
    ];
  }

  bool canMoveTo(OrderStatus to, Fulfilment f) => nextOptions(f).contains(to);

  /// True when moving to [to] leaves out one or more steps. Never true for
  /// the normal next step, or for rejected and cancelled.
  bool skipsTo(OrderStatus to, Fulfilment f) {
    final t = track(f);
    return t.contains(this) && t.indexOf(to) > t.indexOf(this) + 1;
  }
}
