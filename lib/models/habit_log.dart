import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_utils.dart';

/// One day's check-in: /users/{userId}/habits/{habitId}/logs/{dateKey}
/// The doc ID is the local date key (e.g. 2026-10-10), so there can only
/// ever be one log per habit per day.
class HabitLog {
  final String dateKey; // = doc ID
  final int count;
  final bool done; // true only when count >= the habit's dailyTarget
  final DateTime? updatedAt;

  const HabitLog({
    required this.dateKey,
    this.count = 0,
    this.done = false,
    this.updatedAt,
  });

  factory HabitLog.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return HabitLog(
      dateKey: doc.id,
      count: readInt(data['count']),
      done: readBool(data['done']),
      updatedAt: readDateTime(data['updatedAt']),
    );
  }

  /// updatedAt is always set by the server.
  Map<String, dynamic> toMap() => {
        'count': count,
        'done': done,
        'updatedAt': FieldValue.serverTimestamp(),
      };
}
