import 'package:flutter/material.dart';

/// Material 3 Expressive typography definitions using bundled Plus Jakarta Sans
/// (Display/Emphasized), Inter (UI/Body), and JetBrains Mono (tabular figures).
abstract final class AppTypography {
  static const String _displayFont = 'Plus Jakarta Sans';
  static const String _bodyFont = 'Inter';
  static const String _monoFont = 'JetBrains Mono';

  static TextTheme textTheme(Color onSurface, Color onSurfaceVariant) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: _displayFont,
        fontSize: 40,
        fontWeight: FontWeight.w800,
        height: 46 / 40,
        letterSpacing: -1.0,
        color: onSurface,
      ),
      headlineLarge: TextStyle(
        fontFamily: _displayFont,
        fontSize: 30,
        fontWeight: FontWeight.w800,
        height: 36 / 30,
        letterSpacing: -0.6,
        color: onSurface,
      ),
      headlineMedium: TextStyle(
        fontFamily: _displayFont,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 30 / 24,
        letterSpacing: -0.4,
        color: onSurface,
      ),
      titleLarge: TextStyle(
        fontFamily: _displayFont,
        fontSize: 21,
        fontWeight: FontWeight.w700,
        height: 27 / 21,
        letterSpacing: -0.2,
        color: onSurface,
      ),
      titleMedium: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 22 / 16,
        letterSpacing: 0,
        color: onSurface,
      ),
      titleSmall: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 21 / 15,
        letterSpacing: 0,
        color: onSurface,
      ),
      bodyLarge: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 24 / 16,
        letterSpacing: 0,
        color: onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 22 / 15,
        letterSpacing: 0,
        color: onSurface,
      ),
      bodySmall: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 18 / 13,
        letterSpacing: 0,
        color: onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 19 / 14,
        letterSpacing: 0.1,
        color: onSurface,
      ),
      labelMedium: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 17 / 13,
        letterSpacing: 0.1,
        color: onSurfaceVariant,
      ),
      labelSmall: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 15 / 12,
        letterSpacing: 0.2,
        color: onSurfaceVariant,
      ),
    );
  }

  static TextStyle displayEmphasized(Color color, {double size = 32}) {
    return TextStyle(
      fontFamily: _displayFont,
      fontSize: size,
      fontWeight: FontWeight.w800,
      height: 1.15,
      letterSpacing: -0.7,
      color: color,
    );
  }

  static TextStyle monoMd(Color color) {
    return TextStyle(
      fontFamily: _monoFont,
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      height: 19 / 13.5,
      letterSpacing: 0,
      color: color,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }

  static TextStyle monoSm(Color color) {
    return TextStyle(
      fontFamily: _monoFont,
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      height: 17 / 12.5,
      letterSpacing: 0,
      color: color,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }
}

/// Material 3 Expressive typography helpers for emphasized weights and tabular
/// figures on countdowns, metrics, and progress indicators.
extension ExpressiveTextStyle on TextStyle {
  TextStyle tabular() => copyWith(
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      );

  TextStyle emphasized({FontWeight weight = FontWeight.w800}) => copyWith(
        fontFamily: 'Plus Jakarta Sans',
        fontWeight: weight,
        letterSpacing: (letterSpacing ?? 0) - 0.2,
      );
}
