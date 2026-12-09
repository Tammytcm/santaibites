import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_line.dart';
import '../models/menu_item.dart';
import '../utils/order_calculator.dart';

/// Result of trying to add something to the cart.
enum AddResult { added, limitReached, tooManyDifferentItems, unavailable }

/// The shopping cart. Saved in the browser (localStorage through
/// shared_preferences), so it survives page refreshes and navigation.
class CartController extends ChangeNotifier {
  CartController(this._prefs) {
    _load();
  }

  static const _cartKey = 'sb_cart_v1';
  static const _noteKey = 'sb_cart_note_v1';
  static const _pendingKey = 'sb_pending_order_id_v1';

  final SharedPreferences _prefs;
  final List<CartLine> _lines = [];
  String _orderNote = '';
  String? _pendingOrderId;

  List<CartLine> get lines => List.unmodifiable(_lines);
  bool get isEmpty => _lines.isEmpty;
  int get itemCount => _lines.fold(0, (s, l) => s + l.qty);
  int get subtotalSen => OrderTotals.of(_lines, deliveryFeeSen: 0).subtotalSen;
  String get orderNote => _orderNote;

  /// The order ID reserved for the current checkout attempt (see OrderRepository).
  String? get pendingOrderId => _pendingOrderId;

  int quantityOf(String itemId) => _lines.where((l) => l.itemId == itemId).fold(0, (s, l) => s + l.qty);

  AddResult add(MenuItem item, int qty, {String note = ''}) {
    if (!item.canOrder) return AddResult.unavailable;
    final i = _lines.indexWhere((l) => l.itemId == item.id);
    if (i < 0 && _lines.length >= OrderLimits.maxDistinctItems) return AddResult.tooManyDifferentItems;
    final current = i < 0 ? 0 : _lines[i].qty;
    final allowed = item.maxOrderQty;
    final newQty = (current + qty).clamp(1, allowed);
    final trimmedNote = note.trim();
    if (i < 0) {
      _lines.add(CartLine(
        itemId: item.id,
        name: item.name,
        unitPriceSen: item.priceSen,
        qty: newQty,
        note: trimmedNote,
        imageAsset: item.imageAsset,
        imageUrl: item.imageUrl,
        categoryId: item.category.id,
      ));
    } else {
      final old = _lines[i];
      _lines[i] = old.copyWith(
        qty: newQty,
        // If the same item is added again with a new note, keep both notes.
        note: trimmedNote.isEmpty || old.note == trimmedNote
            ? old.note
            : [old.note, trimmedNote].where((n) => n.isNotEmpty).join('; '),
      );
    }
    _changed();
    return current + qty > allowed ? AddResult.limitReached : AddResult.added;
  }

  void setQty(String itemId, int qty, {int max = OrderLimits.maxQtyPerItem}) {
    final i = _lines.indexWhere((l) => l.itemId == itemId);
    if (i < 0) return;
    if (qty <= 0) {
      _lines.removeAt(i);
    } else {
      _lines[i] = _lines[i].copyWith(qty: qty.clamp(1, max));
    }
    _changed();
  }

  void setLineNote(String itemId, String note) {
    final i = _lines.indexWhere((l) => l.itemId == itemId);
    if (i < 0) return;
    _lines[i] = _lines[i].copyWith(note: note);
    _changed();
  }

  void remove(String itemId) {
    _lines.removeWhere((l) => l.itemId == itemId);
    _changed();
  }

  set orderNote(String v) {
    _orderNote = v;
    _prefs.setString(_noteKey, v);
  }

  /// Updates names and prices from the live menu. Returns messages describing
  /// what changed so the customer is told (never changed silently).
  List<String> syncWithMenu(Map<String, MenuItem> menu) {
    final notes = <String>[];
    var changed = false;
    for (var i = 0; i < _lines.length; i++) {
      final l = _lines[i];
      final m = menu[l.itemId];
      if (m == null) continue;
      if (m.priceSen != l.unitPriceSen || m.name != l.name || m.imageAsset != l.imageAsset || m.imageUrl != l.imageUrl) {
        if (m.priceSen != l.unitPriceSen) notes.add('${m.name}: price updated to RM ${(m.priceSen / 100).toStringAsFixed(2)}.');
        _lines[i] = l.copyWith(name: m.name, unitPriceSen: m.priceSen, imageAsset: m.imageAsset, imageUrl: m.imageUrl);
        changed = true;
      }
    }
    if (changed) _changed();
    return notes;
  }

  /// Returns the reserved order ID, creating one if needed.
  String reserveOrderId(String Function() create) {
    _pendingOrderId ??= create();
    _prefs.setString(_pendingKey, _pendingOrderId!);
    return _pendingOrderId!;
  }

  /// Called after the order is safely stored.
  void clearAfterOrder() {
    _lines.clear();
    _orderNote = '';
    _pendingOrderId = null;
    _prefs.remove(_pendingKey);
    _prefs.remove(_noteKey);
    _save();
    notifyListeners();
  }

  void _changed() {
    // A different cart means a different order, so a new ID is needed.
    _pendingOrderId = null;
    _prefs.remove(_pendingKey);
    _save();
    notifyListeners();
  }

  void _save() => _prefs.setString(_cartKey, jsonEncode(_lines.map((l) => l.toJson()).toList()));

  void _load() {
    try {
      final raw = _prefs.getString(_cartKey);
      if (raw != null) {
        for (final j in jsonDecode(raw) as List) {
          final line = CartLine.tryFromJson(Map<String, dynamic>.from(j as Map));
          if (line != null && line.qty > 0) _lines.add(line);
        }
      }
    } catch (_) {
      _lines.clear(); // corrupted data: start with an empty cart
    }
    _orderNote = _prefs.getString(_noteKey) ?? '';
    _pendingOrderId = _prefs.getString(_pendingKey);
  }
}
