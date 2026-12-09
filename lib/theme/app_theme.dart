import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// =====================================================================
// Design tokens: "Courier Label Scanner" Material 3 design system
// =====================================================================

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double page = 16;
}

class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double full = 9999;
}

/// Success green: only for detected-tag indicators and verified checks.
@immutable
class SuccessColors extends ThemeExtension<SuccessColors> {
  final Color success;
  final Color onSuccess;
  final Color container;
  final Color onContainer;

  const SuccessColors({
    required this.success,
    required this.onSuccess,
    required this.container,
    required this.onContainer,
  });

  @override
  SuccessColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? container,
    Color? onContainer,
  }) =>
      SuccessColors(
        success: success ?? this.success,
        onSuccess: onSuccess ?? this.onSuccess,
        container: container ?? this.container,
        onContainer: onContainer ?? this.onContainer,
      );

  @override
  SuccessColors lerp(ThemeExtension<SuccessColors>? other, double t) {
    if (other is! SuccessColors) return this;
    return SuccessColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      container: Color.lerp(container, other.container, t)!,
      onContainer: Color.lerp(onContainer, other.onContainer, t)!,
    );
  }
}

/// Shortcut: `context.success.success`, `context.success.container` ...
extension SuccessColorsX on BuildContext {
  SuccessColors get success => Theme.of(this).extension<SuccessColors>()!;
}

class AppText {
  /// Roboto Mono 13/20, for raw OCR text and identifiers.
  static TextStyle mono(BuildContext context) => GoogleFonts.robotoMono(
    fontSize: 13,
    height: 20 / 13,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    color: Theme.of(context).colorScheme.onSurface,
  );
}

// =====================================================================
// Theme
// =====================================================================
class AppTheme {
  // ---------------- Light ----------------
  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF3F51B5),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDEE0FF),
    onPrimaryContainer: Color(0xFF00105C),
    secondary: Color(0xFF565C84),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE2E4F6),
    onSecondaryContainer: Color(0xFF12183D),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    surface: Color(0xFFF8F9FC),
    onSurface: Color(0xFF1A1B22),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF4F2FC),
    surfaceContainer: Color(0xFFEFEDF6),
    surfaceContainerHigh: Color(0xFFE9E7F0),
    surfaceContainerHighest: Color(0xFFE3E1EA),
    onSurfaceVariant: Color(0xFF454652),
    outline: Color(0xFF757684),
    outlineVariant: Color(0xFFC5C5D4),
    inverseSurface: Color(0xFF2F3037),
    onInverseSurface: Color(0xFFF2EFF9),
    inversePrimary: Color(0xFFBAC3FF),
    surfaceTint: Colors.transparent,
  );

  static const _lightSuccess = SuccessColors(
    success: Color(0xFF1B7A3E),
    onSuccess: Color(0xFFFFFFFF),
    container: Color(0xFFDDF6E4),
    onContainer: Color(0xFF0B4620),
  );

  // ---------------- Dark ----------------
  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFBAC3FF),
    onPrimary: Color(0xFF08218A),
    primaryContainer: Color(0xFF3F51B5),
    onPrimaryContainer: Color(0xFFFFFFFF),
    secondary: Color(0xFFBEC4F2),
    onSecondary: Color(0xFF272E53),
    secondaryContainer: Color(0xFF3E446B),
    onSecondaryContainer: Color(0xFFDEE0FF),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF121319),
    onSurface: Color(0xFFE3E1EA),
    surfaceContainerLowest: Color(0xFF0D0E14),
    surfaceContainerLow: Color(0xFF1A1B22),
    surfaceContainer: Color(0xFF1F1F26),
    surfaceContainerHigh: Color(0xFF292930),
    surfaceContainerHighest: Color(0xFF34343B),
    onSurfaceVariant: Color(0xFFC5C5D4),
    outline: Color(0xFF8F909E),
    outlineVariant: Color(0xFF454652),
    inverseSurface: Color(0xFFE3E1EA),
    onInverseSurface: Color(0xFF2F3037),
    inversePrimary: Color(0xFF3F51B5),
    surfaceTint: Colors.transparent,
  );

  // The design system defines success for light mode only; these dark values
  // are derived to keep the same roles with enough contrast.
  static const _darkSuccess = SuccessColors(
    success: Color(0xFF7FDC9A),
    onSuccess: Color(0xFF00391A),
    container: Color(0xFF0B4620),
    onContainer: Color(0xFFDDF6E4),
  );

  static ThemeData get light => _build(_lightScheme, _lightSuccess);
  static ThemeData get dark => _build(_darkScheme, _darkSuccess);

  // ---------------- Typography ----------------
  static TextStyle _ts(double size, FontWeight w, double line, double ls) =>
      TextStyle(
        fontSize: size,
        fontWeight: w,
        height: line / size,
        letterSpacing: ls,
      );

  static final TextTheme _textTheme = TextTheme(
    headlineMedium: _ts(28, FontWeight.w500, 36, -0.2),
    headlineSmall: _ts(22, FontWeight.w500, 28, 0),
    titleLarge: _ts(20, FontWeight.w500, 28, 0),
    titleMedium: _ts(16, FontWeight.w500, 24, 0.15),
    titleSmall: _ts(14, FontWeight.w500, 20, 0.1),
    bodyLarge: _ts(16, FontWeight.w400, 24, 0.25),
    bodyMedium: _ts(14, FontWeight.w400, 20, 0.25),
    bodySmall: _ts(12, FontWeight.w400, 16, 0.4),
    labelLarge: _ts(14, FontWeight.w500, 20, 0.1),
    labelMedium: _ts(12, FontWeight.w500, 16, 0.5),
    labelSmall: _ts(11, FontWeight.w500, 16, 0.5),
  );

  static ThemeData _build(ColorScheme cs, SuccessColors success) {
    final text = GoogleFonts.robotoTextTheme(_textTheme)
        .apply(bodyColor: cs.onSurface, displayColor: cs.onSurface);

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: cs.surface,
      textTheme: text,
      extensions: [success],
      dividerTheme: DividerThemeData(
        color: cs.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: buttonShape,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: buttonShape,
          side: BorderSide(color: cs.outline),
          textStyle: text.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cs.surfaceContainerLowest,
        labelStyle: text.labelLarge,
        shape: StadiumBorder(side: BorderSide(color: cs.outlineVariant)),
        side: BorderSide(color: cs.outlineVariant),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: cs.primary,
        linearTrackColor: cs.primaryContainer,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: cs.inverseSurface,
        contentTextStyle:
        text.bodyMedium?.copyWith(color: cs.onInverseSurface),
        actionTextColor: cs.inversePrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }
}