import 'package:flutter_test/flutter_test.dart';
import 'package:streakup/utils/habit_format.dart';

void main() {
  group('daysLabel', () {
    test('singular and plural', () {
      expect(daysLabel(0), '0 days');
      expect(daysLabel(1), '1 day');
      expect(daysLabel(7), '7 days');
    });
  });

  group('scheduleLabel', () {
    test('every day', () {
      expect(scheduleLabel([1, 2, 3, 4, 5, 6, 7]), 'Every day');
      expect(scheduleLabel([]), 'Every day');
    });
    test('weekdays and weekends', () {
      expect(scheduleLabel([5, 4, 3, 2, 1]), 'Weekdays');
      expect(scheduleLabel([7, 6]), 'Weekends');
    });
    test('chosen days are sorted and short', () {
      expect(scheduleLabel([5, 1, 3]), 'Mon, Wed, Fri');
      expect(scheduleLabel([1, 1, 7]), 'Mon, Sun');
    });
  });

  group('dates', () {
    test('long and short date', () {
      final d = DateTime(2026, 12, 1); // a Tuesday
      expect(longDate(d), 'Tuesday, 1 December');
      expect(shortDate(d), 'Tue 1 Dec');
    });
  });

  test('percentLabel rounds', () {
    expect(percentLabel(0), '0%');
    expect(percentLabel(0.756), '76%');
    expect(percentLabel(1), '100%');
  });

  group('parseHexColor', () {
    test('valid formats', () {
      expect(parseHexColor('#3730C8'), 0xFF3730C8);
      expect(parseHexColor('3730c8'), 0xFF3730C8);
      expect(parseHexColor('#803730C8'), 0x803730C8);
    });
    test('invalid values return null', () {
      expect(parseHexColor(''), isNull);
      expect(parseHexColor('#123'), isNull);
      expect(parseHexColor('#GGGGGG'), isNull);
    });
  });
}
