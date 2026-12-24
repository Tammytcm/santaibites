import 'package:cloud_firestore/cloud_firestore.dart';

import 'fulfilment.dart';
import 'line_note.dart';
import 'order_status.dart';
import 'payment.dart';

/// One line in an order. A *snapshot* of the product at the time of ordering,
/// so later menu price changes never change old orders.
class OrderLine {
  const OrderLine({
    required this.itemId,
    required this.name,
    required this.unitPriceSen,
    required this.qty,
    this.note = '',
  });

  final String itemId;
  final String name;
  final int unitPriceSen;
  final int qty;

  /// Choices and request in one text (see LineNote).
  final String note;

  int get lineTotalSen => unitPriceSen * qty;
  LineNote get lineNote => LineNote.decode(note);

  /// Exactly these 5 fields are allowed by firestore.rules.
  Map<String, dynamic> toMap() => {
        'itemId': itemId,
        'name': name,
        'unitPriceSen': unitPriceSen,
        'qty': qty,
        'note': note,
      };

  factory OrderLine.fromMap(Map<String, dynamic> m) => OrderLine(
        itemId: (m['itemId'] ?? '') as String,
        name: (m['name'] ?? '') as String,
        unitPriceSen: (m['unitPriceSen'] ?? 0) as int,
        qty: (m['qty'] ?? 0) as int,
        note: (m['note'] ?? '') as String,
      );
}

/// A customer order, stored in the `orders` collection.
class Order {
  const Order({
    required this.id,
    required this.ref,
    required this.refNumber,
    required this.customerUid,
    required this.customerName,
    required this.customerPhone,
    required this.fulfilment,
    required this.address,
    required this.pickupLocation,
    required this.lines,
    required this.subtotalSen,
    required this.deliveryFeeSen,
    required this.totalSen,
    required this.orderNote,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.status,
    required this.statusTimes,
    this.createdAt,
    this.updatedAt,
    this.statusReason = '',
    this.estimate = '',
    this.delayMessage = '',
    this.operatorNote = '',
    this.etaAt,
    this.lateMinutes = 0,
    this.stockDeducted = false,
    this.isDemo = false,
    this.hasPendingWrites = false,
  });

  /// Random, unguessable Firestore document ID (used in links).
  final String id;

  /// Human-friendly reference shown to people, e.g. "SB-1025".
  final String ref;
  final int refNumber;
  final String customerUid;
  final String customerName;
  final String customerPhone;
  final Fulfilment fulfilment;
  final String address;
  final String pickupLocation;
  final List<OrderLine> lines;
  final int subtotalSen;
  final int deliveryFeeSen;
  final int totalSen;
  final String orderNote;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final OrderStatus status;

  /// When each status was reached, e.g. {'submitted': ..., 'accepted': ...}.
  final Map<String, DateTime> statusTimes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Reason given by the operator when rejecting or cancelling.
  final String statusReason;

  /// Operator's estimate, e.g. "15–25 min" or "Ready by 9:30 PM".
  final String estimate;

  /// Delay message from the operator, shown prominently to the customer.
  final String delayMessage;

  /// Internal operator note (customers do not see it on screen).
  final String operatorNote;

  /// Estimated ready / arrival time. null before acceptance and on older orders.
  final DateTime? etaAt;

  /// Total delay added by the operator, in minutes.
  final int lateMinutes;

  /// True after stock was deducted at acceptance (so it can be restored).
  final bool stockDeducted;
  final bool isDemo;

  /// True while this device's write has not reached the server yet.
  final bool hasPendingWrites;

  int get itemCount => lines.fold(0, (s, l) => s + l.qty);

  String get itemsSummary => lines.map((l) => '${l.qty} × ${l.name}').join(' · ');

  /// "2 × Potato Spring, 2 × Blue Lemon Sparkle": one entry per item, also when
  /// it is on more than one line.
  String get itemsShort {
    final totals = <String, int>{};
    for (final l in lines) {
      totals[l.name] = (totals[l.name] ?? 0) + l.qty;
    }
    return totals.entries.map((e) => '${e.value} × ${e.key}').join(', ');
  }

  /// Like [itemsSummary], with the choices and requests (WhatsApp, CSV).
  String get itemsDetail => lines
      .map((l) => '${l.qty} × ${l.name}${l.lineNote.isEmpty ? '' : ' (${l.lineNote.text})'}')
      .join(' · ');

  /// The estimate text customers should see.
  String get customerEstimate {
    if (status.isEndedEarly) return 'No longer in progress';
    if (status.isCompleted) return status.label;
    if (estimate.isNotEmpty) return estimate;
    if (status == OrderStatus.submitted) return 'Awaiting acceptance';
    return 'Estimate to be updated by Santai Bites';
  }

  factory Order.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final lines = ((d['items'] ?? const []) as List)
        .map((e) => OrderLine.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final times = <String, DateTime>{};
    final rawTimes = (d['statusTimes'] ?? const {}) as Map;
    rawTimes.forEach((k, v) {
      if (v is Timestamp) times[k as String] = v.toDate();
    });
    return Order(
      id: doc.id,
      ref: (d['ref'] ?? '') as String,
      refNumber: (d['refNumber'] ?? 0) as int,
      customerUid: (d['customerUid'] ?? '') as String,
      customerName: (d['customerName'] ?? '') as String,
      customerPhone: (d['customerPhone'] ?? '') as String,
      fulfilment: Fulfilment.fromId(d['fulfilment'] as String?),
      address: (d['address'] ?? '') as String,
      pickupLocation: (d['pickupLocation'] ?? '') as String,
      lines: lines,
      subtotalSen: (d['subtotalSen'] ?? 0) as int,
      deliveryFeeSen: (d['deliveryFeeSen'] ?? 0) as int,
      totalSen: (d['totalSen'] ?? 0) as int,
      orderNote: (d['orderNote'] ?? '') as String,
      paymentMethod: PaymentMethod.fromId(d['paymentMethod'] as String?),
      paymentStatus: PaymentStatus.fromId(d['paymentStatus'] as String?),
      status: OrderStatus.fromId(d['status'] as String?),
      statusTimes: times,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate(),
      statusReason: (d['statusReason'] ?? '') as String,
      estimate: (d['estimate'] ?? '') as String,
      delayMessage: (d['delayMessage'] ?? '') as String,
      operatorNote: (d['operatorNote'] ?? '') as String,
      etaAt: (d['etaAt'] as Timestamp?)?.toDate(),
      lateMinutes: (d['lateMinutes'] ?? 0) as int,
      stockDeducted: (d['stockDeducted'] ?? false) as bool,
      isDemo: (d['isDemo'] ?? false) as bool,
      hasPendingWrites: doc.metadata.hasPendingWrites,
    );
  }
}
