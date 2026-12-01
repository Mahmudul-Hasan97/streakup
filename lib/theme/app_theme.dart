import 'package:material_ui/material_ui.dart';

// StreakUp's look: "highlighter on a planner page".
// - primary   = deep blue-black ink (calm enough for 7 AM and 1 AM check-ins)
// - secondary = highlighter lime, used to mean "done"
// - tertiary  = ember orange, used only for streak flames / streak counts
// - error     = standard red
// Light mode is cool paper, dark mode is deep ink-navy (not pure black).
// Cards are flat with a thin border: no floating shadows.
// Every text/background pair below passes WCAG AA contrast.
//
// Use the constants in screens instead of magic numbers:
//   padding: const EdgeInsets.all(AppSpacing.lg)
//   borderRadius: BorderRadius.circular(AppRadius.md)

/// Spacing scale (logical pixels). Tight inside a group, generous between groups.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Side padding for a whole screen.
  static const EdgeInsets screen = EdgeInsets.symmetric(horizontal: lg);
}

/// Corner radius scale.
class AppRadius {
  AppRadius._();

  static const double sm = 8; // chips, small tags
  static const double md = 14; // buttons, text fields
  static const double lg = 20; // cards, sheets
  static const double pill = 999; // fully rounded
}

/// Light and dark [ThemeData] for MaterialApp.
class AppTheme {
  AppTheme._();

  static const ColorScheme _lightColors = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF3730C8),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE1DFFF),
    onPrimaryContainer: Color(0xFF16125C),
    secondary: Color(0xFFB8E62E),
    onSecondary: Color(0xFF1F2A00),
    secondaryContainer: Color(0xFFE4F9A6),
    onSecondaryContainer: Color(0xFF253300),
    tertiary: Color(0xFFB8420C),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFFE0D1),
    onTertiaryContainer: Color(0xFF5A1C00),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF5F0E0E),
    surface: Color(0xFFF5F6FB),
    onSurface: Color(0xFF1A1C3D),
    onSurfaceVariant: Color(0xFF4E5275),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF0F1F8),
    surfaceContainer: Color(0xFFEBECF5),
    surfaceContainerHigh: Color(0xFFE4E6F1),
    surfaceContainerHighest: Color(0xFFDDDFEC),
    outline: Color(0xFF767A9C),
    outlineVariant: Color(0xFFD5D7E6),
    inverseSurface: Color(0xFF2C2F52),
    onInverseSurface: Color(0xFFF0F1FA),
    inversePrimary: Color(0xFFB3AFFF),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    surfaceTint: Color(0xFF3730C8),
  );

  static const ColorScheme _darkColors = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFB3AFFF),
    onPrimary: Color(0xFF120E57),
    primaryContainer: Color(0xFF2E28A8),
    onPrimaryContainer: Color(0xFFE1DFFF),
    secondary: Color(0xFFC6F432),
    onSecondary: Color(0xFF1F2A00),
    secondaryContainer: Color(0xFF344700),
    onSecondaryContainer: Color(0xFFE4F9A6),
    tertiary: Color(0xFFFF9A6B),
    onTertiary: Color(0xFF4A1700),
    tertiaryContainer: Color(0xFF7A2B05),
    onTertiaryContainer: Color(0xFFFFE0D1),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF8C1D18),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF121430),
    onSurface: Color(0xFFE6E7F7),
    onSurfaceVariant: Color(0xFFA9ACCB),
    surfaceContainerLowest: Color(0xFF0D0F26),
    surfaceContainerLow: Color(0xFF171A38),
    surfaceContainer: Color(0xFF1B1E3F),
    surfaceContainerHigh: Color(0xFF23274B),
    surfaceContainerHighest: Color(0xFF2C3057),
    outline: Color(0xFF7C80A6),
    outlineVariant: Color(0xFF34385E),
    inverseSurface: Color(0xFFE6E7F7),
    onInverseSurface: Color(0xFF1A1C3D),
    inversePrimary: Color(0xFF3730C8),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    surfaceTint: Color(0xFFB3AFFF),
  );

  static ThemeData get light => _build(_lightColors);
  static ThemeData get dark => _build(_darkColors);

  static ThemeData _build(ColorScheme colors) {
    final isLight = colors.brightness == Brightness.light;
    final base = ThemeData(useMaterial3: true, colorScheme: colors);
    final text = _textTheme(base.textTheme, colors);

    // Cards sit on white paper in light mode, one step above the
    // background in dark mode.
    final cardColor =
        isLight ? colors.surfaceContainerLowest : colors.surfaceContainer;

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );
    const buttonSize = Size(64, 52); // big enough for a quick thumb tap
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.xl);
    final buttonText = text.labelLarge;

    return base.copyWith(
      scaffoldBackgroundColor: colors.surface,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
          side: BorderSide(color: colors.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: buttonShape, textStyle: buttonText),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        border: _fieldBorder(colors.outline),
        enabledBorder: _fieldBorder(colors.outlineVariant),
        focusedBorder: _fieldBorder(colors.primary, width: 2),
        errorBorder: _fieldBorder(colors.error),
        focusedErrorBorder: _fieldBorder(colors.error, width: 2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        indicatorColor: colors.secondary, // highlighter mark on the open tab
        labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colors.onSecondary
                : colors.onSurfaceVariant,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        side: BorderSide(color: colors.outlineVariant),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      dividerTheme: DividerThemeData(color: colors.outlineVariant, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.surfaceContainerHighest,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.primary,
        selectionColor: colors.secondary.withValues(alpha: 0.45),
        selectionHandleColor: colors.primary,
      ),
    );
  }

  static OutlineInputBorder _fieldBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  /// System font with heavier, tighter headings so screens feel energetic.
  /// Numbers in headings use tabular figures so streak counts don't jiggle.
  static TextTheme _textTheme(TextTheme base, ColorScheme colors) {
    const tabular = [FontFeature.tabularFigures()];
    final t = base.apply(
      bodyColor: colors.onSurface,
      displayColor: colors.onSurface,
    );
    return t.copyWith(
      displayLarge: t.displayLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1.5,
        fontFeatures: tabular,
      ),
      displayMedium: t.displayMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1.0,
        fontFeatures: tabular,
      ),
      displaySmall: t.displaySmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        fontFeatures: tabular,
      ),
      headlineLarge: t.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      headlineMedium: t.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      headlineSmall: t.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleLarge: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      bodyMedium: t.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
      bodySmall: t.bodySmall?.copyWith(color: colors.onSurfaceVariant),
      labelLarge: t.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
      labelMedium: t.labelMedium?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}
