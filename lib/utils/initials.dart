/// Up to two capital letters for an avatar, e.g. "Jannat Ferdous" -> "JF".
/// Uses the first letter of the first and last word. Empty or blank
/// names (a deleted user, for example) give "?" so the UI never breaks.
String initialsOf(String name) {
  final words =
      name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  final first = words.first.substring(0, 1);
  if (words.length == 1) return first.toUpperCase();
  final last = words.last.substring(0, 1);
  return (first + last).toUpperCase();
}
