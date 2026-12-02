import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Rounded card with a soft shadow. Use it instead of [Card] for
/// content blocks. Pass [onTap] to make the whole card tappable.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color,
    this.radius = AppRadius.lg,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Background colour. Defaults to the theme's card colour.
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? AppTheme.cardColor(colors),
        borderRadius: shape,
        boxShadow: StreakUpBrand.of(context).cardShadow,
        // Hairline edge so the card still reads on a dark background.
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: shape,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
