import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class StatRing extends StatelessWidget {
  const StatRing({
    super.key,
    required this.count,
    required this.label,
    required this.ringColor,
    required this.trackColor,
    required this.textColor,
    required this.mutedColor,
    this.progress,
    this.size = 56,
  });

  final int count;
  final String label;
  final Color ringColor;
  final Color trackColor;
  final Color textColor;
  final Color mutedColor;
  final double? progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fillRatio = (progress ?? (count > 0 ? math.min(1.0, count / 5.0) : 0.0))
        .clamp(0.0, 1.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(
              progress: fillRatio,
              ringColor: ringColor,
              trackColor: trackColor,
            ),
            child: Center(
              child: Text(
                '$count',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTypography.tabular,
                  color: textColor,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.x2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: mutedColor,
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.ringColor,
    required this.trackColor,
  });

  final double progress;
  final Color ringColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - stroke) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final arcPaint = Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;

      final sweep = 2 * math.pi * math.max(progress, 0.14);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) {
    return old.progress != progress ||
        old.ringColor != ringColor ||
        old.trackColor != trackColor;
  }
}
