import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../models/business_settings.dart';
import '../models/cart_line.dart';
import '../models/fulfilment.dart';
import '../models/menu_item.dart';
import '../models/order.dart';
import '../models/payment.dart';
import '../utils/order_calculator.dart';
import '../utils/reconnect.dart' as network;
import '../utils/validators.dart';

/// Customer details entered at checkout.
class CheckoutDetails {
  const CheckoutDetails({
    required this.name,
    required this.phone,
    required this.fulfilment,
    required this.address,
    required this.paymentMethod,
    required this.orderNote,
  });

  final String name;
  final String phone;
  final Fulfilment fulfilment;
  final String address;
  final PaymentMethod paymentMethod;
  final String orderNote;
}

/// A problem the customer can fix (e.g. price changed, item sold out).
class CheckoutProblem implements Exception {
  CheckoutProblem(this.messages);
  final List<String> messages;
  @override
  String toString() => messages.join('\n');
}

/// Customer-side order access (customer Firebase instance).
class OrderRepository {
  OrderRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _orders => _db.collection('orders');

  /// A new random order ID. Generated once per checkout attempt and reused
  /// on retries, so pressing "Place order" twice can never create two orders.
  String newOrderId() => _orders.doc().id;

  /// Checks the cart against the live menu and settings BEFORE sending.
  /// (Firestore rules repeat these checks; this is for friendly messages.)
  static List<String> findProblems({
    required List<CartLine> cart,
    required Map<String, MenuItem> menu,
    required BusinessSettings settings,
    required CheckoutDetails details,
  }) {
    final problems = <String>[];
    if (!settings.acceptsOrders) {
      problems.add('Santai Bites is ${settings.status.label.toLowerCase()} right now, so new orders cannot be placed.');
    }
    if (cart.isEmpty) problems.add('Your cart is empty.');
    if (cart.length > OrderLimits.maxLines) {
      problems.add('Please order at most ${OrderLimits.maxLines} different lines at once.');
    }
    if (!settings.fulfilmentEnabled(details.fulfilment)) {
      problems.add('${details.fulfilment.label} is not available right now.');
    }
    if (!settings.paymentOptionsFor(details.fulfilment).contains(details.paymentMethod)) {
      problems.add('Please choose an available payment method.');
    }
    problems.addAll(findItemProblems(cart, menu));
    return problems;
  }

  /// Checks every item once. The quantity is the TOTAL over all lines of that
  /// item, because the rules can only check each line alone.
  static List<String> findItemProblems(List<CartLine> cart, Map<String, MenuItem> menu) {
    final totals = <String, int>{};
    for (final l in cart) {
      totals[l.itemId] = (totals[l.itemId] ?? 0) + l.qty;
    }
    final problems = <String>{}; // a set: one message per item
    for (final line in cart) {
      final m = menu[line.itemId];
      final total = totals[line.itemId]!;
      if (m == null || !m.canOrder) {
        problems.add('${line.name} is no longer available. Please remove it from your cart.');
      } else if (m.priceSen != line.unitPriceSen || m.name != line.name) {
        problems.add('${m.name} has been updated. Please check your cart again.');
      } else if (m.stock != null && total > m.stock!) {
        problems.add('Only ${m.stock} × ${m.name} left. Please reduce the quantity.');
      } else if (total > OrderLimits.maxQtyPerItem) {
        problems.add('Please order at most ${OrderLimits.maxQtyPerItem} × ${m.name}.');
      }
    }
    return problems.toList();
  }

  /// Saves the order. Returns only after the server has stored it.
  /// If [orderId] already exists (a repeated tap or retry), the existing
  /// order is returned instead of creating a duplicate.
  Future<String> submit({
    required String uid,
    required String orderId,
    required List<CartLine> cart,
    required BusinessSettings settings,
    required CheckoutDetails details,
  }) async {
    final orderRef = _orders.doc(orderId);
    final counterRef = _db.collection('counters').doc('orders');
    final totals = OrderTotals.of(cart, deliveryFeeSen: settings.feeFor(details.fulfilment));
    final lines = cart
        .map((c) => OrderLine(itemId: c.itemId, name: c.name, unitPriceSen: c.unitPriceSen, qty: c.qty, note: c.note)) // not trimmed: the newline after the choices matters
        .toList();

    return _db.runTransaction<String>((tx) async {
      final existing = await tx.get(orderRef);
      if (existing.exists) return orderId; // already saved earlier – no duplicate

      final counter = await tx.get(counterRef);
      if (!counter.exists) {
        throw CheckoutProblem(['The ordering system is not set up yet. Please contact Santai Bites on WhatsApp.']);
      }
      final number = counter.data()!['next'] as int;

      tx.set(orderRef, {
        'ref': 'SB-$number',
        'refNumber': number,
        'customerUid': uid,
        'customerName': details.name.trim(),
        'customerPhone': Validators.normalisePhone(details.phone),
        'fulfilment': details.fulfilment.id,
        'address': details.fulfilment == Fulfilment.delivery ? details.address.trim() : '',
        'pickupLocation': settings.pickupLocation,
        'items': lines.map((l) => l.toMap()).toList(),
        'subtotalSen': totals.subtotalSen,
        'deliveryFeeSen': totals.deliveryFeeSen,
        'totalSen': totals.totalSen,
        'orderNote': details.orderNote.trim(),
        'paymentMethod': details.paymentMethod.id,
        'paymentStatus': PaymentStatus.pending.id,
        'status': 'submitted',
        'statusTimes': {'submitted': FieldValue.serverTimestamp()},
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'isDemo': false,
      });
      tx.update(counterRef, {'next': number + 1, 'lastOrderId': orderId});
      return orderId;
    });
  }

  /// Without the server, "nothing found" only means "not known".
  static void _needServer(SnapshotMetadata m) {
    if (m.isFromCache) throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
  }

  Future<void> reconnect() => network.reconnect(_db);

  /// Live updates of one order (status changes appear automatically).
  Stream<Order?> watchOrder(String orderId) =>
      _orders.doc(orderId).snapshots(includeMetadataChanges: true).map((s) {
        if (s.exists) return Order.fromDoc(s);
        _needServer(s.metadata);
        return null;
      });

  /// All orders placed from this browser (same anonymous user), newest first.
  Stream<List<Order>> watchMyOrders(String uid) => _orders
      .where('customerUid', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots(includeMetadataChanges: true)
      .map((q) {
        if (q.docs.isEmpty) _needServer(q.metadata);
        return q.docs.map(Order.fromDoc).toList();
      });
}
