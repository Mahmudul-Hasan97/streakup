import 'package:flutter_test/flutter_test.dart';
import 'package:streakup/models/habit.dart';
import 'package:streakup/models/habit_log.dart';
import 'package:streakup/utils/date_utils.dart';
import 'package:streakup/utils/streak_utils.dart';

// Calendar used below (November 2026):
// Mon 16, Tue 17, Wed 18, Thu 19, Fri 20, Sat 21, Sun 22,
// Mon 23, Tue 24, Wed 25, Thu 26, Fri 27 (= "today").

final DateTime now = DateTime(2026, 11, 27, 15, 0);

Habit makeHabit({
  required DateTime createdAt,
  List<int> scheduleDays = Habit.everyDay,
  int dailyTarget = 1,
  int bestStreak = 0,
}) {
  return Habit(
    id: 'h1',
    name: 'Test',
    icon: 'star',
    colorHex: '#FF0000',
    scheduleDays: scheduleDays,
    dailyTarget: dailyTarget,
    bestStreak: bestStreak,
    createdAt: createdAt,
  );
}

/// Builds logs from {day of November 2026: count}.
Map<String, HabitLog> logs(Map<int, int> countsByNovemberDay) {
  final result = <String, HabitLog>{};
  countsByNovemberDay.forEach((day, count) {
    final key = dateKey(DateTime(2026, 11, day));
    result[key] = HabitLog(dateKey: key, count: count, done: true);
  });
  return result;
}

void main() {
  test('daily habit done every day', () {
    final habit = makeHabit(createdAt: DateTime(2026, 11, 23));
    final r = computeStreaks(
        habit, logs({23: 1, 24: 1, 25: 1, 26: 1, 27: 1}), now);
    expect(r.currentStreak, 5);
    expect(r.bestStreak, 5);
    expect(r.completionRate, 1.0);
  });

  test('today not done yet does not break the streak', () {
    final habit = makeHabit(createdAt: DateTime(2026, 11, 23));
    final r = computeStreaks(habit, logs({23: 1, 24: 1, 25: 1, 26: 1}), now);
    expect(r.currentStreak, 4);
    expect(r.completionRate, 1.0); // today is not counted yet
  });

  test('a missed scheduled day resets the streak', () {
    final habit = makeHabit(createdAt: DateTime(2026, 11, 23));
    final r = computeStreaks(habit, logs({23: 1, 24: 1, 26: 1, 27: 1}), now);
    expect(r.currentStreak, 2);
    expect(r.bestStreak, 2);
    expect(r.completionRate, 4 / 5);
  });

  test('weekday schedule: non-scheduled days never break the streak', () {
    // Mon / Wed / Fri only.
    final habit = makeHabit(
        createdAt: DateTime(2026, 11, 16), scheduleDays: [1, 3, 5]);
    final r = computeStreaks(
        habit, logs({16: 1, 18: 1, 20: 1, 23: 1, 25: 1, 27: 1}), now);
    expect(r.currentStreak, 6);
    expect(r.bestStreak, 6);
    expect(r.completionRate, 1.0);
  });

  test('weekday schedule: missing a scheduled Wednesday breaks it', () {
    final habit = makeHabit(
        createdAt: DateTime(2026, 11, 16), scheduleDays: [1, 3, 5]);
    final r =
        computeStreaks(habit, logs({16: 1, 18: 1, 20: 1, 23: 1, 27: 1}), now);
    expect(r.currentStreak, 1);
    expect(r.bestStreak, 4);
    expect(r.completionRate, 5 / 6);
  });

  test('partial count (5 of 8) is not done', () {
    final habit =
        makeHabit(createdAt: DateTime(2026, 11, 25), dailyTarget: 8);
    final r = computeStreaks(habit, logs({25: 8, 26: 5, 27: 8}), now);
    expect(r.currentStreak, 1);
    expect(r.bestStreak, 1);
    expect(r.completionRate, 2 / 3);
  });

  test('partial count today keeps the streak but does not add to it', () {
    final habit =
        makeHabit(createdAt: DateTime(2026, 11, 25), dailyTarget: 8);
    final r = computeStreaks(habit, logs({25: 8, 26: 8, 27: 5}), now);
    expect(r.currentStreak, 2);
  });

  test('isLogDone checks the count, not only the done flag', () {
    const log = HabitLog(dateKey: '2026-11-27', count: 5, done: true);
    expect(isLogDone(log, 8), isFalse);
    expect(isLogDone(log, 5), isTrue);
    expect(isLogDone(null, 1), isFalse);
  });

  test('day boundary: 11:59 PM check-in counts for that day', () {
    final habit = makeHabit(createdAt: DateTime(2026, 11, 25));
    final lateKey = dateKey(DateTime(2026, 11, 26, 23, 59));
    final r = computeStreaks(
      habit,
      {
        '2026-11-25': const HabitLog(dateKey: '2026-11-25', count: 1),
        lateKey: HabitLog(dateKey: lateKey, count: 1),
      },
      DateTime(2026, 11, 27, 0, 1), // two minutes later, the next day
    );
    expect(r.currentStreak, 2);
  });

  test('stored best streak is never lowered', () {
    final habit =
        makeHabit(createdAt: DateTime(2026, 11, 25), bestStreak: 10);
    final r = computeStreaks(habit, logs({26: 1, 27: 1}), now);
    expect(r.currentStreak, 2);
    expect(r.bestStreak, 10);
  });

  test('schedule edited: done days on now-unscheduled weekdays still count',
      () {
    // Was every day, now Mondays only. History stays valid.
    final habit =
        makeHabit(createdAt: DateTime(2026, 11, 16), scheduleDays: [1]);
    final allDays = {for (var d = 16; d <= 27; d++) d: 1};
    final r = computeStreaks(habit, logs(allDays), now);
    expect(r.currentStreak, 12);
    expect(r.bestStreak, 12);
  });

  test('new habit with no logs', () {
    final habit = makeHabit(createdAt: DateTime(2026, 11, 27, 9));
    final r = computeStreaks(habit, {}, now);
    expect(r.currentStreak, 0);
    expect(r.bestStreak, 0);
    expect(r.completionRate, 0.0);
  });
}
