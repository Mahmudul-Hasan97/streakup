import 'package:material_ui/material_ui.dart';

import '../models/habit.dart';
import '../theme/app_theme.dart';
import '../utils/habit_format.dart';
import 'habit_style.dart';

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
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final enabled = loaded && !saving;
    final isLight = theme.brightness == Brightness.light;
    final baseColor =
        isLight ? colors.surfaceContainerLowest : colors.surfaceContainer;

    return Semantics(
      container: true,
      child: AnimatedContainer(
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          // A done card gets the lime "highlighter" wash.
          color: done ? colors.secondaryContainer : baseColor,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: done ? colors.secondary : colors.outlineVariant,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            // Numeric habits use − / + instead of a tap on the card.
            onTap: enabled && !_hasTarget ? onToggle : null,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      HabitIconBadge(habit: habit),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: _title(theme, done)),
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
                    _counter(theme, enabled),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(ThemeData theme, bool done) {
    final streak = habit.currentStreak;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          habit.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 2),
        Text(
          streak > 0 ? '🔥 ${daysLabel(streak)}' : 'Start a streak today',
          style: theme.textTheme.bodySmall?.copyWith(
            color: streak > 0
                ? theme.colorScheme.tertiary
                : theme.colorScheme.onSurfaceVariant,
            fontWeight: streak > 0 ? FontWeight.w700 : null,
          ),
        ),
      ],
    );
  }

  /// "− 5 / 8 +" with a thin progress bar.
  Widget _counter(ThemeData theme, bool enabled) {
    final target = habit.dailyTarget;
    return Row(
      children: [
        IconButton.outlined(
          tooltip: 'One less',
          onPressed: enabled && count > 0 ? onDecrement : null,
          icon: const Icon(Icons.remove),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            children: [
              Text(
                '$count / $target',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: target == 0 ? 0 : (count / target).clamp(0.0, 1.0),
                  minHeight: 6,
                  color: habitColor(habit.colorHex),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        IconButton.filledTonal(
          tooltip: 'One more',
          onPressed: enabled && count < target ? onIncrement : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

/// Round check button. Fills with lime and "pops" when the habit is done.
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
    duration: const Duration(milliseconds: 450),
    value: 1,
  );

  // 1.0 -> 1.25 -> 1.0 with a little bounce.
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.8, end: 1.25), weight: 40),
    TweenSequenceItem(
      tween: Tween(begin: 1.25, end: 1.0)
          .chain(CurveTween(curve: Curves.elasticOut)),
      weight: 60,
    ),
  ]).animate(_pop);

  @override
  void didUpdateWidget(_CheckButton old) {
    super.didUpdateWidget(old);
    final reduceMotion = MediaQuery.of(context).disableAnimations;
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
    final done = widget.done;
    const size = 44.0;

    return Tooltip(
      message: widget.tooltip,
      child: ScaleTransition(
        scale: _scale,
        child: SizedBox(
          width: size,
          height: size,
          child: Material(
            shape: CircleBorder(
              side: BorderSide(
                color: done ? colors.secondary : colors.outline,
                width: 2,
              ),
            ),
            color: done ? colors.secondary : Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.onPressed,
              child: Center(
                child: widget.loading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: done ? colors.onSecondary : colors.primary,
                        ),
                      )
                    : AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, anim) =>
                            ScaleTransition(scale: anim, child: child),
                        child: done
                            ? Icon(
                                Icons.check,
                                key: const ValueKey('done'),
                                color: colors.onSecondary,
                              )
                            : const SizedBox(key: ValueKey('todo')),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
