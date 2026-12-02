import 'package:material_ui/material_ui.dart';

import '../utils/initials.dart';

/// Round avatar showing a person's initials on a colour picked from their
/// name, so the same friend always gets the same colour.
/// A missing name shows "?" (e.g. "Unknown user").
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  // Each colour is dark enough for white text (WCAG AA).
  static const List<Color> _palette = [
    Color(0xFF1F4FD1), // home blue
    Color(0xFF0E7C66), // teal
    Color(0xFF7A3FD1), // violet
    Color(0xFFB42357), // raspberry
    Color(0xFF8A5A00), // amber brown
    Color(0xFF2E6B1F), // green
    Color(0xFF0B5C8F), // ocean
  ];

  Color _colorFor(String text) {
    // Sum of character codes: stable across runs (String.hashCode is not).
    final sum = text.toLowerCase().codeUnits.fold<int>(0, (a, b) => a + b);
    return _palette[sum % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    return Semantics(
      label: trimmed.isEmpty ? 'Unknown user' : trimmed,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _colorFor(trimmed),
          shape: BoxShape.circle,
        ),
        child: Text(
          initialsOf(trimmed),
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.38,
            height: 1,
          ),
        ),
      ),
    );
  }
}
