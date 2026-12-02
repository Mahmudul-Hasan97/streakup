import 'package:firebase_core/firebase_core.dart' show FirebaseException;

import 'auth_errors.dart' show msgNetwork, msgUnknown;

// Short messages for errors from the habit / check-in data layer.

/// Thrown when a habit was deleted (e.g. on another device) while this
/// screen still showed it.
class HabitNotFoundException implements Exception {
  final String habitId;
  const HabitNotFoundException(this.habitId);

  @override
  String toString() => 'HabitNotFoundException: $habitId';
}

const String msgHabitMissing = 'This habit no longer exists.';
const String msgPermission = 'You are not allowed to do that.';

/// Friendly message for any error thrown while reading or writing data.
String dataErrorMessage(Object error) {
  if (error is HabitNotFoundException) return msgHabitMissing;
  if (error is FirebaseException) {
    switch (error.code) {
      case 'unavailable':
      case 'deadline-exceeded':
      case 'network-request-failed':
        return msgNetwork;
      case 'not-found':
        return msgHabitMissing;
      case 'permission-denied':
        return msgPermission;
    }
  }
  return msgUnknown;
}
