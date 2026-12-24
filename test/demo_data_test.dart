// Checks of the sample menu, sample orders and bundled files. Run: flutter test
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:santai_bites/models/line_note.dart';
import 'package:santai_bites/models/menu_category.dart';
import 'package:santai_bites/services/demo_data_service.dart';

DateTime created(Map<String, dynamic> o) => (o['createdAt'] as Timestamp).toDate();

void main() {
  const menu = DemoDataService.menu;

  test('menu: prices, categories and best sellers', () {
    expect(menu.length, 11);
    expect({for (final m in menu.values) m.name: m.priceSen}, {
      'Pulut Mini': 100, 'Cheese Mini': 100, 'Ayam Butter': 100, 'Sandwich': 100,
      'Potato Spring': 400, 'Curly Potato': 300, 'Loaded Fries': 500,
      'Blue Lemon Sparkle': 300, 'Strawberry Sparkle': 300, 'Berry Soda': 300, 'Apple Spark': 300,
    });
    expect(MenuCategory.inUse(menu.values.map((m) => m.category)), MenuCategory.defaults);
    expect(menu.values.where((m) => m.featured).map((m) => m.name), ['Potato Spring', 'Loaded Fries']);
    expect(menu.values.where((m) => !m.canOrder).map((m) => m.name), ['Curly Potato']);
  });

  test('menu: every item is demo data, has valid choices and an existing photo', () {
    menu.forEach((id, m) {
      expect(m.id, id);
      expect(m.isDemo, isTrue);
      expect(m.ingredients, '', reason: 'ingredients must not be invented');
      expect(m.choices.every(LineNote.isValidChoice), isTrue);
      if (m.imageAsset.isNotEmpty) expect(File('assets/images/menu/${m.imageAsset}').existsSync(), isTrue, reason: m.imageAsset);
    });
  });

  group('Orders', () {
    // 20:00 and 00:05 in Malaysia on 24 December
    final evening = DateTime.utc(2026, 12, 24, 12);
    final afterMidnight = DateTime.utc(2026, 12, 23, 16, 5);

    test('SB-1015 to SB-1024 with the agreed statuses', () {
      final orders = DemoDataService.demoOrders(evening);
      expect(orders.map((o) => o['refNumber']), [for (var n = 1015; n <= 1024; n++) n]);
      expect(orders.map((o) => o['status']), [
        'delivered', 'collected', 'cancelled', 'out_for_delivery', 'ready_for_pickup',
        'preparing', 'accepted', 'submitted', 'submitted', 'submitted',
      ]);
      for (final o in orders) {
        expect(o['isDemo'], isTrue);
        final started = (o['statusTimes'] as Map).containsKey('accepted');
        expect(o['stockDeducted'], started, reason: o['ref'] as String);
        expect(o.containsKey('etaAt'), started);
      }
    });

    test('one new order has 5 items, choices, a request and a note', () {
      final o = DemoDataService.demoOrders(evening).last;
      final notes = (o['items'] as List).map((l) => LineNote.decode((l as Map)['note'] as String)).toList();
      expect(o['status'], 'submitted');
      expect(notes.length, 5);
      expect(notes.where((n) => n.choices.isNotEmpty).length, 2);
      expect(notes.where((n) => n.request.isNotEmpty).length, 1);
      expect(o['orderNote'], isNotEmpty);
      expect(o['totalSen'], 1700);
    });

    test('always placed today, oldest number first, never in the future', () {
      for (final now in [evening, afterMidnight]) {
        final midnight = DateTime.utc(2026, 12, 23, 16);
        final times = DemoDataService.demoOrders(now).map(created).toList();
        for (var i = 0; i < times.length; i++) {
          expect(times[i].isBefore(midnight), isFalse, reason: '$now, order $i');
          expect(times[i].isAfter(now), isFalse);
          if (i > 0) expect(times[i].isAfter(times[i - 1]), isTrue);
        }
      }
    });
  });
}
