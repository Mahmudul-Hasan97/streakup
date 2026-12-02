import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/check_in_provider.dart';
import '../../providers/habit_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/habit_format.dart';
import '../../widgets/habit_style.dart';
import '../../widgets/heat_map_calendar.dart';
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
                message: 'This habit no longer exists. '
                    'It may have been deleted on another device.',
                actionLabel: 'Back to habits',
                onAction: () => Navigator.of(context).pop(),
              ),
      );
    }

    final saving = habits.isSaving(habit.id);
    final checkInsOffline =
        context.select<CheckInProvider, bool>((c) => c.isOffline);
    return Scaffold(
      appBar: AppBar(
        title: Text(habit.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Edit',
            onPressed: saving ? null : () => openHabitForm(context, habit: habit),
            icon: const Icon(Icons.edit_outlined),
          ),
          PopupMenuButton<String>(
            enabled: !saving,
            tooltip: 'More',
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
                child: Text(habit.archived ? 'Unarchive' : 'Archive'),
              ),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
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
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(theme),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: 'Current streak',
                        value: daysLabel(stats.currentStreak),
                        icon: Icons.local_fire_department,
                        accent: theme.colorScheme.tertiary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _StatTile(
                        label: 'Best streak',
                        value: daysLabel(stats.bestStreak),
                        icon: Icons.emoji_events_outlined,
                        accent: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _StatTile(
                        label: 'Completion',
                        // Rate needs the logs, so wait for them.
                        value: loading
                            ? '…'
                            : percentLabel(stats.completionRate),
                        icon: Icons.donut_large,
                        accent: habitColor(habit.colorHex),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Last 3 months',
                            style: theme.textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.md),
                        _heatMap(context, checkIns, loading),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _header(ThemeData theme) {
    final details = [
      scheduleLabel(habit.scheduleDays),
      if (habit.dailyTarget > 1) '${habit.dailyTarget} times a day',
      if (habit.archived) 'Archived',
    ].join(' · ');
    return Row(
      children: [
        HabitIconBadge(habit: habit, size: 56),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(habit.name, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 2),
              Text(details, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }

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
        const SizedBox(height: AppSpacing.md),
        HeatMapLegend(habit: habit),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.lg,
        ),
        child: Column(
          children: [
            Icon(icon, color: accent),
            const SizedBox(height: AppSpacing.sm),
            FittedBox(
              child: Text(value, style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
