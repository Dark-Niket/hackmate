import 'package:flutter/material.dart';

/// Spacing constants based on a 4px grid with 8px primary rhythm.
abstract final class AppSpacing {
  static const double groupedGap = 2.0;
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double section = 32.0;
}

/// Material 3 Expressive corner radius tokens for surfaces, cards, and pills.
abstract final class AppRadius {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 14.0;
  static const double lg = 20.0;
  static const double xl = 28.0;
  static const double xlIncreased = 32.0;
  static const double xxl = 48.0;
  static const double full = 9999.0;
}

/// Material 3 Expressive asymmetric shape helpers for grouped lists.
abstract final class AppShapes {
  /// Returns outer-rounded / inner-tight [BorderRadius] for an item in a
  /// grouped list separated by [AppSpacing.groupedGap] (`2px`).
  static BorderRadius groupedItem(
    int index,
    int count, {
    double outer = AppRadius.lg,
    double inner = AppRadius.xs,
  }) {
    if (count <= 1) {
      return BorderRadius.circular(outer);
    }
    if (index == 0) {
      return BorderRadius.vertical(
        top: Radius.circular(outer),
        bottom: Radius.circular(inner),
      );
    }
    if (index == count - 1) {
      return BorderRadius.vertical(
        top: Radius.circular(inner),
        bottom: Radius.circular(outer),
      );
    }
    return BorderRadius.circular(inner);
  }
}

/// Responsive layout breakpoints.
abstract final class AppBreakpoints {
  static const double desktop = 840.0;
}
