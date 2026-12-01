import 'package:flutter_test/flutter_test.dart';
import 'package:streakup/models/habit.dart';
import 'package:streakup/models/habit_log.dart';
import 'package:streakup/utils/heat_map_utils.dart';

void main() {
  // 2026-12-01 is a Tuesday.
  final today = DateTime(2026, 12, 1, 15, 30);
  final firstDay = DateTime(2026, 11, 1);

  const weekdaysHabit = Habit(
    id: 'h',
    name: 'Run',
    icon: 'run',
    colorHex: '#3730C8',
    scheduleDays: [1, 2, 3, 4, 5],
    dailyTarget: 8,
  );

  HeatDay state(DateTime day, {int? count}) => heatDayFor(
        habit: weekdaysHabit,
        log: count == null
            ? null
            : HabitLog(dateKey: 'x', count: count, done: count >= 8),
        day: day,
        firstDay: firstDay,
        today: today,
      );

  group('heatDayFor', () {
    test('outside the range is hidden', () {
      expect(state(DateTime(2026, 10, 31)), HeatDay.hidden);
      expect(state(DateTime(2026, 12, 2)), HeatDay.hidden); // future
    });

    test('done, partial and missed on scheduled days', () {
      expect(state(DateTime(2026, 11, 30), count: 8), HeatDay.done);
      expect(state(DateTime(2026, 11, 30), count: 5), HeatDay.partial);
      expect(state(DateTime(2026, 11, 30)), HeatDay.missed);
    });

    test('non-scheduled day without a log is an off day', () {
      expect(state(DateTime(2026, 11, 29)), HeatDay.offDay); // Sunday
    });

    test('done log on a non-scheduled day still shows done', () {
      expect(state(DateTime(2026, 11, 29), count: 8), HeatDay.done);
    });

    test('today not done yet is pending, not missed', () {
      expect(state(today), HeatDay.pending);
      expect(state(today, count: 8), HeatDay.done);
    });
  });

  group('weeks', () {
    test('weekStart is the Monday on or before', () {
      expect(weekStart(DateTime(2026, 12, 1)), DateTime(2026, 11, 30));
      expect(weekStart(DateTime(2026, 11, 30)), DateTime(2026, 11, 30));
      expect(weekStart(DateTime(2026, 12, 6)), DateTime(2026, 11, 30));
    });

    test('weekColumns counts partial weeks at both ends', () {
      expect(weekColumns(DateTime(2026, 12, 1), DateTime(2026, 12, 1)), 1);
      expect(weekColumns(DateTime(2026, 11, 29), DateTime(2026, 12, 1)), 2);
      // 91 days ending on a Tuesday spans 14 columns.
      expect(weekColumns(DateTime(2026, 9, 2), DateTime(2026, 12, 1)), 14);
    });
  });
}
