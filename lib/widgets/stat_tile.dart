import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_card.dart';

/// One stat in scoreboard style: small caps label, big bold number,
/// optional unit ("days") and icon.
///   StatTile(label: 'Best streak', value: '21', unit: 'days',
///            icon: Icons.local_fire_department, streak: true)
/// Set [streak] to true to colour it flame orange (streak numbers only).
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.streak = false,
  });

  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
  final bool streak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = streak ? colors.tertiary : colors.primary;

    return Semantics(
      label: '$label: $value ${unit ?? ''}',
      excludeSemantics: true,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: AppIconSize.sm, color: accent),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: Text(
                    label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.displaySmall?.copyWith(
                      height: 1,
                      color: streak ? colors.tertiary : colors.onSurface,
                    ),
                  ),
                ),
                if (unit != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Text(unit!, style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
