import 'package:material_ui/material_ui.dart';

import '../models/habit.dart';
import '../theme/app_theme.dart';
import 'habit_style.dart';
import 'streak_chip.dart';

/// One habit on the Today tab.
///
/// The card itself does not talk to any provider: the screen passes in
/// today's numbers and the callbacks. Simple habits are checked by tapping
/// the card or the round button; habits with a target (e.g. 8 glasses) get
/// − / + buttons as well. While [saving] all buttons are disabled so a
/// double tap cannot write twice.
class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.habit,
    required this.count,
    required this.done,
    required this.loaded,
    required this.saving,
    required this.onToggle,
    required this.onIncrement,
    required this.onDecrement,
  });

  final Habit habit;
  final int count; // today's count
  final bool done; // count reached the daily target
  final bool loaded; // today's log has arrived
  final bool saving; // a write is in progress
  final VoidCallback onToggle; // check in, or undo when already done
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  bool get _hasTarget => habit.dailyTarget > 1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final enabled = loaded && !saving;
    final card = AppTheme.cardColor(colors);
    final shape = BorderRadius.circular(AppRadius.lg);

    return Semantics(
      container: true,
      child: AnimatedContainer(
        duration: reduceMotion ? Duration.zero : AppMotion.medium,
        curve: AppMotion.curve,
        decoration: BoxDecoration(
          // A done card gets a light green wash: green means done.
          color: done ? Color.lerp(card, colors.secondaryContainer, 0.6) : card,
          borderRadius: shape,
          boxShadow: StreakUpBrand.of(context).cardShadow,
          border: Border.all(
            color: done
                ? colors.secondary.withValues(alpha: 0.45)
                : colors.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: shape,
            // Numeric habits use − / + instead of a tap on the card.
            onTap: enabled && !_hasTarget ? onToggle : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      HabitIconCircle(habit: habit),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: _title(theme)),
                      const SizedBox(width: AppSpacing.sm),
                      _CheckButton(
                        done: done,
                        loading: !loaded || saving,
                        onPressed: enabled ? onToggle : null,
                        tooltip: done ? 'Undo today' : 'Mark as done',
                      ),
                    ],
                  ),
                  if (_hasTarget) ...[
                    const SizedBox(height: AppSpacing.md),
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: _Counter(
                        habit: habit,
                        count: count,
                        done: done,
                        enabled: enabled,
                        onIncrement: onIncrement,
                        onDecrement: onDecrement,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          habit.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(height: 1.25),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        StreakChip(streak: habit.currentStreak),
      ],
    );
  }
}

/// "−  5 / 8  +" with a mini progress bar in the habit's colour.
/// The bar turns green when the target is reached (green = done).
class _Counter extends StatelessWidget {
  const _Counter({
    required this.habit,
    required this.count,
    required this.done,
    required this.enabled,
    required this.onIncrement,
    required this.onDecrement,
  });

  final Habit habit;
  final int count;
  final bool done;
  final bool enabled;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final target = habit.dailyTarget;
    final color = habitColor(habit.colorHex);
    final barColor = done
        ? colors.secondary
        : habitAccentOn(color, theme.brightness);
    final left = target - count;
    final fraction = target == 0 ? 0.0 : (count / target).clamp(0.0, 1.0);

    return Row(
      children: [
        _StepButton(
          icon: Icons.remove_rounded,
          tooltip: 'One less',
          onPressed: enabled && count > 0 ? onDecrement : null,
          filled: null,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$count',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    ' / $target',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    done ? 'Target reached' : '$left to go',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: done ? colors.secondary : null,
                      fontWeight: done ? FontWeight.w700 : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              // Mini progress bar; slides to the new value.
              TweenAnimationBuilder<double>(
                tween: Tween(end: fraction),
                duration: reduceMotion ? Duration.zero : AppMotion.medium,
                curve: AppMotion.curve,
                builder: (context, value, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    color: barColor,
                    backgroundColor: habitTint(color, theme.brightness),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        _StepButton(
          icon: Icons.add_rounded,
          tooltip: 'One more',
          onPressed: enabled && count < target ? onIncrement : null,
          filled: color,
        ),
      ],
    );
  }
}

/// Square − / + button. [filled] null = outlined.
class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.filled,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? filled;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );
    const size = Size.square(48);
    final style = filled == null
        ? IconButton.styleFrom(
            fixedSize: size,
            shape: shape,
            side: BorderSide(color: colors.outlineVariant),
          )
        : IconButton.styleFrom(
            fixedSize: size,
            shape: shape,
            backgroundColor: filled,
            foregroundColor: Colors.white,
            disabledBackgroundColor: colors.surfaceContainerHigh,
          );
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: style,
      icon: Icon(icon),
    );
  }
}

/// Round check button. When the habit becomes done, green fills the circle
/// from the middle, the tick grows in, and the button pops once.
class _CheckButton extends StatefulWidget {
  const _CheckButton({
    required this.done,
    required this.loading,
    required this.onPressed,
    required this.tooltip,
  });

  final bool done;
  final bool loading;
  final VoidCallback? onPressed;
  final String tooltip;

  @override
  State<_CheckButton> createState() => _CheckButtonState();
}

class _CheckButtonState extends State<_CheckButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );

  // 1.0 -> 1.18 -> 1.0: a short, firm pop (no wobble).
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.18,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 35,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.18,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 65,
    ),
  ]).animate(_pop);

  @override
  void didUpdateWidget(_CheckButton old) {
    super.didUpdateWidget(old);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.done && !old.done && !reduceMotion) {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final done = widget.done;
    const size = 48.0;

    return Tooltip(
      message: widget.tooltip,
      child: ScaleTransition(
        scale: _scale,
        child: SizedBox.square(
          dimension: size,
          child: Material(
            color: Colors.transparent, // canvas type so the outline is painted
            shape: CircleBorder(
              side: BorderSide(
                color: done ? colors.secondary : colors.outline,
                width: 2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.onPressed,
              // 0 = empty, 1 = filled green with a tick.
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: done ? 1 : 0),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 320),
                curve: done ? Curves.easeOutBack : AppMotion.curve,
                builder: (context, t, _) => Stack(
                  alignment: Alignment.center,
                  children: [
                    // Green fill grows from the centre.
                    Transform.scale(
                      scale: t.clamp(0.0, 1.2),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.secondary,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox.square(dimension: size),
                      ),
                    ),
                    if (widget.loading)
                      SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: done ? colors.onSecondary : colors.primary,
                        ),
                      )
                    else
                      Opacity(
                        opacity: t.clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: 0.4 + 0.6 * t,
                          child: Icon(
                            Icons.check_rounded,
                            size: 28,
                            color: colors.onSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
