import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 640,
    this.padding = const EdgeInsets.all(AppSpace.x4),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

enum StatusPillTone { neutral, success, warning, error, panel, onAccent }

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.tone = StatusPillTone.neutral,
    this.showDot = false,
    this.icon,
  });

  final String label;
  final StatusPillTone tone;
  final bool showDot;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    final Color bg;
    final Color fg;
    final Color borderColor;
    final Color dotColor;

    switch (tone) {
      case StatusPillTone.neutral:
        bg = t.secondarySurface;
        fg = t.textPrimary;
        borderColor = t.border;
        dotColor = t.textMuted;
      case StatusPillTone.success:
        bg = t.successSurface;
        fg = t.onSuccessSurface;
        borderColor = t.success.withValues(alpha: 0.35);
        dotColor = t.success;
      case StatusPillTone.warning:
        bg = t.warningSurface;
        fg = t.onWarningSurface;
        borderColor = t.onWarningSurface.withValues(alpha: 0.2);
        dotColor = t.onWarningSurface;
      case StatusPillTone.error:
        bg = t.errorSurface;
        fg = t.onErrorSurface;
        borderColor = t.error.withValues(alpha: 0.35);
        dotColor = t.error;
      case StatusPillTone.panel:
        bg = t.panelInnerSurface;
        fg = t.onPanel;
        borderColor = t.panelBorder;
        dotColor = t.accent;
      case StatusPillTone.onAccent:
        bg = t.onAccent.withValues(alpha: 0.12);
        fg = t.onAccent;
        borderColor = t.onAccent.withValues(alpha: 0.22);
        dotColor = t.onAccent;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
