import 'package:flutter/material.dart';

/// Typography definitions for HackMate's three-role technical type system.
abstract final class AppTypography {
  static const String _displayFont = 'Plus Jakarta Sans';
  static const String _bodyFont = 'IBM Plex Sans';
  static const String _monoFont = 'IBM Plex Mono';

  static TextTheme textTheme(Color onSurface, Color onSurfaceVariant) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: _displayFont,
        fontSize: 38,
        fontWeight: FontWeight.w800,
        height: 44 / 38,
        letterSpacing: -0.9,
        color: onSurface,
      ),
      headlineLarge: TextStyle(
        fontFamily: _displayFont,
        fontSize: 28,
        fontWeight: FontWeight.w800,
        height: 34 / 28,
        letterSpacing: -0.5,
        color: onSurface,
      ),
      headlineMedium: TextStyle(
        fontFamily: _displayFont,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 28 / 22,
        letterSpacing: -0.3,
        color: onSurface,
      ),
      titleLarge: TextStyle(
        fontFamily: _displayFont,
        fontSize: 19,
        fontWeight: FontWeight.w700,
        height: 25 / 19,
        letterSpacing: -0.2,
        color: onSurface,
      ),
      titleMedium: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 21 / 15,
        letterSpacing: 0,
        color: onSurface,
      ),
      titleSmall: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 20 / 14,
        letterSpacing: 0,
        color: onSurface,
      ),
      bodyLarge: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 22 / 15,
        letterSpacing: 0,
        color: onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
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
        height: 18 / 14,
        letterSpacing: 0.1,
        color: onSurface,
      ),
      labelMedium: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 16 / 12,
        letterSpacing: 0.2,
        color: onSurfaceVariant,
      ),
      labelSmall: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 14 / 12,
        letterSpacing: 0.3,
        color: onSurfaceVariant,
      ),
    );
  }

  static TextStyle monoMd(Color color) {
    return TextStyle(
      fontFamily: _monoFont,
      fontSize: 13,
      fontWeight: FontWeight.w500,
      height: 18 / 13,
      letterSpacing: 0,
      color: color,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }

  static TextStyle monoSm(Color color) {
    return TextStyle(
      fontFamily: _monoFont,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 16 / 12,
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
        fontWeight: weight,
        letterSpacing: (letterSpacing ?? 0) - 0.2,
      );
}
