import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Our own circular progress widget (CustomPainter, no package).
/// Animates smoothly whenever [done] or [total] changes.
///
/// In the middle: the percentage, and "X of Y done" under it.
/// Set [onPanel] when the ring sits on the blue scoreboard panel: the track
/// and text then use the panel colours and the stroke is a blue -> green
/// gradient (green = done, as everywhere in the app).
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.done,
    required this.total,
    this.size = 120,
    this.strokeWidth = 12,
    this.onPanel = false,
  });

  final int done;
  final int total;
  final double size;
  final double strokeWidth;
  final bool onPanel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brand = StreakUpBrand.of(context);
    final target = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    // On the panel the dark-theme accents are bright enough on navy.
    final List<Color> stroke = onPanel
        ? const [Color(0xFF8FB0FF), Color(0xFF62D29C)]
        : [colors.primary, colors.secondary];
    final track = onPanel
        ? brand.onPanel.withValues(alpha: 0.14)
        : colors.surfaceContainerHighest;
    final mainText = onPanel ? brand.onPanel : colors.onSurface;
    final subText = onPanel ? brand.onPanelMuted : colors.onSurfaceVariant;

    return Semantics(
      label: '$done of $total habits done today',
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        // TweenAnimationBuilder animates from the old value to the new one.
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: target),
          duration: reduceMotion ? Duration.zero : AppMotion.slow,
          curve: AppMotion.curve,
          builder: (context, value, _) => CustomPaint(
            painter: _RingPainter(
              progress: value,
              strokeWidth: strokeWidth,
              trackColor: track,
              stroke: stroke,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // The number follows the arc while it animates.
                  Text(
                    '${(value * 100).round()}%',
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontSize: size * 0.24,
                      letterSpacing: -size * 0.24 * 0.04,
                      color: mainText,
                    ),
                  ),
                  SizedBox(height: size * 0.03),
                  Text(
                    '$done of $total done',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: subText,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.stroke,
  });

  final double progress; // 0.0 ... 1.0
  final double strokeWidth;
  final Color trackColor;
  final List<Color> stroke; // gradient start -> end

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, track);

    if (progress <= 0) return;
    final sweep = 2 * math.pi * progress;
    // Angle covered by the round cap, so the cap at the start keeps the
    // start colour instead of wrapping round to the end colour.
    final cap = strokeWidth / 2 / radius;
    // The gradient runs along the arc that is drawn, so a short arc still
    // goes from the start colour to the end colour.
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.min(2 * math.pi, sweep + 2 * cap),
        colors: stroke,
        // Rotate so the gradient starts at 12 o'clock like the arc.
        transform: GradientRotation(-math.pi / 2 - cap),
      ).createShader(rect);
    // Start at 12 o'clock and go clockwise.
    canvas.drawArc(rect, -math.pi / 2, sweep, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.strokeWidth != strokeWidth ||
      old.trackColor != trackColor ||
      old.stroke != stroke;
}
