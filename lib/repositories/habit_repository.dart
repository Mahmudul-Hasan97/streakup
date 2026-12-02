import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/habit.dart';

/// The ONLY place that reads or writes /users/{uid}/habits.
/// Check-ins (logs) live in CheckInRepository.
class HabitRepository {
  HabitRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Habits are loaded this many at a time ("Load more" adds another page).
  static const int pageSize = 30;

  /// Logs are deleted in batches of this size (Firestore allows 500 writes
  /// per batch; 400 leaves room to spare).
  static const int deleteBatchSize = 400;

  CollectionReference<Map<String, dynamic>> _habits(String uid) =>
      _db.collection('users').doc(uid).collection('habits');

  /// Live list of the user's habits (archived ones included), oldest first,
  /// at most [limit] of them.
  Stream<List<Habit>> habitsStream(String uid, {int limit = pageSize}) {
    return _habits(uid)
        .orderBy('createdAt')
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(Habit.fromDoc).toList());
  }

  /// Creates a habit. createdAt is set by the server (see Habit.toMap).
  Future<void> createHabit(String uid, Habit habit) {
    return _habits(uid).add(habit.toMap());
  }

  /// Edits the user-editable fields. Streaks and createdAt are not touched.
  /// Throws 'not-found' if the habit was deleted meanwhile.
  Future<void> updateHabit(
    String uid,
    String habitId, {
    required String name,
    required String icon,
    required String colorHex,
    required List<int> scheduleDays,
    required int dailyTarget,
  }) {
    return _habits(uid).doc(habitId).update({
      'name': name,
      'icon': icon,
      'colorHex': colorHex,
      'scheduleDays': scheduleDays,
      'dailyTarget': dailyTarget,
    });
  }

  /// Archive hides the habit but keeps its history.
  Future<void> setArchived(String uid, String habitId, bool archived) {
    return _habits(uid).doc(habitId).update({'archived': archived});
  }

  /// Deletes all logs in batches of [deleteBatchSize], then the habit.
  /// Logs are read from the SERVER so none are missed because the local
  /// cache is incomplete; offline this throws 'unavailable' instead.
  Future<void> deleteHabit(String uid, String habitId) async {
    final habitRef = _habits(uid).doc(habitId);
    final logs = habitRef.collection('logs');

    while (true) {
      final snap = await logs
          .limit(deleteBatchSize)
          .get(const GetOptions(source: Source.server));
      if (snap.docs.isEmpty) break;

      final batch = _db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      if (snap.docs.length < deleteBatchSize) break; // that was the last one
    }

    await habitRef.delete();
  }
}
