/// Form validation helpers. These give friendly feedback in the browser;
/// the same limits are enforced again by firestore.rules (the trusted check).
class Validators {
  Validators._();

  static String? name(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Please enter your name.';
    if (t.length < 2) return 'Name is too short.';
    if (t.length > 60) return 'Please keep your name under 60 characters.';
    return null;
  }

  /// Malaysian phone numbers, e.g. 012-345 6789, 0123456789, +60 12 345 6789.
  static String? phone(String? v) {
    final digits = normalisePhone(v ?? '');
    if ((v ?? '').trim().isEmpty) return 'Please enter a contact number.';
    if (!RegExp(r'^01\d{8,9}$').hasMatch(digits)) {
      return 'Enter a Malaysian mobile number, e.g. 012-345 6789.';
    }
    return null;
  }

  /// Removes spaces, dashes and the +60 / 60 prefix -> "0123456789".
  static String normalisePhone(String v) {
    var d = v.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.startsWith('60')) d = '0${d.substring(2)}';
    return d;
  }

  /// "0123456789" -> "012 345 6789", "01112345678" -> "011 1234 5678".
  static String displayPhone(String v) {
    final d = normalisePhone(v);
    if (d.length != 10 && d.length != 11) return v;
    return '${d.substring(0, 3)} ${d.substring(3, d.length - 4)} ${d.substring(d.length - 4)}';
  }

  /// "0123456789" -> "60123456789" (format used by wa.me links).
  static String toWhatsApp(String v) {
    final d = normalisePhone(v);
    return d.startsWith('0') ? '6$d' : d;
  }

  static String? address(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Please enter where we should deliver (e.g. DPP, block and room).';
    if (t.length < 5) return 'Please add a little more detail so the runner can find you.';
    if (t.length > 200) return 'Please keep the address under 200 characters.';
    return null;
  }

  static String? optionalText(String? v, {int max = 200}) {
    if ((v ?? '').trim().length > max) return 'Please keep this under $max characters.';
    return null;
  }

  static String? required(String? v, String label, {int max = 120}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return '$label is required.';
    if (t.length > max) return '$label must be under $max characters.';
    return null;
  }

  static String? email(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Please enter your email address.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) return 'Please enter a valid email address.';
    return null;
  }
}
