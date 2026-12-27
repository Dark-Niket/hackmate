import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_spacing.dart';

/// Tactile Material 3 Expressive press-scale wrapper (`0.97` squeeze on press,
/// spatial spring-back on release). Respects reduced-motion settings.
class ExpressivePressable extends StatefulWidget {
  const ExpressivePressable({
    super.key,
    required this.child,
    this.onTap,
  });

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<ExpressivePressable> createState() => _ExpressivePressableState();
}

class _ExpressivePressableState extends State<ExpressivePressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: (!disableAnimations && _pressed) ? 0.985 : 1.0,
        duration: AppMotion.duration(
          context,
          const Duration(milliseconds: 120),
        ),
        curve: AppMotion.curve(context, AppMotion.effectsCurve),
        child: widget.child,
      ),
    );
  }
}

/// Squircle tonal icon medallion for Material 3 Expressive rows and headers.
class ExpressiveIconBadge extends StatelessWidget {
  const ExpressiveIconBadge({
    super.key,
    required this.icon,
    this.backgroundColor,
    this.iconColor,
    this.size = 44.0,
    this.iconSize = 22.0,
  });

  final IconData icon;
  final Color? backgroundColor;
  final Color? iconColor;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? cs.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: iconColor ?? cs.onPrimaryContainer,
      ),
    );
  }
}

/// Material 3 Expressive grouped list container.
///
/// Replaces `Divider`-separated lists with `2px` gaps and asymmetric outer/inner
/// corner radii (`AppShapes.groupedItem`).
class ExpressiveGroupedSection extends StatelessWidget {
  const ExpressiveGroupedSection({
    super.key,
    required this.children,
    this.backgroundColor,
  });

  final List<Widget> children;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tileColor = backgroundColor ??
        (isDark ? colors.surfaceContainerLow : colors.surfaceContainerLowest);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.groupedGap),
          Material(
            color: tileColor,
            shape: RoundedRectangleBorder(
              borderRadius: AppShapes.groupedItem(i, children.length),
            ),
            clipBehavior: Clip.antiAlias,
            child: children[i],
          ),
        ],
      ],
    );
  }
}

/// Interactive pill that morphs its corner radius and tonal fill with
/// Material 3 Expressive spatial physics when selected.
class ExpressiveTogglePill extends StatelessWidget {
  const ExpressiveTogglePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(
      selected ? AppRadius.full : AppRadius.md,
    );

    return AnimatedContainer(
      duration: AppMotion.duration(context, AppMotion.standardDuration),
      curve: AppMotion.curve(context, AppMotion.spatialCurve),
      decoration: BoxDecoration(
        color: selected
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerHighest,
        borderRadius: radius,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm + 2,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: selected
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: selected
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurfaceVariant,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating Material 3 Expressive pill toolbar for bottom-anchored actions.
class ExpressiveFloatingToolbar extends StatelessWidget {
  const ExpressiveFloatingToolbar({
    super.key,
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Material(
          color: colorScheme.surfaceContainerHigh,
          elevation: 3,
          shadowColor: colorScheme.shadow.withValues(alpha: 0.18),
          shape: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

/// Material 3 Expressive linear wavy progress indicator.
class ExpressiveWavyProgressIndicator extends StatelessWidget {
  const ExpressiveWavyProgressIndicator({
    super.key,
    required this.value,
    this.height = 10.0,
    this.color,
    this.trackColor,
  });

  /// Progress between `0.0` and `1.0`.
  final double value;
  final double height;
  final Color? color;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _WavyProgressPainter(
          progress: value.clamp(0.0, 1.0),
          activeColor: color ?? colorScheme.primary,
          trackColor: trackColor ?? colorScheme.surfaceContainerHighest,
        ),
      ),
    );
  }
}

class _WavyProgressPainter extends CustomPainter {
  _WavyProgressPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double centerY = size.height / 2;
    final double splitX = size.width * progress;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    if (splitX < size.width) {
      canvas.drawLine(
        Offset(math.min(size.width, splitX + 4), centerY),
        Offset(size.width, centerY),
        trackPaint,
      );
    }

    if (progress <= 0.0) return;

    final activePaint = Paint()
      ..color = activeColor
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    const double wavelength = 18.0;
    final double amplitude = math.min(3.0, size.height * 0.3);
    path.moveTo(0, centerY);
    for (double x = 0; x <= splitX; x += 2.0) {
      final double y =
          centerY + math.sin((x / wavelength) * 2 * math.pi) * amplitude;
      path.lineTo(x, y);
    }
    canvas.drawPath(path, activePaint);
  }

  @override
  bool shouldRepaint(covariant _WavyProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}
