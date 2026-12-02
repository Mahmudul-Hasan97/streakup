// Form validators. Each returns an error message, or null when valid,
// so they plug straight into TextFormField.validator.
// All text is trimmed before checking — except passwords (see below).

const int maxNameLength = 50;
const int minUsernameLength = 3;
const int maxUsernameLength = 15;
const int maxEmailLength = 100;
const int minPasswordLength = 6;
const int maxPasswordLength = 128;
const int maxHabitNameLength = 40;

final RegExp _usernamePattern = RegExp(r'^[a-z0-9_]+$');
final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Trimmed, lowercase username — use this before saving or searching.
String normalizeUsername(String value) => value.trim().toLowerCase();

String? validateName(String? value) {
  final name = (value ?? '').trim();
  if (name.isEmpty) return 'Please enter your name.';
  if (name.length > maxNameLength) {
    return 'Name must be at most $maxNameLength characters.';
  }
  return null;
}

String? validateUsername(String? value) {
  final username = normalizeUsername(value ?? '');
  if (username.isEmpty) return 'Please choose a username.';
  if (username.length < minUsernameLength ||
      username.length > maxUsernameLength) {
    return 'Username must be $minUsernameLength-$maxUsernameLength characters.';
  }
  if (!_usernamePattern.hasMatch(username)) {
    return 'Use only letters a-z, numbers 0-9 and _.';
  }
  return null;
}

String? validateEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return 'Please enter your email.';
  if (email.length > maxEmailLength) {
    return 'Email must be at most $maxEmailLength characters.';
  }
  if (!_emailPattern.hasMatch(email)) return 'Please enter a valid email.';
  return null;
}

/// Passwords are NOT trimmed (that would silently change them).
/// Leading or trailing spaces are rejected instead.
String? validatePassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) return 'Please enter a password.';
  if (password != password.trim()) {
    return 'Password cannot start or end with a space.';
  }
  if (password.length < minPasswordLength) {
    return 'Password must be at least $minPasswordLength characters.';
  }
  if (password.length > maxPasswordLength) {
    return 'Password must be at most $maxPasswordLength characters.';
  }
  return null;
}

String? validateHabitName(String? value) {
  final name = (value ?? '').trim();
  if (name.isEmpty) return 'Please enter a habit name.';
  if (name.length > maxHabitNameLength) {
    return 'Habit name must be at most $maxHabitNameLength characters.';
  }
  return null;
}

const int minDailyTarget = 1;
const int maxDailyTarget = 100;

String? validateDailyTarget(int? value) {
  if (value == null) return 'Please enter a daily target.';
  if (value < minDailyTarget || value > maxDailyTarget) {
    return 'Daily target must be $minDailyTarget-$maxDailyTarget.';
  }
  return null;
}

/// Weekdays: 1 = Monday ... 7 = Sunday. At least one day is required.
String? validateScheduleDays(List<int> days) {
  if (days.isEmpty) return 'Pick at least one day.';
  if (days.any((d) => d < 1 || d > 7)) return 'Invalid weekday.';
  return null;
}

/// Removes duplicates and sorts, e.g. [5, 1, 1] -> [1, 5].
List<int> normalizeScheduleDays(List<int> days) => days.toSet().toList()..sort();
