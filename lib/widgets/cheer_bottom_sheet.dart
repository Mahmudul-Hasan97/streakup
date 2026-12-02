import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The small emojis a user can send as a cheer.
const List<String> cheerEmojis = ['👏', '🔥', '💪', '🎉', '❤️', '🌟'];

/// Shows the cheer picker. Returns the chosen emoji, or null if dismissed.
Future<String?> showCheerBottomSheet(
  BuildContext context, {
  required String friendName,
}) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (_) => CheerBottomSheet(friendName: friendName),
  );
}

/// Bottom sheet with a row of emojis; tapping one closes it with that emoji.
class CheerBottomSheet extends StatelessWidget {
  const CheerBottomSheet({super.key, required this.friendName});

  final String friendName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Cheer $friendName on!',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text('Pick an emoji to send', style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.xl),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final emoji in cheerEmojis)
                  InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    onTap: () => Navigator.of(context).pop(emoji),
                    child: Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Text(emoji, style: theme.textTheme.headlineSmall),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
