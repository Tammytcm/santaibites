import 'package:firebase_auth/firebase_auth.dart';

/// Turns technical Firebase errors into plain-English messages.
String friendlyError(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-login-credentials':
        return 'Email or password is incorrect.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a few minutes and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please check your connection and try again.';
      case 'operation-not-allowed':
      case 'admin-restricted-operation':
        return 'This sign-in method is not enabled in Firebase (see docs/FIREBASE_SETUP.md).';
    }
    return error.message ?? 'Sign-in failed (${error.code}).';
  }
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'The request was refused by the security rules. '
            'Something may have changed (shop status, price or stock) – please refresh and try again.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'Cannot reach the server. Please check your internet connection and try again.';
      case 'failed-precondition':
        return 'The database needs an index or setup step (see docs/TROUBLESHOOTING.md).';
      case 'not-found':
        return 'The record was not found. It may have been removed.';
    }
    return error.message ?? 'Something went wrong (${error.code}).';
  }
  return error.toString().replaceFirst('Exception: ', '');
}
