import 'package:material_ui/material_ui.dart';

/// TEMPORARY placeholder for the Friends tab.
// TODO(teammate): replace with search by username, friend requests,
// friends list, weekly leaderboard and cheers (FriendProvider).
class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Friends')),
      body: const Center(child: Text('Friends — coming soon')),
    );
  }
}
