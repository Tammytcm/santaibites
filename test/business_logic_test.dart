// Unit tests for critical business logic. Run: flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:santai_bites/models/business_settings.dart';
import 'package:santai_bites/models/business_status.dart';
import 'package:santai_bites/models/cart_line.dart';
import 'package:santai_bites/models/fulfilment.dart';
import 'package:santai_bites/models/menu_category.dart';
import 'package:santai_bites/models/menu_item.dart';
import 'package:santai_bites/models/order_status.dart';
import 'package:santai_bites/models/payment.dart';
import 'package:santai_bites/services/order_repository.dart';
import 'package:santai_bites/utils/csv_builder.dart';
import 'package:santai_bites/utils/money.dart';
import 'package:santai_bites/utils/order_calculator.dart';
import 'package:santai_bites/utils/time_format.dart';
import 'package:santai_bites/utils/validators.dart';

const lok = MenuItem(id: 'lok', name: 'Original Lokching', category: MenuCategory.lokching, description: '', priceSen: 100, stock: 45);
const chk = MenuItem(id: 'chk', name: 'Spicy Chicken Skewers', category: MenuCategory.lokching, description: '', priceSen: 250);
const soldOut = MenuItem(id: 'out', name: 'Mojito', category: MenuCategory.drinks, description: '', priceSen: 450, available: false);
const noStock = MenuItem(id: 'ns', name: 'Strawberry Mojito', category: MenuCategory.drinks, description: '', priceSen: 500, stock: 0);

const openShop = BusinessSettings(
  status: BusinessStatus.open, deliveryFeeSen: 200, deliveryEnabled: true, pickupEnabled: true,
  acceptCashOnDelivery: true, acceptCashOnPickup: true, acceptDuitNow: false, pickupLocation: 'Stall',
);

CartLine line(MenuItem m, int qty) => CartLine(itemId: m.id, name: m.name, unitPriceSen: m.priceSen, qty: qty);

const details = CheckoutDetails(
  name: 'Aisyah', phone: '012-345 6789', fulfilment: Fulfilment.delivery,
  address: 'DPP Block A', paymentMethod: PaymentMethod.cashOnDelivery, orderNote: '',
);

