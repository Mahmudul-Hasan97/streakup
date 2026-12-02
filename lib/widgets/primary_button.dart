import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Full-width main action button in scoreboard navy (light theme) or
/// light-on-navy (dark theme). While [busy] it is disabled and shows a
/// spinner, so a double tap cannot submit twice.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
  });

  final String label;

  /// null also disables the button.
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final enabled = !busy && onPressed != null;

    return FilledButton(
      onPressed: enabled ? onPressed : null,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        // inverseSurface = navy in light mode, pale in dark mode.
        backgroundColor: colors.inverseSurface,
        foregroundColor: colors.onInverseSurface,
      ),
      child: busy
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: colors.onSurfaceVariant,
                semanticsLabel: 'Please wait',
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: AppIconSize.md),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );
  }
}
