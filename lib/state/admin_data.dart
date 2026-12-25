import 'package:flutter/foundation.dart';

import '../models/business_settings.dart';
import '../models/menu_item.dart';
import '../models/order.dart';
import '../models/order_status.dart';
import '../services/admin_repository.dart';
import 'live_value.dart';
import 'operator_session.dart';

/// Live data for the admin portal. Starts listening only after an operator
/// signs in, and stops when they sign out.
class AdminData extends ChangeNotifier implements LiveSource {
  AdminData(this.repo, this._session) {
    _session.addListener(_onSession);
    _onSession();
  }

  final AdminRepository repo;
  final OperatorSession _session;
  bool _listening = false;
  bool _disposed = false;

  late final _orders = LiveValue<List<Order>>(
      open: repo.watchOrders, empty: const [], isEmpty: (o) => o.isEmpty, onChange: notifyListeners);
  late final _menu = LiveValue<List<MenuItem>>(
      open: repo.watchMenu, empty: const [], isEmpty: (m) => m.isEmpty, onChange: notifyListeners);
  late final _settings = LiveValue<BusinessSettings>(
      open: repo.watchSettings, empty: BusinessSettings.missing, isEmpty: (s) => !s.exists, onChange: notifyListeners);
  late final List<LiveValue> _all = [_orders, _menu, _settings];

  List<Order> get orders => _orders.value;
  List<MenuItem> get menu => _menu.value;
  BusinessSettings get settings => _settings.value;

  @override
  bool get loading => _all.any((v) => v.loading);
  @override
  bool get slow => _all.any((v) => v.slow);
  @override
  String? get error => _all.map((v) => v.error).nonNulls.firstOrNull;

  void _onSession() {
    if (_session.isOperator == _listening) return;
    _listening = _session.isOperator;
    for (final v in _all) {
      _listening ? v.start() : v.clear();
    }
    notifyListeners();
  }

  @override
  Future<void> retry() async {
    for (final v in _all) {
      v.stop();
      v.slow = false;
      v.error = null;
    }
    notifyListeners();
    await repo.reconnect();
    if (_disposed || !_listening) return;
    for (final v in _all) {
      v.start();
    }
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
    _disposed = true;
    for (final v in _all) {
      v.stop();
    }
    super.dispose();
  }
}
