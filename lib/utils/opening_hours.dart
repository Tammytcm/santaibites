/// Reads the one text `operatingHours`, for example "4:00 PM – 11:00 PM".
class OpeningHours {
  OpeningHours._();

  /// "11 PM" or "11:30 PM". null if the text cannot be read.
  static String? closingTime(String hours) {
    final times = RegExp(r'(\d{1,2})(?:[:.](\d{2}))?\s*([AaPp])\.?[Mm]').allMatches(hours).toList();
    if (times.length != 2) return null;
    final hour = int.parse(times.last.group(1)!);
    final minute = times.last.group(2) ?? '00';
    if (hour < 1 || hour > 12 || int.parse(minute) > 59) return null;
    return '$hour${minute == '00' ? '' : ':$minute'} ${times.last.group(3)!.toUpperCase()}M';
  }
}
