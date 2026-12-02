import 'package:material_ui/material_ui.dart';

// StreakUp's look: "home-game scoreboard".
// Your streak is a score, so stats are shown like a scoreboard:
// team-colour panels (navy -> royal blue) and big, heavy numerals.
//
// Colour roles (same meaning in light and dark):
// - primary   = royal "home" blue: buttons, links, selected tab
// - secondary = scoreboard green: means "done"
// - tertiary  = flame orange: ONLY for streak counts and flames
// - error     = red
// - StreakUpBrand (below) = the scoreboard panel gradient and shadows,
//   read with `StreakUpBrand.of(context)`.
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
  static const double xxxl = 48;

  /// Side padding for a whole screen.
  static const EdgeInsets screen = EdgeInsets.symmetric(horizontal: lg);
}

/// Corner radius scale.
class AppRadius {
  AppRadius._();

  static const double sm = 8; // chips, small tags
  static const double md = 14; // buttons, text fields
  static const double lg = 20; // cards, sheets
  static const double xl = 28; // scoreboard panels, hero cards
  static const double pill = 999; // fully rounded
}

/// Icon sizes, so icons line up across screens.
class AppIconSize {
  AppIconSize._();

  static const double sm = 18; // inside chips and small labels
  static const double md = 24; // default (buttons, list rows, nav bar)
  static const double lg = 32; // stat tiles, empty states
  static const double xl = 48; // hero art
}

/// Animation durations. Check `MediaQuery.disableAnimationsOf(context)`
/// and use [Duration.zero] when the user turned animations off.
class AppMotion {
  AppMotion._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 600);
  static const Curve curve = Curves.easeOutCubic;
}

/// Brand colours that Material's ColorScheme has no slot for:
/// the scoreboard panel gradient, the text on it, and card shadows.
/// Registered on ThemeData, so light and dark mode each get their own.
@immutable
class StreakUpBrand extends ThemeExtension<StreakUpBrand> {
  const StreakUpBrand({
    required this.panelGradient,
    required this.onPanel,
    required this.onPanelMuted,
    required this.panelScore,
    required this.cardShadow,
  });

  /// Background of hero areas (login panel, screen headers).
  final Gradient panelGradient;

  /// Main text on the panel (white).
  final Color onPanel;

  /// Secondary text on the panel: tinted from the panel, not grey.
  final Color onPanelMuted;

  /// Big scoreboard numerals on the panel (bright flame orange, large text
  /// only). Keep it on the darker left/lower part of the gradient: it
  /// passes 3:1 there but not on the light top-right corner.
  final Color panelScore;

  /// Soft, slightly offset shadow for cards.
  final List<BoxShadow> cardShadow;

  /// Shortcut: `StreakUpBrand.of(context).panelGradient`.
  static StreakUpBrand of(BuildContext context) =>
      Theme.of(context).extension<StreakUpBrand>()!;

  static const light = StreakUpBrand(
    panelGradient: LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [Color(0xFF2456D6), Color(0xFF14337F), Color(0xFF0B1F4D)],
      stops: [0, 0.55, 1],
    ),
    onPanel: Color(0xFFFFFFFF),
    onPanelMuted: Color(0xFFC9D6FA),
    panelScore: Color(0xFFFF8A3D),
    cardShadow: [
      BoxShadow(
        color: Color(0x140B1F4D),
        offset: Offset(0, 8),
        blurRadius: 24,
      ),
      BoxShadow(
        color: Color(0x0A0B1F4D),
        offset: Offset(0, 1),
        blurRadius: 3,
      ),
    ],
  );

  static const dark = StreakUpBrand(
    panelGradient: LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [Color(0xFF2149B8), Color(0xFF122C6E), Color(0xFF0A1A42)],
      stops: [0, 0.55, 1],
    ),
    onPanel: Color(0xFFFFFFFF),
    onPanelMuted: Color(0xFFC2CFF5),
    panelScore: Color(0xFFFF9A55),
    cardShadow: [
      BoxShadow(
        color: Color(0x66000000),
        offset: Offset(0, 8),
        blurRadius: 24,
      ),
    ],
  );

  @override
  StreakUpBrand copyWith({
    Gradient? panelGradient,
    Color? onPanel,
    Color? onPanelMuted,
    Color? panelScore,
    List<BoxShadow>? cardShadow,
  }) {
    return StreakUpBrand(
      panelGradient: panelGradient ?? this.panelGradient,
      onPanel: onPanel ?? this.onPanel,
      onPanelMuted: onPanelMuted ?? this.onPanelMuted,
      panelScore: panelScore ?? this.panelScore,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  StreakUpBrand lerp(StreakUpBrand? other, double t) {
    if (other == null) return this;
    return StreakUpBrand(
      panelGradient: Gradient.lerp(panelGradient, other.panelGradient, t)!,
      onPanel: Color.lerp(onPanel, other.onPanel, t)!,
      onPanelMuted: Color.lerp(onPanelMuted, other.onPanelMuted, t)!,
      panelScore: Color.lerp(panelScore, other.panelScore, t)!,
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t)!,
    );
  }
}

/// Light and dark [ThemeData] for MaterialApp.
class AppTheme {
  AppTheme._();