void main() {
  group('Money (integer sen)', () {
    test('formats RM correctly', () {
      expect(Money.format(0), 'RM 0.00');
      expect(Money.format(250), 'RM 2.50');
      expect(Money.format(1200), 'RM 12.00');
      expect(Money.format(100005), 'RM 1000.05');
    });
    test('parses operator input without floating point errors', () {
      expect(Money.parseToSen('2.5'), 250);
      expect(Money.parseToSen('2.50'), 250);
      expect(Money.parseToSen('RM 6'), 600);
      expect(Money.parseToSen('0.10'), 10);
      expect(Money.parseToSen('1.005'), isNull);
      expect(Money.parseToSen('abc'), isNull);
      expect(Money.parseToSen(''), isNull);
      expect(Money.parseToSen('-1'), isNull);
    });
  });

  group('Cart totals (test 5 & 6)', () {
    test('storyboard example: 5 × RM1.00 + 2 × RM2.50 + RM2.00 delivery = RM12.00', () {
      final t = OrderTotals.of([line(lok, 5), line(chk, 2)], deliveryFeeSen: 200);
      expect(t.subtotalSen, 1000);
      expect(t.totalSen, 1200);
    });
    test('pickup has no delivery fee', () {
      expect(openShop.feeFor(Fulfilment.pickup), 0);
      expect(openShop.feeFor(Fulfilment.delivery), 200);
    });
    test('empty cart has no fee', () {
      expect(OrderTotals.of([], deliveryFeeSen: 200).totalSen, 0);
    });
  });

  group('Availability (test 3)', () {
    test('sold-out and zero-stock items cannot be ordered', () {
      expect(lok.canOrder, isTrue);
      expect(soldOut.canOrder, isFalse);
      expect(noStock.canOrder, isFalse);
      expect(noStock.availabilityLabel, 'Sold out');
      expect(lok.maxOrderQty, 20);
      expect(const MenuItem(id: 'x', name: 'x', category: MenuCategory.potato, description: '', priceSen: 1, stock: 3).maxOrderQty, 3);
    });
  });

  group('Checkout pre-checks (tests 7, 8, 19)', () {
    final menu = {for (final m in [lok, chk, soldOut, noStock]) m.id: m};

    test('valid order has no problems', () {
      expect(OrderRepository.findProblems(cart: [line(lok, 5)], menu: menu, settings: openShop, details: details), isEmpty);
    });
    test('paused or closed shop blocks orders', () {
      for (final s in [BusinessStatus.paused, BusinessStatus.closed]) {
        final p = OrderRepository.findProblems(cart: [line(lok, 1)], menu: menu, settings: openShop.copyWith(status: s), details: details);
        expect(p, isNotEmpty);
      }
    });
    test('sold-out item, changed price and empty cart are reported', () {
      expect(OrderRepository.findProblems(cart: [line(soldOut, 1)], menu: menu, settings: openShop, details: details), isNotEmpty);
      final stale = const CartLine(itemId: 'lok', name: 'Original Lokching', unitPriceSen: 50, qty: 1);
      expect(OrderRepository.findProblems(cart: [stale], menu: menu, settings: openShop, details: details), isNotEmpty);
      expect(OrderRepository.findProblems(cart: [], menu: menu, settings: openShop, details: details), isNotEmpty);
    });
    test('payment method must match fulfilment and be enabled', () {
      const pickupWithCod = CheckoutDetails(name: 'A', phone: '0123456789', fulfilment: Fulfilment.pickup,
          address: '', paymentMethod: PaymentMethod.cashOnDelivery, orderNote: '');
      expect(OrderRepository.findProblems(cart: [line(lok, 1)], menu: menu, settings: openShop, details: pickupWithCod), isNotEmpty);
      expect(openShop.paymentOptionsFor(Fulfilment.pickup), [PaymentMethod.cashOnPickup]);
      expect(openShop.paymentOptionsFor(Fulfilment.delivery), [PaymentMethod.cashOnDelivery]);
    });
  });

  group('Validators (test 7)', () {
    test('Malaysian phone numbers', () {
      expect(Validators.phone('012-345 6789'), isNull);
      expect(Validators.phone('+60 11-2345 6789'), isNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone(''), isNotNull);
      expect(Validators.normalisePhone('+60 12-345 6789'), '0123456789');
      expect(Validators.toWhatsApp('012-345 6789'), '60123456789');
    });
    test('name and address', () {
      expect(Validators.name(' '), isNotNull);
      expect(Validators.name('Aisyah'), isNull);
      expect(Validators.address('abc'), isNotNull);
      expect(Validators.address('DPP Block A, room 12'), isNull);
    });
  });

  group('Order status workflow (tests 12–14)', () {
    test('delivery track and pickup track', () {
      expect(OrderStatus.track(Fulfilment.delivery).last, OrderStatus.delivered);
      expect(OrderStatus.track(Fulfilment.pickup).last, OrderStatus.collected);
    });
    test('valid and invalid transitions', () {
      const d = Fulfilment.delivery;
      expect(OrderStatus.submitted.canMoveTo(OrderStatus.accepted, d), isTrue);
      expect(OrderStatus.submitted.canMoveTo(OrderStatus.rejected, d), isTrue);
      expect(OrderStatus.accepted.canMoveTo(OrderStatus.rejected, d), isFalse);
      expect(OrderStatus.preparing.canMoveTo(OrderStatus.accepted, d), isFalse); // no going back
      expect(OrderStatus.preparing.canMoveTo(OrderStatus.readyForPickup, d), isFalse); // wrong track
      expect(OrderStatus.preparing.canMoveTo(OrderStatus.cancelled, d), isTrue);
      expect(OrderStatus.delivered.nextOptions(d), isEmpty);
      expect(OrderStatus.submitted.isAccepted, isFalse);
      expect(OrderStatus.preparing.isAccepted, isTrue);
    });
  });

  group('Time (Malaysia, UTC+8)', () {
    test('converts UTC to MYT', () {
      final utc = DateTime.utc(2026, 12, 8, 2, 42);
      expect(MyTime.time(utc), '10:42 AM');
      expect(MyTime.toMalaysia(DateTime.utc(2026, 12, 8, 16, 30)).day, 9);
    });
  });

  group('CSV export', () {
    test('escapes commas, quotes and formula injection', () {
      expect(CsvBuilder.escape('a,b'), '"a,b"');
      expect(CsvBuilder.escape('say "hi"'), '"say ""hi"""');
      expect(CsvBuilder.escape('=1+1'), "'=1+1");
    });
  });

  group('Status labels (storyboard Fig. 10, Fig. 25)', () {
    test('a newly placed order is shown as "New"', () {
      expect(OrderStatus.submitted.label, 'New');
      expect(OrderStatus.submitted.id, 'submitted'); // stored value unchanged
    });
  });
}
