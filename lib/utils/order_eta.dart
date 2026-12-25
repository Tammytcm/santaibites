import 'time_format.dart';

/// Estimated time and delay of an order (pure functions, see the unit tests).
class OrderEta {
  OrderEta._();

  static const fallbackMinutes = 25;

  /// Largest total delay allowed by firestore.rules.
  static const maxLateMinutes = 240;

  /// "15–25 minutes" or "15 to 25 minutes" -> 25.
  static int longestMinutes(String prepTime) {
    var longest = 0;
    for (final m in RegExp(r'\d{1,3}').allMatches(prepTime)) {
      final n = int.parse(m.group(0)!);
      if (n > longest) longest = n;
    }
    return longest == 0 ? fallbackMinutes : longest;
  }

  /// [now] + the longest preparation time, rounded up to the next 5 minutes.
  static DateTime fromNow(DateTime now, String prepTime) {
    const step = 5 * 60 * 1000;
    final ms = now.add(Duration(minutes: longestMinutes(prepTime))).millisecondsSinceEpoch;
    return DateTime.fromMillisecondsSinceEpoch((ms + step - 1) ~/ step * step);
  }

  /// "About 5:35 PM" (Malaysian time).
  static String estimate(DateTime eta) => 'About ${MyTime.time(eta)}';

  static String delayMessage(int lateMinutes) => 'Running $lateMinutes minutes late. Sorry for the wait.';
}
