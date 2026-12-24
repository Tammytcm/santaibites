import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/business_settings.dart';
import '../models/business_status.dart';
import '../models/line_note.dart';
import '../models/menu_category.dart';
import '../models/menu_item.dart';
import '../utils/order_eta.dart';
import '../utils/time_format.dart';

/// Fictional demonstration data (menu, settings and a few orders).
///
/// SAFETY: everything created here has `isDemo: true`. "Reset demo data"
/// only deletes documents with `isDemo == true`. Firestore rules also refuse to
/// delete real orders. (Operators can delete a real menu item themselves.)
class DemoDataService {
  DemoDataService(this._db);
  final FirebaseFirestore _db;

  static const demoCustomerUid = 'demo-customer';
  static const firstRealOrderNumber = 1025;

  static const settings = BusinessSettings(
    businessName: 'Santai Bites',
    tagline: 'Lokching · Potato · Mojito',
    location: 'Ghedup, Taman Sisiran, near UUM',
    contactNumber: '012-000 0000',
    email: 'hello@santaibites.demo',
    whatsappNumber: '60120000000',
    status: BusinessStatus.open,
    operatingHours: '4:00 PM – 11:00 PM',
    prepTime: '15 to 25 minutes',
    deliveryEnabled: true,
    pickupEnabled: true,
    deliveryFeeSen: 200,
    serviceAreas: 'Ghedup, Taman Sisiran and UUM residential areas',
    pickupLocation: 'Santai Bites stall, Ghedup (Taman Sisiran)',
    announcement: 'We are open today! Fresh lokching while stocks last.',
    acceptCashOnDelivery: true,
    acceptCashOnPickup: true,
    acceptDuitNow: true,
    duitNowDetails: 'DuitNow QR / bank details are sent by Santai Bites on WhatsApp after your order is accepted.',
    aboutText: 'Student-run food stall near UUM. Freshly grilled lokching, potato snacks and mojito.',
    isDemo: true,
  );

  static const _potatoChoices = ['No cheese', 'Less spicy', 'Sauce on the side'];
  static const _mojitoChoices = ['Less sweet', 'Less ice'];

  /// Names and prices are from the client's poster. Stock, choices and best
  /// sellers are sample values. Ingredients are not known, so they stay empty.
  static const menu = <String, MenuItem>{
    'demo_pulut_mini': MenuItem(
      id: 'demo_pulut_mini', name: 'Pulut Mini', category: MenuCategory.lokching, description: '',
      priceSen: 100, stock: 24, sortOrder: 1, isDemo: true),
    'demo_cheese_mini': MenuItem(
      id: 'demo_cheese_mini', name: 'Cheese Mini', category: MenuCategory.lokching, description: '',
      priceSen: 100, stock: 18, sortOrder: 2, isDemo: true),
    'demo_ayam_butter': MenuItem(
      id: 'demo_ayam_butter', name: 'Ayam Butter', category: MenuCategory.lokching, description: '',
      priceSen: 100, stock: 20, sortOrder: 3, isDemo: true),
    'demo_sandwich': MenuItem(
      id: 'demo_sandwich', name: 'Sandwich', category: MenuCategory.lokching, description: '',
      priceSen: 100, stock: 15, sortOrder: 4, isDemo: true),
    'demo_potato_spring': MenuItem(
      id: 'demo_potato_spring', name: 'Potato Spring', category: MenuCategory.potato, description: '',
      priceSen: 400, stock: 12, featured: true, sortOrder: 1, imageAsset: 'potato_spring.jpg', choices: _potatoChoices, isDemo: true),
    'demo_curly_potato': MenuItem(
      id: 'demo_curly_potato', name: 'Curly Potato', category: MenuCategory.potato, description: '',
      priceSen: 300, stock: 0, sortOrder: 2, choices: _potatoChoices, isDemo: true),
    'demo_loaded_fries': MenuItem(
      id: 'demo_loaded_fries', name: 'Loaded Fries', category: MenuCategory.potato, description: '',
      priceSen: 500, stock: 9, featured: true, sortOrder: 3, imageAsset: 'loaded_fries.jpg', choices: _potatoChoices, isDemo: true),
    'demo_blue_lemon_sparkle': MenuItem(
      id: 'demo_blue_lemon_sparkle', name: 'Blue Lemon Sparkle', category: MenuCategory.drinks, description: '',
      priceSen: 300, stock: 16, sortOrder: 1, imageAsset: 'blue_lemon_sparkle.jpg', choices: _mojitoChoices, isDemo: true),
    'demo_strawberry_sparkle': MenuItem(
      id: 'demo_strawberry_sparkle', name: 'Strawberry Sparkle', category: MenuCategory.drinks, description: '',
      priceSen: 300, stock: 14, sortOrder: 2, imageAsset: 'strawberry_sparkle.jpg', choices: _mojitoChoices, isDemo: true),
    'demo_berry_soda': MenuItem(
      id: 'demo_berry_soda', name: 'Berry Soda', category: MenuCategory.drinks, description: '',
      priceSen: 300, stock: 11, sortOrder: 3, imageAsset: 'berry_soda.jpg', choices: _mojitoChoices, isDemo: true),
    'demo_apple_spark': MenuItem(
      id: 'demo_apple_spark', name: 'Apple Spark', category: MenuCategory.drinks, description: '',
      priceSen: 300, stock: 13, sortOrder: 4, imageAsset: 'apple_spark.jpg', choices: _mojitoChoices, isDemo: true),
  };

