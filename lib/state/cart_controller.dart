import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_line.dart';
import '../models/fulfilment.dart';
import '../models/line_note.dart';
import '../models/menu_item.dart';
import '../utils/money.dart';
import '../utils/order_calculator.dart';

/// Result of trying to add something to the cart.
///  * limitReached: added, but fewer than asked;
///  * nothingAdded: the cart already has the maximum of this item.
enum AddResult { added, limitReached, nothingAdded, tooManyLines, unavailable }

/// The shopping cart. Saved in the browser (localStorage through
/// shared_preferences), so it survives page refreshes and navigation.
class CartController extends ChangeNotifier {
  CartController(this._prefs) {
    _load();
  }

  // v2: lines are identified by item + note. Carts saved by v1 are ignored.
  static const _cartKey = 'sb_cart_v2';
  static const _noteKey = 'sb_cart_note_v2';
  static const _pendingKey = 'sb_pending_order_id_v2';
  static const _fulfilmentKey = 'sb_cart_fulfilment_v2';

  final SharedPreferences _prefs;
  final List<CartLine> _lines = [];
  String _orderNote = '';
  String? _pendingOrderId;
  Fulfilment _fulfilment = Fulfilment.delivery;

  List<CartLine> get lines => List.unmodifiable(_lines);
  bool get isEmpty => _lines.isEmpty;
  int get itemCount => _lines.fold(0, (s, l) => s + l.qty);
  int get subtotalSen => OrderTotals.of(_lines, deliveryFeeSen: 0).subtotalSen;
  String get orderNote => _orderNote;

  /// Delivery or Pick up, shared by the cart and the checkout.
  Fulfilment get fulfilment => _fulfilment;
  set fulfilment(Fulfilment f) {
    if (f == _fulfilment) return;
    _fulfilment = f;
    _prefs.setString(_fulfilmentKey, f.id);
    notifyListeners();
  }

  /// The order ID reserved for the current checkout attempt (see OrderRepository).
  String? get pendingOrderId => _pendingOrderId;

  /// Total quantity of an item over all its lines.
  int quantityOf(String itemId) => _lines.where((l) => l.itemId == itemId).fold(0, (s, l) => s + l.qty);

  /// Quantity of one item without a choice or request (the menu cards).
  CartLine? plainLineOf(String itemId) {
    final i = _indexOf(itemId, '');
    return i < 0 ? null : _lines[i];
  }

  int _indexOf(String itemId, String note) => _lines.indexWhere((l) => l.isSameLine(itemId, note));

  /// Adds to the line with the same item AND the same note, or makes a new line.
  AddResult add(MenuItem item, int qty, {LineNote note = LineNote.none}) {
    if (!item.canOrder) return AddResult.unavailable;
    final free = item.maxOrderQty - quantityOf(item.id);
    if (free <= 0) return AddResult.nothingAdded;
    final text = note.encode();
    final i = _indexOf(item.id, text);
    if (i < 0 && _lines.length >= OrderLimits.maxLines) return AddResult.tooManyLines;
    final adding = qty.clamp(1, free);
    if (i < 0) {
      _lines.add(CartLine(
        itemId: item.id,
        name: item.name,
        unitPriceSen: item.priceSen,
        qty: adding,
        note: text,
        imageAsset: item.imageAsset,
        imageUrl: item.imageUrl,
        categoryId: item.category.id,
      ));
    } else {
      _lines[i] = _lines[i].copyWith(qty: _lines[i].qty + adding);
    }
    _changed();
    return adding < qty ? AddResult.limitReached : AddResult.added;
  }

  /// Largest quantity [line] may be set to, when the item allows [itemMax] over
  /// all its lines. Never below the current quantity, so it can be reduced.
  int maxQtyFor(CartLine line, {int itemMax = OrderLimits.maxQtyPerItem}) {
    final others = quantityOf(line.itemId) - line.qty;
    final free = itemMax - others;
    return free > line.qty ? free : line.qty;
  }

  void setQty(CartLine line, int qty, {int itemMax = OrderLimits.maxQtyPerItem}) {
    final i = _indexOf(line.itemId, line.note);
    if (i < 0) return;
    if (qty <= 0) {
      _lines.removeAt(i);
    } else {
      _lines[i] = _lines[i].copyWith(qty: qty.clamp(1, maxQtyFor(_lines[i], itemMax: itemMax)));
    }
    _changed();
  }

  /// Changes the choices / request. Joins another line that is now the same.
  void setLineNote(CartLine line, LineNote note) {
    final i = _indexOf(line.itemId, line.note);
    final text = note.encode();
    if (i < 0 || text == line.note) return;
    final same = _indexOf(line.itemId, text);
    if (same < 0) {
      _lines[i] = _lines[i].copyWith(note: text);
    } else {
      _lines[same] = _lines[same].copyWith(qty: _lines[same].qty + _lines[i].qty);
      _lines.removeAt(i);
    }
    _changed();
  }

  void remove(CartLine line) {
    _lines.removeWhere((l) => l.isSameLine(line.itemId, line.note));
    _changed();
  }

  /// Longest note for the whole order.
  static const maxOrderNoteLength = 80;

  static String _cutNote(String v) => v.length <= maxOrderNoteLength ? v : v.substring(0, maxOrderNoteLength);

  set orderNote(String v) {
    _orderNote = _cutNote(v);
    _prefs.setString(_noteKey, _orderNote);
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
        if (m.priceSen != l.unitPriceSen) notes.add('${m.name}: price updated to ${Money.format(m.priceSen)}.');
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
    _orderNote = _cutNote(_prefs.getString(_noteKey) ?? '');
    _fulfilment = Fulfilment.fromId(_prefs.getString(_fulfilmentKey));
    _pendingOrderId = _prefs.getString(_pendingKey);
  }
}
