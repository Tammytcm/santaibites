import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../config/app_config.dart';
import '../models/business_settings.dart';
import '../models/menu_item.dart';
import '../models/order.dart';
import '../models/order_status.dart';
import '../models/payment.dart';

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
  Stream<List<Order>> watchOrders() => _orders
      .orderBy('createdAt', descending: true)
      .limit(AppConfig.adminOrderLimit)
      .snapshots()
      .map((q) => q.docs.map(Order.fromDoc).toList());

  Stream<List<MenuItem>> watchMenu() =>
      _menu.snapshots().map((q) => q.docs.map(MenuItem.fromDoc).toList()..sort(_menuOrder));

  Stream<BusinessSettings> watchSettings() => _settings.snapshots().map(BusinessSettings.fromDoc);

  static int _menuOrder(MenuItem a, MenuItem b) {
    final c = a.category.index.compareTo(b.category.index);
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
  Future<void> saveMenuItem(MenuItem item, {required bool isNew}) {
    final data = {...item.toMap(), 'updatedAt': FieldValue.serverTimestamp()};
    if (isNew) {
      return _menu.doc().set({...data, 'createdAt': FieldValue.serverTimestamp()});
    }
    return _menu.doc(item.id).update(data);
  }

  Future<void> setMenuFlags(String id, {bool? available, bool? visible}) => _menu.doc(id).update({
        'available': ?available,
        'visible': ?visible,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  // ---------- orders ----------

  /// Moves an order to [to]. Stock rules:
  ///  * stock is DEDUCTED when an order is accepted (operator confirms it);
  ///  * stock is RESTORED if an accepted order is later cancelled;
  ///  * rejected orders never deducted stock, so nothing is restored.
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
      final deduct = !fresh.stockDeducted && to.isAccepted;
      final restore = fresh.stockDeducted && to == OrderStatus.cancelled;

      // Read all menu items first (transactions must read before writing).
      final menuSnaps = <OrderLine, DocumentSnapshot<Map<String, dynamic>>>{};
      if (deduct || restore) {
        for (final l in fresh.lines) {
          menuSnaps[l] = await tx.get(_menu.doc(l.itemId));
        }
      }
      final stockChanges = <String, int>{};
      menuSnaps.forEach((line, snap) {
        if (!snap.exists) return;
        final current = stockChanges[line.itemId] ?? snap.data()!['stock'] as int?;
        if (current == null) return; // stock not tracked
        if (deduct) {
          if (current < line.qty) {
            throw AdminActionProblem(
                'Not enough stock for ${line.name}: $current left, order needs ${line.qty}. '
                'Update the stock in Menu, or reject the order.');
          }
          stockChanges[line.itemId] = current - line.qty;
        } else {
          stockChanges[line.itemId] = current + line.qty;
        }
      });
      stockChanges.forEach((id, stock) {
        tx.update(_menu.doc(id), {'stock': stock, 'updatedAt': FieldValue.serverTimestamp()});
      });

      tx.update(orderRef, {
        'status': to.id,
        'statusTimes.${to.id}': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        if (to.isEndedEarly) 'statusReason': reason.trim(),
        if (deduct) 'stockDeducted': true,
        if (restore) 'stockDeducted': false,
      });
    });
  }

  Future<void> updateOrderInfo(String orderId,
          {String? estimate, String? delayMessage, String? operatorNote, PaymentStatus? paymentStatus}) =>
      _orders.doc(orderId).update({
        'estimate': ?estimate?.trim(),
        'delayMessage': ?delayMessage?.trim(),
        'operatorNote': ?operatorNote?.trim(),
        'paymentStatus': ?paymentStatus?.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
