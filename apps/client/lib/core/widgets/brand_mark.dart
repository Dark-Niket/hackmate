import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Geometric bracket-and-node brand mark (`[·→·]`) for HackMate.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 24,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final AppColorTokens colors = context.colors;

    return Semantics(
      label: 'HackMate',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _BrandMarkPainter(
            bracketColor: colors.onSurface,
            accentColor: colors.primary,
          ),
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({
    required this.bracketColor,
    required this.accentColor,
  });

  final Color bracketColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double strokeWidth = (w * 0.085).clamp(1.5, 3.0);

    final Paint bracketPaint = Paint()
      ..color = bracketColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter;

    final double top = h * 0.2;
    final double bottom = h * 0.8;
    final double bracketDepth = w * 0.14;

    // Left bracket '['
    final Path leftBracket = Path()
      ..moveTo(w * 0.08 + bracketDepth, top)
      ..lineTo(w * 0.08, top)
      ..lineTo(w * 0.08, bottom)
      ..lineTo(w * 0.08 + bracketDepth, bottom);
    canvas.drawPath(leftBracket, bracketPaint);

    // Right bracket ']'
    final Path rightBracket = Path()
      ..moveTo(w * 0.92 - bracketDepth, top)
      ..lineTo(w * 0.92, top)
      ..lineTo(w * 0.92, bottom)
      ..lineTo(w * 0.92 - bracketDepth, bottom);
    canvas.drawPath(rightBracket, bracketPaint);

    // Two nodes and connecting handoff arrow '·→·'
    final double midY = h * 0.5;
    final double leftNodeX = w * 0.30;
    final double rightNodeX = w * 0.70;
    final double nodeRadius = (w * 0.065).clamp(1.5, 3.5);

    final Paint nodePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(leftNodeX, midY), nodeRadius, nodePaint);
    canvas.drawCircle(Offset(rightNodeX, midY), nodeRadius, nodePaint);

    final Paint arrowPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double arrowStart = leftNodeX + nodeRadius + w * 0.04;
    final double arrowEnd = rightNodeX - nodeRadius - w * 0.04;
    final double headSize = w * 0.09;

    canvas.drawLine(
      Offset(arrowStart, midY),
      Offset(arrowEnd, midY),
      arrowPaint,
    );

    final Path arrowHead = Path()
      ..moveTo(arrowEnd - headSize, midY - headSize * 0.8)
      ..lineTo(arrowEnd, midY)
      ..lineTo(arrowEnd - headSize, midY + headSize * 0.8);
    canvas.drawPath(arrowHead, arrowPaint);
  }

  @override
  bool shouldRepaint(_BrandMarkPainter oldDelegate) {
    return oldDelegate.bracketColor != bracketColor ||
        oldDelegate.accentColor != accentColor;
  }
}
