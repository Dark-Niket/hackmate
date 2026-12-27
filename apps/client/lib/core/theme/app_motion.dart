import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Material 3 Expressive motion physics tokens.
///
/// Separates spatial springs (bounds, corners, layout morphs) from critically
/// damped effects transitions (color, opacity, scrims) and respects reduced
/// motion preferences.
abstract final class AppMotion {
  /// Bouncy spatial spring for interactive pill morphs, FAB menus, and cards.
  static const SpringDescription spatialExpressive = SpringDescription(
    mass: 1.0,
    stiffness: 380.0,
    damping: 24.0,
  );

  /// Standard spatial spring for sheets, dialogs, and navigation transitions.
  static const SpringDescription spatialStandard = SpringDescription(
    mass: 1.0,
    stiffness: 500.0,
    damping: 32.0,
  );

  /// Spatial curve approximating M3 Expressive fast-overshoot settle.
  static const Curve spatialCurve = Curves.easeOutBack;

  /// Critically damped curve for color, alpha, and state-layer effects.
  static const Curve effectsCurve = Curves.easeOutCubic;

  static const Duration fastDuration = Duration(milliseconds: 180);
  static const Duration standardDuration = Duration(milliseconds: 280);
  static const Duration expressiveDuration = Duration(milliseconds: 360);

  /// Returns [Duration.zero] when system animations are disabled.
  static Duration duration(BuildContext context, Duration preferred) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : preferred;
  }

  /// Returns [Curves.linear] when animations are disabled.
  static Curve curve(BuildContext context, Curve preferred) {
    return MediaQuery.disableAnimationsOf(context) ? Curves.linear : preferred;
  }
}
