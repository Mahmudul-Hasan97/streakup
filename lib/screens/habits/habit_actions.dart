import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/auth_provider.dart';
import '../../providers/habit_provider.dart';
import '../../utils/auth_errors.dart' show msgUnknown;
import '../../widgets/app_snack.dart';
import 'habit_detail_screen.dart';
import 'habit_form_screen.dart';

// Actions shared by the Habits list and the Habit detail screen.
// They only call HabitProvider (never Firestore) and show the result.

/// Pushed screens (detail, form) sit above HomeShell. If the session ends
/// while one is open (logout, account removed), close it so the login
/// screen shows. Call at the top of build(); returns true when signed out.
bool closeIfSignedOut(BuildContext context) {
  final signedIn = context.select<AuthProvider, bool>((a) => a.uid != null);
  if (!signedIn) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    });
  }
  return !signedIn;
}

void openHabitDetail(BuildContext context, Habit habit) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => HabitDetailScreen(habitId: habit.id)),
  );
}

/// Opens the form. [habit] null = create a new habit.
void openHabitForm(BuildContext context, {Habit? habit}) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => HabitFormScreen(habit: habit)),
  );
}

/// Archive or bring back a habit. History is kept either way.
Future<void> toggleArchive(BuildContext context, Habit habit) async {
  final provider = context.read<HabitProvider>();
  final archive = !habit.archived;
  final ok = await provider.setArchived(habit.id, archive);
  if (!context.mounted) return;
  if (ok) {
    showAppSnack(
      context,
      archive ? '"${habit.name}" archived' : '"${habit.name}" restored',
      actionLabel: 'Undo',
      onAction: () => provider.setArchived(habit.id, !archive),
    );
  } else {
    _showError(context, provider);
  }
}

/// Asks first, then deletes the habit and all its check-ins.
/// Returns true if it was deleted.
Future<bool> confirmAndDelete(BuildContext context, Habit habit) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.delete_outline),
      title: Text('Delete "${habit.name}"?'),
      content: const Text(
        'This deletes the habit and its whole check-in history. '
        'It cannot be undone.\n\n'
        'To hide it but keep the history, archive it instead.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;

  final provider = context.read<HabitProvider>();
  final ok = await provider.deleteHabit(habit.id);
  if (!context.mounted) return ok;
  if (ok) {
    showAppSnack(context, '"${habit.name}" deleted');
  } else {
    _showError(context, provider);
  }
  return ok;
}

void _showError(BuildContext context, HabitProvider provider) {
  showAppSnack(context, provider.errorMessage ?? msgUnknown);
  provider.clearError();
}
