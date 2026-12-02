import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The "scoreboard panel": navy -> royal blue gradient used for hero areas
/// (login, screen headers). Text inside should use the brand's onPanel
/// colours, e.g. `StreakUpBrand.of(context).onPanel`.
class GradientHeader extends StatelessWidget {
  const GradientHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.borderRadius = BorderRadius.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: StreakUpBrand.of(context).panelGradient,
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Scoreboard number for the panel: a tracked caps label on top, then a
/// huge flame-orange numeral with its unit beside it.
///   PanelScore(label: 'NEXT GOAL', value: 30, unit: 'day streak')
/// The number counts up once when it first appears (skipped when the
/// user turned animations off).
/// Place it on the left/lower part of the panel: the top-right corner of
/// the gradient is too light for orange text.
class PanelScore extends StatelessWidget {
  const PanelScore({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    this.animate = true,
    this.numeralSize = 140,
  });

  final String label;
  final int value;
  final String unit;
  final bool animate;

  /// Font size of the big number (bigger on wide screens).
  final double numeralSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = StreakUpBrand.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = animate && !reduceMotion
        ? const Duration(milliseconds: 900)
        : Duration.zero;

    return Semantics(
      label: '$label: $value $unit',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: brand.onPanelMuted,
              fontSize: 13,
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value.toDouble()),
                duration: duration,
                curve: AppMotion.curve,
                builder: (context, v, _) => Text(
                  '${v.round()}',
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontSize: numeralSize,
                    letterSpacing: -numeralSize * 0.04,
                    // Proportional digits so the unit sits close to a
                    // narrow number like "1".
                    fontFeatures: const [],
                    color: brand.panelScore,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Flexible(
                // A single digit like "1" has wide built-in side spacing in
                // the font, so pull the unit in to sit as close as for "30".
                child: Transform.translate(
                  offset: Offset(value < 10 ? -numeralSize * 0.125 : 0, 0),
                  child: Text(
                    unit,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: brand.onPanel,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
