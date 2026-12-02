import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/habit.dart';
import '../models/habit_log.dart';
import '../repositories/check_in_repository.dart';
import '../utils/data_errors.dart';
import '../utils/date_utils.dart';
import '../utils/network_errors.dart';
import '../utils/streak_utils.dart';

/// Check-ins for TODAY (check in, +1, -1, undo), live logs for today's
/// habits and for one opened habit (heat map), and streak / completion
/// numbers.
///
/// Registered with `ChangeNotifierProxyProvider2` (AuthProvider +
/// HabitProvider), so [update] runs when the user or the habits change.
class CheckInProvider extends ChangeNotifier {
  CheckInProvider(this._repo);

  final CheckInRepository _repo;

  /// Days shown in the heat map (13 full weeks, about 3 months).
  static const int heatMapDays = 91;

  String? _uid;
  String _todayKey = todayKey();
  List<Habit> _activeHabits = [];
  bool _disposed = false;

  // Today's log for each habit due today (habitId -> log, null = no log).
  // A key is only present once the first snapshot arrived.
  final Map<String, StreamSubscription<HabitLog?>> _todaySubs = {};
  final Map<String, HabitLog?> _todayLogs = {};

  // Habits whose stored streak was already re-checked today.
  final Set<String> _streakChecked = {};

  // Habits with a check-in write in progress (disable their buttons).
  final Set<String> _savingIds = {};

  // Logs of the one habit that is open in the detail screen.
  String? _watchedHabitId;
  StreamSubscription<List<HabitLog>>? _historySub;
  Map<String, HabitLog> _history = {};
  bool _historyLoading = false;

  String? _errorMessage;
  bool _isOffline = false;

  // ---------- Read state: today ----------

  String? get errorMessage => _errorMessage;
  bool get isOffline => _isOffline;

  List<Habit> get dueToday =>
      _activeHabits.where((h) => h.isDueOn(DateTime.now())).toList();

  /// False until today's log for this habit has loaded.
  bool isTodayLoaded(String habitId) => _todayLogs.containsKey(habitId);

  int todayCount(String habitId) => _todayLogs[habitId]?.count ?? 0;

  /// Done = today's count reached the target (a partial 5 of 8 is not done).
  bool isDoneToday(Habit habit) =>
      isLogDone(_todayLogs[habit.id], habit.dailyTarget);

  /// For the progress ring: "[doneTodayCount] of [dueToday.length] done".
  int get doneTodayCount => dueToday.where(isDoneToday).length;

  bool isSaving(String habitId) => _savingIds.contains(habitId);

  // ---------- Read state: one habit (detail screen) ----------

  bool get isHistoryLoading => _historyLoading;

  /// Logs from [historyStart] to today, keyed by date key (for the heat map).
  Map<String, HabitLog> get history => Map.unmodifiable(_history);

  /// First day shown in the heat map.
  DateTime get historyStart => addDays(DateTime.now(), -(heatMapDays - 1));

  /// Streak numbers for the detail screen.
  /// Current / best streak come from the habit doc (every check-in keeps
  /// them up to date); the completion rate covers the heat-map period.
  StreakResult statsFor(Habit habit) {
    final start = historyStart;
    final created = habit.createdAt;
    // Count from the later of "created" and the heat-map start, so days
    // before the window (whose logs are not loaded) are not seen as misses.
    final windowHabit = Habit(
      id: habit.id,
      name: habit.name,
      icon: habit.icon,
      colorHex: habit.colorHex,
      scheduleDays: habit.scheduleDays,
      dailyTarget: habit.dailyTarget,
      createdAt: created != null && created.isAfter(start) ? created : start,
    );
    final rate = habit.id == _watchedHabitId
        ? computeStreaks(windowHabit, _history, DateTime.now()).completionRate
        : 0.0;
    return StreakResult(
      currentStreak: habit.currentStreak,
      bestStreak: habit.bestStreak,
      completionRate: rate,
    );
  }

  // ---------- Session ----------

  /// Called by the proxy provider. A new uid (or null on logout) clears
  /// everything; the same uid just re-syncs today's listeners.
  void update(String? uid, List<Habit> activeHabits) {
    if (uid != _uid) {
      _clear();
      _uid = uid;
    }
    _activeHabits = uid == null ? [] : activeHabits;
    _syncToday();
    // We may be inside a build here, so notify after it finishes.
    scheduleMicrotask(_notify);
  }

  /// Call when the app comes back to the foreground, so a new day after
  /// midnight gets fresh listeners and a fresh due list.
  void refreshDay() {
    _syncToday();
    _notify();
  }

