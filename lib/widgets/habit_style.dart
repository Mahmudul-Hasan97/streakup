import 'package:material_ui/material_ui.dart';

import '../models/habit.dart';
import '../utils/habit_format.dart';

// The fixed set of icons and colours a habit can use.
// Firestore stores the icon KEY (e.g. "water") and the colour as "#RRGGBB".
// Unknown values (old data, typo) fall back to a default, never crash.

/// Icon key -> Material icon. The keys are what we save in `habit.icon`.
const Map<String, IconData> habitIcons = {
  'check': Icons.check_circle_outline,
  'water': Icons.water_drop_outlined,
  'run': Icons.directions_run,
  'walk': Icons.directions_walk,
  'gym': Icons.fitness_center,
  'meditate': Icons.self_improvement,
  'read': Icons.menu_book_outlined,
  'study': Icons.school_outlined,
  'write': Icons.edit_note,
  'code': Icons.code,
  'sleep': Icons.bedtime_outlined,
  'food': Icons.restaurant,
  'music': Icons.music_note_outlined,
  'art': Icons.brush_outlined,
  'money': Icons.savings_outlined,
  'plant': Icons.eco_outlined,
};

const String defaultHabitIcon = 'check';

/// Fixed palette. Every colour is dark enough for a white icon on top and
/// still visible on the dark theme background.
const List<String> habitPalette = [
  '#3730C8', // ink blue
  '#1565C0', // blue
  '#0E7C86', // teal
  '#2E7D32', // green
  '#8D6E00', // ochre
  '#B8420C', // ember
  '#C2185B', // pink
  '#7B1FA2', // purple
];

const String defaultHabitColor = '#3730C8';

IconData habitIconData(String key) =>
    habitIcons[key] ?? habitIcons[defaultHabitIcon]!;

Color habitColor(String hex) =>
    Color(parseHexColor(hex) ?? parseHexColor(defaultHabitColor)!);

/// Rounded square with the habit's icon on its colour.
class HabitIconBadge extends StatelessWidget {
  const HabitIconBadge({super.key, required this.habit, this.size = 44});

  final Habit habit;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: habitColor(habit.colorHex),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        habitIconData(habit.icon),
        color: Colors.white,
        size: size * 0.55,
      ),
    );
  }
}

/// Colour for the habit's icon on a tinted background. The palette is dark,
/// so on the dark theme the icon is lifted towards white to stay readable.
Color habitAccentOn(Color habit, Brightness brightness) =>
    brightness == Brightness.dark
    ? Color.lerp(habit, Colors.white, 0.55)!
    : habit;

/// Soft wash of the habit's colour, for icon circles and selected states.
Color habitTint(Color habit, Brightness brightness) =>
    habit.withValues(alpha: brightness == Brightness.dark ? 0.30 : 0.13);

/// Circle tinted with the habit's colour, holding its icon in that colour.
/// Used on Today cards, the Habits list and the form preview.
class HabitIconCircle extends StatelessWidget {
  const HabitIconCircle({super.key, required this.habit, this.size = 48});

  final Habit habit;
  final double size;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final color = habitColor(habit.colorHex);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: habitTint(color, brightness),
        shape: BoxShape.circle,
      ),
      child: Icon(
        habitIconData(habit.icon),
        color: habitAccentOn(color, brightness),
        size: size * 0.5,
      ),
    );
  }
}
