import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/habit_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/auth_errors.dart' show msgUnknown;
import '../../utils/habit_format.dart';
import '../../utils/validators.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/habit_style.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/streak_chip.dart';
import '../../widgets/weekday_dots.dart';
import 'habit_actions.dart';

/// Create a habit ([habit] null) or edit one.
/// Fields: name, icon (fixed set), colour (fixed palette), schedule
/// (every day or chosen weekdays) and an optional daily target 1-100.
class HabitFormScreen extends StatefulWidget {
  const HabitFormScreen({super.key, this.habit});

  final Habit? habit;

  @override
  State<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends State<HabitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _target;

  late String _icon;
  late String _color;
  late bool _everyDay;
  late Set<int> _days; // used when _everyDay is false
  late bool _hasTarget;
  bool _triedSubmit = false; // show the "pick a day" error only after Save

  bool get _isEdit => widget.habit != null;

  @override
  void initState() {
    super.initState();
    final h = widget.habit;
    _name = TextEditingController(text: h?.name ?? '');
    _target = TextEditingController(
      text: h != null && h.dailyTarget > 1 ? '${h.dailyTarget}' : '8',
    );
    _icon = h != null && habitIcons.containsKey(h.icon)
        ? h.icon
        : defaultHabitIcon;
    _color = h != null && habitPalette.contains(h.colorHex.toUpperCase())
        ? h.colorHex.toUpperCase()
        : defaultHabitColor;
    _everyDay = h == null || h.scheduleDays.toSet().length == 7;
    _days = h == null || _everyDay ? {1, 2, 3, 4, 5} : h.scheduleDays.toSet();
    _hasTarget = h != null && h.dailyTarget > 1;
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  List<int> get _scheduleDays =>
      _everyDay ? Habit.everyDay : (_days.toList()..sort());

  Future<void> _save() async {
    setState(() => _triedSubmit = true);
    final formOk = _formKey.currentState?.validate() ?? false;
    if (!formOk || validateScheduleDays(_scheduleDays) != null) return;

    final provider = context.read<HabitProvider>();
    final target = _hasTarget ? int.parse(_target.text.trim()) : 1;
    final habit = widget.habit;

    final ok = habit == null
        ? await provider.createHabit(
            name: _name.text,
            icon: _icon,
            colorHex: _color,
            scheduleDays: _scheduleDays,
            dailyTarget: target,
          )
        : await provider.updateHabit(
            habit.id,
            name: _name.text,
            icon: _icon,
            colorHex: _color,
            scheduleDays: _scheduleDays,
            dailyTarget: target,
          );
    if (!mounted) return;
    if (ok) {
      showAppSnack(context, _isEdit ? 'Habit updated' : 'Habit created');
      Navigator.of(context).pop();
    } else {
      showAppSnack(context, provider.errorMessage ?? msgUnknown);
      provider.clearError();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (closeIfSignedOut(context)) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final provider = context.watch<HabitProvider>();
    final habit = widget.habit;
    final saving = habit == null
        ? provider.isCreating
        : provider.isSaving(habit.id);
    final dayError = _triedSubmit ? validateScheduleDays(_scheduleDays) : null;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit habit' : 'New habit')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _preview(theme),
                      _group(
                        theme,
                        'Name',
                        TextFormField(
                          controller: _name,
                          enabled: !saving,
                          maxLength: maxHabitNameLength,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            hintText: 'e.g. Drink water',
                          ),
                          validator: validateHabitName,
                          onChanged: (_) => setState(() {}), // live preview
                        ),
                      ),
                      _group(
                        theme,
                        'Look',
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _label(theme, 'Icon'),
                            _iconPicker(theme, saving),
                            const SizedBox(height: AppSpacing.xl),
                            _label(theme, 'Colour'),
                            _colorPicker(theme, saving),
                          ],
                        ),
                      ),
                      _group(
                        theme,
                        'Schedule',
                        _schedulePicker(theme, saving, dayError),
                      ),
                      _group(
                        theme,
                        'Daily target',
                        _targetField(theme, saving),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      PrimaryButton(
                        label: _isEdit ? 'Save changes' : 'Create habit',
                        icon: Icons.check_rounded,
                        busy: saving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Live preview: the habit as it will look on the Today tab.
  Widget _preview(ThemeData theme) {
    final name = _name.text.trim();
    final target = _hasTarget ? int.tryParse(_target.text.trim()) : null;
    final preview = Habit(
      id: '',
      name: name,
      icon: _icon,
      colorHex: _color,
      scheduleDays: _scheduleDays,
      currentStreak: widget.habit?.currentStreak ?? 0,
    );
    final color = habitColor(_color);

    return Semantics(
      label: 'Preview',
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            HabitIconCircle(habit: preview, size: 56),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.isEmpty ? 'New habit' : name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: name.isEmpty
                          ? theme.colorScheme.onSurfaceVariant
                          : null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      WeekdayDots(days: _scheduleDays, color: color),
                      if (target != null && target > 1)
                        Text(
                          '$target× a day',
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            StreakChip(streak: preview.currentStreak, compact: true),
          ],
        ),
      ),
    );
  }

