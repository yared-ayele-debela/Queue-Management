import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.action,
    this.compact = false,
    this.onPanel = false,
    this.onAccent = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? action;
  final bool compact;
  final bool onPanel;
  final bool onAccent;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = onAccent
        ? t.onAccent
        : (onPanel ? t.onPanel : t.textPrimary);
    final muted = onAccent
        ? t.onAccent.withValues(alpha: 0.78)
        : (onPanel ? t.onPanelMuted : t.textMuted);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpace.x4,
        vertical: compact ? AppSpace.x3 : AppSpace.x6,
      ),
      decoration: BoxDecoration(
        color: onAccent
            ? t.onAccent.withValues(alpha: 0.08)
            : (onPanel ? t.panelInnerSurface : t.secondarySurface),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: onAccent
              ? t.onAccent.withValues(alpha: 0.14)
              : (onPanel ? t.panelBorder : t.border),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null && !compact) ...[
            Icon(icon, size: 28, color: muted),
            const SizedBox(height: AppSpace.x2),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontSize: compact ? 14 : 15,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpace.x1),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: muted,
                  ),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpace.x3),
            action!,
          ],
        ],
      ),
    );
  }
}
