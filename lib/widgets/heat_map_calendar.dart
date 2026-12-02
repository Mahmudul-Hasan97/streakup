import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/habit.dart';
import '../models/habit_log.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/habit_format.dart';
import '../utils/heat_map_utils.dart';
import 'habit_style.dart';

/// Our own heat-map calendar (plain widgets, no package).
///
/// One column per week (Monday at the top), one square per day, from
/// [start] to [today]. Colour shows the day's state (see [HeatDay]).
/// Hover / long-press a square to see the date and count.
class HeatMapCalendar extends StatelessWidget {
  const HeatMapCalendar({
    super.key,
    required this.habit,
    required this.logs,
    required this.start,
    required this.today,
  });

  final Habit habit;
  final Map<String, HabitLog> logs; // date key -> log
  final DateTime start;
  final DateTime today;

  static const double _gap = 4;
  static const double _dayLabelWidth = 28;
  static const double _monthLabelHeight = 22;
  static const double _maxCell = 24;

  @override
  Widget build(BuildContext context) {
    final created = habit.createdAt;
    // Days before the habit existed are hidden, not "missed".
    final firstDay = created != null && dateOnly(created).isAfter(start)
        ? created
        : start;
    final firstMonday = weekStart(start);
    final columns = weekColumns(start, today);

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth - _dayLabelWidth;
        final fit = (available - _gap * (columns - 1)) / columns;
        final cell = math.max(6.0, math.min(_maxCell, fit));
        final step = cell + _gap;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _monthLabels(context, firstMonday, columns, step),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dayLabels(context, cell),
                for (var c = 0; c < columns; c++)
                  Padding(
                    padding: EdgeInsets.only(left: c == 0 ? 0 : _gap),
                    child: Column(
                      children: [
                        for (var r = 0; r < 7; r++)
                          Padding(
                            padding: EdgeInsets.only(top: r == 0 ? 0 : _gap),
                            child: _square(
                              context,
                              addDays(firstMonday, c * 7 + r),
                              firstDay,
                              cell,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  /// Month name above the first column that contains the 1st of a month
  /// (or above the first column).
  Widget _monthLabels(
    BuildContext context,
    DateTime firstMonday,
    int columns,
    double step,
  ) {
    final style = _labelStyle(context);
    final labels = <Widget>[];
    var lastLeft = -100.0;
    for (var c = 0; c < columns; c++) {
      final monday = addDays(firstMonday, c * 7);
      final sunday = addDays(monday, 6);
      final String? label = c == 0
          ? monthShort[sunday.month - 1]
          : (sunday.month != monday.month || monday.day == 1)
          ? monthShort[sunday.month - 1]
          : null;
      final left = _dayLabelWidth + c * step;
      if (label == null || left - lastLeft < 30) continue; // avoid overlap
      lastLeft = left;
      labels.add(
        Positioned(
          left: left,
          top: 0,
          child: Text(label, style: style),
        ),
      );
    }
    return SizedBox(
      height: _monthLabelHeight,
      width: double.infinity,
      child: Stack(clipBehavior: Clip.none, children: labels),
    );
  }

  /// "M", "W", "F" next to rows 1, 3 and 5.
  Widget _dayLabels(BuildContext context, double cell) {
    final style = _labelStyle(context);
    return SizedBox(
      width: _dayLabelWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var r = 0; r < 7; r++)
            Container(
              height: cell,
              margin: EdgeInsets.only(top: r == 0 ? 0 : _gap),
              alignment: Alignment.centerLeft,
              child: r.isEven && r < 6
                  ? Text(weekdayShort[r].substring(0, 1), style: style)
                  : null,
            ),
        ],
      ),
    );
  }

  /// Small muted text for month and weekday labels.
  TextStyle? _labelStyle(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w600,
      color: theme.colorScheme.onSurfaceVariant,
    );
  }

  Widget _square(
    BuildContext context,
    DateTime day,
    DateTime firstDay,
    double size,
  ) {
    final colors = Theme.of(context).colorScheme;
    final log = logs[dateKey(day)];
    final state = heatDayFor(
      habit: habit,
      log: log,
      day: day,
      firstDay: firstDay,
      today: today,
    );
    if (state == HeatDay.hidden) return SizedBox(width: size, height: size);

    final style = heatDayStyle(state, habitColor(habit.colorHex), colors);
    final isToday = dateKey(day) == dateKey(today);

    return Tooltip(
      message: '${shortDate(day)}: ${_describe(state, log)}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: style.fill,
          borderRadius: BorderRadius.circular(size * 0.3),
          border: isToday
              ? Border.all(color: colors.onSurface, width: 2)
              : style.border == null
              ? null
              : Border.all(color: style.border!),
        ),
      ),
    );
  }

  String _describe(HeatDay state, HabitLog? log) {
    final target = habit.dailyTarget;
    switch (state) {
      case HeatDay.done:
        return target > 1 ? 'done (${log?.count ?? target}/$target)' : 'done';
      case HeatDay.partial:
        return '${log?.count ?? 0} of $target';
      case HeatDay.missed:
        return 'missed';
      case HeatDay.pending:
        return 'not done yet';
      case HeatDay.offDay:
        return 'day off';
      case HeatDay.hidden:
        return '';
    }
  }
}

/// Fill and optional border for one heat-map square.
class HeatDayStyle {
  const HeatDayStyle(this.fill, [this.border]);
  final Color fill;
  final Color? border;
}

/// Shared by the calendar and its legend so they always match.
HeatDayStyle heatDayStyle(HeatDay state, Color habit, ColorScheme colors) {
  switch (state) {
    case HeatDay.done:
      return HeatDayStyle(habit);
    case HeatDay.partial:
      return HeatDayStyle(habit.withValues(alpha: 0.4));
    case HeatDay.missed:
    case HeatDay.pending:
      return HeatDayStyle(colors.surfaceContainerHighest);
    case HeatDay.offDay:
    case HeatDay.hidden:
      return HeatDayStyle(Colors.transparent, colors.outlineVariant);
  }
}

/// Small key under the calendar: Done / Partial / Missed / Day off.
class HeatMapLegend extends StatelessWidget {
  const HeatMapLegend({super.key, required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = habitColor(habit.colorHex);
    final items = <(HeatDay, String)>[
      (HeatDay.done, 'Done'),
      if (habit.dailyTarget > 1) (HeatDay.partial, 'Partial'),
      (HeatDay.missed, 'Missed'),
      (HeatDay.offDay, 'Day off'),
    ];
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.sm,
      children: [
        for (final (state, label) in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Builder(
                builder: (context) {
                  final s = heatDayStyle(state, color, theme.colorScheme);
                  return Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: s.fill,
                      borderRadius: BorderRadius.circular(4),
                      border: s.border == null
                          ? null
                          : Border.all(color: s.border!),
                    ),
                  );
                },
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Text(label, style: theme.textTheme.bodySmall),
            ],
          ),
      ],
    );
  }
}
