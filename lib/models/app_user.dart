import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_utils.dart';

/// A user profile: /users/{userId}
/// The password is NEVER stored here — only Firebase Auth handles it.
class AppUser {
  final String id; // = doc ID = Firebase Auth uid
  final String name;
  final String username; // unique, lowercase
  final String email;
  final DateTime? createdAt;
  final int weeklyScore;
  final String weekKey; // e.g. 2026-W41
  final int totalCheckIns;
  final int longestStreak;

  const AppUser({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    this.createdAt,
    this.weeklyScore = 0,
    this.weekKey = '',
    this.totalCheckIns = 0,
    this.longestStreak = 0,
  });

  /// Shown when a user document is missing or deleted.
  static const String unknownName = 'Unknown user';

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return AppUser(
      id: doc.id,
      name: readString(data['name'], fallback: unknownName),
      username: readString(data['username']),
      email: readString(data['email']),
      createdAt: readDateTime(data['createdAt']),
      weeklyScore: readInt(data['weeklyScore']),
      weekKey: readString(data['weekKey']),
      totalCheckIns: readInt(data['totalCheckIns']),
      longestStreak: readInt(data['longestStreak']),
    );
  }

  /// Map for creating the document. createdAt is set by the server.
  Map<String, dynamic> toMap() => {
        'name': name,
        'username': username,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
        'weeklyScore': weeklyScore,
        'weekKey': weekKey,
        'totalCheckIns': totalCheckIns,
        'longestStreak': longestStreak,
      };
}
