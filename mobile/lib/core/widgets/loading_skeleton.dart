import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Clean static loading placeholder blocks (no decorative shimmer animations).
class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.radius = AppRadius.card,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: 'Loading',
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: t.skeleton,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

class CardLoadingSkeleton extends StatelessWidget {
  const CardLoadingSkeleton({super.key, this.lines = 3});

  final int lines;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(AppSpace.x5),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LoadingSkeleton(width: 140, height: 18, radius: 8),
          const SizedBox(height: AppSpace.x3),
          for (var i = 0; i < lines; i++) ...[
            LoadingSkeleton(
              width: i == lines - 1 ? 180 : double.infinity,
              height: 14,
              radius: 8,
            ),
            if (i < lines - 1) const SizedBox(height: AppSpace.x2),
          ],
        ],
      ),
    );
  }
}
