import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/business_settings.dart';
import '../models/menu_category.dart';
import '../models/menu_item.dart';
import '../utils/reconnect.dart';
import 'live_value.dart';

/// Live public data for the customer site: business settings and the menu.
/// Uses Firestore real-time listeners, so changes made by operators appear
/// on customers' screens within a second or two without refreshing.
class ShopData extends ChangeNotifier implements LiveSource {
  ShopData(FirebaseFirestore db)
      : this.from(
          settings: () => db
              .collection('settings')
              .doc('business')
              .snapshots(includeMetadataChanges: true)
              .map((s) => (data: BusinessSettings.fromDoc(s), fromCache: s.metadata.isFromCache)),
          menu: () => db
              .collection('menu_items')
              .where('visible', isEqualTo: true)
              .snapshots(includeMetadataChanges: true)
              .map((q) => (data: q.docs.map(MenuItem.fromDoc).toList()..sort(_order), fromCache: q.metadata.isFromCache)),
          reconnect: () => reconnect(db),
        );

  /// Also used by the tests, with their own answers.
  ShopData.from({
    required Stream<Answer<BusinessSettings>> Function() settings,
    required Stream<Answer<List<MenuItem>>> Function() menu,
    required this._reconnect,
  }) {
    _settings = LiveValue(
        open: settings, empty: BusinessSettings.missing, isEmpty: (s) => !s.exists, onChange: notifyListeners);
    _menu = LiveValue(open: menu, empty: const [], isEmpty: (m) => m.isEmpty, onChange: notifyListeners);
    _settings.start();
    _menu.start();
  }

  final Future<void> Function() _reconnect;
  late final LiveValue<BusinessSettings> _settings;
  late final LiveValue<List<MenuItem>> _menu;
  bool _disposed = false;

  BusinessSettings get settings => _settings.value;
  List<MenuItem> get menu => _menu.value;

  /// True only when the server really answered, so an empty menu is empty.
  bool get menuLoaded => _menu.loaded;

  @override
  bool get slow => _settings.slow || _menu.slow;
  @override
  String? get error => _settings.error ?? _menu.error;
  @override
  bool get loading => _settings.loading || _menu.loading;

  @override
  Future<void> retry() async {
    for (final v in [_settings, _menu]) {
      v.stop();
      v.slow = false;
      v.error = null;
    }
    notifyListeners();
    await _reconnect();
    if (_disposed) return;
    _settings.start();
    _menu.start();
  }

  Map<String, MenuItem> get menuById => {for (final m in menu) m.id: m};

  MenuItem? item(String id) => menuById[id];

  List<MenuItem> get featured {
    final f = menu.where((m) => m.featured).toList();
    return f.isNotEmpty ? f : menu.take(3).toList();
  }

  static int _order(MenuItem a, MenuItem b) {
    final c = MenuCategory.compare(a.category, b.category);
    if (c != 0) return c;
    final s = a.sortOrder.compareTo(b.sortOrder);
    return s != 0 ? s : a.name.compareTo(b.name);
  }

  @override
  void dispose() {
    _disposed = true;
    _settings.stop();
    _menu.stop();
    super.dispose();
  }
}
