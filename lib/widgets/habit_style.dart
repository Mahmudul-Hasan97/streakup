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
