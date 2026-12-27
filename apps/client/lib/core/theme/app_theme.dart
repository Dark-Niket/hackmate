import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Material 3 Expressive theme factory for HackMate light and dark modes.
abstract final class AppTheme {
  static ThemeData light({
    ColorScheme? dynamicScheme,
    AppThemePalette palette = AppThemePalette.indigo,
  }) =>
      _buildTheme(
        brightness: Brightness.light,
        tokens: dynamicScheme != null
            ? AppColorTokens.fromColorScheme(dynamicScheme, isDark: false)
            : (palette == AppThemePalette.indigo
                ? AppColorTokens.light
                : AppColorTokens.fromSeed(palette.seed, isDark: false)),
      );

  static ThemeData dark({
    ColorScheme? dynamicScheme,
    AppThemePalette palette = AppThemePalette.indigo,
  }) =>
      _buildTheme(
        brightness: Brightness.dark,
        tokens: dynamicScheme != null
            ? AppColorTokens.fromColorScheme(dynamicScheme, isDark: true)
            : (palette == AppThemePalette.indigo
                ? AppColorTokens.dark
                : AppColorTokens.fromSeed(palette.seed, isDark: true)),
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required AppColorTokens tokens,
  }) {
    final bool isDark = brightness == Brightness.dark;
    final Color cardSurface =
        isDark ? tokens.surfaceContainerLow : tokens.surfaceContainerLowest;
    final TextTheme textTheme = AppTypography.textTheme(
      tokens.onSurface,
      tokens.onSurfaceVariant,
    );

    final ColorScheme colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.primary,
      onPrimary: tokens.onPrimary,
      primaryContainer: tokens.primaryContainer,
      onPrimaryContainer: tokens.onPrimaryContainer,
      secondary: tokens.secondary,
      onSecondary: tokens.onSecondary,
      secondaryContainer: tokens.secondaryContainer,
      onSecondaryContainer: tokens.onSecondaryContainer,
      tertiary: tokens.tertiary,
      onTertiary: tokens.onTertiary,
      tertiaryContainer: tokens.tertiaryContainer,
      onTertiaryContainer: tokens.onTertiaryContainer,
      error: tokens.error,
      onError: tokens.onError,
      errorContainer: tokens.errorContainer,
      onErrorContainer: tokens.onErrorContainer,
      surfaceDim: tokens.surfaceDim,
      surface: tokens.surface,
      surfaceBright: tokens.surfaceBright,
      onSurface: tokens.onSurface,
      onSurfaceVariant: tokens.onSurfaceVariant,
      outline: tokens.outline,
      outlineVariant: tokens.outlineVariant,
      surfaceContainerLowest: tokens.surfaceContainerLowest,
      surfaceContainerLow: tokens.surfaceContainerLow,
      surfaceContainer: tokens.surfaceContainer,
      surfaceContainerHigh: tokens.surfaceContainerHigh,
      surfaceContainerHighest: tokens.surfaceContainerHighest,
    );

    final OutlineInputBorder defaultInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide.none,
    );

    const transitions = PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.surface,
      pageTransitionsTheme: transitions,
      textTheme: textTheme,
      iconTheme: IconThemeData(
        color: tokens.onSurfaceVariant,
        fill: 0.0,
        weight: 400,
        opticalSize: 24,
      ),
      dividerTheme: DividerThemeData(
        color: tokens.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.surface,
        foregroundColor: tokens.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle:
            textTheme.titleLarge?.emphasized(weight: FontWeight.w800),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 86,
        backgroundColor: tokens.surfaceContainer,
        indicatorColor: tokens.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            fill: selected ? 1.0 : 0.0,
            weight: selected ? 600 : 400,
            opticalSize: 24,
            color: selected
                ? tokens.onSecondaryContainer
                : tokens.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStatePropertyAll<TextStyle?>(
          textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: tokens.surfaceContainerLow,
        indicatorColor: tokens.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        selectedIconTheme: IconThemeData(color: tokens.onSecondaryContainer),
        unselectedIconTheme: IconThemeData(color: tokens.onSurfaceVariant),
      ),
      cardTheme: CardTheme(
        color: cardSurface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: tokens.surfaceContainerHigh,
        selectedColor: tokens.primaryContainer,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll<OutlinedBorder>(
            StadiumBorder(),
          ),
          side: WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: tokens.outlineVariant),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: defaultInputBorder,
        enabledBorder: defaultInputBorder,
        disabledBorder: defaultInputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.error, width: 2),
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: tokens.onSurfaceVariant,
        ),
        labelStyle: textTheme.labelMedium,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          side: BorderSide(color: tokens.outlineVariant, width: 1),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tokens.primaryContainer,
        foregroundColor: tokens.onPrimaryContainer,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[tokens],
    );
  }
}
