import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/friendship.dart';
import '../../providers/friend_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/leaderboard_utils.dart';
import '../../utils/validators.dart';
import '../../widgets/app_card.dart';
import '../../widgets/cheer_bottom_sheet.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/initials_avatar.dart';
import '../../widgets/section_header.dart';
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

  // Result of the last username search (null = nothing searched yet).
  UserLookup? _lookup;

  Future<void> _search() async {
    final provider = context.read<FriendProvider>();
    if (provider.isSearching || provider.isSending) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _lookup = null);
    final found = await provider.lookupUsername(_searchController.text);
    if (!mounted) return;
    setState(() => _lookup = found);
  }

  Future<void> _sendRequest() async {
    final target = _lookup;
    if (target == null || !target.canSend) return;
    final result = await context.read<FriendProvider>().sendRequest(
      target.username,
    );
    if (!mounted) return;
    if (result.success) {
      _searchController.clear();
      setState(() => _lookup = null);
    }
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
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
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
      body = Column(
        children: [
          _FriendsHeader(friends: friends, showPodium: false),
          const Expanded(child: LoadingView(message: 'Loading friends…')),
        ],
      );
    } else if (friends.loadError != null) {
      body = Column(
        children: [
          _FriendsHeader(friends: friends, showPodium: false),
          Expanded(child: ErrorView(message: friends.loadError!)),
        ],
      );
    } else {
      body = _buildContent(friends);
    }

    return Scaffold(
      body: Column(
        children: [
          OfflineBanner(visible: friends.isOffline),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _buildContent(FriendProvider friends) {
    final rest = friends.leaderboard.skip(3).toList();
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      children: [
        _FriendsHeader(friends: friends, showPodium: friends.hasFriends),
        _Column(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (friends.lateError != null) ...[
                const SizedBox(height: AppSpacing.lg),
                DismissibleError(
                  message: friends.lateError!,
                  onClose: friends.clearLateError,
                ),
              ],
              if (friends.incomingRequests.isNotEmpty) ...[
                SectionHeader(
                  title: 'Friend requests',
                  count: friends.incomingRequests.length,
                ),
                for (final request in friends.incomingRequests)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _IncomingRequestCard(request: request),
                  ),
              ],
              if (!friends.hasFriends) ...[
                const SizedBox(height: AppSpacing.xl),
                _EmptyPodium(
                  me: friends.leaderboard.isEmpty
                      ? null
                      : friends.leaderboard.first.user.name,
                  onFind: () => _searchFocus.requestFocus(),
                ),
              ],
              if (rest.isNotEmpty) ...[
                const SectionHeader(
                  title: 'Leaderboard',
                  subtitle: 'Ranked by check-ins this week',
                ),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < rest.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        _RankRow(entry: rest[i]),
                      ],
                    ],
                  ),
                ),
              ],
              _CheerSummary(friends: friends),
              if (friends.hasFriends) ...[
                const SectionHeader(
                  title: 'Your friends',
                  subtitle: 'A cheer keeps their streak going',
                ),
                for (final uid in friends.friendIds)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _FriendCard(
                      uid: uid,
                      onCheer: () => _cheer(uid),
                      onUnfriend: () => _confirmUnfriend(uid),
                    ),
                  ),
              ],
              const SectionHeader(title: 'Add a friend'),
              _buildSearchCard(friends),
              if (friends.canLoadMoreFriendships)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.lg),
                  child: OutlinedButton(
                    onPressed: friends.loadMoreFriendships,
                    child: const Text('Load more friends & requests'),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchCard(FriendProvider friends) {
    final theme = Theme.of(context);
    return AppCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Search a friend by their exact username. They appear here once they accept.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _searchController,
                    focusNode: _searchFocus,
                    enabled: !friends.isSending,
                    // Not a login field: stop Chrome's "Save password?" and
                    // suggestions.
                    autofillHints: const <String>[],
                    enableSuggestions: false,
                    autocorrect: false,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.search,
                    maxLength: maxUsernameLength + 1, // allows the optional "@"
                    decoration: const InputDecoration(
                      hintText: 'username',
                      prefixIcon: Icon(Icons.alternate_email),
                      counterText: '',
                    ),
                    validator: (value) =>
                        validateUsername((value ?? '').replaceFirst('@', '')),
                    onChanged: (_) {
                      if (_lookup != null) setState(() => _lookup = null);
                    },
                    onFieldSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  height: 56,
                  width: 56,
                  child: FilledButton(
                    onPressed: friends.isSearching || friends.isSending
                        ? null
                        : _search,
                    style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                    child: friends.isSearching
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              semanticsLabel: 'Searching',
                            ),
                          )
                        : const Icon(Icons.search, semanticLabel: 'Search'),
                  ),
                ),
              ],
            ),
            if (_lookup != null) ...[
              const SizedBox(height: AppSpacing.md),
              _LookupResultCard(
                result: _lookup!,
                sending: friends.isSending,
                onSend: _sendRequest,
              ),
            ],
            // Requests I sent show up right here as "result" cards.
            for (final request in friends.outgoingRequests) ...[
              const SizedBox(height: AppSpacing.sm),
              _OutgoingRequestCard(request: request),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------- Small widgets ----------

/// Result of a username search: who was found and what can be done.
class _LookupResultCard extends StatelessWidget {
  const _LookupResultCard({
    required this.result,
    required this.sending,
    required this.onSend,
  });

  final UserLookup result;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final handle = '@${result.username}';

    final (String title, String? subtitle, String? button) = switch (result
        .status) {
      LookupStatus.found => ('$handle — user found', null, 'Send request'),
      LookupStatus.notFound => ('No user with that username', null, null),
      LookupStatus.isSelf => ("That's you!", handle, 'Send request'),
      LookupStatus.alreadyFriends => ('Already friends', handle, null),
      LookupStatus.requestSent => ('Request already sent', handle, null),
      LookupStatus.error => (result.message, null, null),
    };
    final isProblem =
        result.status == LookupStatus.notFound ||
        result.status == LookupStatus.error;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(
            isProblem ? Icons.search_off : Icons.person_outline,
            color: isProblem ? colors.error : colors.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                if (subtitle != null)
                  Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          if (button != null) ...[
            const SizedBox(width: AppSpacing.sm),
            FilledButton(
              // Disabled for my own username and while a request is sending.
              onPressed: result.canSend && !sending ? onSend : null,
              child: sending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        semanticsLabel: 'Sending',
                      ),
                    )
                  : Text(button),
            ),
          ],
        ],
      ),
    );
  }
}

