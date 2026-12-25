import 'package:cloud_firestore/cloud_firestore.dart';

/// Makes Firestore call the server again now, instead of after its own
/// waiting time (which can be a minute after a few failures).
Future<void> reconnect(FirebaseFirestore db) async {
  try {
    await db.disableNetwork();
  } finally {
    await db.enableNetwork();
  }
}
