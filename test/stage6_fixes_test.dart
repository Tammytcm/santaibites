// Three fixes: Edit item keeps the stock of the database, skipping steps asks
// first, and no developer text when Firebase cannot start. Run: flutter test
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:santai_bites/main.dart';
import 'package:santai_bites/models/business_settings.dart';
import 'package:santai_bites/models/fulfilment.dart';
import 'package:santai_bites/models/menu_category.dart';
import 'package:santai_bites/models/menu_item.dart';
import 'package:santai_bites/models/order.dart';
import 'package:santai_bites/models/order_status.dart';
import 'package:santai_bites/models/payment.dart';
import 'package:santai_bites/screens/admin/menu_item_form_screen.dart';
import 'package:santai_bites/screens/admin/order_detail_screen.dart';
import 'package:santai_bites/services/admin_repository.dart';
import 'package:santai_bites/services/demo_data_service.dart';
import 'package:santai_bites/state/admin_data.dart';
import 'package:santai_bites/state/live_value.dart';
import 'package:santai_bites/state/operator_session.dart';
import 'package:santai_bites/theme/app_theme.dart';

class _Session extends ChangeNotifier implements OperatorSession {
  @override
  bool get isOperator => true;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

MenuItem _item({int? stock = 12, bool available = true}) => MenuItem(
    id: 'a', name: 'Potato Spring', category: MenuCategory.potato, description: '', priceSen: 400,
    stock: stock, available: available);

Order _order(OrderStatus status, Fulfilment f) => Order(
      id: 'o', ref: 'SB-1025', refNumber: 1025, customerUid: 'u', customerName: 'Hakim', customerPhone: '0123456783',
      fulfilment: f, address: 'DPP Block A', pickupLocation: 'our stall',
      lines: const [OrderLine(itemId: 'a', name: 'Potato Spring', unitPriceSen: 400, qty: 2, note: '')],
      subtotalSen: 800, deliveryFeeSen: 0, totalSen: 800, orderNote: '', paymentMethod: PaymentMethod.cashOnDelivery,
      paymentStatus: PaymentStatus.pending, status: status, statusTimes: const {}, createdAt: DateTime.utc(2026, 12, 25),
    );

/// Holds one menu item and one order like the database does.
class _Repo extends Fake implements AdminRepository {
  _Repo({MenuItem? item, Order? order}) : item = item ?? _item(), orders = [?order];
  final MenuItem item;
  final List<Order> orders;
  late final Map<String, dynamic> db = item.toMap();
  final moves = <OrderStatus>[];

  // A stream that stays open, like a Firestore listener.
  Stream<Answer<T>> _live<T>(T data) =>
      Stream.multi((c) => c.add((data: data, fromCache: false)));
  @override
  Stream<Answer<List<Order>>> watchOrders() => _live(orders);
  @override
  Stream<Answer<List<MenuItem>>> watchMenu() => _live([item]);
  @override
  Stream<Answer<BusinessSettings>> watchSettings() => _live(DemoDataService.settings);

  @override
  Future<void> updateMenuItem(MenuItem item, {required bool stockChanged, bool markAvailable = false}) async =>
      db.addAll(AdminRepository.menuEdit(item, stockChanged: stockChanged, markAvailable: markAvailable));
  @override
  Future<void> changeStatus(Order order, OrderStatus to, {String reason = ''}) async => moves.add(to);
}

Future<void> _open(WidgetTester tester, _Repo repo, Widget screen) async {
  tester.view.physicalSize = const Size(1024, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = AdminData(repo, _Session());
  addTearDown(data.dispose);
  final router = GoRouter(initialLocation: '/edit', routes: [
    GoRoute(path: '/edit', builder: (_, _) => Scaffold(body: screen)),
    GoRoute(path: '/admin/menu', builder: (_, _) => const Scaffold(body: Text('menu page'))),
  ]);
  addTearDown(router.dispose);
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: data,
    child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
  ));
  await tester.pumpAndSettle();
}

Finder _field(String text) => find.widgetWithText(TextFormField, text);

