import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/habit.dart';
import '../repositories/habit_repository.dart';
import '../utils/data_errors.dart';
import '../utils/network_errors.dart';
import '../utils/validators.dart';

/// Habits stream, create / edit / archive / delete, and today's due list.
/// Registered with `ChangeNotifierProxyProvider<AuthProvider, HabitProvider>`,
/// so [updateUser] runs whenever the signed-in user changes.
class HabitProvider extends ChangeNotifier {
  HabitProvider(this._repo);

  final HabitRepository _repo;
  StreamSubscription<List<Habit>>? _sub;

  String? _uid;
  List<Habit> _habits = [];
  bool _loading = false;
  String? _errorMessage;
  bool _isOffline = false;
  bool _creating = false;
  final Set<String> _savingIds = {}; // habits with a write in progress
  bool _disposed = false;

  // ---------- Read state ----------

  bool get isLoading => _loading;
  String? get errorMessage => _errorMessage;
  bool get isOffline => _isOffline;

  /// Habits that are not archived.
  List<Habit> get activeHabits => _habits.where((h) => !h.archived).toList();
  List<Habit> get archivedHabits => _habits.where((h) => h.archived).toList();

  /// Active habits scheduled for today (the Today tab list).
  List<Habit> get dueToday {
    final now = DateTime.now();
    return _habits.where((h) => h.isDueOn(now)).toList();
  }

  /// Null if the habit is missing (deleted on another device).
  Habit? habitById(String id) {
    for (final h in _habits) {
      if (h.id == id) return h;
    }
    return null;
  }

  /// Disable the "Save" button for a new habit while this is true.
  bool get isCreating => _creating;

  /// Disable that habit's edit / archive / delete buttons while true.
  bool isSaving(String habitId) => _savingIds.contains(habitId);

  // ---------- Session ----------

  /// Called by the proxy provider with the current uid (null = logged out).
  void updateUser(String? uid) {
    if (uid == _uid) return;
    _clear(); // cancels the old stream and forgets the old user's data
    _uid = uid;
    if (uid != null) _listen(uid);
    // We may be inside a build here, so notify after it finishes.
    scheduleMicrotask(_notify);
  }

  /// Try the stream again after an error.
  void retry() {
    final uid = _uid;
    if (uid == null) return;
    _listen(uid);
    _notify();
  }

  void _listen(String uid) {
    _sub?.cancel();
    _loading = true;
    _errorMessage = null;
    _sub = _repo.habitsStream(uid).listen(
      (habits) {
        _habits = habits;
        _loading = false;
        _errorMessage = null;
        _isOffline = false;
        _notify();
      },
      onError: (Object e) {
        _loading = false;
        _setError(e);
        _notify();
      },
    );
  }

  // ---------- Writes ----------

  /// Creates a habit. Returns false (and sets [errorMessage]) if the input
  /// is invalid, a create is already running, or the write failed.
  Future<bool> createHabit({
    required String name,
    required String icon,
    required String colorHex,
    required List<int> scheduleDays,
    int dailyTarget = 1,
  }) async {
    final uid = _uid;
    if (uid == null || _creating) return false;

    final days = normalizeScheduleDays(scheduleDays);
    final error = _validate(name, icon, colorHex, days, dailyTarget);
    if (error != null) return _fail(error);

    _creating = true;
    _errorMessage = null;
    _notify();
    try {
      await _repo.createHabit(
        uid,
        Habit(
          id: '', // Firestore picks the ID
          name: name.trim(),
          icon: icon,
          colorHex: colorHex,
          scheduleDays: days,
          dailyTarget: dailyTarget,
        ),
      );
      return true;
    } catch (e) {
      if (_uid == uid) _setError(e);
      return false;
    } finally {
      _creating = false;
      _notify();
    }
  }

  /// Edits a habit. Past logs are kept as they are, and the streak
  /// calculation keeps old done days valid after a schedule change.
  Future<bool> updateHabit(
    String habitId, {
    required String name,
    required String icon,
    required String colorHex,
    required List<int> scheduleDays,
    required int dailyTarget,
  }) {
    final days = normalizeScheduleDays(scheduleDays);
    final error = _validate(name, icon, colorHex, days, dailyTarget);
    if (error != null) return Future.value(_fail(error));

    return _runFor(
      habitId,
      (uid) => _repo.updateHabit(
        uid,
        habitId,
        name: name.trim(),
        icon: icon,
        colorHex: colorHex,
        scheduleDays: days,
        dailyTarget: dailyTarget,
      ),
    );
  }

  /// Archive (hide, keep history) or unarchive.
  Future<bool> setArchived(String habitId, bool archived) {
    return _runFor(habitId, (uid) => _repo.setArchived(uid, habitId, archived));
  }

  /// Deletes the habit and all its logs. Ask for confirmation in the UI first.
  Future<bool> deleteHabit(String habitId) {
    return _runFor(habitId, (uid) => _repo.deleteHabit(uid, habitId));
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    _notify();
  }

  /// Runs a write for one habit with its saving flag set.
  /// A second tap on the same habit while saving is ignored.
  Future<bool> _runFor(
    String habitId,
    Future<void> Function(String uid) action,
  ) async {
    final uid = _uid;
    if (uid == null || _savingIds.contains(habitId)) return false;

    _savingIds.add(habitId);
    _errorMessage = null;
    _notify();
    try {
      await action(uid);
      return true;
    } catch (e) {
      if (_uid == uid) _setError(e); // ignore errors after logout
      return false;
    } finally {
      _savingIds.remove(habitId);
      _notify();
    }
  }

  String? _validate(
    String name,
    String icon,
    String colorHex,
    List<int> days,
    int dailyTarget,
  ) {
    // Limits match firestore.rules (validHabit).
    return validateHabitName(name) ??
        (icon.isEmpty || icon.length > 50 ? 'Please pick an icon.' : null) ??
        (colorHex.isEmpty || colorHex.length > 10
            ? 'Please pick a colour.'
            : null) ??
        validateScheduleDays(days) ??
        validateDailyTarget(dailyTarget);
  }

  bool _fail(String message) {
    _errorMessage = message;
    _notify();
    return false;
  }

  void _setError(Object e) {
    _errorMessage = dataErrorMessage(e);
    _isOffline = isOfflineError(e);
  }

  /// Logout or user switch: cancel the stream and clear all state.
  void _clear() {
    _sub?.cancel();
    _sub = null;
    _uid = null;
    _habits = [];
    _loading = false;
    _errorMessage = null;
    _isOffline = false;
    _creating = false;
    _savingIds.clear();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
