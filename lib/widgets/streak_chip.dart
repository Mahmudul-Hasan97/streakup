import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/habit_format.dart';

/// Small flame chip with a streak count: "🔥 7 days".
/// Orange is reserved for streaks (DESIGN.md), so this is the only chip
/// that uses it. With [streak] 0 it shows a quiet "Start today" instead.
/// [compact] shows only the number ("7"), for tight rows.
class StreakChip extends StatelessWidget {
  const StreakChip({super.key, required this.streak, this.compact = false});

  final int streak;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final lit = streak > 0;
    final fg = lit ? colors.onTertiaryContainer : colors.onSurfaceVariant;
    final text = lit
        ? (compact ? '$streak' : daysLabel(streak))
        : 'Start today';

    return Semantics(
      label: lit ? 'Streak: ${daysLabel(streak)}' : 'No streak yet',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm - 2,
          AppSpacing.xs - 1,
          AppSpacing.sm,
          AppSpacing.xs - 1,
        ),
        decoration: BoxDecoration(
          color: lit ? colors.tertiaryContainer : colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              lit
                  ? Icons.local_fire_department_rounded
                  : Icons.local_fire_department_outlined,
              size: 16,
              color: lit ? colors.tertiary : fg,
            ),
            const SizedBox(width: 3),
            Text(
              text,
              style: theme.textTheme.labelMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