/// Keeps content at a comfortable width on wide (web) screens,
/// with the normal 16px screen gutters on phones.
class _Column extends StatelessWidget {
  const _Column({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560 + 2 * AppSpacing.lg),
      child: Padding(padding: AppSpacing.screen, child: child),
    ),
  );
}

/// Medal colours for the podium. Text on them is dark, so it passes AA.
class _Medal {
  const _Medal(this.fill, this.onFill);

  final Color fill;
  final Color onFill;

  static const gold = _Medal(Color(0xFFF2C14E), Color(0xFF3A2A00));
  static const silver = _Medal(Color(0xFFC9D1DE), Color(0xFF1E2A44));
  static const bronze = _Medal(Color(0xFFD9955B), Color(0xFF3A1A00));

  static _Medal forRank(int rank) => switch (rank) {
    1 => gold,
    2 => silver,
    _ => bronze,
  };
}

/// Scoreboard panel: title, my rank, and the top-3 podium.
class _FriendsHeader extends StatelessWidget {
  const _FriendsHeader({required this.friends, required this.showPodium});

  final FriendProvider friends;
  final bool showPodium;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = StreakUpBrand.of(context);
    final board = friends.leaderboard;
    final me = board.where((e) => e.isMe).firstOrNull;

    final String subtitle;
    if (showPodium && me != null) {
      subtitle = "This week you're #${me.rank} of ${board.length}";
    } else {
      subtitle = 'Build habits together';
    }

