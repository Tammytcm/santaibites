import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/business_settings.dart';
import '../models/business_status.dart';
import '../models/menu_category.dart';
import '../models/menu_item.dart';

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
    tagline: 'Skewers · Potato · Drinks',
    location: 'Ghedup, Taman Sisiran, near UUM',
    contactNumber: '012-000 0000',
    email: 'hello@santaibites.demo',
    whatsappNumber: '60120000000',
    status: BusinessStatus.open,
    operatingHours: '4:00 PM – 11:00 PM',
    prepTime: '15–25 minutes',
    deliveryEnabled: true,
    pickupEnabled: true,
    deliveryFeeSen: 200,
    serviceAreas: 'Ghedup, Taman Sisiran and UUM residential areas',
    pickupLocation: 'Santai Bites stall, Ghedup (Taman Sisiran)',
    announcement: 'We are open today! Fresh lokching is available while stocks last.',
    acceptCashOnDelivery: true,
    acceptCashOnPickup: true,
    acceptDuitNow: true,
    duitNowDetails: 'DuitNow QR / bank details are sent by Santai Bites on WhatsApp after your order is accepted.',
    aboutText: 'Student-run food stall near UUM. Freshly grilled lokching, potato snacks and cool drinks.',
    isDemo: true,
  );

  static const menu = <String, MenuItem>{
    'demo_original_lokching': MenuItem(
      id: 'demo_original_lokching', name: 'Original Lokching', category: MenuCategory.lokching,
      description: 'Classic Malaysian fish-ball skewers, grilled hot and brushed with our signature sauce.',
      priceSen: 100, stock: 45, featured: true, sortOrder: 1, imageAsset: 'original_lokching.jpg', isDemo: true),
    'demo_spicy_chicken': MenuItem(
      id: 'demo_spicy_chicken', name: 'Spicy Chicken Skewers', category: MenuCategory.lokching,
      description: 'Juicy grilled chicken skewers with a mildly spicy glaze.',
      priceSen: 250, stock: 18, featured: true, sortOrder: 2, imageAsset: 'spicy_chicken_skewers.jpg', isDemo: true),
    'demo_sausage_lokching': MenuItem(
      id: 'demo_sausage_lokching', name: 'Sausage Lokching', category: MenuCategory.lokching,
      description: 'Smoky, savoury sausage skewers with a caramelised edge.',
      priceSen: 150, stock: 6, sortOrder: 3, imageAsset: 'sausage_lokching.jpg', isDemo: true),
    'demo_curly_fries': MenuItem(
      id: 'demo_curly_fries', name: 'Loaded Curly Fries', category: MenuCategory.potato,
      description: 'Golden curly fries with seasoning and a side of dipping sauce.',
      priceSen: 600, stock: 12, featured: true, sortOrder: 1, imageAsset: 'loaded_curly_fries.jpg', isDemo: true),
    'demo_cheesy_wedges': MenuItem(
      id: 'demo_cheesy_wedges', name: 'Cheesy Potato Wedges', category: MenuCategory.potato,
      description: 'Crispy potato wedges topped with melted cheese sauce.',
      priceSen: 550, available: false, sortOrder: 2, imageAsset: 'cheesy_potato_wedges.jpg', isDemo: true),
    'demo_classic_mojito': MenuItem(
      id: 'demo_classic_mojito', name: 'Classic Mojito', category: MenuCategory.drinks,
      description: 'Non-alcoholic lime and mint cooler served over ice.',
      priceSen: 450, sortOrder: 1, imageAsset: 'classic_mojito.jpg', isDemo: true),
    'demo_strawberry_mojito': MenuItem(
      id: 'demo_strawberry_mojito', name: 'Strawberry Mojito', category: MenuCategory.drinks,
      description: 'Non-alcoholic strawberry, lime and mint cooler.',
      priceSen: 500, stock: 0, sortOrder: 2, imageAsset: 'strawberry_mojito.jpg', isDemo: true),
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

    final now = DateTime.now();
    Timestamp ago(int minutes) => Timestamp.fromDate(now.subtract(Duration(minutes: minutes)));
    for (final o in _demoOrders(ago)) {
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

  static List<Map<String, dynamic>> _demoOrders(Timestamp Function(int) ago) {
    Map<String, dynamic> line(String id, int qty) {
      final m = menu[id]!;
      return {'itemId': id, 'name': m.name, 'unitPriceSen': m.priceSen, 'qty': qty, 'note': ''};
    }

    Map<String, dynamic> order({
      required int n,
      required String name,
      required String phone,
      required String fulfilment,
      required List<Map<String, dynamic>> items,
      required String status,
      required Map<String, Timestamp> times,
      required String payment,
      required String paymentStatus,
      String estimate = '',
      String address = '',
    }) {
      final sub = items.fold<int>(0, (s, l) => s + (l['unitPriceSen'] as int) * (l['qty'] as int));
      final fee = fulfilment == 'delivery' ? settings.deliveryFeeSen : 0;
      return {
        'ref': 'SB-$n', 'refNumber': n, 'customerUid': demoCustomerUid,
        'customerName': name, 'customerPhone': phone, 'fulfilment': fulfilment,
        'address': address, 'pickupLocation': settings.pickupLocation, 'items': items,
        'subtotalSen': sub, 'deliveryFeeSen': fee, 'totalSen': sub + fee, 'orderNote': '',
        'paymentMethod': payment, 'paymentStatus': paymentStatus, 'status': status,
        'statusTimes': times, 'createdAt': times['submitted'], 'updatedAt': times.values.last,
        'estimate': estimate, 'delayMessage': '', 'operatorNote': '', 'statusReason': '',
        'stockDeducted': times.containsKey('accepted'), 'isDemo': true,
      };
    }

    return [
      order(n: 1021, name: 'Ravi (Demo)', phone: '0120000001', fulfilment: 'delivery',
          address: 'DPP Demo Block A, Room 101 (fictional)',
          items: [line('demo_sausage_lokching', 4), line('demo_curly_fries', 1)],
          status: 'delivered', payment: 'cash_on_delivery', paymentStatus: 'paid',
          times: {'submitted': ago(190), 'accepted': ago(186), 'preparing': ago(180),
                  'ready_for_delivery': ago(165), 'out_for_delivery': ago(160), 'delivered': ago(150)}),
      order(n: 1022, name: 'Mei Ling (Demo)', phone: '0120000002', fulfilment: 'pickup',
          items: [line('demo_classic_mojito', 2)],
          status: 'collected', payment: 'cash_on_pickup', paymentStatus: 'paid',
          times: {'submitted': ago(95), 'accepted': ago(93), 'preparing': ago(90),
                  'ready_for_pickup': ago(80), 'collected': ago(70)}),
      order(n: 1023, name: 'Haziq (Demo)', phone: '0120000003', fulfilment: 'delivery',
          address: 'DPP Demo Block C, Room 210 (fictional)',
          items: [line('demo_spicy_chicken', 3), line('demo_curly_fries', 1)],
          status: 'out_for_delivery', payment: 'cash_on_delivery', paymentStatus: 'pending',
          estimate: '5–10 min',
          times: {'submitted': ago(40), 'accepted': ago(38), 'preparing': ago(35),
                  'ready_for_delivery': ago(15), 'out_for_delivery': ago(10)}),
      order(n: 1024, name: 'Aina (Demo)', phone: '0120000004', fulfilment: 'pickup',
          items: [line('demo_original_lokching', 8), line('demo_classic_mojito', 1)],
          status: 'preparing', payment: 'duitnow', paymentStatus: 'pending',
          estimate: 'Ready in about 15 min',
          times: {'submitted': ago(12), 'accepted': ago(10), 'preparing': ago(8)}),
    ];
  }
}
