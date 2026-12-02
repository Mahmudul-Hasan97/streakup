import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/habit.dart';
import '../../providers/auth_provider.dart';
import '../../providers/check_in_provider.dart';
import '../../providers/habit_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/auth_errors.dart' show msgUnknown;
import '../../utils/habit_format.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/habit_card.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/state_views.dart';
import '../habits/habit_actions.dart';

/// Today tab: a scoreboard header (greeting, date, progress ring) and a card
/// for every habit due today. Check-ins only ever change TODAY (the provider
/// has no date parameter), so future or past days cannot be edited here.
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
    final name = context.select<AuthProvider, String?>((a) => a.profile?.name);
    final due = checkIns.dueToday;

    // The header always greets; the ring shows only when habits are due.
    final header = _TodayHeader(
      name: name,
      done: checkIns.doneTodayCount,
      total: habits.activeHabits.isEmpty ? 0 : due.length,
    );

    final Widget body;
    if (habits.isLoading && habits.activeHabits.isEmpty) {
      body = _fixed(header, const LoadingView(message: 'Loading today…'));
    } else if (habits.errorMessage != null && habits.activeHabits.isEmpty) {
      body = _fixed(
        header,
        ErrorView(message: habits.errorMessage!, onRetry: habits.retry),
      );
    } else if (habits.activeHabits.isEmpty) {
      body = _scroll([
        header,
        _TodayMessage(
          icon: Icons.wb_sunny_outlined,
          title: 'Your day is a blank page',
          message:
              'Add a habit you want to build. '
              'It will show up here on the days you choose.',
          actionLabel: 'Create a habit',
          onAction: () => openHabitForm(context),
        ),
      ]);
    } else if (due.isEmpty) {
      body = _scroll([
        header,
        const _TodayMessage(
          icon: Icons.self_improvement,
          title: 'Rest day',
          message:
              'Nothing is scheduled for today. '
              'Days off never break your streaks, so enjoy it.',
        ),
      ]);
    } else {
      body = _scroll([header, _TodayList(due: due, checkIns: checkIns)]);
    }

    final offline = habits.isOffline || checkIns.isOffline;
    return Scaffold(
      body: Column(
        children: [
          OfflineBanner(visible: offline),
          // The banner already covers the status bar when it shows.
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: offline,
              child: body,
            ),
          ),
        ],
      ),
    );
  }

  /// Header on top, a non-scrolling view (spinner, error) filling the rest.
  Widget _fixed(Widget header, Widget child) => Column(
    children: [
      header,
      Expanded(child: child),
    ],
  );

  Widget _scroll(List<Widget> children) => ListView(
    padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
    children: children,
  );
}

/// Keeps content at a comfortable width on wide (web) screens.
class _Column extends StatelessWidget {
  const _Column({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: child,
    ),
  );
}

/// Scoreboard panel: greeting, today's date and the progress ring.
/// [total] 0 hides the ring (loading, no habits, rest day).
class _TodayHeader extends StatelessWidget {
  const _TodayHeader({
    required this.name,
    required this.done,
    required this.total,
  });

  final String? name;
  final int done;
  final int total;

  String get _greeting {
    final hour = DateTime.now().hour;
    final part = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    final first = (name ?? '').trim().split(RegExp(r'\s+')).first;
    if (first.isEmpty || name == AppUser.unknownName) return part;
    return '$part, $first';
  }

  String get _line {
    if (done >= total) return 'Every habit done. Your streaks are safe today.';
    if (done == 0) return "Let's get the first one done.";
    final left = total - done;
    return left == 1 ? 'Just 1 more to go.' : '$left more to go.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = StreakUpBrand.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 600;

    return GradientHeader(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(AppRadius.xl),
      ),
      padding: EdgeInsets.zero,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: _Column(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    _greeting,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: brand.onPanel,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  longDate(DateTime.now()),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: brand.onPanelMuted,
                  ),
                ),
                if (total > 0) ...[
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: ProgressRing(
                      done: done,
                      total: total,
                      size: wide ? 150 : 132,
                      strokeWidth: 12,
                      onPanel: true,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: Text(
                      _line,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: brand.onPanel,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Empty and rest-day message under the header, in a card.
class _TodayMessage extends StatelessWidget {
  const _TodayMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        0,
      ),
      child: _Column(
        child: AppCard(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 36, color: colors.onPrimaryContainer),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  label: actionLabel!,
                  icon: Icons.add_rounded,
                  onPressed: onAction,
                ),
              ],
            ],
          ),
        ),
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
    final theme = Theme.of(context);
    final allDone = checkIns.doneTodayCount >= due.length;
    // Order stays fixed (oldest habit first) so a card never jumps away
    // while its check animation plays.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        0,
      ),
      child: _Column(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Stream error (e.g. permission): explain, keep the list.
            if (checkIns.errorMessage != null) ...[
              DismissibleError(
                message: checkIns.errorMessage!,
                onClose: checkIns.clearError,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            _Celebration(visible: allDone),
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.xs,
                bottom: AppSpacing.md,
              ),
              child: Semantics(
                header: true,
                child: Text('Due today', style: theme.textTheme.titleLarge),
              ),
            ),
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
  Future<bool> _run(
    BuildContext context,
    Future<bool> Function() action,
  ) async {
    final ok = await action();
    if (!ok && context.mounted && checkIns.errorMessage != null) {
      showAppSnack(context, checkIns.errorMessage ?? msgUnknown);
      checkIns.clearError();
    }
    return ok;
  }
}

/// Green "all done" card that grows in above the list when the last habit
/// of the day is checked (and folds away again on undo).
class _Celebration extends StatelessWidget {
  const _Celebration({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final card = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.secondary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.celebration_rounded,
                  color: colors.onSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Perfect day!',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                    Text(
                      'All habits done. See you tomorrow.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return AnimatedSize(
      duration: reduceMotion ? Duration.zero : AppMotion.medium,
      curve: AppMotion.curve,
      alignment: Alignment.topCenter,
      child: visible ? card : const SizedBox(width: double.infinity),
    );
  }
}
