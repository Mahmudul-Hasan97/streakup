import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import '../providers/friend_provider.dart';
import '../theme/app_theme.dart';

/// Bottom navigation for the 4 main tabs: Today, Habits, Friends, Profile.
/// Look comes from navigationBarTheme in app_theme.dart; this adds a
/// hairline and a soft upward shadow so the bar lifts off the content.
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Incoming friend requests show as a badge on the Friends tab.
    final requests = context.select<FriendProvider, int>(
      (f) => f.incomingRequests.length,
    );
    final requestLabel = requests > 9 ? '9+' : '$requests';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTheme.cardColor(colors),
        border: Border(top: BorderSide(color: colors.outlineVariant)),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.06),
            offset: const Offset(0, -4),
            blurRadius: 16,
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onDestinationSelected,
        animationDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppMotion.slow,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Today',
          ),
          const NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Habits',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: requests > 0,
              label: Text(requestLabel),
              child: const Icon(Icons.group_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: requests > 0,
              label: Text(requestLabel),
              child: const Icon(Icons.group),
            ),
            label: 'Friends',
            tooltip: requests > 0
                ? 'Friends, $requests new ${requests == 1 ? 'request' : 'requests'}'
                : null,
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
