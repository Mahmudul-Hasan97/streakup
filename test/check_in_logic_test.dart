import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter_test/flutter_test.dart';
import 'package:streakup/models/habit.dart';
import 'package:streakup/utils/auth_errors.dart' show msgNetwork, msgUnknown;
import 'package:streakup/utils/data_errors.dart';
import 'package:streakup/utils/streak_utils.dart';
import 'package:streakup/utils/validators.dart';

const UserStats stats = UserStats(
  weeklyScore: 3,
  weekKey: '2026-W48',
  totalCheckIns: 20,
  longestStreak: 7,
);

void main() {
  group('clampCount', () {
    test('stays between 0 and the target', () {
      expect(clampCount(-1, 8), 0);
      expect(clampCount(5, 8), 5);
      expect(clampCount(9, 8), 8);
      expect(clampCount(2, 0), 1); // bad target treated as 1
    });
  });

  group('doneDelta', () {
    test('+1 / -1 only when the done state changes', () {
      expect(doneDelta(wasDone: false, isDone: true), 1);
      expect(doneDelta(wasDone: true, isDone: false), -1);
      expect(doneDelta(wasDone: false, isDone: false), 0); // partial count
      expect(doneDelta(wasDone: true, isDone: true), 0);
    });
  });

  group('nextUserStats', () {
    test('same week: adds to the weekly score and total', () {
      final r = nextUserStats(stats,
          currentWeekKey: '2026-W48', delta: 1, habitBestStreak: 2);
      expect(r.weeklyScore, 4);
      expect(r.totalCheckIns, 21);
      expect(r.longestStreak, 7);
    });

    test('new week: weekly score restarts from 0', () {
      final r = nextUserStats(stats,
          currentWeekKey: '2026-W49', delta: 1, habitBestStreak: 2);
      expect(r.weeklyScore, 1);
      expect(r.weekKey, '2026-W49');
      expect(r.totalCheckIns, 21);
    });

    test('undo in a new week never goes below 0', () {
      final r = nextUserStats(stats,
          currentWeekKey: '2026-W49', delta: -1, habitBestStreak: 2);
      expect(r.weeklyScore, 0);
      expect(r.totalCheckIns, 19);
    });

    test('longest streak only goes up', () {
      expect(
          nextUserStats(stats,
                  currentWeekKey: '2026-W48', delta: 0, habitBestStreak: 9)
              .longestStreak,
          9);
      expect(
          nextUserStats(stats,
                  currentWeekKey: '2026-W48', delta: -1, habitBestStreak: 1)
              .longestStreak,
          7);
    });

    test('sameAs detects "nothing changed"', () {
      final r = nextUserStats(stats,
          currentWeekKey: '2026-W48', delta: 0, habitBestStreak: 1);
      expect(r.sameAs(stats), isTrue);
    });
  });

  group('Habit.isDueOn', () {
    const habit = Habit(
        id: 'h', name: 'Run', icon: 'run', colorHex: '#000', scheduleDays: [1]);
    final monday = DateTime(2026, 11, 30);
    final tuesday = DateTime(2026, 12, 1);

    test('due on scheduled days only', () {
      expect(habit.isDueOn(monday), isTrue);
      expect(habit.isDueOn(tuesday), isFalse);
    });

    test('archived habits are never due', () {
      const archived = Habit(
          id: 'h',
          name: 'Run',
          icon: 'run',
          colorHex: '#000',
          scheduleDays: [1],
          archived: true);
      expect(archived.isDueOn(monday), isFalse);
    });
  });

  group('habit validators', () {
    test('daily target 1-100', () {
      expect(validateDailyTarget(null), isNotNull);
      expect(validateDailyTarget(0), isNotNull);
      expect(validateDailyTarget(1), isNull);
      expect(validateDailyTarget(100), isNull);
      expect(validateDailyTarget(101), isNotNull);
    });

    test('schedule needs at least one valid weekday', () {
      expect(validateScheduleDays([]), isNotNull);
      expect(validateScheduleDays([0]), isNotNull);
      expect(validateScheduleDays([8]), isNotNull);
      expect(validateScheduleDays([1, 7]), isNull);
    });

    test('normalizeScheduleDays sorts and removes duplicates', () {
      expect(normalizeScheduleDays([5, 1, 1, 3]), [1, 3, 5]);
    });
  });

  group('dataErrorMessage', () {
    FirebaseException err(String code) =>
        FirebaseException(plugin: 'cloud_firestore', code: code);

    test('maps known errors', () {
      expect(dataErrorMessage(const HabitNotFoundException('h')),
          msgHabitMissing);
      expect(dataErrorMessage(err('not-found')), msgHabitMissing);
      expect(dataErrorMessage(err('unavailable')), msgNetwork);
      expect(dataErrorMessage(err('permission-denied')), msgPermission);
    });

    test('anything else is a generic message', () {
      expect(dataErrorMessage(err('internal')), msgUnknown);
      expect(dataErrorMessage(Exception('x')), msgUnknown);
    });
  });
}
