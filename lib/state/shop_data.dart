import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/business_settings.dart';
import '../models/menu_category.dart';
import '../models/menu_item.dart';
import '../utils/firebase_errors.dart';

/// Live public data for the customer site: business settings and the menu.
/// Uses Firestore real-time listeners, so changes made by operators appear
/// on customers' screens within a second or two without refreshing.
class ShopData extends ChangeNotifier {
  ShopData(this._db) {
    _settingsSub = _db.collection('settings').doc('business').snapshots().listen((s) {
      settings = BusinessSettings.fromDoc(s);
      settingsLoaded = true;
      settingsError = null;
      notifyListeners();
    }, onError: (Object e) {
      settingsError = friendlyError(e);
      settingsLoaded = true;
      notifyListeners();
    });
    _menuSub = _db.collection('menu_items').where('visible', isEqualTo: true).snapshots().listen((q) {
      menu = q.docs.map(MenuItem.fromDoc).toList()..sort(_order);
      menuLoaded = true;
      menuError = null;
      notifyListeners();
    }, onError: (Object e) {
      menuError = friendlyError(e);
      menuLoaded = true;
      notifyListeners();
    });
  }

  final FirebaseFirestore _db;
  late final StreamSubscription _settingsSub;
  late final StreamSubscription _menuSub;

  BusinessSettings settings = BusinessSettings.missing;
  bool settingsLoaded = false;
  String? settingsError;

  List<MenuItem> menu = const [];
  bool menuLoaded = false;
  String? menuError;

  bool get loading => !settingsLoaded || !menuLoaded;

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
    _settingsSub.cancel();
    _menuSub.cancel();
    super.dispose();
  }
}
