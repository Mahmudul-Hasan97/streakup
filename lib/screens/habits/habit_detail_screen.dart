import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/check_in_provider.dart';
import '../../providers/habit_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/habit_format.dart';
import '../../widgets/app_card.dart';
import '../../widgets/habit_style.dart';
import '../../widgets/heat_map_calendar.dart';
import '../../widgets/stat_tile.dart';
import '../../widgets/state_views.dart';
import 'habit_actions.dart';

/// One habit: current streak, best streak, completion rate and the
/// heat-map calendar for the last 3 months.
///
/// Takes the habit ID (not the object) and reads the habit live from
/// HabitProvider, so edits show at once and a habit deleted on another
/// device shows a message instead of crashing.
class HabitDetailScreen extends StatefulWidget {
  const HabitDetailScreen({super.key, required this.habitId});

  final String habitId;

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  // Saved in initState: context must not be used in dispose().
  late final CheckInProvider _checkIns;

  @override
  void initState() {
    super.initState();
    _checkIns = context.read<CheckInProvider>();
    _checkIns.watchHabit(widget.habitId); // starts the live log stream
  }

  @override
  void dispose() {
    _checkIns.stopWatching(); // cancels the log stream
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (closeIfSignedOut(context)) return const SizedBox.shrink();

    final habits = context.watch<HabitProvider>();
    final habit = habits.habitById(widget.habitId);

    if (habit == null) {
      return Scaffold(
        appBar: AppBar(),
        body: habits.isLoading
            ? const LoadingView()
            : EmptyState(
                icon: Icons.search_off,
                title: 'Habit not found',
                message:
                    'This habit no longer exists. '
                    'It may have been deleted on another device.',
                actionLabel: 'Back to habits',
                onAction: () => Navigator.of(context).pop(),
              ),
      );
    }

    final saving = habits.isSaving(habit.id);
    final checkInsOffline = context.select<CheckInProvider, bool>(
      (c) => c.isOffline,
    );
    final color = habitColor(habit.colorHex);
    return Scaffold(
      // The app bar shares the hero's colour so they read as one block.
      appBar: AppBar(
        backgroundColor: color,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Edit',
            onPressed: saving
                ? null
                : () => openHabitForm(context, habit: habit),
            icon: const Icon(Icons.edit_outlined),
          ),
          PopupMenuButton<String>(
            enabled: !saving,
            tooltip: 'More',
            iconColor: Colors.white,
            onSelected: (value) async {
              if (value == 'archive') {
                await toggleArchive(context, habit);
              } else if (value == 'delete') {
                final deleted = await confirmAndDelete(context, habit);
                if (deleted && context.mounted) Navigator.of(context).pop();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'archive',
                child: ListTile(
                  leading: Icon(
                    habit.archived
                        ? Icons.unarchive_outlined
                        : Icons.archive_outlined,
                  ),
                  title: Text(habit.archived ? 'Unarchive' : 'Archive'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outline),
                  title: Text('Delete'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          OfflineBanner(visible: habits.isOffline || checkInsOffline),
          if (saving) const LinearProgressIndicator(minHeight: 2),
          Expanded(child: _Body(habit: habit)),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final checkIns = context.watch<CheckInProvider>();
    final stats = checkIns.statsFor(habit);
    final loading = checkIns.isHistoryLoading;

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      children: [
        _Hero(habit: habit),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.lg,
            0,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: StatTile(
                            label: 'Streak',
                            value: '${stats.currentStreak}',
                            unit: _days(stats.currentStreak),
                            icon: Icons.local_fire_department_rounded,
                            streak: true,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: StatTile(
                            label: 'Best',
                            value: '${stats.bestStreak}',
                            unit: _days(stats.bestStreak),
                            icon: Icons.emoji_events_outlined,
                            streak: true,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: StatTile(
                            label: 'Completion',
                            // Rate needs the logs, so wait for them.
                            value: loading
                                ? '…'
                                : percentLabel(stats.completionRate),
                            unit: 'of days',
                            icon: Icons.donut_large_rounded,
                            compact: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.xs,
                      bottom: AppSpacing.sm,
                    ),
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Last 3 months',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ),
                  AppCard(child: _heatMap(context, checkIns, loading)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  static String _days(int n) => n == 1 ? 'day' : 'days';

  Widget _heatMap(
    BuildContext context,
    CheckInProvider checkIns,
    bool loading,
  ) {
    if (loading) {
      return const SizedBox(height: 180, child: LoadingView());
    }
    // A stream error with nothing loaded: say so instead of an empty grid.
    if (checkIns.errorMessage != null && checkIns.history.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Text(checkIns.errorMessage!),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HeatMapCalendar(
          habit: habit,
          logs: checkIns.history,
          start: checkIns.historyStart,
          today: DateTime.now(),
        ),
        const SizedBox(height: AppSpacing.lg),
        const Divider(),
        const SizedBox(height: AppSpacing.md),
        HeatMapLegend(habit: habit),
      ],
    );
  }
}

/// Hero header in the habit's own colour: big icon, name and schedule.
class _Hero extends StatelessWidget {
  const _Hero({required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = habitColor(habit.colorHex);
    // The palette is dark enough for white text (see habit_style.dart).
    const onHero = Colors.white;
    final onHeroMuted = Colors.white.withValues(alpha: 0.86);
    final details = [
      scheduleLabel(habit.scheduleDays),
      if (habit.dailyTarget > 1) '${habit.dailyTarget} times a day',
    ].join(' · ');

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, Color.lerp(color, Colors.black, 0.32)!],
        ),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppRadius.xl),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(habitIconData(habit.icon), color: onHero, size: 36),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        habit.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: onHero,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      details,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: onHeroMuted,
                      ),
                    ),
                    if (habit.archived) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text(
                          'Archived',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: onHero,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
