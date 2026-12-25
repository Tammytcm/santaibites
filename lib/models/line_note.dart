/// The customer's choices and free-text request for one cart / order line.
///
/// Both are stored together in the single `note` field, because firestore.rules
/// allow exactly 5 fields on an order line:
///   * with choices:    "No cheese, Less spicy" + newline + request
///                      (the newline is always there, even without a request);
///   * without choices: only the request, as in older orders.
class LineNote {
  const LineNote({this.choices = const [], this.request = ''});

  static const none = LineNote();

  static const maxRequestLength = 60;

  /// All chosen texts together, including ", " between them.
  static const maxChoicesLength = 59;

  /// Limits for the choices an operator adds to a menu item.
  static const maxChoicesPerItem = 6;
  static const maxChoiceLength = 20;

  final List<String> choices;
  final String request;

  bool get isEmpty => choices.isEmpty && request.isEmpty;
  bool get isNotEmpty => !isEmpty;

  /// A choice name: 1–20 letters without a comma or a line break.
  static bool isValidChoice(String c) =>
      c.trim().isNotEmpty && c.length <= maxChoiceLength && !c.contains(RegExp(r'[,\r\n]'));

  /// Can [choice] still be added, or would the choices become too long to store?
  static bool canAddChoice(List<String> selected, String choice) =>
      [...selected, choice].join(', ').length <= maxChoicesLength;

  /// Line breaks become spaces, and the text is cut at 60 letters.
  static String cleanRequest(String text) {
    final t = text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    if (t.length <= maxRequestLength) return t;
    final b = StringBuffer();
    for (final rune in t.runes) {
      final c = String.fromCharCode(rune); // never cut an emoji in half
      if (b.length + c.length > maxRequestLength) break;
      b.write(c);
    }
    return b.toString().trim();
  }

  /// The text stored in `note` (at most 120 letters).
  String encode() {
    final r = cleanRequest(request);
    return choices.isEmpty ? r : '${choices.join(', ')}\n$r';
  }

  static LineNote decode(String note) {
    final i = note.indexOf('\n');
    if (i > 0) {
      final head = note.substring(0, i);
      final rest = note.substring(i + 1);
      final choices = head.split(', ');
      // An older free-text note can also contain a line break. Only accept
      // text that this class could have written itself.
      if (head.length <= maxChoicesLength &&
          choices.every(isValidChoice) &&
          rest.length <= maxRequestLength &&
          !rest.contains('\n')) {
        return LineNote(choices: choices, request: rest);
      }
    }
    return LineNote(request: note.replaceAll(RegExp(r'[\r\n]+'), ' ').trim());
  }

  /// One line of text for lists, WhatsApp and CSV.
  String get text => [
        if (choices.isNotEmpty) choices.join(', '),
        if (request.isNotEmpty) '"$request"',
      ].join(' – ');
}
