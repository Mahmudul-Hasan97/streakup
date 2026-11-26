import '../models/habit.dart';
import '../models/habit_log.dart';
import 'date_utils.dart';

/// Result of [computeStreaks].
class StreakResult {
  final int currentStreak;
  final int bestStreak;
  final double completionRate; // 0.0 ... 1.0

  const StreakResult({
    required this.currentStreak,
    required this.bestStreak,
    required this.completionRate,
  });

  @override
  String toString() =>
      'StreakResult(current: $currentStreak, best: $bestStreak, '
      'rate: $completionRate)';
}

/// A day is done only when the count reaches the daily target.
/// A partial count (e.g. 5 of 8) is NOT done.
bool isLogDone(HabitLog? log, int dailyTarget) {
  if (log == null) return false;
  final target = dailyTarget < 1 ? 1 : dailyTarget;
  return log.count >= target;
}

/// Pure streak calculation (no Firebase). Walks every local day from the
/// habit's creation (or its oldest log) up to today.
///
/// Rules:
/// - A done day adds 1 to the running streak.
/// - A scheduled day that is not done is a miss and resets the streak to 0.
/// - Non-scheduled days are skipped: they never break the streak.
/// - Today not done yet is ignored (the day is not over).
/// - Completion rate = done days / counted days, where counted days are the
///   scheduled days up to yesterday, plus today if it is done.
///
/// Schedule edited after history exists (no extra Firestore field):
/// (a) A done log always counts, even on a weekday that is no longer
///     scheduled, so removing days from a schedule never breaks past streaks.
/// (b) bestStreak is the max of the stored habit.bestStreak and the computed
///     one, so the best streak never goes down.
/// Known gap: we don't store the old schedule, so ADDING days to a schedule
/// makes past un-logged days on those weekdays look like misses. This can
/// lower the current streak; the best streak stays protected by (b).
StreakResult computeStreaks(
  Habit habit,
  Map<String, HabitLog> logsByDateKey,
  DateTime now,
) {
  final today = dateOnly(now);

  // Start at the creation day, or earlier if older logs exist.
  var start = habit.createdAt != null ? dateOnly(habit.createdAt!) : today;
  for (final key in logsByDateKey.keys) {
    final logDay = parseDateKey(key);
    if (logDay.isBefore(start)) start = logDay;
  }

  var run = 0;
  var best = 0;
  var doneDays = 0;
  var countedDays = 0;

  for (var day = start; !day.isAfter(today); day = addDays(day, 1)) {
    final done = isLogDone(logsByDateKey[dateKey(day)], habit.dailyTarget);
    final isToday = day == today;

    if (done) {
      run++;
      if (run > best) best = run;
      doneDays++;
      countedDays++;
    } else if (habit.isScheduledOn(day) && !isToday) {
      run = 0; // missed a scheduled day
      countedDays++;
    }
    // else: non-scheduled day, or today not done yet -> skip
  }

  return StreakResult(
    currentStreak: run,
    bestStreak: best > habit.bestStreak ? best : habit.bestStreak,
    completionRate: countedDays == 0 ? 0.0 : doneDays / countedDays,
  );
}
