// The database is slow or cannot be reached: say so, never "not set up" or
// "not allowed". Run: flutter test
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:santai_bites/models/business_settings.dart';
import 'package:santai_bites/models/menu_category.dart';
import 'package:santai_bites/models/menu_item.dart';
import 'package:santai_bites/screens/customer/home_screen.dart';
import 'package:santai_bites/services/demo_data_service.dart';
import 'package:santai_bites/state/live_value.dart';
import 'package:santai_bites/state/operator_session.dart';
import 'package:santai_bites/state/shop_data.dart';
import 'package:santai_bites/theme/app_theme.dart';
import 'package:santai_bites/widgets/states.dart';

class _User extends Fake implements User {
  @override
  String get uid => 'u1';
  @override
  bool get isAnonymous => false;
  @override
  String? get email => 'someone@example.com';
}

class _Cred extends Fake implements UserCredential {
  @override
  User? get user => _User();
}

class _Auth extends Fake implements FirebaseAuth {
  final users = StreamController<User?>();
  bool signedOut = false;
  @override
  Stream<User?> authStateChanges() => users.stream;
  @override
  Future<UserCredential> signInWithEmailAndPassword({required String email, required String password}) async => _Cred();
  @override
  Future<void> signOut() async {
    signedOut = true;
    users.add(null);
  }
}

FirebaseException _error(String code) => FirebaseException(plugin: 'cloud_firestore', code: code);

/// A shop whose answers the test sends itself.
class _Server {
  var settings = StreamController<Answer<BusinessSettings>>();
  var menu = StreamController<Answer<List<MenuItem>>>();
  int reconnects = 0;
  late final shop = ShopData.from(
    settings: () => (settings = StreamController()).stream,
    menu: () => (menu = StreamController()).stream,
    reconnect: () async => reconnects++,
  );

  void noAnswer() {
    settings.add((data: BusinessSettings.missing, fromCache: true));
    menu.add((data: const [], fromCache: true));
  }
}

const _item = MenuItem(id: 'a', name: 'Potato Spring', category: MenuCategory.potato, description: '', priceSen: 400);
final _open = DemoDataService.settings.copyWith(announcement: '');

void main() {
  group('customer site', () {
    test('an empty answer without the server means slow, not "not set up" and not an empty menu', () async {
      final server = _Server();
      final shop = server.shop;
      expect(shop.loading, isTrue);
      server.noAnswer();
      await pumpEventQueue();
      expect(shop.slow, isTrue);
      expect(shop.loading, isFalse);
      expect(shop.menuLoaded, isFalse, reason: 'the cart must not remove its items');
    });

    test('repairs itself when the server answers later', () async {
      final server = _Server();
      final shop = server.shop..menu;
      server.noAnswer();
      await pumpEventQueue();
      server.settings.add((data: _open, fromCache: false));
      server.menu.add((data: const [_item], fromCache: false));
      await pumpEventQueue();
      expect(shop.slow, isFalse);
      expect(shop.loading, isFalse);
      expect(shop.menuLoaded, isTrue);
      expect(shop.menu, hasLength(1));
    });

    test('data that is already on the screen stays when the connection drops', () async {
      final server = _Server();
      final shop = server.shop..menu;
      server.settings.add((data: _open, fromCache: false));
      server.menu.add((data: const [_item], fromCache: false));
      await pumpEventQueue();
      server.menu.addError(_error('unavailable'));
      await pumpEventQueue();
      expect(shop.slow, isFalse);
      expect(shop.menu, hasLength(1));
    });

    test('"unavailable" is slow; another error is shown as an error', () async {
      final server = _Server();
      final shop = server.shop..menu;
      server.settings.addError(_error('unavailable'));
      await pumpEventQueue();
      expect(shop.slow, isTrue);
      expect(shop.error, isNull);
      server.settings.addError(_error('permission-denied'));
      await pumpEventQueue();
      expect(shop.error, contains('refused'));
    });

    Future<void> pumpHome(WidgetTester tester, ShopData shop) => tester.pumpWidget(ChangeNotifierProvider.value(
          value: shop,
          child: MaterialApp(theme: AppTheme.light(), home: const Scaffold(body: HomeScreen())),
        ));

    testWidgets('Home says the connection is slow, and Try again asks the server again', (tester) async {
      final server = _Server();
      await pumpHome(tester, server.shop);
      server.noAnswer();
      await tester.pump();
      await tester.pump();
      expect(find.text('The connection is slow'), findsOneWidget);
      expect(find.text('Shop not set up yet'), findsNothing);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();
      expect(server.reconnects, 1);
      expect(find.text('Loading Santai Bites…'), findsOneWidget);
    });

    testWidgets('Home still says "not set up" when the server says so', (tester) async {
      final server = _Server();
      await pumpHome(tester, server.shop);
      server.settings.add((data: BusinessSettings.missing, fromCache: false));
      server.menu.add((data: const [], fromCache: false));
      await tester.pump();
      await tester.pump();
      expect(find.text('Shop not set up yet'), findsOneWidget);
      expect(find.text('The connection is slow'), findsNothing);
    });
  });

  group('admin sign-in', () {
    test('a slow database is "unreachable", and Try again opens the admin site', () async {
      final auth = _Auth();
      var online = false;
      var reconnects = 0;
      final session = OperatorSession(auth, (_) async => online ? {'active': true} : throw _error('unavailable'),
          reconnect: () async => reconnects++);
      auth.users.add(_User());
      await pumpEventQueue();
      expect(session.state, OperatorState.unreachable);
      expect(session.isOperator, isFalse);
      online = true;
      await session.retry();
      expect(reconnects, 1);
      expect(session.state, OperatorState.operator);
    });

    test('signing in with a slow database does not sign out or refuse the account', () async {
      final auth = _Auth();
      final session = OperatorSession(auth, (_) async => throw _error('unavailable'));
      await expectLater(session.signIn('a@b.co', 'x'), throwsA(predicate((e) => '$e'.contains('connection is slow'))));
      expect(session.state, OperatorState.unreachable);
      expect(auth.signedOut, isFalse);
    });

    test('an account that is not an operator is still refused, and the message stays', () async {
      for (final data in [null, {'active': false}]) {
        final auth = _Auth();
        final session = OperatorSession(auth, (_) async => data);
        await expectLater(session.signIn('a@b.co', 'x'), throwsA(predicate((e) => '$e'.contains('not authorised'))));
        await pumpEventQueue();
        expect(auth.signedOut, isTrue);
        expect(session.state, OperatorState.notAuthorised);
      }
    });

    test('a refusal by the security rules is "not authorised"', () async {
      final auth = _Auth();
      final session = OperatorSession(auth, (_) async => throw _error('permission-denied'));
      auth.users.add(_User());
      await pumpEventQueue();
      expect(session.state, OperatorState.notAuthorised);
    });
  });

  testWidgets('the slow view has a Try again button', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: Scaffold(body: SlowView(onRetry: () => taps++))));
    expect(find.text('The connection is slow'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(taps, 1);
  });
}
