import 'package:material_ui/material_ui.dart';

/// TEMPORARY placeholder for the Habits tab.
// TODO(teammate): replace with the habit list, create/edit/archive/delete
// and habit detail with the heat-map calendar (HabitProvider, CheckInProvider).
class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Habits')),
      body: const Center(child: Text('Habits — coming soon')),
    );
  }
}
