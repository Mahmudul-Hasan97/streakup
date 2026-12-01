import 'package:material_ui/material_ui.dart';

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
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Cheer $friendName on!', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('Pick an emoji to send',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                )),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final emoji in cheerEmojis)
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).pop(emoji),
                    child: Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 28)),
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