  /// A titled group of fields in its own card.
  Widget _group(ThemeData theme, String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.xs,
              bottom: AppSpacing.sm,
            ),
            child: Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleMedium),
            ),
          ),
          AppCard(child: child),
        ],
      ),
    );
  }

  Widget _label(ThemeData theme, String text) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Text(
      text,
      style: theme.textTheme.titleSmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _iconPicker(ThemeData theme, bool saving) {
    final colors = theme.colorScheme;
    final selectedColor = habitColor(_color);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    // Equal-width grid: as many 48px+ cells as fit the card.
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.sm;
        final perRow = ((constraints.maxWidth + gap) / (48 + gap))
            .floor()
            .clamp(4, 8);
        final cell = (constraints.maxWidth - gap * (perRow - 1)) / perRow;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final entry in habitIcons.entries)
              Semantics(
                selected: entry.key == _icon,
                button: true,
                label: '${entry.key} icon',
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: saving
                      ? null
                      : () => setState(() => _icon = entry.key),
                  child: AnimatedContainer(
                    duration: reduceMotion ? Duration.zero : AppMotion.fast,
                    width: cell,
                    height: 48,
                    decoration: BoxDecoration(
                      color: entry.key == _icon
                          ? selectedColor
                          : colors.surfaceContainer,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(
                      entry.value,
                      color: entry.key == _icon
                          ? Colors.white
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _colorPicker(ThemeData theme, bool saving) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final hex in habitPalette)
          Semantics(
            selected: hex == _color,
            button: true,
            label: 'Colour $hex',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: saving ? null : () => setState(() => _color = hex),
              // Selected: a ring in the same colour around a gap.
              child: AnimatedContainer(
                duration: reduceMotion ? Duration.zero : AppMotion.fast,
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: hex == _color
                        ? habitAccentOn(habitColor(hex), theme.brightness)
                        : Colors.transparent,
                    width: 2.5,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: habitColor(hex),
                    shape: BoxShape.circle,
                  ),
                  child: hex == _color
                      ? const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 20,
                        )
                      : null,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _schedulePicker(ThemeData theme, bool saving, String? error) {
    final colors = theme.colorScheme;
    final color = habitColor(_color);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Every day')),
            ButtonSegment(value: false, label: Text('Chosen days')),
          ],
          selected: {_everyDay},
          showSelectedIcon: false,
          onSelectionChanged: saving
              ? null
              : (s) => setState(() => _everyDay = s.first),
        ),
        AnimatedSize(
          duration: reduceMotion ? Duration.zero : AppMotion.medium,
          curve: AppMotion.curve,
          alignment: Alignment.topCenter,
          child: _everyDay
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  // Seven equal toggles, Monday first.
                  child: Row(
                    children: [
                      for (var d = 1; d <= 7; d++) ...[
                        if (d > 1) const SizedBox(width: AppSpacing.xs),
                        Expanded(child: _dayToggle(theme, d, color, saving)),
                      ],
                    ],
                  ),
                ),
        ),
        if (error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            error,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
          ),
        ],
      ],
    );
  }

  Widget _dayToggle(ThemeData theme, int day, Color color, bool saving) {
    final colors = theme.colorScheme;
    final on = _days.contains(day);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: weekdayLong[day - 1],
      selected: on,
      button: true,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: saving
            ? null
            : () => setState(() => on ? _days.remove(day) : _days.add(day)),
        child: AnimatedContainer(
          duration: reduceMotion ? Duration.zero : AppMotion.fast,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? color : null,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: on ? color : colors.outlineVariant),
          ),
          child: Text(
            weekdayShort[day - 1].substring(0, 2),
            style: theme.textTheme.labelLarge?.copyWith(
              color: on ? Colors.white : colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _targetField(ThemeData theme, bool saving) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Count up to a number'),
          subtitle: const Text('For habits like 8 glasses of water'),
          value: _hasTarget,
          onChanged: saving ? null : (v) => setState(() => _hasTarget = v),
        ),
        if (_hasTarget) ...[
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _target,
            enabled: !saving,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 3,
            decoration: const InputDecoration(
              labelText: 'Times per day',
              helperText: 'Between $minDailyTarget and $maxDailyTarget',
            ),
            onChanged: (_) => setState(() {}), // live preview
            validator: (v) {
              if (!_hasTarget) return null;
              final text = (v ?? '').trim();
              if (text.isEmpty) return 'Please enter a daily target.';
              return validateDailyTarget(int.tryParse(text));
            },
          ),
        ],
      ],
    );
  }
}
