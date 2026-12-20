import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Standard HackMate surface card with a crisp 1px border and zero drop shadow.
class HackMateCard extends StatelessWidget {
  const HackMateCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final AppColorTokens colors = context.colors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color background =
        isDark ? colors.surfaceContainerLow : colors.surfaceContainerLowest;
    final BorderRadius radius = BorderRadius.circular(AppRadius.md);

    final Widget content = Padding(
      padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
      child: child,
    );

    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: borderColor ?? colors.outlineVariant,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: content,
            )
          : content,
    );
  }
}
