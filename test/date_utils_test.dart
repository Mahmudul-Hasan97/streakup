import 'package:flutter_test/flutter_test.dart';
import 'package:streakup/utils/date_utils.dart';

void main() {
  group('dateKey', () {
    test('day boundary: 11:59 PM and 12:01 AM are different days', () {
      expect(dateKey(DateTime(2026, 10, 10, 23, 59)), '2026-10-10');
      expect(dateKey(DateTime(2026, 10, 11, 0, 1)), '2026-10-11');
    });

    test('pads month and day with zeros', () {
      expect(dateKey(DateTime(2026, 1, 5)), '2026-01-05');
    });

    test('uses the local date for a UTC time', () {
      final utc = DateTime.utc(2026, 10, 10, 23, 30);
      expect(dateKey(utc), dateKey(utc.toLocal()));
    });

    test('todayKey uses the given now', () {
      expect(todayKey(now: DateTime(2026, 11, 27, 8)), '2026-11-27');
    });

    test('parseDateKey is the reverse of dateKey', () {
      expect(parseDateKey('2026-10-10'), DateTime(2026, 10, 10));
      expect(dateKey(parseDateKey('2026-02-03')), '2026-02-03');
    });
  });

  group('addDays', () {
    test('crosses month and year ends', () {
      expect(addDays(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 1));
      expect(addDays(DateTime(2026, 2, 28), 1), DateTime(2026, 3, 1));
      expect(addDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
      expect(addDays(DateTime(2026, 3, 1), -1), DateTime(2026, 2, 28));
    });

    test('handles leap years', () {
      expect(addDays(DateTime(2028, 2, 28), 1), DateTime(2028, 2, 29));
    });

    test('drops the time of day', () {
      expect(addDays(DateTime(2026, 5, 5, 23, 59), 1), DateTime(2026, 5, 6));
    });

    test('a whole year gives 365 different days (daylight-saving safe)', () {
      final keys = <String>{};
      var day = DateTime(2026, 1, 1);
      for (var i = 0; i < 365; i++) {
        keys.add(dateKey(day));
        day = addDays(day, 1);
      }
      expect(keys.length, 365);
      expect(day, DateTime(2027, 1, 1));
    });
  });

  group('weekKey (ISO-8601)', () {
    test('normal weeks', () {
      expect(weekKey(DateTime(2026, 10, 10)), '2026-W41');
      expect(weekKey(DateTime(2026, 11, 27)), '2026-W48');
    });

    test('week starts on Monday', () {
      expect(weekKey(DateTime(2026, 10, 11)), '2026-W41'); // Sunday
      expect(weekKey(DateTime(2026, 10, 12)), '2026-W42'); // Monday
    });

    test('start of year belongs to the previous year when needed', () {
      expect(weekKey(DateTime(2027, 1, 1)), '2026-W53'); // Friday
      expect(weekKey(DateTime(2027, 1, 3)), '2026-W53'); // Sunday
      expect(weekKey(DateTime(2027, 1, 4)), '2027-W01'); // Monday
    });

    test('end of year belongs to the next year when needed', () {
      expect(weekKey(DateTime(2025, 12, 29)), '2026-W01'); // Monday
      expect(weekKey(DateTime(2024, 12, 31)), '2025-W01'); // Tuesday
      expect(weekKey(DateTime(2026, 1, 1)), '2026-W01'); // Thursday
    });
  });

  group('canCheckIn', () {
    final now = DateTime(2026, 11, 27, 10, 0);

    test('allows any time today', () {
      expect(canCheckIn(DateTime(2026, 11, 27, 0, 0), now: now), isTrue);
      expect(canCheckIn(DateTime(2026, 11, 27, 23, 59), now: now), isTrue);
    });

    test('blocks future dates', () {
      expect(canCheckIn(DateTime(2026, 11, 28), now: now), isFalse);
      expect(canCheckIn(DateTime(2027, 11, 27), now: now), isFalse);
    });

    test('blocks past dates', () {
      expect(canCheckIn(DateTime(2026, 11, 26, 23, 59), now: now), isFalse);
    });
  });
}
