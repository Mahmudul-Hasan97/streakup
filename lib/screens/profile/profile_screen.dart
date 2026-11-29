import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';

/// Profile tab: who you are, your totals, and logout.
/// Data comes from AuthProvider's live /users/{uid} stream.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;

    final Widget content;
    if (auth.isProfileLoading) {
      content = const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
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
      appBar: AppBar(title: const Text('Profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                content,
                const SizedBox(height: 32),
                // Always shown, so even an "Unknown user" can log out.
                _LogoutButton(busy: auth.isBusy, onPressed: auth.logout),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({required this.profile});

  final AppUser profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = profile.name.isEmpty ? AppUser.unknownName : profile.name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: CircleAvatar(
            radius: 40,
            child: Text(
              name.characters.first.toUpperCase(),
              style: theme.textTheme.headlineMedium,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          name,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        if (profile.username.isNotEmpty)
          Text(
            '@${profile.username}',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium
                ?.copyWith(color: theme.colorScheme.primary),
          ),
        if (profile.email.isNotEmpty)
          Text(
            profile.email,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.check_circle_outline,
                label: 'Total check-ins',
                value: '${profile.totalCheckIns}',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.local_fire_department,
                label: 'Longest streak',
                value: profile.longestStreak == 1
                    ? '1 day'
                    : '${profile.longestStreak} days',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(value, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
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
    return Column(
      children: [
        Icon(icon, size: 56, color: theme.colorScheme.outline),
        const SizedBox(height: 12),
        Text(title, style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(text, textAlign: TextAlign.center),
      ],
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
    return OutlinedButton.icon(
      onPressed: busy ? null : onPressed,
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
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
