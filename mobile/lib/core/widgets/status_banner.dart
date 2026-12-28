import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum StatusBannerTone { success, warning, error, offline }

class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.message,
    this.title,
    this.tone = StatusBannerTone.warning,
    this.action,
    this.onDismiss,
  });

  final String message;
  final String? title;
  final StatusBannerTone tone;
  final Widget? action;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    final Color bg;
    final Color fg;
    final Color borderColor;
    final IconData icon;

    switch (tone) {
      case StatusBannerTone.success:
        bg = t.successSurface;
        fg = t.onSuccessSurface;
        borderColor = t.success.withValues(alpha: 0.35);
        icon = Icons.check_circle_outline_rounded;
      case StatusBannerTone.error:
        bg = t.errorSurface;
        fg = t.onErrorSurface;
        borderColor = t.error.withValues(alpha: 0.35);
        icon = Icons.error_outline_rounded;
      case StatusBannerTone.warning:
        bg = t.warningSurface;
        fg = t.onWarningSurface;
        borderColor = t.onWarningSurface.withValues(alpha: 0.18);
        icon = Icons.warning_amber_rounded;
      case StatusBannerTone.offline:
        bg = t.secondarySurface;
        fg = t.textPrimary;
        borderColor = t.border;
        icon = Icons.wifi_off_rounded;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.x4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 20, color: fg),
          ),
          const SizedBox(width: AppSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: fg,
                        ),
                  ),
                  const SizedBox(height: AppSpace.x1),
                ],
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        color: fg,
                      ),
                ),
                if (action != null) ...[
                  const SizedBox(height: AppSpace.x3),
                  action!,
                ],
              ],
            ),
          ),
          if (onDismiss != null)
            IconButton(
              tooltip: 'Dismiss',
              onPressed: onDismiss,
              color: fg,
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
        ],
      ),
    );
  }
}
