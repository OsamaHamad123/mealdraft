import 'package:material_ui/material_ui.dart';
import 'package:mealdraft/core/theme/enamel_colors.dart';

abstract final class AppTheme {
  static const _cobalt = Color(0xFF1B3FA0);

  static const bodyFont = 'Barlow';
  static const headingFont = 'Barlow Semi Condensed';

  /// For calories and amounts: equal-width digits line up in columns.
  static const numberFeatures = [FontFeature.tabularFigures()];

  static ThemeData light() => _build(
    // fromSeed fills every role, so no widget falls back to an unreadable
    // default. The colours that make the enamel look are set by hand.
    ColorScheme.fromSeed(
      seedColor: _cobalt,
      primary: _cobalt,
      primaryContainer: const Color(0xFFD9E3FA),
      onPrimaryContainer: const Color(0xFF12296B),
      secondary: const Color(0xFF455273),
      secondaryContainer: const Color(0xFFD9E3FA),
      onSecondaryContainer: const Color(0xFF12296B),
      error: const Color(0xFFB3261E),
      // Soft on purpose. A problem here is never an emergency.
      errorContainer: const Color(0xFFF8E4DF),
      onErrorContainer: const Color(0xFF6B1D14),
      surface: const Color(0xFFEEF2F7),
      onSurface: const Color(0xFF14203D),
      onSurfaceVariant: const Color(0xFF4A5773),
      surfaceContainerLowest: const Color(0xFFFFFFFF),
      surfaceContainer: const Color(0xFFFFFFFF),
      outline: const Color(0xFF6B7790),
      outlineVariant: const Color(0xFFCBD4E2),
    ),
    EnamelColors.light,
  );

  static ThemeData dark() => _build(
    ColorScheme.fromSeed(
      seedColor: _cobalt,
      brightness: Brightness.dark,
      primary: const Color(0xFFA9C1FF),
      onPrimary: const Color(0xFF0E1B47),
      primaryContainer: const Color(0xFF2A3E7D),
      onPrimaryContainer: const Color(0xFFDCE6FF),
      secondary: const Color(0xFFB6C2DF),
      secondaryContainer: const Color(0xFF2A3E7D),
      onSecondaryContainer: const Color(0xFFDCE6FF),
      error: const Color(0xFFFFB4AB),
      errorContainer: const Color(0xFF38243F),
      onErrorContainer: const Color(0xFFFFDAD4),
      surface: const Color(0xFF0D1533),
      onSurface: const Color(0xFFE9EEFB),
      onSurfaceVariant: const Color(0xFFB0BCD9),
      surfaceContainerLowest: const Color(0xFF141F45),
      surfaceContainer: const Color(0xFF141F45),
      outline: const Color(0xFF7F8DB3),
      outlineVariant: const Color(0xFF2C3B6E),
    ),
    EnamelColors.dark,
  );

  static ThemeData _build(ColorScheme scheme, EnamelColors enamel) {
    final base = ThemeData(
      colorScheme: scheme,
      fontFamily: bodyFont,
      extensions: [enamel],
    );
    final text = base.textTheme;
    const heading = TextStyle(
      fontFamily: headingFont,
      fontWeight: FontWeight.w600,
    );
    const label = TextStyle(
      fontFamily: bodyFont,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text.copyWith(
        displaySmall: text.displaySmall?.merge(heading),
        headlineMedium: text.headlineMedium?.merge(heading),
        headlineSmall: text.headlineSmall?.merge(heading),
        titleLarge: text.titleLarge?.merge(heading),
        bodyLarge: text.bodyLarge?.copyWith(height: 1.5, letterSpacing: 0),
        bodyMedium: text.bodyMedium?.copyWith(height: 1.5, letterSpacing: 0),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: scheme.outline),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: label.copyWith(fontSize: 17),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: label.copyWith(fontSize: 17),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.primaryContainer,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.primaryContainer,
        selectedLabelTextStyle: label.copyWith(color: scheme.onSurface),
        unselectedLabelTextStyle: label.copyWith(
          fontWeight: FontWeight.w500,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
