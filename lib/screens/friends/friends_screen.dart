import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/friendship.dart';
import '../../providers/friend_provider.dart';
import '../../utils/leaderboard_utils.dart';
import '../../utils/validators.dart';
import '../../widgets/cheer_bottom_sheet.dart';
import '../../widgets/state_views.dart';

/// Friends tab: find people, answer requests, weekly leaderboard,
/// friends list and cheers. All data comes from FriendProvider.
class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _showMessage(ActionResult result) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(result.message),
        backgroundColor:
            result.success ? null : Theme.of(context).colorScheme.error,
      ));
  }

  Future<void> _sendRequest() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final result = await context
        .read<FriendProvider>()
        .sendRequest(_searchController.text.replaceFirst('@', ''));
    if (result.success) _searchController.clear();
    _showMessage(result);
  }

  Future<void> _cheer(String friendUid) async {
    final provider = context.read<FriendProvider>();
    final emoji = await showCheerBottomSheet(
      context,
      friendName: provider.nameOf(friendUid),
    );
    if (emoji == null) return;
    _showMessage(await provider.sendCheer(friendUid, emoji));
  }

  Future<void> _confirmUnfriend(String friendUid) async {
    final provider = context.read<FriendProvider>();
    final name = provider.nameOf(friendUid);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove $name?'),
        content: const Text(
            'You will no longer see each other\'s scores. You can send a new request later.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    _showMessage(await provider.unfriend(friendUid));
  }

  @override
  Widget build(BuildContext context) {
    final friends = context.watch<FriendProvider>();

    final Widget body;
    if (friends.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (friends.loadError != null) {
      body = _ErrorState(message: friends.loadError!);
    } else {
      body = _buildContent(friends);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Friends')),
      body: body,
    );
  }

  Widget _buildContent(FriendProvider friends) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (friends.lateError != null) ...[
                  DismissibleError(
                    message: friends.lateError!,
                    onClose: friends.clearLateError,
                  ),
                  const SizedBox(height: 16),
                ],
                _buildSearchCard(friends),
                const SizedBox(height: 16),
                _CheerSummary(friends: friends),
                if (friends.incomingRequests.isNotEmpty) ...[
                  _SectionTitle('Friend requests'),
                  for (final request in friends.incomingRequests)
                    _IncomingRequestTile(request: request),
                ],
                _SectionTitle('Weekly leaderboard'),
                _buildLeaderboard(friends),
                _SectionTitle('My friends'),
                _buildFriendsList(friends),
                if (friends.outgoingRequests.isNotEmpty) ...[
                  _SectionTitle('Requests you sent'),
                  for (final request in friends.outgoingRequests)
                    _OutgoingRequestTile(request: request),
                ],
                if (friends.canLoadMoreFriendships)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: OutlinedButton(
                      onPressed: friends.loadMoreFriendships,
                      child: const Text('Load more friends & requests'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchCard(FriendProvider friends) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Add a friend',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextFormField(
                controller: _searchController,
                focusNode: _searchFocus,
                enabled: !friends.isSending,
                autocorrect: false,
                textInputAction: TextInputAction.send,
                maxLength: maxUsernameLength + 1, // allows the optional "@"
                decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixText: '@',
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
                validator: (value) =>
                    validateUsername((value ?? '').replaceFirst('@', '')),
                onFieldSubmitted: (_) => _sendRequest(),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: friends.isSending ? null : _sendRequest,
                icon: friends.isSending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.person_add_alt_1),
                label: Text(friends.isSending ? 'Sending...' : 'Send request'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeaderboard(FriendProvider friends) {
    if (!friends.hasFriends) {
      // Friendly empty state with a call to action.
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Text('🏆', style: TextStyle(fontSize: 40)),
              const SizedBox(height: 8),
              Text('No friends yet',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              const Text(
                'Habits are easier together. Add a friend by username to '
                'compete on the weekly leaderboard and cheer each other on.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                onPressed: () => _searchFocus.requestFocus(),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Find friends'),
              ),
            ],
          ),
        ),
      );
    }
    final entries = friends.leaderboard;
    return Card(
      child: Column(
        children: [for (final entry in entries) _LeaderboardTile(entry: entry)],
      ),
    );
  }

  Widget _buildFriendsList(FriendProvider friends) {
    final ids = friends.friendIds;
    if (ids.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('Your friends will appear here.'),
      );
    }
    return Card(
      child: Column(
        children: [
          for (final uid in ids)
            _FriendTile(
              uid: uid,
              onCheer: () => _cheer(uid),
              onUnfriend: () => _confirmUnfriend(uid),
            ),
        ],
      ),
    );
  }
}

