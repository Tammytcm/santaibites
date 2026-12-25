import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/business_settings.dart';
import '../models/menu_item.dart';
import '../models/order.dart';
import '../models/order_status.dart';
import '../services/admin_repository.dart';
import '../utils/firebase_errors.dart';
import 'operator_session.dart';

/// Live data for the admin portal. Starts listening only after an operator
/// signs in, and stops when they sign out.
class AdminData extends ChangeNotifier {
  AdminData(this.repo, this._session) {
    _session.addListener(_onSession);
    _onSession();
  }

  final AdminRepository repo;
  final OperatorSession _session;
  final List<StreamSubscription> _subs = [];

  List<Order> orders = const [];
  List<MenuItem> menu = const [];
  BusinessSettings settings = BusinessSettings.missing;
  bool ordersLoaded = false;
  bool menuLoaded = false;
  bool settingsLoaded = false;
  String? error;

  bool get loading => !ordersLoaded || !menuLoaded || !settingsLoaded;

  void _onSession() {
    if (_session.isOperator && _subs.isEmpty) {
      _subs
        ..add(repo.watchOrders().listen((o) {
          orders = o;
          ordersLoaded = true;
          notifyListeners();
        }, onError: _onError))
        ..add(repo.watchMenu().listen((m) {
          menu = m;
          menuLoaded = true;
          notifyListeners();
        }, onError: _onError))
        ..add(repo.watchSettings().listen((s) {
          settings = s;
          settingsLoaded = true;
          notifyListeners();
        }, onError: _onError));
    } else if (!_session.isOperator && _subs.isNotEmpty) {
      for (final s in _subs) {
        s.cancel();
      }
      _subs.clear();
      orders = const [];
      menu = const [];
      settings = BusinessSettings.missing;
      ordersLoaded = menuLoaded = settingsLoaded = false;
      notifyListeners();
    }
  }

  void _onError(Object e) {
    error = friendlyError(e);
    ordersLoaded = menuLoaded = settingsLoaded = true;
    notifyListeners();
  }

  Order? order(String id) {
    for (final o in orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  MenuItem? menuItem(String id) {
    for (final m in menu) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Every order that is not finished.
  List<Order> get active => orders.where((o) => !o.status.isFinal).toList();

  int count(Iterable<OrderStatus> statuses) => orders.where((o) => statuses.contains(o.status)).length;

  @override
  void dispose() {
    _session.removeListener(_onSession);
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}
