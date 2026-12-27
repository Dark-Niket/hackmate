import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';

/// Curated Material 3 Expressive seed palettes when Material You dynamic color
/// is turned off or unavailable (e.g. Windows / Android < 12).
enum AppThemePalette {
  indigo('Indigo', Color(0xFF4338CA)),
  emerald('Emerald', Color(0xFF059669)),
  amber('Amber', Color(0xFFD97706)),
  rose('Rose', Color(0xFFE11D48)),
  cyan('Cyan', Color(0xFF0891B2));

  const AppThemePalette(this.label, this.seed);
  final String label;
  final Color seed;
}

/// Semantic and surface color tokens for HackMate light and dark themes.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  const AppColorTokens({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.onTertiary,
    required this.tertiaryContainer,
    required this.onTertiaryContainer,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.blocked,
    required this.onBlocked,
    required this.blockedContainer,
    required this.onBlockedContainer,
    required this.info,
    required this.onInfo,
    required this.infoContainer,
    required this.onInfoContainer,
    required this.surfaceDim,
    required this.surface,
    required this.surfaceBright,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color tertiary;
  final Color onTertiary;
  final Color tertiaryContainer;
  final Color onTertiaryContainer;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color blocked;
  final Color onBlocked;
  final Color blockedContainer;
  final Color onBlockedContainer;
  final Color info;
  final Color onInfo;
  final Color infoContainer;
  final Color onInfoContainer;
  final Color surfaceDim;
  final Color surface;
  final Color surfaceBright;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;

  static const AppColorTokens light = AppColorTokens(
    primary: Color(0xFF4338CA),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE0E7FF),
    onPrimaryContainer: Color(0xFF1E1B4B),
    secondary: Color(0xFFEA580C),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFFEDD5),
    onSecondaryContainer: Color(0xFF431407),
    tertiary: Color(0xFF0F766E),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFCCFBF1),
    onTertiaryContainer: Color(0xFF042F2E),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    success: Color(0xFF146C43),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFFD1F4E0),
    onSuccessContainer: Color(0xFF083B22),
    warning: Color(0xFF92400E),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFEF3C7),
    onWarningContainer: Color(0xFF451A03),
    blocked: Color(0xFF4B5563),
    onBlocked: Color(0xFFFFFFFF),
    blockedContainer: Color(0xFFE5E7EB),
    onBlockedContainer: Color(0xFF1F2937),
    info: Color(0xFF1E40AF),
    onInfo: Color(0xFFFFFFFF),
    infoContainer: Color(0xFFDBEAFE),
    onInfoContainer: Color(0xFF1E3A8A),
    surfaceDim: Color(0xFFE0DFEC),
    surface: Color(0xFFFAF8FF),
    surfaceBright: Color(0xFFFAF8FF),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF3F2FE),
    surfaceContainer: Color(0xFFEDEDF9),
    surfaceContainerHigh: Color(0xFFE8E7F3),
    surfaceContainerHighest: Color(0xFFE2E1ED),
    onSurface: Color(0xFF1A1B23),
    onSurfaceVariant: Color(0xFF434655),
    outline: Color(0xFF747686),
    outlineVariant: Color(0xFFC4C5D7),
  );

  static const AppColorTokens dark = AppColorTokens(
    primary: Color(0xFFA5B4FC),
    onPrimary: Color(0xFF1E1B4B),
    primaryContainer: Color(0xFF3730A3),
    onPrimaryContainer: Color(0xFFE0E7FF),
    secondary: Color(0xFFFDBA74),
    onSecondary: Color(0xFF431407),
    secondaryContainer: Color(0xFF9A3412),
    onSecondaryContainer: Color(0xFFFFEDD5),
    tertiary: Color(0xFF5EEAD4),
    onTertiary: Color(0xFF042F2E),
    tertiaryContainer: Color(0xFF115E59),
    onTertiaryContainer: Color(0xFFCCFBF1),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    success: Color(0xFF6EE7B7),
    onSuccess: Color(0xFF064E3B),
    successContainer: Color(0xFF065F46),
    onSuccessContainer: Color(0xFFD1FAE5),
    warning: Color(0xFFFCD34D),
    onWarning: Color(0xFF451A03),
    warningContainer: Color(0xFF78350F),
    onWarningContainer: Color(0xFFFEF3C7),
    blocked: Color(0xFF9CA3AF),
    onBlocked: Color(0xFF111827),
    blockedContainer: Color(0xFF374151),
    onBlockedContainer: Color(0xFFF3F4F6),
    info: Color(0xFF93C5FD),
    onInfo: Color(0xFF1E3A8A),
    infoContainer: Color(0xFF1E40AF),
    onInfoContainer: Color(0xFFDBEAFE),
    surfaceDim: Color(0xFF11131B),
    surface: Color(0xFF11131B),
    surfaceBright: Color(0xFF363842),
    surfaceContainerLowest: Color(0xFF0C0E16),
    surfaceContainerLow: Color(0xFF1A1B23),
    surfaceContainer: Color(0xFF1E1F27),
    surfaceContainerHigh: Color(0xFF282932),
    surfaceContainerHighest: Color(0xFF32343E),
    onSurface: Color(0xFFE2E1ED),
    onSurfaceVariant: Color(0xFFC4C5D7),
    outline: Color(0xFF8E90A0),
    outlineVariant: Color(0xFF434655),
  );

  /// Derives [AppColorTokens] from a Material You wallpaper [ColorScheme] or
  /// a seeded scheme, computing a distinct 5-step tonal surface ladder so cards
  /// and grouped rows always stay visually separated.
  factory AppColorTokens.fromColorScheme(
    ColorScheme scheme, {
    required bool isDark,
  }) {
    final fallback = isDark ? AppColorTokens.dark : AppColorTokens.light;
    final seed = scheme.primary;

    final Color surfaceDim;
    final Color surface;
    final Color surfaceBright;
    final Color surfaceContainerLowest;
    final Color surfaceContainerLow;
    final Color surfaceContainer;
    final Color surfaceContainerHigh;
    final Color surfaceContainerHighest;

    if (isDark) {
      surfaceContainerLowest = Color.lerp(const Color(0xFF090B10), seed, 0.02)!;
      surfaceDim = Color.lerp(const Color(0xFF0E1017), seed, 0.04)!;
      surface = Color.lerp(const Color(0xFF101219), seed, 0.04)!;
      surfaceContainerLow = Color.lerp(const Color(0xFF1A1D28), seed, 0.07)!;
      surfaceContainer = Color.lerp(const Color(0xFF222635), seed, 0.10)!;
      surfaceContainerHigh = Color.lerp(const Color(0xFF2C3144), seed, 0.13)!;
      surfaceContainerHighest =
          Color.lerp(const Color(0xFF363C52), seed, 0.16)!;
      surfaceBright = Color.lerp(const Color(0xFF3B4158), seed, 0.18)!;
    } else {
      surfaceContainerLowest = Colors.white;
      surfaceContainerLow = Color.lerp(Colors.white, seed, 0.04)!;
      surface = Color.lerp(const Color(0xFFF3F1FA), seed, 0.05)!;
      surfaceBright = surface;
      surfaceContainer = Color.lerp(const Color(0xFFECEAF6), seed, 0.07)!;
      surfaceContainerHigh = Color.lerp(const Color(0xFFE4E2F0), seed, 0.11)!;
      surfaceContainerHighest =
          Color.lerp(const Color(0xFFDCDAE9), seed, 0.15)!;
      surfaceDim = Color.lerp(const Color(0xFFD5D3E4), seed, 0.17)!;
    }

    return AppColorTokens(
      primary: scheme.primary,
      onPrimary: scheme.onPrimary,
      primaryContainer: scheme.primaryContainer,
      onPrimaryContainer: scheme.onPrimaryContainer,
      secondary: scheme.secondary,
      onSecondary: scheme.onSecondary,
      secondaryContainer: scheme.secondaryContainer,
      onSecondaryContainer: scheme.onSecondaryContainer,
      tertiary: scheme.tertiary,
      onTertiary: scheme.onTertiary,
      tertiaryContainer: scheme.tertiaryContainer,
      onTertiaryContainer: scheme.onTertiaryContainer,
      error: scheme.error,
      onError: scheme.onError,
      errorContainer: scheme.errorContainer,
      onErrorContainer: scheme.onErrorContainer,
      success: fallback.success.harmonizeWith(seed),
      onSuccess: fallback.onSuccess,
      successContainer: fallback.successContainer.harmonizeWith(seed),
      onSuccessContainer: fallback.onSuccessContainer,
      warning: fallback.warning.harmonizeWith(seed),
      onWarning: fallback.onWarning,
      warningContainer: fallback.warningContainer.harmonizeWith(seed),
      onWarningContainer: fallback.onWarningContainer,
      blocked: fallback.blocked,
      onBlocked: fallback.onBlocked,
      blockedContainer: fallback.blockedContainer,
      onBlockedContainer: fallback.onBlockedContainer,
      info: fallback.info.harmonizeWith(seed),
      onInfo: fallback.onInfo,
      infoContainer: fallback.infoContainer.harmonizeWith(seed),
      onInfoContainer: fallback.onInfoContainer,
      surfaceDim: surfaceDim,
      surface: surface,
      surfaceBright: surfaceBright,
      surfaceContainerLowest: surfaceContainerLowest,
      surfaceContainerLow: surfaceContainerLow,
      surfaceContainer: surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh,
      surfaceContainerHighest: surfaceContainerHighest,
      onSurface: scheme.onSurface,
      onSurfaceVariant: scheme.onSurfaceVariant,
      outline: scheme.outline,
      outlineVariant: scheme.outlineVariant,
    );
  }

  /// Generates [AppColorTokens] from a curated seed [Color].
  factory AppColorTokens.fromSeed(
    Color seedColor, {
    required bool isDark,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: isDark ? Brightness.dark : Brightness.light,
    );
    return AppColorTokens.fromColorScheme(scheme, isDark: isDark);
  }

  @override
  AppColorTokens copyWith({
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? secondary,
    Color? onSecondary,
    Color? secondaryContainer,
    Color? onSecondaryContainer,
    Color? tertiary,
    Color? onTertiary,
    Color? tertiaryContainer,
    Color? onTertiaryContainer,
    Color? error,
    Color? onError,
    Color? errorContainer,
    Color? onErrorContainer,
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? blocked,
    Color? onBlocked,
    Color? blockedContainer,
    Color? onBlockedContainer,
    Color? info,
    Color? onInfo,
    Color? infoContainer,
    Color? onInfoContainer,
    Color? surfaceDim,
    Color? surface,
    Color? surfaceBright,
    Color? surfaceContainerLowest,
    Color? surfaceContainerLow,
    Color? surfaceContainer,
    Color? surfaceContainerHigh,
    Color? surfaceContainerHighest,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? outline,
    Color? outlineVariant,
  }) {
    return AppColorTokens(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      secondary: secondary ?? this.secondary,
      onSecondary: onSecondary ?? this.onSecondary,
      secondaryContainer: secondaryContainer ?? this.secondaryContainer,
      onSecondaryContainer: onSecondaryContainer ?? this.onSecondaryContainer,
      tertiary: tertiary ?? this.tertiary,
      onTertiary: onTertiary ?? this.onTertiary,
      tertiaryContainer: tertiaryContainer ?? this.tertiaryContainer,
      onTertiaryContainer: onTertiaryContainer ?? this.onTertiaryContainer,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      errorContainer: errorContainer ?? this.errorContainer,
      onErrorContainer: onErrorContainer ?? this.onErrorContainer,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      blocked: blocked ?? this.blocked,
      onBlocked: onBlocked ?? this.onBlocked,
      blockedContainer: blockedContainer ?? this.blockedContainer,
      onBlockedContainer: onBlockedContainer ?? this.onBlockedContainer,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
      infoContainer: infoContainer ?? this.infoContainer,
      onInfoContainer: onInfoContainer ?? this.onInfoContainer,
      surfaceDim: surfaceDim ?? this.surfaceDim,
      surface: surface ?? this.surface,
      surfaceBright: surfaceBright ?? this.surfaceBright,
      surfaceContainerLowest:
          surfaceContainerLowest ?? this.surfaceContainerLowest,
      surfaceContainerLow: surfaceContainerLow ?? this.surfaceContainerLow,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh ?? this.surfaceContainerHigh,
      surfaceContainerHighest:
          surfaceContainerHighest ?? this.surfaceContainerHighest,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
      outline: outline ?? this.outline,
      outlineVariant: outlineVariant ?? this.outlineVariant,
    );
  }

  @override
  AppColorTokens lerp(ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) {
      return this;
    }
    return AppColorTokens(
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryContainer:
          Color.lerp(primaryContainer, other.primaryContainer, t)!,
      onPrimaryContainer:
          Color.lerp(onPrimaryContainer, other.onPrimaryContainer, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      onSecondary: Color.lerp(onSecondary, other.onSecondary, t)!,
      secondaryContainer:
          Color.lerp(secondaryContainer, other.secondaryContainer, t)!,
      onSecondaryContainer:
          Color.lerp(onSecondaryContainer, other.onSecondaryContainer, t)!,
      tertiary: Color.lerp(tertiary, other.tertiary, t)!,
      onTertiary: Color.lerp(onTertiary, other.onTertiary, t)!,
      tertiaryContainer:
          Color.lerp(tertiaryContainer, other.tertiaryContainer, t)!,
      onTertiaryContainer:
          Color.lerp(onTertiaryContainer, other.onTertiaryContainer, t)!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      errorContainer: Color.lerp(errorContainer, other.errorContainer, t)!,
      onErrorContainer:
          Color.lerp(onErrorContainer, other.onErrorContainer, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      blocked: Color.lerp(blocked, other.blocked, t)!,
      onBlocked: Color.lerp(onBlocked, other.onBlocked, t)!,
      blockedContainer:
          Color.lerp(blockedContainer, other.blockedContainer, t)!,
      onBlockedContainer:
          Color.lerp(onBlockedContainer, other.onBlockedContainer, t)!,
      info: Color.lerp(info, other.info, t)!,
      onInfo: Color.lerp(onInfo, other.onInfo, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      onInfoContainer: Color.lerp(onInfoContainer, other.onInfoContainer, t)!,
      surfaceDim: Color.lerp(surfaceDim, other.surfaceDim, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceBright: Color.lerp(surfaceBright, other.surfaceBright, t)!,
      surfaceContainerLowest:
          Color.lerp(surfaceContainerLowest, other.surfaceContainerLowest, t)!,
      surfaceContainerLow:
          Color.lerp(surfaceContainerLow, other.surfaceContainerLow, t)!,
      surfaceContainer:
          Color.lerp(surfaceContainer, other.surfaceContainer, t)!,
      surfaceContainerHigh:
          Color.lerp(surfaceContainerHigh, other.surfaceContainerHigh, t)!,
      surfaceContainerHighest: Color.lerp(
        surfaceContainerHighest,
        other.surfaceContainerHighest,
        t,
      )!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceVariant:
          Color.lerp(onSurfaceVariant, other.onSurfaceVariant, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      outlineVariant: Color.lerp(outlineVariant, other.outlineVariant, t)!,
    );
  }
}

/// Convenience accessor for [AppColorTokens] from [BuildContext].
extension AppColorContext on BuildContext {
  AppColorTokens get colors => Theme.of(this).extension<AppColorTokens>()!;
}
