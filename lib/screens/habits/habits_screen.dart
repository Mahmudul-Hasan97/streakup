import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/habit_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/habit_format.dart';
import '../../widgets/habit_style.dart';
import '../../widgets/state_views.dart';
import 'habit_actions.dart';

/// Habits tab: all active habits, an "Archived" section, and a button to
/// create a new habit. Tap a habit for its detail screen.
class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final habits = context.watch<HabitProvider>();
    final active = habits.activeHabits;
    final archived = habits.archivedHabits;
    final hasAny = active.isNotEmpty || archived.isNotEmpty;

    final Widget body;
    if (habits.isLoading && !hasAny) {
      body = const LoadingView(message: 'Loading your habits…');
    } else if (habits.errorMessage != null && !hasAny) {
      body = ErrorView(message: habits.errorMessage!, onRetry: habits.retry);
    } else if (!hasAny) {
      body = EmptyState(
        icon: Icons.add_task,
        title: 'No habits yet',
        message: 'Create your first habit and start a streak today.',
        actionLabel: 'Create a habit',
        onAction: () => openHabitForm(context),
      );
    } else {
      body = ListView(
        // Room at the bottom so the button never covers the last card.
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 96),
        children: [
          if (active.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Text(
                'All your habits are archived. Create a new one or restore '
                'one below.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          for (final habit in active) ...[
            _HabitTile(habit: habit, saving: habits.isSaving(habit.id)),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (archived.isNotEmpty) _ArchivedSection(habits: archived),
          if (habits.canLoadMore)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: OutlinedButton(
                onPressed: habits.loadMore,
                child: const Text('Load more'),
              ),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Habits')),
      floatingActionButton: hasAny
          ? FloatingActionButton.extended(
              onPressed: () => openHabitForm(context),
              icon: const Icon(Icons.add),
              label: const Text('New habit'),
            )
          : null,
      body: Column(
        children: [
          OfflineBanner(visible: habits.isOffline),
          if (habits.lateError != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: DismissibleError(
                message: habits.lateError!,
                onClose: habits.clearLateError,
              ),
            ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _ArchivedSection extends StatelessWidget {
  const _ArchivedSection({required this.habits});

  final List<Habit> habits;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    return Theme(
      // No divider lines around the expansion tile.
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        title: Text('Archived (${habits.length})'),
        subtitle: const Text('Hidden from Today. History is kept.'),
        children: [
          for (final habit in habits) ...[
            _HabitTile(habit: habit, saving: provider.isSaving(habit.id)),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

/// One habit row with a menu for edit / archive / delete.
class _HabitTile extends StatelessWidget {
  const _HabitTile({required this.habit, required this.saving});

  final Habit habit;
  final bool saving; // disable the menu while a write runs

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final details = [
      scheduleLabel(habit.scheduleDays),
      if (habit.dailyTarget > 1) '${habit.dailyTarget}× a day',
    ].join(' · ');

    return Opacity(
      opacity: habit.archived ? 0.7 : 1,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.xs, AppSpacing.xs, AppSpacing.xs),
          leading: HabitIconBadge(habit: habit),
          title: Text(habit.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(details),
          onTap: () => openHabitDetail(context, habit),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (habit.currentStreak > 0 && !habit.archived)
                Text(
                  '🔥 ${habit.currentStreak}',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: theme.colorScheme.tertiary),
                ),
              saving
                  ? const Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : PopupMenuButton<String>(
                      tooltip: 'Options',
                      onSelected: (value) {
                        switch (value) {
                          case 'edit':
                            openHabitForm(context, habit: habit);
                          case 'archive':
                            toggleArchive(context, habit);
                          case 'delete':
                            confirmAndDelete(context, habit);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(
                          value: 'archive',
                          child:
                              Text(habit.archived ? 'Unarchive' : 'Archive'),
                        ),
                        const PopupMenuItem(
                            value: 'delete', child: Text('Delete')),
                      ],
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
