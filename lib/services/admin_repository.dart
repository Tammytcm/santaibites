import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../config/app_config.dart';
import '../models/business_settings.dart';
import '../models/menu_category.dart';
import '../models/menu_item.dart';
import '../models/order.dart';
import '../models/order_status.dart';
import '../models/payment.dart';
import '../state/live_value.dart';
import '../utils/order_eta.dart';
import '../utils/reconnect.dart' as network;

/// A problem an operator must resolve before continuing (e.g. not enough stock).
class AdminActionProblem implements Exception {
  AdminActionProblem(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Operator-side database access (admin Firebase instance).
/// Every write here is also checked by firestore.rules (operator only).
class AdminRepository {
  AdminRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _orders => _db.collection('orders');
  CollectionReference<Map<String, dynamic>> get _menu => _db.collection('menu_items');
  DocumentReference<Map<String, dynamic>> get _settings => _db.collection('settings').doc('business');

  // ---------- live data ----------
  Stream<Answer<List<Order>>> watchOrders() => _orders
      .orderBy('createdAt', descending: true)
      .limit(AppConfig.adminOrderLimit)
      .snapshots(includeMetadataChanges: true)
      .map((q) => (data: q.docs.map(Order.fromDoc).toList(), fromCache: q.metadata.isFromCache));

  Stream<Answer<List<MenuItem>>> watchMenu() => _menu
      .snapshots(includeMetadataChanges: true)
      .map((q) => (data: q.docs.map(MenuItem.fromDoc).toList()..sort(_menuOrder), fromCache: q.metadata.isFromCache));

  Stream<Answer<BusinessSettings>> watchSettings() => _settings
      .snapshots(includeMetadataChanges: true)
      .map((s) => (data: BusinessSettings.fromDoc(s), fromCache: s.metadata.isFromCache));

  Future<void> reconnect() => network.reconnect(_db);

  static int _menuOrder(MenuItem a, MenuItem b) {
    final c = MenuCategory.compare(a.category, b.category);
    if (c != 0) return c;
    final s = a.sortOrder.compareTo(b.sortOrder);
    return s != 0 ? s : a.name.compareTo(b.name);
  }

  // ---------- settings ----------
  /// Saves the business settings. The first save on a new project also
  /// creates the order-number counter, without which customers cannot order.
  Future<void> saveSettings(BusinessSettings s) async {
    await _settings.set({...s.toMap(), 'updatedAt': FieldValue.serverTimestamp()});
    await ensureOrderCounter();
  }

  /// Creates counters/orders (first order becomes SB-1001) if it is missing.
  Future<void> ensureOrderCounter() {
    final ref = _db.collection('counters').doc('orders');
    return _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) tx.set(ref, {'next': 1001, 'lastOrderId': ''});
    });
  }

  // ---------- menu ----------
  Future<void> addMenuItem(MenuItem item) => _menu.doc().set({
        ...item.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// Saves the Edit item page. See [menuEdit].
  Future<void> updateMenuItem(MenuItem item, {required bool stockChanged, bool markAvailable = false}) =>
      _menu.doc(item.id).update({
        ...menuEdit(item, stockChanged: stockChanged, markAvailable: markAvailable),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// The fields the Edit item page writes. An order can be accepted while the
  /// page is open, so `stock` and `available` are left out (the database keeps
  /// its current values) unless the operator changed the quantity or came from
  /// "Mark available".
  static Map<String, dynamic> menuEdit(MenuItem item, {required bool stockChanged, bool markAvailable = false}) {
    final data = item.toMap()
      ..remove('stock')
      ..remove('available');
    if (stockChanged || markAvailable) data['stock'] = item.stock;
    // A quantity above 0 makes the item available. Without a quantity only
    // "Mark available" does.
    if (markAvailable || (stockChanged && (item.stock ?? 0) > 0)) data['available'] = true;
    return data;
  }

  /// Old orders keep their own copy of name and price, so history is safe.
  Future<void> deleteMenuItem(String id) => _menu.doc(id).delete();

  /// Sold out also means 0 left, when the stock is counted.
  Future<void> markSoldOut(MenuItem item) => _menu.doc(item.id).update({
        'available': false,
        if (item.tracksStock) 'stock': 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  // ---------- orders ----------

  /// Accepting (or skipping past it) takes the stock, once.
  static bool deductsStock(Order o, OrderStatus to) => !o.stockDeducted && to.isAccepted;

  /// Cancelling gives stock back only while the order is Accepted. From
  /// Preparing onwards the food is already being made.
  static bool restoresStock(Order o, OrderStatus to) =>
      o.stockDeducted && o.status == OrderStatus.accepted && to == OrderStatus.cancelled;

  /// New stock per item id when [o] moves to [to]. [stock] is the current stock
  /// (null = not counted; items that were deleted are missing).
  /// Throws [AdminActionProblem] when there is not enough.
  static Map<String, int> stockAfter(Order o, OrderStatus to, Map<String, int?> stock) {
    final deduct = deductsStock(o, to);
    if (!deduct && !restoresStock(o, to)) return const {};
    // The same item can be on several lines, so use the total per item.
    final needed = <String, int>{};
    final names = <String, String>{};
    for (final l in o.lines) {
      needed[l.itemId] = (needed[l.itemId] ?? 0) + l.qty;
      names[l.itemId] = l.name;
    }
    final result = <String, int>{};
    needed.forEach((id, qty) {
      final current = stock[id];
      if (current == null) return;
      if (deduct && current < qty) {
        throw AdminActionProblem('Not enough stock for ${names[id]}: $current left, order needs $qty. '
            'Update the stock in Menu, or reject the order.');
      }
      result[id] = deduct ? current - qty : current + qty;
    });
    return result;
  }

  /// Moves an order to [to]. In the same write:
  ///  * stock is taken or given back (see [stockAfter]);
  ///  * accepting sets the estimated time;
  ///  * Delivered / Collected sets the payment to paid (can be corrected later).
  Future<void> changeStatus(Order order, OrderStatus to, {String reason = ''}) async {
    if (!order.status.canMoveTo(to, order.fulfilment)) {
      throw AdminActionProblem('Cannot change ${order.status.label} to ${to.label}.');
    }
    final orderRef = _orders.doc(order.id);
    await _db.runTransaction((tx) async {
      final fresh = Order.fromDoc(await tx.get(orderRef));
      if (fresh.status != order.status) {
        throw AdminActionProblem('This order was just updated by someone else (now ${fresh.status.label}). Please check again.');
      }
      final deduct = deductsStock(fresh, to);
      final restore = restoresStock(fresh, to);

      // Read everything first (transactions must read before writing).
      final stock = <String, int?>{};
      if (deduct || restore) {
        for (final id in fresh.lines.map((l) => l.itemId).toSet()) {
          final snap = await tx.get(_menu.doc(id));
          if (snap.exists) stock[id] = snap.data()!['stock'] as int?;
        }
      }
      DateTime? eta;
      if (fresh.status == OrderStatus.submitted && to.isAccepted && !to.isCompleted) {
        final settings = BusinessSettings.fromDoc(await tx.get(_settings));
        eta = OrderEta.fromNow(DateTime.now(), settings.prepTime);
      }

      stockAfter(fresh, to, stock).forEach((id, left) {
        tx.update(_menu.doc(id), {'stock': left, 'updatedAt': FieldValue.serverTimestamp()});
      });
      tx.update(orderRef, {
        'status': to.id,
        'statusTimes.${to.id}': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        if (to.isEndedEarly) 'statusReason': reason.trim(),
        if (to.isCompleted) 'paymentStatus': PaymentStatus.paid.id,
        if (eta != null) ...{'etaAt': Timestamp.fromDate(eta), 'estimate': OrderEta.estimate(eta)},
        if (deduct) 'stockDeducted': true,
        if (restore) 'stockDeducted': false,
      });
    });
  }

  /// The new time and total delay after "+[minutes]". Orders accepted before
  /// the site had [Order.etaAt] start from now + the preparation time.
  static ({DateTime etaAt, int lateMinutes}) delayed(Order o, int minutes, {required DateTime now, required String prepTime}) {
    if (o.status == OrderStatus.submitted) throw AdminActionProblem('Please accept the order first.');
    if (o.status.isFinal) throw AdminActionProblem('This order is already ${o.status.label.toLowerCase()}.');
    final late = o.lateMinutes + minutes;
    if (late > OrderEta.maxLateMinutes) {
      throw AdminActionProblem('The total delay cannot be more than ${OrderEta.maxLateMinutes} minutes.');
    }
    final base = o.etaAt ?? OrderEta.fromNow(now, prepTime);
    return (etaAt: base.add(Duration(minutes: minutes)), lateMinutes: late);
  }

  /// "Running late": the customer sees the new time and the message at once.
  Future<void> addDelay(String orderId, int minutes) => _db.runTransaction((tx) async {
        final ref = _orders.doc(orderId);
        final fresh = Order.fromDoc(await tx.get(ref));
        final settings = BusinessSettings.fromDoc(await tx.get(_settings));
        final d = delayed(fresh, minutes, now: DateTime.now(), prepTime: settings.prepTime);
        tx.update(ref, {
          'etaAt': Timestamp.fromDate(d.etaAt),
          'lateMinutes': d.lateMinutes,
          'estimate': OrderEta.estimate(d.etaAt),
          'delayMessage': OrderEta.delayMessage(d.lateMinutes),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

  /// Correct the payment by hand, also after delivery.
  Future<void> setPayment(String orderId, PaymentStatus status) => _orders.doc(orderId).update({
        'paymentStatus': status.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