// ---------- Small widgets ----------

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 12),
            Text('Could not load your friends',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// "You received N cheers" with the latest few emojis.
class _CheerSummary extends StatelessWidget {
  const _CheerSummary({required this.friends});
  final FriendProvider friends;

  @override
  Widget build(BuildContext context) {
    if (!friends.cheersLoaded || friends.cheers.isEmpty) {
      return const SizedBox.shrink();
    }
    final count = friends.cheers.length;
    final label = friends.cheerCountIsCapped ? '$count+' : '$count';
    final latest = friends.cheers.take(5).map((c) => c.emoji).join(' ');
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: ListTile(
        leading: const Text('🎉', style: TextStyle(fontSize: 28)),
        title: Text(
          count == 1 && !friends.cheerCountIsCapped
              ? 'You received 1 cheer'
              : 'You received $label cheers',
        ),
        subtitle: Text('Latest: $latest'),
        trailing: friends.canLoadMoreCheers
            ? TextButton(
                onPressed: friends.loadMoreCheers,
                child: const Text('Load more'),
              )
            : null,
      ),
    );
  }
}

class _IncomingRequestTile extends StatelessWidget {
  const _IncomingRequestTile({required this.request});
  final Friendship request;

  @override
  Widget build(BuildContext context) {
    final friends = context.watch<FriendProvider>();
    final uid = request.requestedBy;
    final busy = friends.isBusyWith(uid);

    Future<void> run(Future<ActionResult> Function() action) async {
      final result = await action();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.message)));
    }

    return Card(
      child: ListTile(
        leading: _Avatar(name: friends.nameOf(uid)),
        title: Text(friends.nameOf(uid)),
        subtitle: Text(friends.usernameOf(uid)),
        trailing: busy
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Decline',
                    icon: const Icon(Icons.close),
                    onPressed: () => run(() => friends.declineRequest(uid)),
                  ),
                  IconButton.filled(
                    tooltip: 'Accept',
                    icon: const Icon(Icons.check),
                    onPressed: () => run(() => friends.acceptRequest(uid)),
                  ),
                ],
              ),
      ),
    );
  }
}

class _OutgoingRequestTile extends StatelessWidget {
  const _OutgoingRequestTile({required this.request});
  final Friendship request;

  @override
  Widget build(BuildContext context) {
    final friends = context.watch<FriendProvider>();
    final me = request.requestedBy;
    final uid = request.otherUserId(me);
    final username = friends.usernameOf(uid);

    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.hourglass_top)),
        title: Text(username.isEmpty ? 'Request sent' : username),
        subtitle: const Text('Waiting for a reply'),
        trailing: friends.isBusyWith(uid)
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : TextButton(
                onPressed: () async {
                  final result = await friends.declineRequest(uid);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(content: Text(result.message)));
                },
                child: const Text('Cancel'),
              ),
      ),
    );
  }
}

class _LeaderboardTile extends StatelessWidget {
  const _LeaderboardTile({required this.entry});
  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final medal = switch (entry.rank) {
      1 => '🥇',
      2 => '🥈',
      3 => '🥉',
      _ => '${entry.rank}',
    };
    final name = entry.user.name.isEmpty ? 'Unknown user' : entry.user.name;
    return ListTile(
      selected: entry.isMe,
      selectedTileColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
      leading: SizedBox(
        width: 32,
        child: Center(
          child: Text(medal, style: const TextStyle(fontSize: 20)),
        ),
      ),
      title: Text(entry.isMe ? '$name (you)' : name),
      trailing: Text(
        '${entry.score} ${entry.score == 1 ? 'check-in' : 'check-ins'}',
        style: theme.textTheme.titleSmall,
      ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  const _FriendTile({
    required this.uid,
    required this.onCheer,
    required this.onUnfriend,
  });

  final String uid;
  final VoidCallback onCheer;
  final VoidCallback onUnfriend;

  @override
  Widget build(BuildContext context) {
    final friends = context.watch<FriendProvider>();
    final profile = friends.profileOf(uid);
    final busy = friends.isBusyWith(uid);
    final score = profile == null ? null : effectiveWeeklyScore(profile);

    return ListTile(
      leading: _Avatar(name: friends.nameOf(uid)),
      title: Text(friends.nameOf(uid)),
      subtitle: Text(
        score == null
            ? 'Profile not available'
            : '${friends.usernameOf(uid)} · $score this week',
      ),
      trailing: busy
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Send a cheer',
                  icon: const Icon(Icons.celebration_outlined),
                  onPressed: profile == null ? null : onCheer,
                ),
                IconButton(
                  tooltip: 'Remove friend',
                  icon: const Icon(Icons.person_remove_outlined),
                  onPressed: onUnfriend,
                ),
              ],
            ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return CircleAvatar(child: Text(letter));
  }
}
