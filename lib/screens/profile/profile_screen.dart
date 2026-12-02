import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/friend_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/initials_avatar.dart';
import '../../widgets/stat_tile.dart';
import '../../widgets/state_views.dart';

/// Profile tab: who you are, your totals, and logout.
/// Data comes from AuthProvider's live /users/{uid} stream.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    final friendsOffline = context.watch<FriendProvider>().isOffline;

    final Widget content;
    if (auth.isProfileLoading) {
      content = const SizedBox(
        height: 160,
        child: LoadingView(message: 'Loading your profile…'),
      );
    } else if (profile == null && auth.errorMessage != null) {
      // Stream failed (e.g. offline with nothing cached).
      content = _Message(
        icon: Icons.cloud_off,
        title: 'Could not load your profile',
        text: auth.errorMessage!,
      );
    } else if (profile == null) {
      // The /users doc is missing or was deleted.
      content = const _Message(
        icon: Icons.person_off_outlined,
        title: AppUser.unknownName,
        text: 'Your profile could not be found.',
      );
    } else {
      content = _ProfileDetails(profile: profile);
    }

    return Scaffold(
      body: Column(
        children: [
          OfflineBanner(visible: friendsOffline),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              children: [
                _ProfileHeader(profile: profile),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 560 + 2 * AppSpacing.lg,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.xl,
                        AppSpacing.lg,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          content,
                          const SizedBox(height: AppSpacing.xxl),
                          // Always shown, so even an "Unknown user" can log out.
                          _LogoutButton(
                            busy: auth.isBusy,
                            onPressed: auth.logout,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Scoreboard panel with the avatar, name, @username and email.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final AppUser? profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = StreakUpBrand.of(context);
    final p = profile;
    final name = p == null || p.name.isEmpty ? AppUser.unknownName : p.name;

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
                      'Profile',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: brand.onPanel,
                      ),
                    ),
                  ),
                  if (p != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        // White ring lifts the avatar off the blue panel.
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: brand.onPanel,
                          ),
                          child: InitialsAvatar(name: p.name, size: 60),
                        ),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: brand.onPanel,
                                ),
                              ),
                              if (p.username.isNotEmpty)
                                Text(
                                  '@${p.username}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: brand.onPanel,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              if (p.email.isNotEmpty)
                                Text(
                                  p.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: brand.onPanelMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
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

/// Three stat tiles: total check-ins, longest streak, cheers received.
class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({required this.profile});

  final AppUser profile;

  @override
  Widget build(BuildContext context) {
    // Cheers come from FriendProvider's live cheers stream (read only).
    final friends = context.watch<FriendProvider>();
    final String cheers;
    if (!friends.cheersLoaded) {
      cheers = '–';
    } else if (friends.cheerCountIsCapped) {
      cheers = '${friends.cheers.length}+';
    } else {
      cheers = '${friends.cheers.length}';
    }

    final tiles = [
      StatTile(
        label: 'Check-ins',
        value: '${profile.totalCheckIns}',
        unit: 'total',
        icon: Icons.check_circle_outline,
        compact: true,
      ),
      StatTile(
        label: 'Longest',
        value: '${profile.longestStreak}',
        unit: 'day streak',
        icon: Icons.local_fire_department,
        streak: true,
        compact: true,
      ),
      StatTile(
        label: 'Cheers',
        value: cheers,
        unit: 'received',
        icon: Icons.celebration_outlined,
        compact: true,
      ),
    ];

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(child: tiles[i]),
          ],
        ],
      ),
    );
  }
}

/// Icon + title + text, used for the error and "Unknown user" states.
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Icon(icon, size: 36, color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

/// Disabled with a spinner while busy, so a double tap cannot log out twice.
class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: busy ? null : onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        foregroundColor: colors.error,
        backgroundColor: AppTheme.cardColor(colors),
        side: BorderSide(color: colors.outlineVariant),
      ),
      icon: busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.logout),
      label: const Text('Log out'),
    );
  }
}
