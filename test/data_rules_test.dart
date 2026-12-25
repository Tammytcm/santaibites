// Unit tests for the redesign data changes (HANDOVER section 4). Run: flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:santai_bites/models/business_settings.dart';
import 'package:santai_bites/models/business_status.dart';
import 'package:santai_bites/models/cart_line.dart';
import 'package:santai_bites/models/fulfilment.dart';
import 'package:santai_bites/models/line_note.dart';
import 'package:santai_bites/models/menu_category.dart';
import 'package:santai_bites/models/menu_item.dart';
import 'package:santai_bites/models/order.dart';
import 'package:santai_bites/models/order_status.dart';
import 'package:santai_bites/models/payment.dart';
import 'package:santai_bites/services/admin_repository.dart';
import 'package:santai_bites/services/order_repository.dart';
import 'package:santai_bites/state/cart_controller.dart';
import 'package:santai_bites/utils/csv_builder.dart';
import 'package:santai_bites/utils/order_eta.dart';
import 'package:santai_bites/utils/whatsapp.dart';
import 'package:shared_preferences/shared_preferences.dart';

MenuItem item(String id, {int? stock, MenuCategory category = MenuCategory.potato}) =>
    MenuItem(id: id, name: 'Item $id', category: category, description: '', priceSen: 400, stock: stock);

Order order(OrderStatus status, List<OrderLine> lines, {bool stockDeducted = false, DateTime? etaAt, int lateMinutes = 0}) => Order(
      id: 'o1', ref: 'SB-1025', refNumber: 1025, customerUid: 'u', customerName: 'Aisyah', customerPhone: '0123456789',
      fulfilment: Fulfilment.delivery, address: 'DPP Block A', pickupLocation: 'Stall', lines: lines,
      subtotalSen: 0, deliveryFeeSen: 0, totalSen: 0, orderNote: '', paymentMethod: PaymentMethod.cashOnDelivery,
      paymentStatus: PaymentStatus.pending, status: status, statusTimes: const {},
      stockDeducted: stockDeducted, etaAt: etaAt, lateMinutes: lateMinutes,
    );

OrderLine oline(String id, int qty, {String note = ''}) =>
    OrderLine(itemId: id, name: 'Item $id', unitPriceSen: 400, qty: qty, note: note);

const noCheese = LineNote(choices: ['No cheese']);

