import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hackmate/core/theme/app_colors.dart';
import 'package:hackmate/core/theme/app_spacing.dart';

double _contrastRatio(Color fg, Color bg) {
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Material 3 Expressive theme audit', () {
    test('light and dark schemes meet WCAG AA contrast (>= 4.5)', () {
      for (final tokens in [AppColorTokens.light, AppColorTokens.dark]) {
        final pairs = <(String, Color, Color)>[
          ('onSurface / surface', tokens.onSurface, tokens.surface),
          (
            'onSurface / surfaceContainerLow',
            tokens.onSurface,
            tokens.surfaceContainerLow,
          ),
          (
            'onSurface / surfaceContainerHigh',
            tokens.onSurface,
            tokens.surfaceContainerHigh,
          ),
          (
            'onSurfaceVariant / surfaceContainer',
            tokens.onSurfaceVariant,
            tokens.surfaceContainer,
          ),
          ('onPrimary / primary', tokens.onPrimary, tokens.primary),
          (
            'onPrimaryContainer / primaryContainer',
            tokens.onPrimaryContainer,
            tokens.primaryContainer,
          ),
          (
            'onSecondaryContainer / secondaryContainer',
            tokens.onSecondaryContainer,
            tokens.secondaryContainer,
          ),
          (
            'onTertiaryContainer / tertiaryContainer',
            tokens.onTertiaryContainer,
            tokens.tertiaryContainer,
          ),
          (
            'onErrorContainer / errorContainer',
            tokens.onErrorContainer,
            tokens.errorContainer,
          ),
        ];

        for (final (label, fg, bg) in pairs) {
          final ratio = _contrastRatio(fg, bg);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '$label contrast ratio was $ratio',
          );
        }
      }
    });

    test('surfaceContainer tonal ladder is monotonic', () {
      final darkLuminances = [
        AppColorTokens.dark.surfaceContainerLowest.computeLuminance(),
        AppColorTokens.dark.surfaceContainerLow.computeLuminance(),
        AppColorTokens.dark.surfaceContainer.computeLuminance(),
        AppColorTokens.dark.surfaceContainerHigh.computeLuminance(),
        AppColorTokens.dark.surfaceContainerHighest.computeLuminance(),
      ];
      for (var i = 0; i < darkLuminances.length - 1; i++) {
        expect(
          darkLuminances[i],
          lessThanOrEqualTo(darkLuminances[i + 1]),
          reason: 'Dark surface ladder must increase in luminance',
        );
      }

      final lightLuminances = [
        AppColorTokens.light.surfaceContainerLowest.computeLuminance(),
        AppColorTokens.light.surfaceContainerLow.computeLuminance(),
        AppColorTokens.light.surfaceContainer.computeLuminance(),
        AppColorTokens.light.surfaceContainerHigh.computeLuminance(),
        AppColorTokens.light.surfaceContainerHighest.computeLuminance(),
      ];
      for (var i = 0; i < lightLuminances.length - 1; i++) {
        expect(
          lightLuminances[i],
          greaterThanOrEqualTo(lightLuminances[i + 1]),
          reason: 'Light surface ladder must decrease in luminance',
        );
      }
    });

    test('groupedItem shapes produce asymmetric outer/inner corners', () {
      final first = AppShapes.groupedItem(0, 3);
      final middle = AppShapes.groupedItem(1, 3);
      final last = AppShapes.groupedItem(2, 3);

      expect(first.topLeft.x, AppRadius.lg);
      expect(first.bottomLeft.x, AppRadius.xs);
      expect(middle.topLeft.x, AppRadius.xs);
      expect(middle.bottomLeft.x, AppRadius.xs);
      expect(last.topLeft.x, AppRadius.xs);
      expect(last.bottomLeft.x, AppRadius.lg);
    });
  });
}
