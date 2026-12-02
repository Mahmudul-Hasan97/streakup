// Pure text / colour helpers for showing habits. No Flutter, no Firebase,
// so everything here is covered by unit tests (test/habit_format_test.dart).

const List<String> weekdayShort = [
  'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun', //
];
const List<String> weekdayLong = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
  'Sunday', //
];
const List<String> monthShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];
const List<String> monthLong = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December', //
];

/// "1 day", "7 days".
String daysLabel(int days) => days == 1 ? '1 day' : '$days days';

/// Readable schedule: "Every day", "Weekdays", "Weekends" or "Mon, Wed, Fri".
/// [days] uses 1 = Monday ... 7 = Sunday.
String scheduleLabel(List<int> days) {
  final set = days.where((d) => d >= 1 && d <= 7).toSet();
  if (set.length == 7 || set.isEmpty) return 'Every day';
  if (set.length == 5 && set.containsAll([1, 2, 3, 4, 5])) return 'Weekdays';
  if (set.length == 2 && set.containsAll([6, 7])) return 'Weekends';
  final sorted = set.toList()..sort();
  return sorted.map((d) => weekdayShort[d - 1]).join(', ');
}

/// "Tuesday, 1 December".
String longDate(DateTime date) =>
    '${weekdayLong[date.weekday - 1]}, ${date.day} ${monthLong[date.month - 1]}';

/// "Tue 1 Dec".
String shortDate(DateTime date) =>
    '${weekdayShort[date.weekday - 1]} ${date.day} ${monthShort[date.month - 1]}';

/// 0.756 -> "76%".
String percentLabel(double rate) => '${(rate * 100).round()}%';

/// Parses "#RRGGBB", "RRGGBB" or "#AARRGGBB" into a 32-bit ARGB value.
/// Returns null for anything else, so a bad value in Firestore never crashes
/// the UI (the caller falls back to a default colour).
int? parseHexColor(String hex) {
  var h = hex.trim();
  if (h.startsWith('#')) h = h.substring(1);
  if (h.length == 6) h = 'FF$h';
  if (h.length != 8) return null;
  return int.tryParse(h, radix: 16);
}
