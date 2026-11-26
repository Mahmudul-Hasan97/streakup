import 'package:cloud_firestore/cloud_firestore.dart';

// Small helpers so every model reads Firestore data the same safe way.
// A missing or wrong-typed field returns a default instead of crashing.

/// Converts a Firestore Timestamp to DateTime.
/// Returns null while a serverTimestamp() write is still pending.
DateTime? readDateTime(Object? value) {
  if (value is Timestamp) return value.toDate();
  return null;
}

int readInt(Object? value, {int fallback = 0}) {
  if (value is num) return value.toInt();
  return fallback;
}

String readString(Object? value, {String fallback = ''}) {
  if (value is String) return value;
  return fallback;
}

bool readBool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  return fallback;
}
