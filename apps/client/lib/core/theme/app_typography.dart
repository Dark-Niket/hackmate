import 'package:flutter/material.dart';

/// Material 3 Expressive typography definitions with high legibility and
/// emphasized display/headline hierarchy.
abstract final class AppTypography {
  static TextTheme textTheme(Color onSurface, Color onSurfaceVariant) {
    return TextTheme(
      displayLarge: TextStyle(
        fontSize: 40,
        fontWeight: FontWeight.w800,
        height: 46 / 40,
        letterSpacing: -1.0,
        color: onSurface,
      ),
      headlineLarge: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        height: 36 / 30,
        letterSpacing: -0.6,
        color: onSurface,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 30 / 24,
        letterSpacing: -0.4,
        color: onSurface,
      ),
      titleLarge: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        height: 27 / 21,
        letterSpacing: -0.2,
        color: onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 22 / 16,
        letterSpacing: 0,
        color: onSurface,
      ),
      titleSmall: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 21 / 15,
        letterSpacing: 0,
        color: onSurface,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 24 / 16,
        letterSpacing: 0,
        color: onSurface,
      ),
      bodyMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 22 / 15,
        letterSpacing: 0,
        color: onSurface,
      ),
      bodySmall: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        height: 19 / 13.5,
        letterSpacing: 0,
        color: onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 20 / 15,
        letterSpacing: 0.1,
        color: onSurface,
      ),
      labelMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 17 / 13,
        letterSpacing: 0.2,
        color: onSurfaceVariant,
      ),
      labelSmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 15 / 12,
        letterSpacing: 0.3,
        color: onSurfaceVariant,
      ),
    );
  }

  static TextStyle monoMd(Color color) {
    return TextStyle(
      fontFamily: 'monospace',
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
      fontFamily: 'monospace',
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
        fontWeight: weight,
        letterSpacing: (letterSpacing ?? 0) - 0.2,
      );
}
