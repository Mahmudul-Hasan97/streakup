import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'primary_button.dart';

// Shared loading / empty / error / offline views.
// Every screen that reads data should show one of these instead of
// building its own spinner or "nothing here" text.
//
// Typical use inside a screen:
//   if (provider.isLoading) return const LoadingView();
//   if (provider.error != null) {
//     return ErrorView(message: provider.error!, onRetry: provider.retry);
//   }
//   if (provider.items.isEmpty) {
//     return EmptyState(icon: Icons.checklist, title: 'No habits yet', ...);
//   }

/// Centered spinner, with an optional short message under it.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Semantics(
        label: message ?? 'Loading',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(message!, style: theme.textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}

/// Friendly "nothing here yet" view with an optional call-to-action button.
/// Pass both [actionLabel] and [onAction] to show the button.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasAction = actionLabel != null && onAction != null;
    return _MessageLayout(
      // Blue badge: empty is a fresh start, not a problem.
      // (Green is kept for "done" only.)
      badge: _IconBadge(
        icon: icon,
        background: colors.primaryContainer,
        foreground: colors.onPrimaryContainer,
      ),
      title: title,
      message: message,
      action: hasAction
          ? PrimaryButton(label: actionLabel!, onPressed: onAction)
          : null,
    );
  }
}

/// Shows what went wrong and, if [onRetry] is given, a "Try again" button.
/// [message] should already be user-friendly (for example from
/// authErrorMessage), never a raw exception.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _MessageLayout(
      badge: _IconBadge(
        icon: Icons.error_outline,
        background: colors.errorContainer,
        foreground: colors.onErrorContainer,
      ),
      title: 'Something went wrong',
      message: message,
      action: onRetry == null
          ? null
          : OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
    );
  }
}

/// Slim bar that slides in at the top of a screen while the app is offline.
///
/// Firestore keeps working from its offline cache, so the screen stays usable
/// underneath; this bar only explains why data may be out of date.
/// The provider decides [visible] using isOfflineError() from
/// utils/network_errors.dart (widgets never talk to Firestore directly).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    final bar = Semantics(
      liveRegion: true,
      child: Material(
        color: colors.inverseSurface,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Icon(Icons.wifi_off, size: 20, color: colors.onInverseSurface),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    "You're offline. Showing saved data; "
                    'changes will sync when you reconnect.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onInverseSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Grows from zero height so the content below slides down smoothly.
    return AnimatedSize(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: visible ? bar : const SizedBox(width: double.infinity),
    );
  }
}

/// Small error bar with a close button, for errors that arrive after a
/// screen already moved on (for example a queued write the server refused).
class DismissibleError extends StatelessWidget {
  const DismissibleError({
    super.key,
    required this.message,
    required this.onClose,
  });

  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.xs, AppSpacing.xs, AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: colors.onErrorContainer, size: 20),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onErrorContainer,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Dismiss',
            onPressed: onClose,
            icon: Icon(Icons.close, color: colors.onErrorContainer),
          ),
        ],
      ),
    );
  }
}

/// Shared layout for EmptyState and ErrorView: badge, title, message, action.
/// Scrolls if the screen is very short, and keeps text at a readable width.
class _MessageLayout extends StatelessWidget {
  const _MessageLayout({
    required this.badge,
    required this.title,
    required this.message,
    this.action,
  });

  final Widget badge;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              badge,
              const SizedBox(height: AppSpacing.xl),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              if (action != null) ...[
                const SizedBox(height: AppSpacing.xl),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Rounded square holding a large icon.
class _IconBadge extends StatelessWidget {
  const _IconBadge({
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    // Circle, same as the Today screen's empty and rest-day badges.
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(icon, size: 36, color: foreground),
    );
  }
}
