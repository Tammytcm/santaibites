import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

enum OperatorState { loading, signedOut, notAuthorised, operator }

/// Operator (admin) login state.
///
/// Signing in with email + password is NOT enough: the account must also have
/// a document /operators/{uid} with active: true. That document can only be
/// created in the Firebase Console, so a customer can never make themselves
/// an operator.
class OperatorSession extends ChangeNotifier {
  OperatorSession(this._auth, this._db) {
    _sub = _auth.authStateChanges().listen(_onUser);
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  late final StreamSubscription<User?> _sub;

  OperatorState state = OperatorState.loading;
  User? user;
  String displayName = '';

  bool get isOperator => state == OperatorState.operator;
  String get email => user?.email ?? '';

  Future<void> _onUser(User? u) async {
    user = u;
    if (u == null || u.isAnonymous) {
      state = OperatorState.signedOut;
      notifyListeners();
      return;
    }
    state = OperatorState.loading;
    notifyListeners();
    try {
      final doc = await _db.collection('operators').doc(u.uid).get();
      final active = doc.exists && doc.data()?['active'] == true;
      displayName = (doc.data()?['displayName'] ?? '') as String;
      state = active ? OperatorState.operator : OperatorState.notAuthorised;
    } catch (_) {
      state = OperatorState.notAuthorised;
    }
    notifyListeners();
  }

  /// Signs in and confirms the operator permission. Throws on failure.
  Future<void> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    await _onUser(cred.user);
    if (state != OperatorState.operator) {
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