    return GradientHeader(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(AppRadius.xl),
      ),
      padding: EdgeInsets.zero,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Friends',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: brand.onPanel,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: brand.onPanelMuted,
                    ),
                  ),
                  if (showPodium && board.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    _Podium(top: board.take(3).toList()),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Top three on pedestals, ordered 2 - 1 - 3 like a real podium.
class _Podium extends StatelessWidget {
  const _Podium({required this.top});

  final List<LeaderboardEntry> top;

  @override
  Widget build(BuildContext context) {
    final order = [
      if (top.length > 1) top[1],
      top[0],
      if (top.length > 2) top[2],
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final entry in order)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: _PodiumPlace(entry: entry, first: entry == top[0]),
            ),
          ),
      ],
    );
  }
}

class _PodiumPlace extends StatelessWidget {
  const _PodiumPlace({required this.entry, required this.first});

  final LeaderboardEntry entry;

  /// The middle (tallest) pedestal.
  final bool first;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = StreakUpBrand.of(context);
    final medal = _Medal.forRank(entry.rank);
    final name = entry.user.name.isEmpty ? AppUser.unknownName : entry.user.name;
    final avatarSize = first ? 52.0 : 44.0;
    final pedestal = switch (entry.rank) {
      1 => 52.0,
      2 => 40.0,
      _ => 30.0,
    };
    final unit = entry.score == 1 ? 'check-in' : 'check-ins';

    return Semantics(
      label: 'Rank ${entry.rank}, ${entry.isMe ? 'you' : name}, '
          '${entry.score} $unit this week',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Medal-coloured ring; my own spot gets an extra white ring.
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: medal.fill,
              border: entry.isMe
                  ? Border.all(color: brand.onPanel, width: 2)
                  : null,
            ),
            child: InitialsAvatar(name: entry.user.name, size: avatarSize),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            entry.isMe ? 'You' : name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              color: brand.onPanel,
              fontWeight: entry.isMe ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${entry.score}',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: brand.onPanel,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  TextSpan(
                    text: ' $unit',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: brand.onPanelMuted,
                    ),
                  ),
                ],
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            height: pedestal,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: medal.fill,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.md),
              ),
            ),
            child: Text(
              '${entry.rank}',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: medal.onFill,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Leaderboard row for rank 4 and below. My row is tinted blue.
class _RankRow extends StatelessWidget {
  const _RankRow({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = entry.user.name.isEmpty ? AppUser.unknownName : entry.user.name;
    final unit = entry.score == 1 ? 'check-in' : 'check-ins';

    return Semantics(
      label: 'Rank ${entry.rank}, ${entry.isMe ? 'you' : name}, '
          '${entry.score} $unit this week',
      excludeSemantics: true,
      child: Container(
        color: entry.isMe ? colors.primaryContainer : null,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '${entry.rank}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: entry.isMe
                      ? colors.onPrimaryContainer
                      : colors.onSurfaceVariant,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            InitialsAvatar(name: entry.user.name, size: 36),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                entry.isMe ? '$name (you)' : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: entry.isMe ? colors.onPrimaryContainer : null,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${entry.score}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: entry.isMe ? colors.onPrimaryContainer : null,
                    ),
                  ),
                  TextSpan(
                    text: ' $unit',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: entry.isMe ? colors.onPrimaryContainer : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty leaderboard: a podium with only me on it, and a call to action.
class _EmptyPodium extends StatelessWidget {
  const _EmptyPodium({required this.me, required this.onFind});

  final String? me;
  final VoidCallback onFind;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Widget place({required double height, String? name}) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Column(
            children: [
              if (name != null)
                InitialsAvatar(name: name, size: 44)
              else
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.outline, width: 1.5),
                  ),
                  child: Icon(Icons.person_add_alt_1,
                      size: AppIconSize.sm, color: colors.onSurfaceVariant),
                ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                height: height,
                decoration: BoxDecoration(
                  color: name != null
                      ? colors.primaryContainer
                      : colors.surfaceContainerHighest,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.sm),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: 200,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  place(height: 28),
                  place(height: 44, name: me ?? ''),
                  place(height: 20),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Your podium is waiting',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Habits are easier together. Add a friend by username to race '
            'on the weekly leaderboard and cheer each other on.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xl),
          // Blue, not navy: "Send request" below is the screen's main action.
          FilledButton.icon(
            onPressed: onFind,
            icon: const Icon(Icons.person_search),
            label: const Text('Find a friend'),
          ),
        ],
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final count = friends.cheers.length;
    final label = friends.cheerCountIsCapped ? '$count+' : '$count';
    final latest = friends.cheers.take(5).toList();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: AppCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    count == 1 && !friends.cheerCountIsCapped
                        ? 'You received 1 cheer'
                        : 'You received $label cheers',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final cheer in latest)
                        Tooltip(
                          message: 'From ${cheer.fromName.isEmpty ? AppUser.unknownName : cheer.fromName}',
                          child: Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colors.surfaceContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              cheer.emoji,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (friends.canLoadMoreCheers)
              TextButton(
                onPressed: friends.loadMoreCheers,
                child: const Text('Load more'),
              ),
          ],
        ),
      ),
    );
  }
}