  static const ColorScheme _lightColors = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF1F4FD1),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDCE5FF),
    onPrimaryContainer: Color(0xFF0B1F4D),
    secondary: Color(0xFF17845A),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFD5F2E4),
    onSecondaryContainer: Color(0xFF00391F),
    tertiary: Color(0xFFC2410C),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFFE3D2),
    onTertiaryContainer: Color(0xFF5A1C00),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFE2DE),
    onErrorContainer: Color(0xFF5F0E0E),
    surface: Color(0xFFF2F4F8),
    onSurface: Color(0xFF0E1B3D),
    onSurfaceVariant: Color(0xFF4A5675),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF7F8FC),
    surfaceContainer: Color(0xFFECEFF6),
    surfaceContainerHigh: Color(0xFFE5E9F2),
    surfaceContainerHighest: Color(0xFFDDE2EE),
    outline: Color(0xFF737E9C),
    outlineVariant: Color(0xFFD6DCE8),
    inverseSurface: Color(0xFF0E2A5C), // scoreboard navy (primary button)
    onInverseSurface: Color(0xFFEFF2FA),
    inversePrimary: Color(0xFFAFC4FF),
    shadow: Color(0xFF0B1F4D),
    scrim: Color(0xFF000000),
    surfaceTint: Color(0xFF1F4FD1),
  );

  static const ColorScheme _darkColors = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFAFC4FF),
    onPrimary: Color(0xFF0A2463),
    primaryContainer: Color(0xFF1C3E9E),
    onPrimaryContainer: Color(0xFFDCE5FF),
    secondary: Color(0xFF62D29C),
    onSecondary: Color(0xFF00391F),
    secondaryContainer: Color(0xFF0F4D33),
    onSecondaryContainer: Color(0xFFC9F2DC),
    tertiary: Color(0xFFFF9A5C),
    onTertiary: Color(0xFF4A1700),
    tertiaryContainer: Color(0xFF7A2B05),
    onTertiaryContainer: Color(0xFFFFE3D2),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF8C1D18),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF0A1430),
    onSurface: Color(0xFFE8ECF8),
    onSurfaceVariant: Color(0xFFA9B3D1),
    surfaceContainerLowest: Color(0xFF060E24),
    surfaceContainerLow: Color(0xFF0F1A3A),
    surfaceContainer: Color(0xFF142042),
    surfaceContainerHigh: Color(0xFF1B284D),
    surfaceContainerHighest: Color(0xFF243259),
    outline: Color(0xFF7B86A8),
    outlineVariant: Color(0xFF2C3A62),
    inverseSurface: Color(0xFFE8ECF8),
    onInverseSurface: Color(0xFF0E1B3D),
    inversePrimary: Color(0xFF1F4FD1),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    surfaceTint: Color(0xFFAFC4FF),
  );

  static ThemeData get light => _build(_lightColors, StreakUpBrand.light);
  static ThemeData get dark => _build(_darkColors, StreakUpBrand.dark);

  /// Card colour: white paper in light mode, one step above the
  /// background in dark mode. Used by cards, fields, sheets and nav bar.
  static Color cardColor(ColorScheme colors) =>
      colors.brightness == Brightness.light
          ? colors.surfaceContainerLowest
          : colors.surfaceContainer;

  static ThemeData _build(ColorScheme colors, StreakUpBrand brand) {
    final base = ThemeData(useMaterial3: true, colorScheme: colors);
    final text = _textTheme(base.textTheme, colors);
    final card = cardColor(colors);

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );
    const buttonSize = Size(64, 54); // big enough for a quick thumb tap
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.xl);
    final buttonText = text.labelLarge;

    return base.copyWith(
      extensions: [brand],
      scaffoldBackgroundColor: colors.surface,
      textTheme: text,
      iconTheme: IconThemeData(size: AppIconSize.md, color: colors.onSurface),
      // Smooth, consistent page transitions on every platform.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: card,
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
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 2,
        highlightElevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        extendedTextStyle: buttonText,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.brightness == Brightness.light
            ? colors.surfaceContainerLow
            : colors.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        prefixIconColor: colors.onSurfaceVariant,
        suffixIconColor: colors.onSurfaceVariant,
        border: _fieldBorder(colors.outline),
        enabledBorder: _fieldBorder(colors.outlineVariant),
        focusedBorder: _fieldBorder(colors.primary, width: 2),
        errorBorder: _fieldBorder(colors.error),
        focusedErrorBorder: _fieldBorder(colors.error, width: 2),
        disabledBorder: _fieldBorder(colors.outlineVariant),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: colors.primaryContainer,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? text.labelMedium?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w800,
                )
              : text.labelMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: AppIconSize.md,
            color: states.contains(WidgetState.selected)
                ? colors.onPrimaryContainer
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
        backgroundColor: card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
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
        selectionColor: colors.primary.withValues(alpha: 0.25),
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

  /// Type scale. Roboto (the Android system face), with:
  /// - display: scoreboard numerals, heavy (w900), tight, tabular figures
  ///   so counts don't jiggle when they change
  /// - headline / title: bold section and screen titles
  /// - label: small caps-style labels and buttons
  static TextTheme _textTheme(TextTheme base, ColorScheme colors) {
    const tabular = [FontFeature.tabularFigures()];
    final t = base.apply(
      bodyColor: colors.onSurface,
      displayColor: colors.onSurface,
    );
    return t.copyWith(
      displayLarge: t.displayLarge?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: -2.5,
        height: 1,
        fontFeatures: tabular,
      ),
      displayMedium: t.displayMedium?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: -1.5,
        height: 1,
        fontFeatures: tabular,
      ),
      displaySmall: t.displaySmall?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: -1.0,
        fontFeatures: tabular,
      ),
      headlineLarge: t.headlineLarge?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: -1.0,
      ),
      headlineMedium: t.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      headlineSmall: t.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      titleLarge: t.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      bodyLarge: t.bodyLarge?.copyWith(height: 1.45),
      bodyMedium: t.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
        height: 1.45,
      ),
      bodySmall: t.bodySmall?.copyWith(color: colors.onSurfaceVariant),
      labelLarge: t.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
      labelMedium: t.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      // Tracked caps label that sits above a scoreboard number.
      labelSmall: t.labelSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: 1.4,
        fontFeatures: tabular,
      ),
    );
  }
}
