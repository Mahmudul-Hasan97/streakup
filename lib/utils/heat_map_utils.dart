import '../models/habit.dart';
import '../models/habit_log.dart';
import 'date_utils.dart';
import 'streak_utils.dart';

// Pure logic behind the heat-map calendar (widgets/heat_map_calendar.dart).

/// What one heat-map square shows.
enum HeatDay {
  /// Outside the range (before the window / habit creation, or in the future).
  hidden,

  /// Not on the schedule and no check-in: an allowed day off.
  offDay,

  /// Scheduled, in the past, nothing (or not enough) logged.
  missed,

  /// Today, scheduled, not done yet: the day is not over.
  pending,

  /// Some progress but below the daily target (e.g. 5 of 8).
  partial,

  /// Target reached.
  done,
}

/// State of [day] for the heat map. [firstDay] is the first visible day
/// (the later of the window start and the habit's creation day).
HeatDay heatDayFor({
  required Habit habit,
  required HabitLog? log,
  required DateTime day,
  required DateTime firstDay,
  required DateTime today,
}) {
  final d = dateOnly(day);
  if (d.isBefore(dateOnly(firstDay)) || d.isAfter(dateOnly(today))) {
    return HeatDay.hidden;
  }
  // A done log always counts, even on a day no longer in the schedule
  // (same rule as computeStreaks).
  if (isLogDone(log, habit.dailyTarget)) return HeatDay.done;
  if (log != null && log.count > 0) return HeatDay.partial;
  if (!habit.isScheduledOn(d)) return HeatDay.offDay;
  return d == dateOnly(today) ? HeatDay.pending : HeatDay.missed;
}

/// Monday on or before [day]: the first row of the heat-map column.
DateTime weekStart(DateTime day) => addDays(day, -(day.weekday - 1));

/// Number of week columns needed to show [from] ... [to].
int weekColumns(DateTime from, DateTime to) {
  final first = weekStart(from);
  final last = weekStart(to);
  // Count Mondays; walking by addDays keeps daylight saving safe.
  var n = 1;
  for (var d = first; d.isBefore(last); d = addDays(d, 7)) {
    n++;
  }
  return n;
}
