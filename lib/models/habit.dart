import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_utils.dart';

/// A habit: /users/{userId}/habits/{habitId}
class Habit {
  final String id; // = doc ID
  final String name;
  final String icon;
  final String colorHex;
  final List<int> scheduleDays; // 1 = Monday ... 7 = Sunday
  final int dailyTarget; // 1 for simple habits
  final int currentStreak;
  final int bestStreak;
  final bool archived;
  final DateTime? createdAt;

  const Habit({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorHex,
    this.scheduleDays = everyDay,
    this.dailyTarget = 1,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.archived = false,
    this.createdAt,
  });

  static const List<int> everyDay = [1, 2, 3, 4, 5, 6, 7];

  /// True if the habit is scheduled on the weekday of [day].
  bool isScheduledOn(DateTime day) => scheduleDays.contains(day.weekday);

  /// True if the habit should appear in the Today list on [day].
  bool isDueOn(DateTime day) => !archived && isScheduledOn(day);

  factory Habit.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawDays = data['scheduleDays'];
    final days = rawDays is List
        ? rawDays.whereType<num>().map((d) => d.toInt()).toList()
        : <int>[];
    return Habit(
      id: doc.id,
      name: readString(data['name']),
      icon: readString(data['icon']),
      colorHex: readString(data['colorHex']),
      // An empty or missing schedule falls back to every day.
      scheduleDays: days.isEmpty ? everyDay : days,
      dailyTarget: readInt(data['dailyTarget'], fallback: 1),
      currentStreak: readInt(data['currentStreak']),
      bestStreak: readInt(data['bestStreak']),
      archived: readBool(data['archived']),
      createdAt: readDateTime(data['createdAt']),
    );
  }

  /// Map for creating the document. createdAt is set by the server.
  Map<String, dynamic> toMap() => {
        'name': name,
        'icon': icon,
        'colorHex': colorHex,
        'scheduleDays': scheduleDays,
        'dailyTarget': dailyTarget,
        'currentStreak': currentStreak,
        'bestStreak': bestStreak,
        'archived': archived,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
