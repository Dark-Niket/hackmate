import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'expressive_widgets.dart';

/// Material 3 Expressive tonal surface card with zero drop shadow.
///
/// Uses tonal surface layering by default; only draws a border when
/// [borderColor] is explicitly provided (e.g. overdue or error emphasis).
class HackMateCard extends StatelessWidget {
  const HackMateCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.borderColor,
    this.backgroundColor,
    this.borderRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final AppColorTokens colors = context.colors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color background = backgroundColor ??
        (isDark ? colors.surfaceContainerLow : colors.surfaceContainerLowest);
    final BorderRadius radius =
        borderRadius ?? BorderRadius.circular(AppRadius.lg);

    final Widget content = Padding(
      padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
      child: child,
    );

    final card = Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: borderColor != null
            ? BorderSide(color: borderColor!, width: 1.5)
            : BorderSide.none,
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

    return onTap != null
        ? ExpressivePressable(onTap: onTap, child: card)
        : card;
  }
}
