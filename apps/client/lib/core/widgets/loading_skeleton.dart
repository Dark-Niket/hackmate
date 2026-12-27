import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Static tonal placeholder list for loading states without decorative pulsing.
class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({
    super.key,
    this.height = 72,
    this.count = 3,
  });

  final double height;
  final int count;

  @override
  Widget build(BuildContext context) {
    final AppColorTokens colors = context.colors;

    return Semantics(
      label: 'Loading',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List<Widget>.generate(count, (int index) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: index < count - 1 ? AppSpacing.md : 0,
            ),
            child: Container(
              height: height,
              width: double.infinity,
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: colors.outlineVariant,
                  width: 1,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
