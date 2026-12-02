import 'package:material_ui/material_ui.dart';

import '../widgets/app_navigation_bar.dart';
import 'friends/friends_screen.dart';
import 'habits/habits_screen.dart';
import 'profile/profile_screen.dart';
import 'today/today_screen.dart';

/// Main screen after login: bottom navigation with 4 tabs.
/// IndexedStack keeps every tab alive, so switching tabs keeps their state
/// (scroll position, open streams, typed text).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  // Order must match the destinations in AppNavigationBar.
  static const List<Widget> _tabs = [
    TodayScreen(),
    HabitsScreen(),
    FriendsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _tabs),
      bottomNavigationBar: AppNavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
      ),
    );
  }
}
