import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/primary_button.dart';

// Small building blocks shared by LoginScreen and RegisterScreen.
// Visual only: all auth logic stays in the screens and AuthProvider.

/// Branded auth page: a blue "scoreboard" panel led by a big score, with
/// the app name and tagline, plus a white form card.
/// - Phone / narrow: panel on top, the form card overlaps its bottom edge.
/// - Wide (web, tablet): panel on the left, form card centred on the right.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    required this.scoreLabel,
    required this.scoreValue,
    required this.scoreCaption,
  });

  final String title;
  final String subtitle;
  final Widget child;

  /// Scoreboard number shown in the panel, e.g. NEXT GOAL / 30 / day streak.
  final String scoreLabel;
  final int scoreValue;
  final String scoreCaption;

  static const String tagline =
      'Build habits. Keep the streak. Cheer your friends.';

  /// Width at which the panel moves to the left side.
  static const double _wideBreakpoint = 840;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= _wideBreakpoint;
          return wide ? _wideLayout(context) : _narrowLayout(context);
        },
      ),
    );
  }

  Widget _narrowLayout(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return SingleChildScrollView(
      child: Column(
        children: [
          GradientHeader(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(AppRadius.xl),
            ),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.xl,
              topInset + AppSpacing.lg,
              AppSpacing.xl,
              // Extra room at the bottom for the overlapping form card.
              AppSpacing.xxxl + AppSpacing.xl,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _BrandMark(large: false),
                    const SizedBox(height: AppSpacing.xl),
                    _score(numeralSize: 136),
                    const SizedBox(height: AppSpacing.md),
                    _tagline(context, large: false),
                  ],
                ),
              ),
            ),
          ),
          // Pull the card up over the panel's bottom edge.
          Transform.translate(
            offset: const Offset(0, -AppSpacing.xxxl),
            child: Padding(
              padding: AppSpacing.screen,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: _formCard(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _wideLayout(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 5,
          child: GradientHeader(
            padding: const EdgeInsets.all(AppSpacing.xxxl),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _BrandMark(large: true),
                  // The score owns the rest of the panel.
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _score(numeralSize: 220),
                    ),
                  ),
                  _rule(context),
                  const SizedBox(height: AppSpacing.lg),
                  _tagline(context, large: true),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: _formCard(context),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _score({required double numeralSize}) => PanelScore(
    label: scoreLabel,
    value: scoreValue,
    unit: scoreCaption,
    numeralSize: numeralSize,
  );

  /// Thin scoreboard rule.
  Widget _rule(BuildContext context) => Container(
    height: 1,
    color: StreakUpBrand.of(context).onPanel.withValues(alpha: 0.18),
  );

  /// Tagline set on two balanced lines.
  Widget _tagline(BuildContext context, {required bool large}) {
    final theme = Theme.of(context);
    final style = large
        ? theme.textTheme.headlineSmall
        : theme.textTheme.titleMedium;
    return Text(
      'Build habits. Keep the streak.\nCheer your friends.',
      semanticsLabel: tagline,
      style: style?.copyWith(
        color: StreakUpBrand.of(context).onPanelMuted,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
    );
  }

  Widget _formCard(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      radius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(subtitle, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.xl),
          child,
        ],
      ),
    );
  }
}

/// App mark: orange flame tile + "StreakUp" wordmark.
class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.large});

  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = StreakUpBrand.of(context);
    final tile = large ? 44.0 : 36.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Container(
            width: tile,
            height: tile,
            decoration: BoxDecoration(
              color: brand.panelScore,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              Icons.local_fire_department,
              color: const Color(0xFF3A1200), // dark ember: AA on orange
              size: tile * 0.62,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Semantics(
          header: true,
          child: Text(
            'StreakUp',
            style: (large
                    ? theme.textTheme.headlineMedium
                    : theme.textTheme.titleLarge)
                ?.copyWith(color: brand.onPanel, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}

/// Friendly error box showing AuthProvider.errorMessage.
/// Slides in gently and is announced by screen readers.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : AppMotion.medium,
      curve: AppMotion.curve,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * -8),
          child: child,
        ),
      ),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.errorContainer,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: colors.error.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: colors.error,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.priority_high_rounded,
                  size: AppIconSize.sm,
                  color: colors.onError,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Main form button. Disabled with a spinner while [busy],
/// so a double tap cannot submit twice.
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return PrimaryButton(label: label, busy: busy, onPressed: onPressed);
  }
}

/// Eye icon that shows / hides the password.
class PasswordToggle extends StatelessWidget {
  const PasswordToggle({
    super.key,
    required this.hidden,
    required this.onPressed,
  });

  final bool hidden;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: hidden ? 'Show password' : 'Hide password',
      icon: Icon(
        hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
      onPressed: onPressed,
    );
  }
}
