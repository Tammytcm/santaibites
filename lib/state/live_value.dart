import 'dart:async';

import '../utils/firebase_errors.dart';

/// One answer from the database. [fromCache] is true when Firestore could not
/// reach the server yet, so an empty answer then means "not known".
typedef Answer<T> = ({T data, bool fromCache});

/// What a page needs to know before it can show live data.
abstract interface class LiveSource {
  bool get loading;

  /// Nothing is loaded yet because the server does not answer.
  bool get slow;
  String? get error;

  /// "Try again".
  Future<void> retry();
}

/// One live query. An empty answer that did not come from the server is never
/// used: it would look like "shop not set up" or "no orders". It keeps
/// listening, so the page repairs itself when the server answers.
class LiveValue<T> {
  LiveValue({required this.open, required this.empty, required this.isEmpty, required this.onChange});

  final Stream<Answer<T>> Function() open;
  final T empty;
  final bool Function(T) isEmpty;
  final void Function() onChange;

  late T value = empty;
  bool loaded = false;
  bool slow = false;
  String? error;
  StreamSubscription<Answer<T>>? _sub;

  bool get loading => !loaded && !slow && error == null;

  void start() {
    stop();
    slow = false;
    error = null;
    _sub = open().listen((a) {
      if (!loaded && a.fromCache && isEmpty(a.data)) {
        slow = true;
      } else {
        value = a.data;
        loaded = true;
        slow = false;
      }
      error = null;
      onChange();
    }, onError: (Object e) {
      if (isConnectionError(e)) {
        slow = !loaded;
      } else {
        error = friendlyError(e);
      }
      onChange();
    });
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  /// Stops and forgets everything (sign out).
  void clear() {
    stop();
    value = empty;
    loaded = slow = false;
    error = null;
  }
}
