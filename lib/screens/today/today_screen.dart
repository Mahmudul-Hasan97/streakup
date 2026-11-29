import 'package:material_ui/material_ui.dart';

/// TEMPORARY placeholder for the Today tab.
// TODO(teammate): replace with habits due today (HabitProvider) as tappable
// cards with streaks, plus the "3 of 5 done" progress ring (CheckInProvider).
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Today')),
      body: const Center(child: Text('Today — coming soon')),
    );
  }
}
