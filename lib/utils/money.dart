/// Money helpers. All amounts are stored as integer *sen* (RM1 = 100 sen).
class Money {
  Money._();

  /// 400 -> "RM4", 450 -> "RM4.50"
  static String format(int sen) {
    final negative = sen < 0;
    final abs = sen.abs();
    final ringgit = abs ~/ 100;
    final sen2 = abs % 100;
    final cents = sen2 == 0 ? '' : '.${sen2.toString().padLeft(2, '0')}';
    return '${negative ? '-' : ''}RM$ringgit$cents';
  }

  /// 250 -> "2.50" (for input boxes and CSV).
  static String plain(int sen) => '${sen ~/ 100}.${(sen % 100).toString().padLeft(2, '0')}';

  /// Parses what an operator types ("2", "2.5", "2.50", "RM 2.50") into sen.
  /// Returns null if the text is not a valid amount with at most 2 decimals.
  static int? parseToSen(String input) {
    var t = input.trim().toUpperCase().replaceAll('RM', '').replaceAll(' ', '');
    if (t.isEmpty) return null;
    final m = RegExp(r'^(\d{1,5})(?:\.(\d{1,2}))?$').firstMatch(t);
    if (m == null) return null;
    final ringgit = int.parse(m.group(1)!);
    final decimals = (m.group(2) ?? '').padRight(2, '0');
    return ringgit * 100 + int.parse(decimals);
  }
}
