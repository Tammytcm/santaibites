// Tests for the admin screens (HANDOVER section 6). Run: flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:santai_bites/models/business_settings.dart';
import 'package:santai_bites/models/business_status.dart';
import 'package:santai_bites/models/fulfilment.dart';
import 'package:santai_bites/models/menu_category.dart';
import 'package:santai_bites/models/menu_item.dart';
import 'package:santai_bites/models/order.dart';
import 'package:santai_bites/models/order_status.dart';
import 'package:santai_bites/models/payment.dart';
import 'package:santai_bites/screens/admin/orders_screen.dart';
import 'package:santai_bites/theme/app_theme.dart';
import 'package:santai_bites/utils/admin_orders.dart';
import 'package:santai_bites/utils/opening_hours.dart';
import 'package:santai_bites/utils/time_format.dart';
import 'package:santai_bites/utils/validators.dart';
import 'package:santai_bites/utils/whatsapp.dart';
import 'package:santai_bites/widgets/admin_ui.dart';
import 'package:santai_bites/widgets/business_status_panel.dart';
import 'package:santai_bites/widgets/dialogs.dart';

OrderLine _line(String name, {int qty = 1, String note = ''}) =>
    OrderLine(itemId: name, name: name, unitPriceSen: 400, qty: qty, note: note);

// 24 December 2026, 8:00 PM in Malaysia.
final _now = DateTime.utc(2026, 12, 24, 12);

Order _order(
  OrderStatus status, {
  int ref = 1025,
  Fulfilment f = Fulfilment.delivery,
  PaymentMethod method = PaymentMethod.cashOnDelivery,
  bool paid = false,
  int total = 1600,
  DateTime? at,
  String note = '',
  String name = 'Hakim',
  List<OrderLine>? lines,
}) =>
    Order(
      id: '$ref', ref: 'SB-$ref', refNumber: ref, customerUid: 'u', customerName: name, customerPhone: '0123456783',
      fulfilment: f, address: 'DPP Block A, room 12', pickupLocation: 'our stall', lines: lines ?? [_line('Potato Spring', qty: 2)],
      subtotalSen: total, deliveryFeeSen: 0, totalSen: total, orderNote: note, paymentMethod: method,
      paymentStatus: paid ? PaymentStatus.paid : PaymentStatus.pending, status: status, statusTimes: const {},
      createdAt: at ?? _now,
    );

