import 'package:material_ui/material_ui.dart';

import '../utils/habit_format.dart';
import 'habit_style.dart';

/// Seven small circles M T W T F S S. Scheduled days are filled with the
/// habit's tint; days off are an empty outline. Read aloud as the schedule
/// label ("Weekdays", "Mon, Wed, Fri").
class WeekdayDots extends StatelessWidget {
  const WeekdayDots({
    super.key,
    required this.days,
    required this.color,
    this.size = 18,
  });

  final List<int> days; // 1 = Monday ... 7 = Sunday
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brightness = theme.brightness;
    final on = days.toSet();

    return Semantics(
      label: 'Schedule: ${scheduleLabel(days)}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var d = 1; d <= 7; d++)
            Padding(
              padding: EdgeInsets.only(left: d == 1 ? 0 : 3),
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on.contains(d) ? habitTint(color, brightness) : null,
                  border: on.contains(d)
                      ? null
                      : Border.all(color: colors.outlineVariant),
                ),
                child: Text(
                  weekdayShort[d - 1].substring(0, 1),
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: size * 0.5,
                    letterSpacing: 0,
                    height: 1,
                    color: on.contains(d)
                        ? habitAccentOn(color, brightness)
                        : colors.outline,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