  /// Keeps one today-log listener per habit due today, and fixes stale
  /// streaks once per habit per day.
  void _syncToday() {
    final uid = _uid;
    final key = todayKey();
    if (key != _todayKey) {
      // Midnight passed: yesterday's listeners are for the wrong date.
      _cancelToday();
      _streakChecked.clear();
      _todayKey = key;
    }
    if (uid == null) return;

    final due = dueToday;
    final dueIds = due.map((h) => h.id).toSet();

    // Stop listening to habits that are no longer due (archived, deleted...).
    for (final id in _todaySubs.keys.toList()) {
      if (!dueIds.contains(id)) {
        _todaySubs.remove(id)?.cancel();
        _todayLogs.remove(id);
      }
    }

    for (final habit in due) {
      if (!_todaySubs.containsKey(habit.id)) {
        _todaySubs[habit.id] = _repo.logStream(uid, habit.id, key).listen(
          (log) {
            _todayLogs[habit.id] = log;
            _notify();
          },
          onError: (Object e) {
            _setError(e);
            _notify();
          },
        );
      }
      if (habit.currentStreak > 0 && _streakChecked.add(habit.id)) {
        _fixStaleStreak(uid, habit.id);
      }
    }
  }

  /// The stored currentStreak only changes on a check-in, so after a missed
  /// day it is too high. Recalculate it in the background; the habits
  /// stream then shows the corrected value. Errors are ignored (it is
  /// tried again on the next load).
  Future<void> _fixStaleStreak(String uid, String habitId) async {
    try {
      await _repo.recalculateStreaks(
        uid: uid,
        habitId: habitId,
        now: DateTime.now(),
      );
    } catch (_) {
      if (_uid == uid) _streakChecked.remove(habitId); // allow a retry
    }
  }

  // ---------- Detail screen ----------

  /// Start the live log stream for one habit (call from initState).
  void watchHabit(String habitId) {
    final uid = _uid;
    if (uid == null || habitId == _watchedHabitId) return;
    stopWatching();
    _watchedHabitId = habitId;
    _historyLoading = true;
    _historySub = _repo
        .logsSinceStream(uid, habitId, dateKey(historyStart))
        .listen(
      (logs) {
        _history = {for (final log in logs) log.dateKey: log};
        _historyLoading = false;
        _notify();
      },
      onError: (Object e) {
        _historyLoading = false;
        _setError(e);
        _notify();
      },
    );
  }

  /// Stop the detail stream (call from dispose of the detail screen).
  void stopWatching() {
    _historySub?.cancel();
    _historySub = null;
    _watchedHabitId = null;
    _history = {};
    _historyLoading = false;
  }

  // ---------- Check-ins (today only) ----------

  /// Marks today as fully done (count = daily target).
  Future<bool> checkIn(Habit habit) =>
      _change(habit, (count, target) => target);

  /// +1 towards the daily target (e.g. one more glass of water).
  Future<bool> increment(Habit habit) =>
      _change(habit, (count, target) => count + 1);

  /// -1, e.g. tapped one time too many. At 0 the log is removed.
  Future<bool> decrement(Habit habit) =>
      _change(habit, (count, target) => count - 1);

  /// Removes today's check-in completely (checked in by mistake).
  Future<bool> undo(Habit habit) => _change(habit, (count, target) => 0);

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    _notify();
  }

  /// Every check-in action goes through here. There is no date parameter:
  /// the date is always the phone's local today, so past or future days
  /// can never be changed (the rules also block future dates).
  Future<bool> _change(Habit habit, NextCount nextCount) async {
    final uid = _uid;
    if (uid == null || _savingIds.contains(habit.id)) return false;

    _syncToday(); // in case midnight passed since the last update
    _savingIds.add(habit.id);
    _errorMessage = null;
    _notify();
    try {
      await _repo.changeTodayCount(
        uid: uid,
        habitId: habit.id,
        now: DateTime.now(),
        nextCount: nextCount,
      );
      return true;
    } catch (e) {
      if (_uid == uid) _setError(e); // ignore errors after logout
      return false;
    } finally {
      _savingIds.remove(habit.id);
      _notify();
    }
  }

  void _setError(Object e) {
    _errorMessage = dataErrorMessage(e);
    _isOffline = isOfflineError(e);
  }

  void _cancelToday() {
    for (final sub in _todaySubs.values) {
      sub.cancel();
    }
    _todaySubs.clear();
    _todayLogs.clear();
  }

  /// Logout or user switch: cancel every listener and clear all state.
  void _clear() {
    _cancelToday();
    stopWatching();
    _uid = null;
    _activeHabits = [];
    _streakChecked.clear();
    _savingIds.clear();
    _errorMessage = null;
    _isOffline = false;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelToday();
    _historySub?.cancel();
    super.dispose();
  }
}
