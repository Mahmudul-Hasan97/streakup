import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/habit_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/auth_errors.dart' show msgUnknown;
import '../../utils/habit_format.dart';
import '../../utils/validators.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/habit_style.dart';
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
    final saving =
        habit == null ? provider.isCreating : provider.isSaving(habit.id);
    final dayError =
        _triedSubmit ? validateScheduleDays(_scheduleDays) : null;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit habit' : 'New habit')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _preview(),
                      const SizedBox(height: AppSpacing.xl),
                      TextFormField(
                        controller: _name,
                        enabled: !saving,
                        maxLength: maxHabitNameLength,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          hintText: 'e.g. Drink water',
                        ),
                        validator: validateHabitName,
                        onChanged: (_) => setState(() {}), // live preview
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _sectionTitle(theme, 'Icon'),
                      _iconPicker(theme, saving),
                      const SizedBox(height: AppSpacing.xl),
                      _sectionTitle(theme, 'Colour'),
                      _colorPicker(theme, saving),
                      const SizedBox(height: AppSpacing.xl),
                      _sectionTitle(theme, 'Schedule'),
                      _schedulePicker(theme, saving, dayError),
                      const SizedBox(height: AppSpacing.xl),
                      _targetField(theme, saving),
                      const SizedBox(height: AppSpacing.xxl),
                      FilledButton.icon(
                        onPressed: saving ? null : _save,
                        icon: saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.check),
                        label: Text(
                          saving
                              ? 'Saving…'
                              : (_isEdit ? 'Save changes' : 'Create habit'),
                        ),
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

  /// Live preview of the badge and name.
  Widget _preview() {
    final name = _name.text.trim();
    final preview = Habit(
      id: '',
      name: name,
      icon: _icon,
      colorHex: _color,
      scheduleDays: _scheduleDays,
    );
    return Column(
      children: [
        HabitIconBadge(habit: preview, size: 64),
        const SizedBox(height: AppSpacing.sm),
        Text(
          name.isEmpty ? 'New habit' : name,
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _sectionTitle(ThemeData theme, String text) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Text(text, style: theme.textTheme.titleSmall),
      );

  Widget _iconPicker(ThemeData theme, bool saving) {
    final colors = theme.colorScheme;
    final selectedColor = habitColor(_color);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final entry in habitIcons.entries)
          Semantics(
            selected: entry.key == _icon,
            label: '${entry.key} icon',
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: saving ? null : () => setState(() => _icon = entry.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: entry.key == _icon
                      ? selectedColor
                      : colors.surfaceContainerHigh,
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
  }

  Widget _colorPicker(ThemeData theme, bool saving) {
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      children: [
        for (final hex in habitPalette)
          Semantics(
            selected: hex == _color,
            label: 'Colour $hex',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: saving ? null : () => setState(() => _color = hex),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: habitColor(hex),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: hex == _color
                        ? theme.colorScheme.onSurface
                        : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: hex == _color
                    ? const Icon(Icons.check, color: Colors.white, size: 20)
                    : null,
              ),
            ),
          ),
      ],
    );
  }

  Widget _schedulePicker(ThemeData theme, bool saving, String? error) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Every day')),
            ButtonSegment(value: false, label: Text('Chosen days')),
          ],
          selected: {_everyDay},
          onSelectionChanged: saving
              ? null
              : (s) => setState(() => _everyDay = s.first),
        ),
        if (!_everyDay) ...[
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  label: Text(weekdayShort[d - 1]),
                  selected: _days.contains(d),
                  onSelected: saving
                      ? null
                      : (on) => setState(() {
                            on ? _days.add(d) : _days.remove(d);
                          }),
                ),
            ],
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            error,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.error),
          ),
        ],
      ],
    );
  }

  Widget _targetField(ThemeData theme, bool saving) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Daily target'),
          subtitle: const Text('Count up to a number, e.g. 8 glasses'),
          value: _hasTarget,
          onChanged: saving ? null : (v) => setState(() => _hasTarget = v),
        ),
        if (_hasTarget)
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
            validator: (v) {
              if (!_hasTarget) return null;
              final text = (v ?? '').trim();
              if (text.isEmpty) return 'Please enter a daily target.';
              return validateDailyTarget(int.tryParse(text));
            },
          ),
      ],
    );
  }
}
