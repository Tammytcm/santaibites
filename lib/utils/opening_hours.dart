/// Reads and writes the one text `operatingHours`, for example "4:00 PM – 11:00 PM".
class OpeningHours {
  OpeningHours._();

  static final _time = RegExp(r'(\d{1,2})(?:[:.](\d{2}))?\s*([AaPp])\.?\s*[Mm]\.?');

  static (int, String, String)? _read(RegExpMatch m) {
    final hour = int.parse(m.group(1)!);
    final minute = m.group(2) ?? '00';
    if (hour < 1 || hour > 12 || int.parse(minute) > 59) return null;
    return (hour, minute, '${m.group(3)!.toUpperCase()}M');
  }

  /// "11 PM" or "11:30 PM". null if the text cannot be read.
  static String? closingTime(String hours) {
    final times = _time.allMatches(hours).toList();
    if (times.length != 2) return null;
    final t = _read(times.last);
    if (t == null) return null;
    return '${t.$1}${t.$2 == '00' ? '' : ':${t.$2}'} ${t.$3}';
  }

  /// "4pm" -> "4:00 PM". null if it is not one time.
  static String? tidyTime(String text) {
    final m = _time.firstMatch(text.trim());
    if (m == null || m.group(0) != text.trim()) return null;
    final t = _read(m);
    return t == null ? null : '${t.$1}:${t.$2} ${t.$3}';
  }

  /// The two times for "Open from" and "Close at". null if they cannot be read.
  static (String, String)? split(String hours) {
    final times = _time.allMatches(hours).toList();
    if (times.length != 2) return null;
    final from = tidyTime(times.first.group(0)!), to = tidyTime(times.last.group(0)!);
    return from == null || to == null ? null : (from, to);
  }

  static String join(String from, String to) => '${tidyTime(from)} – ${tidyTime(to)}';
}
