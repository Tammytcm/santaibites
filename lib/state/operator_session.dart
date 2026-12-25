import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../utils/firebase_errors.dart';

enum OperatorState {
  loading,
  signedOut,
  notAuthorised,

  /// Signed in, but the server did not answer, so the permission is not known.
  unreachable,
  operator,
}

/// Operator (admin) login state.
///
/// Signing in with email + password is NOT enough: the account must also have
/// a document /operators/{uid} with active: true. That document can only be
/// created in the Firebase Console, so a customer can never make themselves
/// an operator.
class OperatorSession extends ChangeNotifier {
  /// [readOperator] reads /operators/{uid}; null when there is no document.
  OperatorSession(this._auth, this._readOperator, {this._reconnect}) {
    _sub = _auth.authStateChanges().listen(_onUser);
  }

  final FirebaseAuth _auth;
  final Future<Map<String, dynamic>?> Function(String uid) _readOperator;
  final Future<void> Function()? _reconnect;
  late final StreamSubscription<User?> _sub;

  OperatorState state = OperatorState.loading;
  User? user;
  String displayName = '';

  /// The last sign-in was refused. Keeps the message after signing out again.
  bool _refused = false;

  bool get isOperator => state == OperatorState.operator;
  String get email => user?.email ?? '';

  Future<void> _onUser(User? u) async {
    user = u;
    if (u == null || u.isAnonymous) {
      state = _refused ? OperatorState.notAuthorised : OperatorState.signedOut;
      notifyListeners();
      return;
    }
    state = OperatorState.loading;
    notifyListeners();
    OperatorState result;
    try {
      final data = await _readOperator(u.uid);
      displayName = (data?['displayName'] ?? '') as String;
      result = data?['active'] == true ? OperatorState.operator : OperatorState.notAuthorised;
    } catch (e) {
      // Only a real "no" from the rules means the account is not allowed.
      result = e is FirebaseException && e.code == 'permission-denied'
          ? OperatorState.notAuthorised
          : OperatorState.unreachable;
    }
    if (user?.uid != u.uid) return; // signed out (or changed) while waiting
    state = result;
    notifyListeners();
  }

  /// "Try again" after [OperatorState.unreachable].
  Future<void> retry() async {
    state = OperatorState.loading;
    notifyListeners();
    try {
      await _reconnect?.call();
    } catch (_) {
      // The check below reports the problem.
    }
    await _onUser(user);
  }

  /// Signs in and confirms the operator permission. Throws on failure.
  Future<void> signIn(String email, String password) async {
    _refused = false;
    final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    await _onUser(cred.user);
    if (state == OperatorState.unreachable) throw Exception(slowConnection);
    if (state != OperatorState.operator) {
      _refused = true;
      await _auth.signOut();
      throw Exception('This account is not authorised to manage Santai Bites. '
          'Ask the owner to add you as an operator (docs/FIREBASE_SETUP.md).');
    }
  }

  Future<void> sendPasswordReset(String email) => _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
