import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Semantic tone for [StatusBadge].
enum StatusTone {
  primary,
  success,
  warning,
  danger,
  blocked,
  info,
  neutral,
}

/// Compact pill badge that pairs a semantic color with an explicit label and optional icon.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final AppColorTokens colors = context.colors;
    final _BadgePalette palette = _paletteForTone(tone, colors);
    final TextStyle? labelStyle = Theme.of(context).textTheme.labelSmall;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(
              icon,
              size: 13,
              color: palette.foreground,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: labelStyle?.copyWith(color: palette.foreground),
          ),
        ],
      ),
    );
  }

  _BadgePalette _paletteForTone(StatusTone tone, AppColorTokens colors) {
    return switch (tone) {
      StatusTone.primary => _BadgePalette(
          background: colors.primaryContainer,
          foreground: colors.onPrimaryContainer,
        ),
      StatusTone.success => _BadgePalette(
          background: colors.successContainer,
          foreground: colors.onSuccessContainer,
        ),
      StatusTone.warning => _BadgePalette(
          background: colors.warningContainer,
          foreground: colors.onWarningContainer,
        ),
      StatusTone.danger => _BadgePalette(
          background: colors.errorContainer,
          foreground: colors.onErrorContainer,
        ),
      StatusTone.blocked => _BadgePalette(
          background: colors.blockedContainer,
          foreground: colors.onBlockedContainer,
        ),
      StatusTone.info => _BadgePalette(
          background: colors.infoContainer,
          foreground: colors.onInfoContainer,
        ),
      StatusTone.neutral => _BadgePalette(
          background: colors.surfaceContainerHigh,
          foreground: colors.onSurfaceVariant,
        ),
    };
  }
}

class _BadgePalette {
  const _BadgePalette({
    required this.background,
    required this.foreground,
  });

  final Color background;
  final Color foreground;
}