void main() {
  group('Order card', () {
    test('one next step, with the words of the design', () {
      final delivery = <String>[];
      for (var o = _order(OrderStatus.submitted);;) {
        final next = AdminOrders.nextStep(o);
        if (next == null) break;
        expect(o.status.canMoveTo(next.$1, o.fulfilment), isTrue);
        delivery.add(next.$2);
        o = _order(next.$1);
      }
      expect(delivery, ['Accept', 'Start preparing', 'Mark as ready', 'Out for delivery', 'Mark as delivered']);
      final pickup = AdminOrders.nextStep(_order(OrderStatus.preparing, f: Fulfilment.pickup))!;
      expect(pickup, (OrderStatus.readyForPickup, 'Mark as ready'));
      expect(AdminOrders.nextStep(_order(pickup.$1, f: Fulfilment.pickup)), (OrderStatus.collected, 'Mark as collected'));
      expect(AdminOrders.nextStep(_order(OrderStatus.cancelled)), isNull);
    });

    test('items with a request come first and the link says what is hidden', () {
      final lines = AdminOrders.requestsFirst([
        _line('a'), _line('b', note: 'No cheese\n'), _line('c'), _line('d', note: 'less salt'), _line('e'),
      ]);
      expect(lines.map((l) => l.name), ['b', 'd', 'a', 'c', 'e']);
      expect(AdminOrders.moreText(lines.skip(3).toList()), '+ 2 more items');
      expect(AdminOrders.moreText([_line('x')]), '+ 1 more item');
      expect(AdminOrders.moreText([_line('x', note: 'No cheese\n'), _line('y')]), '+ 2 more items, 1 with a request');
      expect(AdminOrders.moreText(const []), '');
    });

    testWidgets('every choice and the full request are shown', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SizedBox(
            width: 220,
            child: AdminItemLine(_line('Potato Spring', qty: 2, note: 'No cheese, Less spicy\nPlease cut it into small pieces')),
          ),
        ),
      ));
      expect(find.text('2 × Potato Spring,'), findsOneWidget);
      expect(find.text('NO CHEESE'), findsOneWidget);
      expect(find.text('LESS SPICY'), findsOneWidget);
      expect(find.text('“Please cut it into small pieces”'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Order list', () {
    test('tabs', () {
      expect(OrderTab.all.matches(_order(OrderStatus.outForDelivery)), isTrue);
      expect(OrderTab.all.matches(_order(OrderStatus.delivered)), isFalse);
      expect(OrderTab.ready.matches(_order(OrderStatus.readyForPickup)), isTrue);
      expect(OrderTab.fromQuery('new'), OrderTab.newOrders);
      expect(OrderTab.fromQuery('something'), OrderTab.all);
    });

    test('oldest first; an order without a time yet is the newest', () {
      final a = _order(OrderStatus.submitted, ref: 1, at: _now);
      final b = _order(OrderStatus.submitted, ref: 2, at: _now.subtract(const Duration(hours: 1)));
      expect(AdminOrders.oldestFirst([a, b]).map((o) => o.refNumber), [2, 1]);
    });

    test('search by number, name and phone', () {
      final o = _order(OrderStatus.submitted);
      for (final q in ['', 'sb-1025', '1025', 'haki', '012 345', '+60 12-345']) {
        expect(AdminOrders.matches(o, q), isTrue, reason: q);
      }
      expect(AdminOrders.matches(o, 'Farah'), isFalse);
    });

    test('numbers of today', () {
      final orders = [
        _order(OrderStatus.delivered), _order(OrderStatus.collected), _order(OrderStatus.cancelled),
        _order(OrderStatus.delivered, at: _now.subtract(const Duration(days: 1))),
      ];
      expect(AdminOrders.todayText(orders, now: _now), '2 finished and 1 cancelled today');
      expect(AdminOrders.todayText([...orders, _order(OrderStatus.rejected)], now: _now),
          '2 finished, 1 cancelled and 1 rejected today');
    });
  });

  group('Records', () {
    test('days are Malaysian days', () {
      // 12:30 AM on 24 December in Malaysia is still 23 December in UTC.
      final early = _order(OrderStatus.delivered, at: DateTime.utc(2026, 12, 23, 16, 30));
      final yesterday = _order(OrderStatus.delivered, at: DateTime.utc(2026, 12, 23, 15, 59));
      expect(AdminOrders.placedWithin(early, 1, now: _now), isTrue);
      expect(AdminOrders.placedWithin(yesterday, 1, now: _now), isFalse);
      expect(AdminOrders.placedWithin(yesterday, 7, now: _now), isTrue);
      expect(AdminOrders.placedWithin(_order(OrderStatus.delivered, at: DateTime.utc(2026, 12, 18, 4)), 7, now: _now), isTrue);
      expect(AdminOrders.placedWithin(_order(OrderStatus.delivered, at: DateTime.utc(2026, 12, 17, 4)), 7, now: _now), isFalse);
    });

    test('totals count finished orders, and money only when paid', () {
      final s = RecordsSummary.of([
        _order(OrderStatus.delivered, paid: true, total: 1300, lines: [_line('Potato Spring', qty: 2), _line('Soda')]),
        _order(OrderStatus.collected, paid: false, total: 700, lines: [_line('Soda', qty: 3)]),
        _order(OrderStatus.cancelled, paid: true, total: 300),
        _order(OrderStatus.rejected, total: 300),
        _order(OrderStatus.preparing, paid: true, total: 300),
      ]);
      expect(s.finished, 2);
      expect(s.earnedSen, 1300);
      expect(s.itemsSold, 6);
      expect(s.items, [('Soda', 4), ('Potato Spring', 2)]);
    });
  });

  group('Runner', () {
    test('message has everything the runner needs', () {
      final o = _order(OrderStatus.readyForDelivery, note: 'Call me', lines: [
        _line('Potato Spring', qty: 2, note: 'No cheese\nCut it small'), _line('Berry Soda'),
      ]);
      expect(WhatsApp.runnerMessage(o).split('\n'), [
        'Order SB-1025',
        'Hakim, 012 345 6783',
        'Deliver to DPP Block A, room 12',
        '2 × Potato Spring, NO CHEESE, “Cut it small”',
        '1 × Berry Soda',
        'Note: Call me',
        'Collect RM16 cash',
      ]);
    });

    test('payment line', () {
      const s = OrderStatus.readyForDelivery;
      expect(WhatsApp.runnerPayment(_order(s, paid: true)), 'Already paid');
      expect(WhatsApp.runnerPayment(_order(s, method: PaymentMethod.duitNow, paid: true)), 'Already paid by DuitNow QR');
      expect(WhatsApp.runnerPayment(_order(s, method: PaymentMethod.duitNow, total: 1000)), 'DuitNow not paid yet: RM10');
    });

    test('phone numbers are easy to read', () {
      expect(Validators.displayPhone('60123456789'), '012 345 6789');
      expect(Validators.displayPhone('011-12345678'), '011 1234 5678');
      expect(Validators.displayPhone('04-123'), '04-123');
    });
  });

  group('Menu and business', () {
    test('stock label', () {
      MenuItem item({int? stock, bool available = true}) => MenuItem(
          id: 'a', name: 'a', category: MenuCategory.potato, description: '', priceSen: 100, stock: stock, available: available);
      expect(item(stock: 12).stockLabel, 'Available, 12 left');
      expect(item().stockLabel, 'Available');
      expect(item(stock: 0).stockLabel, 'Sold out');
      expect(item(available: false).stockLabel, 'Sold out');
    });

    test('opening hours are split and joined', () {
      expect(OpeningHours.split('4:00 PM – 11:00 PM'), ('4:00 PM', '11:00 PM'));
      expect(OpeningHours.split('4pm - 11.30pm'), ('4:00 PM', '11:30 PM'));
      expect(OpeningHours.split('Every evening'), isNull);
      expect(OpeningHours.join('4pm', '11:30 pm'), '4:00 PM – 11:30 PM');
      for (final bad in ['', '16:00', '13 PM', '4:75 PM', 'at 4 PM']) {
        expect(OpeningHours.tidyTime(bad), isNull, reason: bad);
      }
    });

    test('what customers see', () {
      const s = BusinessSettings(status: BusinessStatus.open, operatingHours: '4:00 PM – 11:00 PM');
      expect(BusinessStatusPanel.customersSee(s), 'We are open until 11 PM');
      expect(BusinessStatusPanel.customersSee(s.copyWith(status: BusinessStatus.paused)),
          'Too busy right now. Please try again later.');
      expect(BusinessStatusPanel.customersSee(s.copyWith(status: BusinessStatus.closed)),
          'We are closed. You cannot order now.');
    });

    test('short time in lists', () {
      expect(MyTime.short(DateTime.utc(2026, 12, 24, 8, 20), now: _now), '4:20 PM');
      expect(MyTime.short(null), 'Just now');
    });
  });

  testWidgets('a reason is needed to reject an order', (tester) async {
    String? reason = 'nothing yet';
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => reason = await askReason(context,
              title: 'Reject this order?', message: 'm', yes: 'Yes, reject', suggestions: ['Item sold out']),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, reject'));
    await tester.pumpAndSettle();
    expect(find.text('Please give a short reason.'), findsOneWidget);
    expect(reason, 'nothing yet');
    await tester.tap(find.text('Item sold out'));
    await tester.tap(find.text('Yes, reject'));
    await tester.pumpAndSettle();
    expect(reason, 'Item sold out');
  });
}
