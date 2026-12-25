import 'package:flutter_test/flutter_test.dart';
import 'package:santai_bites/models/business_settings.dart';
import 'package:santai_bites/models/fulfilment.dart';
import 'package:santai_bites/models/menu_category.dart';
import 'package:santai_bites/models/menu_item.dart';
import 'package:santai_bites/models/order.dart';
import 'package:santai_bites/models/line_note.dart';
import 'package:santai_bites/models/order_status.dart';
import 'package:santai_bites/models/payment.dart';
import 'package:santai_bites/state/cart_controller.dart';
import 'package:santai_bites/utils/opening_hours.dart';
import 'package:santai_bites/utils/time_format.dart';
import 'package:santai_bites/widgets/business_status_panel.dart';
import 'package:santai_bites/widgets/customer_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _spring = MenuItem(
    id: 'spring', name: 'Potato Spring', category: MenuCategory.potato, description: '', priceSen: 400,
    choices: ['No cheese'], stock: 12);

Order _order(OrderStatus status, {Fulfilment f = Fulfilment.delivery, String estimate = ''}) => Order(
      id: 'x', ref: 'SB-1', refNumber: 1, customerUid: 'u', customerName: 'Aisyah', customerPhone: '0120000000',
      fulfilment: f, address: '', pickupLocation: '', subtotalSen: 0, deliveryFeeSen: 0, totalSen: 0,
      orderNote: '', paymentMethod: PaymentMethod.cashOnDelivery, paymentStatus: PaymentStatus.pending,
      status: status, statusTimes: const {}, estimate: estimate,
      lines: const [
        OrderLine(itemId: 'a', name: 'Potato Spring', unitPriceSen: 400, qty: 2, note: 'No cheese\n'),
        OrderLine(itemId: 'b', name: 'Berry Soda', unitPriceSen: 300, qty: 1),
        OrderLine(itemId: 'a', name: 'Potato Spring', unitPriceSen: 400, qty: 1),
      ],
    );

void main() {
  group('Home', () {
    test('closing time is read from the opening hours text', () {
      expect(OpeningHours.closingTime('4:00 PM – 11:00 PM'), '11 PM');
      expect(OpeningHours.closingTime('4pm - 11.30pm'), '11:30 PM');
      expect(OpeningHours.closingTime('Every evening'), isNull);
      expect(OpeningHours.closingTime(''), isNull);
      expect(OpeningHours.closingTime('From 4 PM'), isNull);
    });

    test('text of the open box follows the settings', () {
      const s = BusinessSettings(deliveryFeeSen: 200, prepTime: '15 to 25 minutes');
      expect(BusinessStatusPanel.openText(s), 'Delivery RM2, or pick up for free. Ready in about 15 to 25 minutes.');
      expect(BusinessStatusPanel.openText(s.copyWith(deliveryEnabled: false, prepTime: '')), 'Pick up for free.');
      expect(BusinessStatusPanel.openText(s.copyWith(pickupEnabled: false, prepTime: '')), 'Delivery RM2.');
    });
  });

  group('Cart and checkout', () {
    late CartController cart;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      cart = CartController(await SharedPreferences.getInstance());
    });

    test('the menu card counts only the line without a choice', () {
      cart.add(_spring, 2, note: const LineNote(choices: ['No cheese']));
      expect(cart.plainLineOf('spring'), isNull);
      cart.add(_spring, 1);
      expect(cart.plainLineOf('spring')!.qty, 1);
      expect(cart.lines, hasLength(2));
    });

    test('the order note is at most 80 letters', () {
      cart.orderNote = 'a' * 200;
      expect(cart.orderNote, hasLength(80));
    });

    test('uses the other way when the chosen one is switched off', () {
      const s = BusinessSettings(deliveryEnabled: false);
      expect(s.usableFulfilment(Fulfilment.delivery), Fulfilment.pickup);
      expect(s.copyWith(pickupEnabled: false).usableFulfilment(Fulfilment.delivery), isNull);
    });

    test('payment is shown as Cash or DuitNow QR', () {
      expect(PaymentMethod.values.map((p) => p.customerLabel), ['Cash', 'Cash', 'DuitNow QR']);
    });
  });

  group('My order', () {
    test('the same item on two lines is counted together', () {
      expect(_order(OrderStatus.preparing).itemsShort, '3 × Potato Spring, 1 × Berry Soda');
    });

    test('time text', () {
      expect(orderTime(_order(OrderStatus.submitted)), ('Time', 'Waiting for Santai Bites'));
      expect(orderTime(_order(OrderStatus.preparing, estimate: 'About 5:35 PM')), ('Should arrive', 'About 5:35 PM'));
      expect(orderTime(_order(OrderStatus.preparing, f: Fulfilment.pickup, estimate: 'About 5:35 PM')).$1, 'Should be ready');
      expect(orderTime(_order(OrderStatus.readyForPickup, f: Fulfilment.pickup)).$2, 'Ready now');
    });

    test('date text in Malaysian time', () {
      final now = DateTime.utc(2026, 12, 24, 10); // 6 PM in Malaysia
      expect(MyTime.orderDay(DateTime.utc(2026, 12, 24, 9, 12), now: now), 'Today, 5:12 PM');
      expect(MyTime.orderDay(DateTime.utc(2026, 12, 20, 9), now: now), '20 December');
      expect(MyTime.orderDay(DateTime.utc(2025, 12, 20, 9), now: now), '20 December 2025');
    });
  });
}