class _IncomingRequestCard extends StatelessWidget {
  const _IncomingRequestCard({required this.request});
  final Friendship request;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final friends = context.watch<FriendProvider>();
    final uid = request.requestedBy;
    final busy = friends.isBusyWith(uid);
    final name = friends.nameOf(uid);
    final username = friends.usernameOf(uid);

    Future<void> run(Future<ActionResult> Function() action) async {
      final result = await action();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.message)));
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialsAvatar(name: name == AppUser.unknownName ? '' : name, size: 48),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      username.isEmpty
                          ? 'Wants to be friends'
                          : '$username wants to be friends',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => run(() => friends.declineRequest(uid)),
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  onPressed: busy
                      ? null
                      : () => run(() => friends.acceptRequest(uid)),
                  child: busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            semanticsLabel: 'Please wait',
                          ),
                        )
                      : const Text('Accept'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A request I sent, shown under the username field: who, and a cancel.
class _OutgoingRequestCard extends StatelessWidget {
  const _OutgoingRequestCard({required this.request});
  final Friendship request;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final friends = context.watch<FriendProvider>();
    final me = request.requestedBy;
    final uid = request.otherUserId(me);
    final username = friends.usernameOf(uid);

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          InitialsAvatar(name: username.replaceFirst('@', ''), size: 40),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username.isEmpty ? 'Request sent' : username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                Row(
                  children: [
                    Icon(Icons.schedule,
                        size: 14, color: colors.onSurfaceVariant),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        'Waiting for a reply',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (friends.isBusyWith(uid))
            const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: () async {
                final result = await friends.declineRequest(uid);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(result.message)));
              },
              child: const Text('Cancel'),
            ),
        ],
      ),
    );
  }
}

/// One friend: who they are, this week's score and a cheer button.
/// "Remove friend" sits in the ⋮ menu so it is never tapped by accident.
class _FriendCard extends StatelessWidget {
  const _FriendCard({
    required this.uid,
    required this.onCheer,
    required this.onUnfriend,
  });

  final String uid;
  final VoidCallback onCheer;
  final VoidCallback onUnfriend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final friends = context.watch<FriendProvider>();
    final profile = friends.profileOf(uid);
    final busy = friends.isBusyWith(uid);
    final score = profile == null ? null : effectiveWeeklyScore(profile);
    final name = friends.nameOf(uid);
    final username = friends.usernameOf(uid);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialsAvatar(name: profile == null ? '' : name, size: 48),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (username.isNotEmpty)
                      Text(
                        username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                  ],
                ),
              ),
              PopupMenuButton<void>(
                tooltip: 'More options',
                enabled: !busy,
                icon: const Icon(Icons.more_vert_rounded),
                itemBuilder: (_) => [
                  PopupMenuItem<void>(
                    onTap: onUnfriend,
                    child: const ListTile(
                      leading: Icon(Icons.person_remove_outlined),
                      title: Text('Remove friend'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: score == null
                      ? Text('Profile not available',
                          style: theme.textTheme.bodyMedium)
                      : Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '$score',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              TextSpan(
                                text: score == 1
                                    ? ' check-in this week'
                                    : ' check-ins this week',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(width: AppSpacing.sm),
                if (busy)
                  const SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: profile == null ? null : onCheer,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      backgroundColor: colors.primaryContainer,
                      foregroundColor: colors.onPrimaryContainer,
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.celebration, size: AppIconSize.sm),
                    label: const Text('Cheer'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
