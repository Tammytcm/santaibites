import 'package:intl/intl.dart';

/// All business and order times are shown in Malaysian time (Asia/Kuala_Lumpur).
/// Malaysia is UTC+8 all year (no daylight saving), so a fixed offset is exact.
class MyTime {
  MyTime._();

  static const Duration _offset = Duration(hours: 8);

  /// Converts any DateTime into a "wall clock" DateTime in Malaysian time.
  static DateTime toMalaysia(DateTime t) {
    final u = t.toUtc().add(_offset);
    return DateTime(u.year, u.month, u.day, u.hour, u.minute, u.second);
  }

  static DateTime nowMalaysia() => toMalaysia(DateTime.now());

  /// "10:42 AM"
  static String time(DateTime t) => DateFormat('h:mm a').format(toMalaysia(t));

  /// "Today, 10:42 AM" / "Yesterday, 9:52 AM" / "3 Dec 2026, 9:52 AM"
  static String friendly(DateTime? t) {
    if (t == null) return 'Just now';
    final local = toMalaysia(t);
    final now = nowMalaysia();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    final diff = today.difference(day).inDays;
    final hm = DateFormat('h:mm a').format(local);
    if (diff == 0) return 'Today, $hm';
    if (diff == 1) return 'Yesterday, $hm';
    return '${DateFormat('d MMM yyyy').format(local)}, $hm';
  }

  /// "Today, 5:12 PM" or "20 December" (with the year if it is another year).
  static String orderDay(DateTime? t, {DateTime? now}) {
    if (t == null) return 'Just now';
    final local = toMalaysia(t);
    final today = toMalaysia(now ?? DateTime.now());
    if (local.year != today.year) return DateFormat('d MMMM yyyy').format(local);
    if (local.month != today.month || local.day != today.day) return DateFormat('d MMMM').format(local);
    return 'Today, ${DateFormat('h:mm a').format(local)}';
  }

  /// "4:45 PM", or "20 December, 4:45 PM" for another day (admin lists).
  static String short(DateTime? t, {DateTime? now}) {
    if (t == null) return 'Just now';
    final day = orderDay(t, now: now);
    return day.startsWith('Today') ? time(t) : '$day, ${time(t)}';
  }

  /// "2026-12-08 10:42" for CSV files.
  static String iso(DateTime? t) => t == null ? '' : DateFormat('yyyy-MM-dd HH:mm').format(toMalaysia(t));
}
