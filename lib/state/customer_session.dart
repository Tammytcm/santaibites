import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../utils/firebase_errors.dart';

/// The customer's guest identity.
///
/// Customers do not register. The first time they need it (placing an order
/// or viewing their orders) we sign them in *anonymously*. Firebase stores
/// this guest ID in the browser, so the same browser keeps seeing its own
/// orders after a refresh. Limitation: another device, a private window or
/// clearing browser data creates a new guest ID, and older orders are then
/// no longer listed (the customer can still ask Santai Bites on WhatsApp).
class CustomerSession extends ChangeNotifier {
  CustomerSession(this._auth) {
    _sub = _auth.authStateChanges().listen((u) {
      _user = u;
      _ready = true;
      notifyListeners();
    });
  }

  final FirebaseAuth _auth;
  late final StreamSubscription<User?> _sub;
  User? _user;
  bool _ready = false;
  String? error;

  /// True once Firebase has restored any saved guest login.
  bool get ready => _ready;
  String? get uid => _user?.uid;

  /// Returns the guest user ID, signing in anonymously if needed.
  Future<String> ensureSignedIn() async {
    final existing = _auth.currentUser;
    if (existing != null) return existing.uid;
    try {
      final cred = await _auth.signInAnonymously();
      error = null;
      return cred.user!.uid;
    } catch (e) {
      error = friendlyError(e);
      notifyListeners();
      rethrow;
    }
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