void main() {
  group('Line note', () {
    test('choices and request survive a round trip', () {
      const n = LineNote(choices: ['No cheese', 'Less spicy'], request: 'Cut in half');
      expect(n.encode(), 'No cheese, Less spicy\nCut in half');
      final d = LineNote.decode(n.encode());
      expect(d.choices, ['No cheese', 'Less spicy']);
      expect(d.request, 'Cut in half');
    });
    test('the newline is there even without a request', () {
      expect(noCheese.encode(), 'No cheese\n');
      expect(LineNote.decode('No cheese\n').choices, ['No cheese']);
      expect(LineNote.decode('No cheese\n').request, '');
    });
    test('without choices only the request is stored, on one line', () {
      expect(const LineNote(request: ' less\nspicy ').encode(), 'less spicy');
      expect(LineNote.none.encode(), '');
      expect(LineNote.decode('').isEmpty, isTrue);
    });
    test('old notes stay readable', () {
      expect(LineNote.decode('No cheese, less spicy').choices, isEmpty);
      expect(LineNote.decode('No cheese, less spicy').request, 'No cheese, less spicy');
      final old = LineNote.decode('Please put the sauce in another box\nthank you');
      expect(old.choices, isEmpty);
      expect(old.request, 'Please put the sauce in another box thank you');
    });
    test('never longer than the 120 letters allowed by the rules', () {
      final choices = ['a' * 20, 'b' * 20, 'c' * 15]; // 59 with separators
      expect(choices.join(', ').length, 59);
      expect(LineNote.canAddChoice(choices.take(2).toList(), 'c' * 15), isTrue);
      expect(LineNote.canAddChoice(choices.take(2).toList(), 'c' * 16), isFalse);
      final full = LineNote(choices: choices, request: 'r' * 80).encode();
      expect(full.length, 120);
      expect(LineNote.decode(full).choices, choices);
    });
    test('choice names', () {
      expect(LineNote.isValidChoice('No cheese'), isTrue);
      for (final bad in ['', ' ', 'a,b', 'a\nb', 'x' * 21]) {
        expect(LineNote.isValidChoice(bad), isFalse, reason: bad);
      }
    });
    test('WhatsApp and CSV show choices and request on one line', () {
      final o = order(OrderStatus.accepted, [oline('a', 2, note: 'No cheese\nCut in half'), oline('b', 1)]);
      expect(o.itemsDetail, '2 × Item a (No cheese – "Cut in half") · 1 × Item b');
      expect(WhatsApp.runnerMessage(o), contains('2 × Item a, NO CHEESE, “Cut in half”'));
      expect(CsvBuilder.build([o]), contains('2 × Item a (No cheese – ""Cut in half"") · 1 × Item b'));
    });
  });

  group('Categories', () {
    test('drinks keeps its id and is shown as Mojito', () {
      expect(MenuCategory.drinks.id, 'drinks');
      expect(MenuCategory.drinks.label, 'Mojito');
      expect(MenuCategory.fromId('mojito').id, 'drinks');
    });
    test('defaults first, then other categories; upper/lower case is ignored', () {
      final used = ['Pasta', 'pasta', 'drinks', 'Burger'].map(MenuCategory.fromId);
      expect(MenuCategory.all(used).map((c) => c.label), ['Lokching', 'Potato', 'Mojito', 'Burger', 'Pasta']);
      expect(MenuCategory.fromId('PASTA'), MenuCategory.fromId('Pasta'));
    });
    test('customers only get categories that have an item', () {
      expect(MenuCategory.inUse([MenuCategory.fromId('Pasta'), MenuCategory.potato]).map((c) => c.label), ['Potato', 'Pasta']);
    });
  });

  group('Cart lines', () {
    late SharedPreferences prefs;
    late CartController cart;
    setUp(() async {
      SharedPreferences.setMockInitialValues({'sb_cart_v1': 'old data that must be ignored'});
      prefs = await SharedPreferences.getInstance();
      cart = CartController(prefs);
    });

    test('a different note is a separate line, the same note adds up', () {
      final a = item('a');
      expect(cart.isEmpty, isTrue);
      cart.add(a, 1);
      cart.add(a, 2, note: noCheese);
      cart.add(a, 1, note: noCheese);
      expect(cart.lines.map((l) => (l.note, l.qty)), [('', 1), ('No cheese\n', 3)]);
      expect(cart.quantityOf('a'), 4);
    });
    test('change and remove touch only their own line', () {
      final a = item('a');
      cart.add(a, 1);
      cart.add(a, 1, note: noCheese);
      cart.setQty(cart.lines[1], 5);
      expect(cart.lines.map((l) => l.qty), [1, 5]);
      cart.remove(cart.lines[0]);
      expect(cart.lines.single.note, 'No cheese\n');
    });
    test('changing a note to one that exists joins the lines', () {
      final a = item('a');
      cart.add(a, 2);
      cart.add(a, 3, note: noCheese);
      cart.setLineNote(cart.lines[1], LineNote.none);
      expect(cart.lines.single.qty, 5);
      cart.setLineNote(cart.lines.single, const LineNote(request: 'hot'));
      expect(cart.lines.single.note, 'hot');
    });
    test('stock and the limit of 20 count over all lines of the item', () {
      final a = item('a', stock: 5);
      expect(cart.add(a, 3), AddResult.added);
      expect(cart.add(a, 3, note: noCheese), AddResult.limitReached);
      expect(cart.quantityOf('a'), 5);
      expect(cart.add(a, 1, note: const LineNote(request: 'x')), AddResult.nothingAdded);
      expect(cart.lines.length, 2);
      cart.setQty(cart.lines[0], 9, itemMax: 5);
      expect(cart.lines[0].qty, 3);

      final b = item('b');
      cart.add(b, 15);
      cart.add(b, 15, note: noCheese);
      expect(cart.quantityOf('b'), 20);
    });
    test('at most 8 lines, also for the same item', () {
      final a = item('a');
      for (var i = 0; i < 8; i++) {
        expect(cart.add(a, 1, note: LineNote(request: 'n$i')), AddResult.added);
      }
      expect(cart.add(a, 1, note: const LineNote(request: 'n8')), AddResult.tooManyLines);
      expect(cart.add(a, 1, note: const LineNote(request: 'n0')), AddResult.added);
    });
    test('lines and Delivery / Pick up are still there after a refresh', () {
      cart.add(item('a'), 2, note: noCheese);
      expect(cart.fulfilment, Fulfilment.delivery);
      cart.fulfilment = Fulfilment.pickup;
      final again = CartController(prefs);
      expect(again.lines.single.lineNote.choices, ['No cheese']);
      expect(again.fulfilment, Fulfilment.pickup);
    });
    test('checkout uses the total over all lines', () {
      const settings = BusinessSettings(status: BusinessStatus.open);
      const details = CheckoutDetails(name: 'A', phone: '0123456789', fulfilment: Fulfilment.delivery,
          address: 'DPP Block A', paymentMethod: PaymentMethod.cashOnDelivery, orderNote: '');
      CartLine line(int qty, String note) => CartLine(itemId: 'a', name: 'Item a', unitPriceSen: 400, qty: qty, note: note);
      List<String> check(int? stock, List<CartLine> lines) =>
          OrderRepository.findProblems(cart: lines, menu: {'a': item('a', stock: stock)}, settings: settings, details: details);
      expect(check(5, [line(3, ''), line(2, 'hot')]), isEmpty);
      expect(check(5, [line(3, ''), line(3, 'hot')]), ['Only 5 × Item a left. Please reduce the quantity.']);
      expect(check(null, [line(20, ''), line(1, 'hot')]), hasLength(1));
    });
  });

  group('Stock when the status changes', () {
    final lines = [oline('a', 2, note: 'No cheese\n'), oline('a', 1), oline('b', 4), oline('gone', 1)];
    const stock = {'a': 10, 'b': null}; // b is not counted, "gone" was deleted

    test('accept takes the total of all lines', () {
      expect(AdminRepository.stockAfter(order(OrderStatus.submitted, lines), OrderStatus.accepted, stock), {'a': 7});
    });
    test('accept is refused when the total is more than the stock', () {
      expect(() => AdminRepository.stockAfter(order(OrderStatus.submitted, lines), OrderStatus.accepted, {'a': 2}),
          throwsA(isA<AdminActionProblem>()));
    });
    test('cancel gives stock back only from Accepted', () {
      Map<String, int> cancel(OrderStatus from, {bool deducted = true}) =>
          AdminRepository.stockAfter(order(from, lines, stockDeducted: deducted), OrderStatus.cancelled, stock);
      expect(cancel(OrderStatus.accepted), {'a': 13});
      for (final s in [OrderStatus.preparing, OrderStatus.readyForDelivery, OrderStatus.outForDelivery]) {
        expect(cancel(s), isEmpty, reason: s.label);
      }
      expect(cancel(OrderStatus.submitted, deducted: false), isEmpty);
    });
    test('stock is not taken twice', () {
      expect(AdminRepository.stockAfter(order(OrderStatus.accepted, lines, stockDeducted: true), OrderStatus.preparing, stock), isEmpty);
    });
  });

  group('Estimated time and delay', () {
    // 09:12 UTC = 5:12 PM in Malaysia
    final now = DateTime.utc(2026, 12, 24, 9, 12, 30);

    test('longest preparation time, old and new wording', () {
      expect(OrderEta.longestMinutes('15–25 minutes'), 25);
      expect(OrderEta.longestMinutes('35 to 45 minutes'), 45);
      expect(OrderEta.longestMinutes(''), 25);
    });
    test('rounded up to the next 5 minutes', () {
      expect(OrderEta.estimate(OrderEta.fromNow(now, '15 to 25 minutes')), 'About 5:40 PM');
      expect(OrderEta.estimate(OrderEta.fromNow(DateTime.utc(2026, 12, 24, 9, 10), '15 to 25 minutes')), 'About 5:35 PM');
    });
    test('running late adds to the time and to the total', () {
      final eta = DateTime.utc(2026, 12, 24, 9, 35);
      final first = AdminRepository.delayed(order(OrderStatus.preparing, [], etaAt: eta), 15, now: now, prepTime: '');
      expect(OrderEta.estimate(first.etaAt), 'About 5:50 PM');
      expect(OrderEta.delayMessage(first.lateMinutes), 'Running 15 minutes late. Sorry for the wait.');
      final second = AdminRepository.delayed(
          order(OrderStatus.preparing, [], etaAt: first.etaAt, lateMinutes: first.lateMinutes), 10, now: now, prepTime: '');
      expect(second.lateMinutes, 25);
      expect(OrderEta.estimate(second.etaAt), 'About 6:00 PM');
    });
    test('refused above 240 minutes, before accept and after the end', () {
      for (final o in [
        order(OrderStatus.preparing, [], etaAt: now, lateMinutes: 235),
        order(OrderStatus.submitted, []),
        order(OrderStatus.delivered, [], etaAt: now),
        order(OrderStatus.cancelled, [], etaAt: now),
      ]) {
        expect(() => AdminRepository.delayed(o, 10, now: now, prepTime: ''), throwsA(isA<AdminActionProblem>()));
      }
    });
    test('an order accepted before the redesign has no time yet', () {
      final d = AdminRepository.delayed(order(OrderStatus.accepted, []), 10, now: now, prepTime: '15–25 minutes');
      expect(OrderEta.estimate(d.etaAt), 'About 5:50 PM');
    });
  });

  test('labels', () {
    expect(Fulfilment.pickup.label, 'Pick up');
    expect(OrderStatus.readyForPickup.label, 'Ready for pick up');
  });
}
