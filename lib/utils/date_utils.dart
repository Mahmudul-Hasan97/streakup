// Date helpers. All date keys use the phone's LOCAL date, so a check-in at
// 11:59 PM and one at 12:01 AM land on different days.
//
// Functions that need "now" accept an optional [now] so tests can fix the time.

/// Local calendar date as "yyyy-MM-dd", e.g. 2026-10-10.
String dateKey(DateTime date) {
  final d = date.toLocal();
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

/// Today's local date key.
String todayKey({DateTime? now}) => dateKey(now ?? DateTime.now());

/// Midnight (local) of the same calendar day.
DateTime dateOnly(DateTime date) {
  final d = date.toLocal();
  return DateTime(d.year, d.month, d.day);
}

/// Turns "2026-10-10" back into a local DateTime at midnight.
DateTime parseDateKey(String key) {
  final parts = key.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

/// Adds [days] calendar days (can be negative).
/// Uses the DateTime constructor instead of Duration so a daylight-saving
/// change can never skip or repeat a day. Result is at local midnight.
DateTime addDays(DateTime date, int days) {
  final d = date.toLocal();
  return DateTime(d.year, d.month, d.day + days);
}

/// ISO-8601 week key, e.g. "2026-W41".
/// ISO weeks start on Monday, and a week belongs to the year that
/// contains its Thursday (so 1 Jan 2027 is in 2026-W53).
String weekKey(DateTime date) {
  final d = dateOnly(date);
  // Thursday of the same ISO week (weekday: Monday = 1 ... Sunday = 7).
  final thursday = addDays(d, DateTime.thursday - d.weekday);
  final isoYear = thursday.year;
  // Day of year of that Thursday; UTC avoids daylight-saving surprises.
  final dayOfYear = DateTime.utc(thursday.year, thursday.month, thursday.day)
          .difference(DateTime.utc(isoYear, 1, 1))
          .inDays +
      1;
  final week = (dayOfYear - 1) ~/ 7 + 1;
  return '$isoYear-W${week.toString().padLeft(2, '0')}';
}

/// Check-ins are allowed for today only — never future (or past) dates,
/// even if the phone clock or time zone was changed.
bool canCheckIn(DateTime date, {DateTime? now}) =>
    dateKey(date) == todayKey(now: now);
