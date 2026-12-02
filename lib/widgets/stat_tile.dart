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
    this.compact = false,
  });

  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
  final bool streak;

  /// For three tiles in a row on a phone: the label shrinks to fit and the
  /// unit goes under the number instead of beside it.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = streak ? colors.tertiary : colors.primary;
    final labelText = Text(
      label.toUpperCase(),
      maxLines: 1,
      overflow: compact ? TextOverflow.visible : TextOverflow.ellipsis,
      style: theme.textTheme.labelSmall?.copyWith(
        color: colors.onSurfaceVariant,
      ),
    );

    return Semantics(
      label: '$label: $value ${unit ?? ''}',
      excludeSemantics: true,
      child: AppCard(
        padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          // Equal-height tiles in a row keep their numbers on one line.
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (compact && icon != null) ...[
              Icon(icon, size: AppIconSize.sm, color: accent),
              const SizedBox(height: AppSpacing.xs),
            ],
            Row(
              children: [
                if (!compact && icon != null) ...[
                  Icon(icon, size: AppIconSize.sm, color: accent),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: compact
                      // Compact: shrink a long label instead of cutting it.
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: labelText,
                        )
                      : labelText,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (compact)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      maxLines: 1,
                      style: theme.textTheme.displaySmall?.copyWith(
                        height: 1,
                        color: streak ? colors.tertiary : colors.onSurface,
                      ),
                    ),
                  ),
                  if (unit != null) ...[
                    const SizedBox(height: 2),
                    Text(unit!, style: theme.textTheme.bodyMedium),
                  ],
                ],
              )
            else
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