void main() {
  group('Edit item and the stock', () {
    // Accepting an order for 2 while the page is open: 12 -> 10.
    Future<_Repo> edit(WidgetTester tester, {MenuItem? item, bool markAvailable = false, Map<String, dynamic> meanwhile = const {'stock': 10},
        required Future<void> Function() type}) async {
      final repo = _Repo(item: item);
      await _open(tester, repo, MenuItemFormScreen(itemId: 'a', markAvailable: markAvailable));
      repo.db.addAll(meanwhile);
      await type();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('menu page'), findsOneWidget);
      return repo;
    }

    testWidgets('a new price does not write the old quantity back', (tester) async {
      final repo = await edit(tester, type: () => tester.enterText(_field('4'), '4.50'));
      expect(repo.db['priceSen'], 450);
      expect(repo.db['stock'], 10);
    });

    testWidgets('an item that was marked sold out meanwhile stays sold out', (tester) async {
      final repo = await edit(tester,
          meanwhile: {'stock': 0, 'available': false}, type: () => tester.enterText(_field('4'), '5'));
      expect((repo.db['stock'], repo.db['available']), (0, false));
    });

    testWidgets('typing the same quantity again is not a change', (tester) async {
      final repo = await edit(tester, type: () async {
        await tester.enterText(_field('12'), '1');
        await tester.enterText(_field('1'), '12');
      });
      expect(repo.db['stock'], 10);
    });

    testWidgets('a changed quantity is saved and makes the item available', (tester) async {
      final repo = await edit(tester,
          item: _item(stock: 0, available: false), meanwhile: const {}, type: () => tester.enterText(_field('0'), '20'));
      expect((repo.db['stock'], repo.db['available']), (20, true));
    });

    testWidgets('"Mark available" saves, also when the quantity is not counted', (tester) async {
      final repo = await edit(tester,
          item: _item(stock: null, available: false), markAvailable: true, meanwhile: const {}, type: () async {});
      expect((repo.db['stock'], repo.db['available']), (null, true));
    });

    test('quantity 0 or empty never makes a sold out item available', () {
      for (final stock in [0, null]) {
        final data = AdminRepository.menuEdit(_item(stock: stock), stockChanged: true);
        expect(data.containsKey('stock'), isTrue);
        expect(data['stock'], stock);
        expect(data.containsKey('available'), isFalse);
      }
    });
  });

  group('skipping steps', () {
    test('only steps that are left out count', () {
      for (final f in Fulfilment.values) {
        final track = OrderStatus.track(f);
        for (final (i, from) in track.indexed) {
          for (final (j, to) in track.indexed) {
            expect(from.skipsTo(to, f), j > i + 1, reason: '${from.id} -> ${to.id}');
          }
          expect(from.skipsTo(OrderStatus.cancelled, f), isFalse);
          expect(from.skipsTo(OrderStatus.rejected, f), isFalse);
        }
      }
    });

    testWidgets('Accepted to Delivered asks first', (tester) async {
      final repo = _Repo(order: _order(OrderStatus.accepted, Fulfilment.delivery));
      await _open(tester, repo, const OrderDetailScreen(orderId: 'o'));
      await tester.tap(find.text('Delivered'));
      await tester.pumpAndSettle();
      expect(find.text('Skip to Delivered?'), findsOneWidget);
      expect(find.text('You cannot go back to an earlier step.'), findsOneWidget);
      expect(repo.moves, isEmpty);

      await tester.tap(find.text('No, go back'));
      await tester.pumpAndSettle();
      expect(find.text('Skip to Delivered?'), findsNothing);
      expect(repo.moves, isEmpty);

      await tester.tap(find.text('Delivered'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5)); // closing the pop-up is also "no"
      await tester.pumpAndSettle();
      expect(repo.moves, isEmpty);

      await tester.tap(find.text('Delivered'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes, skip'));
      await tester.pumpAndSettle();
      expect(repo.moves, [OrderStatus.delivered]);
    });

    testWidgets('the normal next step does not ask', (tester) async {
      final repo = _Repo(order: _order(OrderStatus.accepted, Fulfilment.pickup));
      await _open(tester, repo, const OrderDetailScreen(orderId: 'o'));
      await tester.tap(find.text('Preparing'));
      await tester.pumpAndSettle();
      expect(find.text('Yes, skip'), findsNothing);
      expect(repo.moves, [OrderStatus.preparing]);
    });
  });

  testWidgets('Firebase cannot start: slow message and Try again, no developer text', (tester) async {
    var tries = 0;
    await tester.pumpWidget(StartProblemApp(onRetry: () => tries++));
    expect(find.text('The connection is slow'), findsOneWidget);
    expect(find.text('Please check your internet and try again.'), findsOneWidget);
    expect(find.textContaining(RegExp('flutterfire|Emulator|dart-define|Details')), findsNothing);
    await tester.tap(find.text('Try again'));
    expect(tries, 1);
  });
}
