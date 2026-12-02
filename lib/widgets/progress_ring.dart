import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Our own circular progress widget (CustomPainter, no package).
/// Animates smoothly whenever [done] or [total] changes.
/// Shows "X of Y" in the middle.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.done,
    required this.total,
    this.size = 120,
    this.strokeWidth = 12,
  });

  final int done;
  final int total;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final target = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final complete = total > 0 && done >= total;

    return Semantics(
      label: '$done of $total habits done today',
      child: SizedBox(
        width: size,
        height: size,
        // TweenAnimationBuilder animates from the old value to the new one.
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: target),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => CustomPaint(
            painter: _RingPainter(
              progress: value,
              strokeWidth: strokeWidth,
              trackColor: colors.surfaceContainerHighest,
              progressColor: complete ? colors.tertiary : colors.primary,
            ),
            child: child,
          ),
          child: Center(
            child: ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$done',
                    style: theme.textTheme.displaySmall?.copyWith(height: 1),
                  ),
                  Text('of $total', style: theme.textTheme.labelMedium),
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
    required this.progressColor,
  });

  final double progress; // 0.0 ... 1.0
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;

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
    final arc = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    // Start at 12 o'clock and go clockwise.
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.strokeWidth != strokeWidth ||
      old.trackColor != trackColor ||
      old.progressColor != progressColor;
}