  /// Creates or refreshes demo data. Real settings are kept if they exist.
  Future<String> loadDemoData() async {
    await _deleteDemoDocs();
    final batch = _db.batch();

    final settingsRef = _db.collection('settings').doc('business');
    final current = await settingsRef.get();
    final keepRealSettings = current.exists && current.data()?['isDemo'] != true;
    if (!keepRealSettings) {
      batch.set(settingsRef, {...settings.toMap(), 'updatedAt': FieldValue.serverTimestamp()});
    }

    menu.forEach((id, item) {
      batch.set(_db.collection('menu_items').doc(id), {
        ...item.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    for (final o in demoOrders(DateTime.now())) {
      batch.set(_db.collection('orders').doc('demo_${o['ref']}'), o);
    }

    // The order counter never goes backwards, so real references stay unique.
    final counterRef = _db.collection('counters').doc('orders');
    final counter = await counterRef.get();
    final next = (counter.data()?['next'] as int?) ?? 0;
    if (next < firstRealOrderNumber) {
      batch.set(counterRef, {'next': firstRealOrderNumber, 'lastOrderId': ''});
    }

    await batch.commit();
    return keepRealSettings
        ? 'Demo menu and orders loaded. Your real business settings were kept.'
        : 'Demo menu, orders and business settings loaded.';
  }

  /// Deletes demo menu items and demo orders only.
  Future<int> deleteDemoData() => _deleteDemoDocs();

  Future<int> _deleteDemoDocs() async {
    var count = 0;
    for (final col in ['orders', 'menu_items']) {
      final q = await _db.collection(col).where('isDemo', isEqualTo: true).get();
      final batch = _db.batch();
      for (final d in q.docs) {
        batch.delete(d.reference);
        count++;
      }
      await batch.commit();
    }
    return count;
  }

  /// [minutes] before [now], but never before today 00:00 (Malaysian time).
  /// Just after midnight all times move closer together, in the same order.
  static DateTime timeToday(DateTime now, int minutes) {
    final my = MyTime.toMalaysia(now);
    final sinceMidnight = Duration(hours: my.hour, minutes: my.minute, seconds: my.second);
    const longest = Duration(minutes: _longestAgo);
    final ago = Duration(minutes: minutes);
    return now.subtract(sinceMidnight >= longest ? ago : sinceMidnight * (minutes / _longestAgo));
  }

  static const _longestAgo = 200;

  /// Ten orders, SB-1015 to SB-1024, all placed today.
  static List<Map<String, dynamic>> demoOrders(DateTime now) {
    Map<String, dynamic> line(String id, int qty, {List<String> choices = const [], String request = ''}) {
      final m = menu['demo_$id']!;
      return {
        'itemId': m.id, 'name': m.name, 'unitPriceSen': m.priceSen, 'qty': qty,
        'note': LineNote(choices: choices, request: request).encode(),
      };
    }

    /// [times]: status -> minutes ago.
    Map<String, dynamic> order({
      required int n,
      required String name,
      String address = '',
      required List<Map<String, dynamic>> items,
      required Map<String, int> times,
      bool duitNow = false,
      String note = '',
      String reason = '',
    }) {
      final delivery = address.isNotEmpty;
      final sub = items.fold<int>(0, (s, l) => s + (l['unitPriceSen'] as int) * (l['qty'] as int));
      final fee = delivery ? settings.deliveryFeeSen : 0;
      final status = times.keys.last;
      final at = times.map((s, m) => MapEntry(s, timeToday(now, m)));
      final accepted = at['accepted'];
      final eta = accepted == null ? null : OrderEta.fromNow(accepted, settings.prepTime);
      return {
        'ref': 'SB-$n', 'refNumber': n, 'customerUid': demoCustomerUid,
        'customerName': name, 'customerPhone': '01200000${n % 100}',
        'fulfilment': delivery ? 'delivery' : 'pickup',
        'address': address, 'pickupLocation': settings.pickupLocation, 'items': items,
        'subtotalSen': sub, 'deliveryFeeSen': fee, 'totalSen': sub + fee, 'orderNote': note,
        'paymentMethod': duitNow ? 'duitnow' : delivery ? 'cash_on_delivery' : 'cash_on_pickup',
        'paymentStatus': status == 'delivered' || status == 'collected' ? 'paid' : 'pending',
        'status': status,
        'statusTimes': at.map((s, t) => MapEntry(s, Timestamp.fromDate(t))),
        'createdAt': Timestamp.fromDate(at['submitted']!), 'updatedAt': Timestamp.fromDate(at[status]!),
        'estimate': eta == null ? '' : OrderEta.estimate(eta),
        'etaAt': ?(eta == null ? null : Timestamp.fromDate(eta)),
        'delayMessage': '', 'operatorNote': '', 'statusReason': reason,
        'stockDeducted': accepted != null, 'isDemo': true,
      };
    }

    return [
      order(n: 1015, name: 'Ravi', address: 'Taman Sisiran',
          items: [line('potato_spring', 1), line('pulut_mini', 4)],
          times: {'submitted': _longestAgo, 'accepted': 197, 'preparing': 194,
                  'ready_for_delivery': 180, 'out_for_delivery': 178, 'delivered': 168}),
      order(n: 1016, name: 'Nurul', duitNow: true,
          items: [line('strawberry_sparkle', 2, choices: ['Less ice']), line('sandwich', 2)],
          times: {'submitted': 150, 'accepted': 148, 'preparing': 145, 'ready_for_pickup': 132, 'collected': 125}),
      order(n: 1017, name: 'Daniel', reason: 'Customer requested cancellation',
          items: [line('loaded_fries', 1)],
          times: {'submitted': 90, 'cancelled': 85}),
      order(n: 1018, name: 'Izzati', address: 'DPP SME Bank',
          items: [line('loaded_fries', 1), line('sandwich', 3)],
          times: {'submitted': 27, 'accepted': 25, 'preparing': 23, 'ready_for_delivery': 9, 'out_for_delivery': 6}),
      order(n: 1019, name: 'Farah',
          items: [line('ayam_butter', 3), line('potato_spring', 1, choices: ['No cheese'])],
          times: {'submitted': 24, 'accepted': 22, 'preparing': 20, 'ready_for_pickup': 4}),
      order(n: 1020, name: 'Hakim', address: 'DPP Bank Muamalat', duitNow: true,
          items: [line('cheese_mini', 5), line('apple_spark', 1, choices: ['Less sweet'])],
          times: {'submitted': 16, 'accepted': 14, 'preparing': 11}),
      order(n: 1021, name: 'Siti',
          items: [line('berry_soda', 2), line('pulut_mini', 3)],
          times: {'submitted': 11, 'accepted': 8}),
      order(n: 1022, name: 'Aisyah', address: 'DPP Bank Muamalat', note: 'Please add a fork',
          items: [line('potato_spring', 2, choices: ['No cheese']),
                  line('blue_lemon_sparkle', 1, choices: ['Less sweet']), line('blue_lemon_sparkle', 1)],
          times: {'submitted': 7}),
      order(n: 1023, name: 'Mei Ling',
          items: [line('loaded_fries', 2)],
          times: {'submitted': 5}),
      order(n: 1024, name: 'Arif', address: 'Taman Sisiran', note: 'Please call me when you reach the gate',
          items: [line('pulut_mini', 4), line('cheese_mini', 2),
                  line('berry_soda', 1, choices: ['Less ice'], request: 'Put the drink in a separate bag'),
                  line('loaded_fries', 1, choices: ['Sauce on the side']), line('sandwich', 1)],
          times: {'submitted': 2}),
    ];
  }
}
