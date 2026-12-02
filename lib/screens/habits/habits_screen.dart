import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/habit_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/habit_style.dart';
import '../../widgets/state_views.dart';
import '../../widgets/streak_chip.dart';
import '../../widgets/weekday_dots.dart';
import 'habit_actions.dart';

/// Habits tab: all active habits, an "Archived" section, and a button to
/// create a new habit. Tap a habit for its detail screen.
class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          112,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (active.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xl,
                      ),
                      child: Text(
                        'All your habits are archived. Create a new one or '
                        'restore one below.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  for (final habit in active) ...[
                    _HabitTile(habit: habit, saving: habits.isSaving(habit.id)),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (archived.isNotEmpty) _ArchivedSection(habits: archived),
                  if (habits.canLoadMore)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: OutlinedButton(
                        onPressed: habits.loadMore,
                        child: const Text('Load more'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      floatingActionButton: hasAny
          ? FloatingActionButton.extended(
              onPressed: () => openHabitForm(context),
              extendedPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
              ),
              icon: const Icon(Icons.add_rounded, size: 28),
              label: const Text('New habit'),
            )
          : null,
      body: Column(
        children: [
          // Same blue scoreboard panel as the Today, Friends and Profile tabs.
          _HabitsHeader(activeCount: active.length),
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

/// Blue gradient header: full width, title + one muted line, content
/// centred to the same 560 px column as the other tabs.
class _HabitsHeader extends StatelessWidget {
  const _HabitsHeader({required this.activeCount});

  final int activeCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = StreakUpBrand.of(context);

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
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      activeCount == 0 ? 'Habits' : 'Habits · $activeCount',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: brand.onPanel,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tap a habit to see its streak and history',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: brand.onPanelMuted,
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

/// Collapsible "Archived" group. Closed by default so it stays out of the
/// way; the habits inside are muted.
class _ArchivedSection extends StatefulWidget {
  const _ArchivedSection({required this.habits});

  final List<Habit> habits;

  @override
  State<_ArchivedSection> createState() => _ArchivedSectionState();
}

class _ArchivedSectionState extends State<_ArchivedSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final provider = context.watch<HabitProvider>();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : AppMotion.medium;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: () => setState(() => _open = !_open),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Archived (${widget.habits.length})',
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            'Hidden from Today. History is kept.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: duration,
                      curve: AppMotion.curve,
                      child: Icon(
                        Icons.expand_more_rounded,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: duration,
            curve: AppMotion.curve,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final habit in widget.habits) ...[
                          _HabitTile(
                            habit: habit,
                            saving: provider.isSaving(habit.id),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// One habit: icon, name, weekday dots, target, streak and a menu for
/// edit / archive / delete. Tap for the detail screen.
class _HabitTile extends StatelessWidget {
  const _HabitTile({required this.habit, required this.saving});

  final Habit habit;
  final bool saving; // disable the menu while a write runs

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = habitColor(habit.colorHex);

    final tile = AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
      ),
      onTap: () => openHabitDetail(context, habit),
      child: Row(
        children: [
          HabitIconCircle(habit: habit),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  habit.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    WeekdayDots(days: habit.scheduleDays, color: color),
                    if (habit.dailyTarget > 1)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.flag_outlined,
                            size: 14,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${habit.dailyTarget}× a day',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (!habit.archived && habit.currentStreak > 0) ...[
            const SizedBox(width: AppSpacing.sm),
            StreakChip(streak: habit.currentStreak, compact: true),
          ],
          saving
              ? const Padding(
                  padding: EdgeInsets.all(AppSpacing.md + 2),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : _menu(context),
        ],
      ),
    );

    // Archived habits are muted so the active list stays in front.
    return habit.archived ? Opacity(opacity: 0.72, child: tile) : tile;
  }

  Widget _menu(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Options',
      icon: const Icon(Icons.more_vert_rounded),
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
        const PopupMenuItem(
          value: 'edit',
          child: ListTile(
            leading: Icon(Icons.edit_outlined),
            title: Text('Edit'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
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
    );
  }
}
