import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum AppCardTone { surface, secondary, panel, accent }

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.tone = AppCardTone.surface,
    this.padding = const EdgeInsets.all(AppSpace.x5),
    this.radius = AppRadius.card,
    this.borderColor,
    this.borderWidth = 1,
    this.onTap,
  });

  final Widget child;
  final AppCardTone tone;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;
  final double borderWidth;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    final Color bg;
    final Color effectiveBorder;

    switch (tone) {
      case AppCardTone.surface:
        bg = t.surface;
        effectiveBorder = borderColor ?? t.border;
      case AppCardTone.secondary:
        bg = t.secondarySurface;
        effectiveBorder = borderColor ?? t.border;
      case AppCardTone.panel:
        bg = t.panelSurface;
        effectiveBorder = borderColor ?? t.panelBorder;
      case AppCardTone.accent:
        bg = t.accent;
        effectiveBorder = borderColor ?? t.accent;
    }

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: effectiveBorder, width: borderWidth),
    );

    if (onTap != null) {
      return Material(
        color: bg,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      );
    }

    return Material(
      color: bg,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}
