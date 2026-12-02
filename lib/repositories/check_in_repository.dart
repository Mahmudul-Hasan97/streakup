import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';
import '../utils/data_errors.dart';
import '../utils/date_utils.dart';
import '../utils/streak_utils.dart';

/// Gives the new count from the current count and the habit's daily target.
/// Runs inside the transaction, so it always sees the latest saved count.
typedef NextCount = int Function(int currentCount, int dailyTarget);

/// The ONLY place that reads or writes check-in logs:
/// /users/{uid}/habits/{habitId}/logs/{dateKey}
/// It also keeps the habit's streaks and the user's totals in sync.
class CheckInRepository {
  CheckInRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _userRef(String uid) =>
      _db.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _habitRef(
          String uid, String habitId) =>
      _userRef(uid).collection('habits').doc(habitId);

  CollectionReference<Map<String, dynamic>> _logs(
          String uid, String habitId) =>
      _habitRef(uid, habitId).collection('logs');

  /// Live log for one day (null when there is no check-in that day).
  Stream<HabitLog?> logStream(String uid, String habitId, String dateKey) {
    return _logs(uid, habitId)
        .doc(dateKey)
        .snapshots()
        .map((doc) => doc.exists ? HabitLog.fromDoc(doc) : null);
  }

  /// Live logs from [fromDateKey] up to today (for the heat map).
  /// Date keys sort like dates, so a doc-ID range is a date range and the
  /// list stays small (about 3 months).
  Stream<List<HabitLog>> logsSinceStream(
    String uid,
    String habitId,
    String fromDateKey,
  ) {
    return _logs(uid, habitId)
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: fromDateKey)
        .snapshots()
        .map((snap) => snap.docs.map(HabitLog.fromDoc).toList());
  }

  /// All logs of a habit, keyed by date key, for the streak calculation.
  Future<Map<String, HabitLog>> _fetchAllLogs(
      String uid, String habitId) async {
    final snap = await _logs(uid, habitId).get();
    return {for (final doc in snap.docs) doc.id: HabitLog.fromDoc(doc)};
  }

  /// Changes TODAY's count for a habit (check in, +1, -1 or undo) in ONE
  /// transaction that also writes:
  /// - the log (doc ID = today's date key; deleted when the count is 0),
  /// - the habit's currentStreak / bestStreak (via computeStreaks),
  /// - the user's totalCheckIns, weeklyScore / weekKey and longestStreak.
  ///
  /// Only today's log can change, so older logs are read once before the
  /// transaction and today's log is read inside it.
  Future<void> changeTodayCount({
    required String uid,
    required String habitId,
    required DateTime now,
    required NextCount nextCount,
  }) async {
    final today = dateKey(now);
    final history = await _fetchAllLogs(uid, habitId);

    await _db.runTransaction<void>((tx) async {
      // ---- Reads (all reads must come before writes) ----
      final habitRef = _habitRef(uid, habitId);
      final logRef = _logs(uid, habitId).doc(today);
      final userRef = _userRef(uid);

      final habitDoc = await tx.get(habitRef);
      if (!habitDoc.exists) throw HabitNotFoundException(habitId);
      final logDoc = await tx.get(logRef);
      final userDoc = await tx.get(userRef);

      final habit = Habit.fromDoc(habitDoc);
      final oldLog = logDoc.exists ? HabitLog.fromDoc(logDoc) : null;
      final oldCount = oldLog?.count ?? 0;
      final newCount =
          clampCount(nextCount(oldCount, habit.dailyTarget), habit.dailyTarget);
      if (newCount == oldCount) return; // nothing to change

      // ---- Log ----
      final newLog = HabitLog(
        dateKey: today,
        count: newCount,
        done: newCount >= habit.dailyTarget, // partial count is not done
      );
      if (newCount == 0) {
        tx.delete(logRef); // undo: no check-in left for today
        history.remove(today);
      } else {
        tx.set(logRef, newLog.toMap()); // updatedAt = serverTimestamp
        history[today] = newLog;
      }

      // ---- Habit streaks ----
      final streaks = computeStreaks(habit, history, now);
      if (streaks.currentStreak != habit.currentStreak ||
          streaks.bestStreak != habit.bestStreak) {
        tx.update(habitRef, {
          'currentStreak': streaks.currentStreak,
          'bestStreak': streaks.bestStreak,
        });
      }

      // ---- User totals (skipped if the profile doc is missing) ----
      if (userDoc.exists) {
        final user = AppUser.fromDoc(userDoc);
        final old = UserStats(
          weeklyScore: user.weeklyScore,
          weekKey: user.weekKey,
          totalCheckIns: user.totalCheckIns,
          longestStreak: user.longestStreak,
        );
        final next = nextUserStats(
          old,
          currentWeekKey: weekKey(now),
          delta: doneDelta(
            wasDone: isLogDone(oldLog, habit.dailyTarget),
            isDone: newLog.done,
          ),
          habitBestStreak: streaks.bestStreak,
        );
        if (!next.sameAs(old)) {
          tx.update(userRef, {
            'weeklyScore': next.weeklyScore,
            'weekKey': next.weekKey,
            'totalCheckIns': next.totalCheckIns,
            'longestStreak': next.longestStreak,
          });
        }
      }
    });
  }

  /// Recalculates a habit's streaks and saves them if they changed.
  /// Used on load: currentStreak is only rewritten on a check-in, so after
  /// a missed day the stored value is too high until we fix it here.
  Future<void> recalculateStreaks({
    required String uid,
    required String habitId,
    required DateTime now,
  }) async {
    final today = dateKey(now);
    final history = await _fetchAllLogs(uid, habitId);

    await _db.runTransaction<void>((tx) async {
      final habitRef = _habitRef(uid, habitId);
      final habitDoc = await tx.get(habitRef);
      if (!habitDoc.exists) return; // deleted meanwhile: nothing to fix
      final logDoc = await tx.get(_logs(uid, habitId).doc(today));

      // Today's log may have changed since the history was read.
      if (logDoc.exists) {
        history[today] = HabitLog.fromDoc(logDoc);
      } else {
        history.remove(today);
      }

      final habit = Habit.fromDoc(habitDoc);
      final streaks = computeStreaks(habit, history, now);
      if (streaks.currentStreak != habit.currentStreak ||
          streaks.bestStreak != habit.bestStreak) {
        tx.update(habitRef, {
          'currentStreak': streaks.currentStreak,
          'bestStreak': streaks.bestStreak,
        });
      }
    });
  }
}
