import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/check_in_provider.dart';
import '../../providers/habit_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/auth_errors.dart' show msgUnknown;
import '../../utils/habit_format.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/habit_card.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/state_views.dart';
import '../habits/habit_actions.dart';

/// Today tab: progress ring "X of Y done" and a card for every habit due
/// today. Check-ins only ever change TODAY (the provider has no date
/// parameter), so future or past days cannot be edited from here.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late final AppLifecycleListener _lifecycle;
  Timer? _dayTimer;

  @override
  void initState() {
    super.initState();
    // Re-check the date about once a minute, so the list is right after
    // midnight even if the app stayed open.
    _dayTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => context.read<CheckInProvider>().refreshDay(),
    );
    // Back in the foreground (maybe after midnight): re-check what "today" is.
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<CheckInProvider>().refreshDay(),
    );
  }

  @override
  void dispose() {
    _dayTimer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final habits = context.watch<HabitProvider>();
    final checkIns = context.watch<CheckInProvider>();
    final due = checkIns.dueToday;

    final Widget body;
    if (habits.isLoading && habits.activeHabits.isEmpty) {
      body = const LoadingView(message: 'Loading today…');
    } else if (habits.errorMessage != null && habits.activeHabits.isEmpty) {
      body = ErrorView(message: habits.errorMessage!, onRetry: habits.retry);
    } else if (habits.activeHabits.isEmpty) {
      body = EmptyState(
        icon: Icons.wb_sunny_outlined,
        title: 'Your day is a blank page',
        message: 'Add a habit you want to build. '
            'It will show up here on the days you choose.',
        actionLabel: 'Create a habit',
        onAction: () => openHabitForm(context),
      );
    } else if (due.isEmpty) {
      body = const EmptyState(
        icon: Icons.free_breakfast_outlined,
        title: 'Rest day',
        message: 'Nothing is scheduled for today. '
            'Days off never break your streaks.',
      );
    } else {
      body = _TodayList(due: due, checkIns: checkIns);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Today')),
      body: Column(
        children: [
          OfflineBanner(visible: habits.isOffline || checkIns.isOffline),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _TodayList extends StatelessWidget {
  const _TodayList({required this.due, required this.checkIns});

  final List<Habit> due;
  final CheckInProvider checkIns;

  @override
  Widget build(BuildContext context) {
    // Order stays fixed (oldest habit first) so a card never jumps away
    // while its check animation plays.
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Summary(done: checkIns.doneTodayCount, total: due.length),
                // Stream error (e.g. permission): explain, keep the list.
                if (checkIns.errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _InlineError(
                    message: checkIns.errorMessage!,
                    onClose: checkIns.clearError,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                for (final habit in due) ...[
                  HabitCard(
                    key: ValueKey(habit.id),
                    habit: habit,
                    count: checkIns.todayCount(habit.id),
                    done: checkIns.isDoneToday(habit),
                    loaded: checkIns.isTodayLoaded(habit.id),
                    saving: checkIns.isSaving(habit.id),
                    onToggle: () => _toggle(context, habit),
                    onIncrement: () =>
                        _run(context, () => checkIns.increment(habit)),
                    onDecrement: () =>
                        _run(context, () => checkIns.decrement(habit)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Not done -> check in (with an Undo snackbar). Done -> undo today.
  Future<void> _toggle(BuildContext context, Habit habit) async {
    if (checkIns.isDoneToday(habit)) {
      final ok = await _run(context, () => checkIns.undo(habit));
      if (ok && context.mounted) {
        showAppSnack(context, 'Check-in for "${habit.name}" removed');
      }
      return;
    }
    final ok = await _run(context, () => checkIns.checkIn(habit));
    if (ok && context.mounted) {
      showAppSnack(
        context,
        'Nice! "${habit.name}" done for today',
        actionLabel: 'Undo',
        onAction: () => checkIns.undo(habit),
      );
    }
  }

  /// Runs a check-in action and shows a message if it failed.
  Future<bool> _run(BuildContext context, Future<bool> Function() action) async {
    final ok = await action();
    if (!ok && context.mounted && checkIns.errorMessage != null) {
      showAppSnack(context, checkIns.errorMessage ?? msgUnknown);
      checkIns.clearError();
    }
    return ok;
  }
}

/// Date, progress ring and a short encouraging line.
class _Summary extends StatelessWidget {
  const _Summary({required this.done, required this.total});

  final int done;
  final int total;

  String get _line {
    if (done >= total) return 'All done. Great work! 🎉';
    if (done == 0) return "Let's get the first one done.";
    final left = total - done;
    return left == 1 ? 'Just 1 more to go.' : '$left more to go.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            ProgressRing(done: done, total: total, size: 104),
            const SizedBox(width: AppSpacing.xl),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    longDate(DateTime.now()),
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '$done of $total done',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(_line, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onClose});

  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.xs, AppSpacing.xs, AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: colors.onErrorContainer, size: 20),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(message,
                style: TextStyle(color: colors.onErrorContainer)),
          ),
          IconButton(
            tooltip: 'Dismiss',
            onPressed: onClose,
            icon: Icon(Icons.close, color: colors.onErrorContainer),
          ),
        ],
      ),
    );
  }
}
