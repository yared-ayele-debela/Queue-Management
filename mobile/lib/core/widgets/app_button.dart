import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum AppButtonVariant { primary, accent, secondary, text, destructive }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.expand = false,
    this.compact = false,
    this.onPanel = false,
    this.onAccent = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool loading;
  final bool expand;
  final bool compact;
  final bool onPanel;
  final bool onAccent;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final minHeight = compact ? 44.0 : 48.0;
    final effectiveOnPressed = loading ? null : onPressed;

    Color bg;
    Color fg;
    BorderSide? side;

    switch (variant) {
      case AppButtonVariant.primary:
        if (onAccent) {
          bg = t.dark;
          fg = t.onDark;
        } else if (onPanel) {
          bg = t.accent;
          fg = t.onAccent;
        } else if (isDarkTheme) {
          bg = t.accent;
          fg = t.onAccent;
        } else {
          bg = t.dark;
          fg = t.onDark;
        }
      case AppButtonVariant.accent:
        bg = t.accent;
        fg = t.onAccent;
      case AppButtonVariant.secondary:
        if (onAccent) {
          bg = t.surface;
          fg = t.dark;
          side = BorderSide(color: t.dark.withValues(alpha: 0.25));
        } else if (onPanel) {
          bg = t.panelInnerSurface;
          fg = t.onPanel;
          side = BorderSide(color: t.panelBorder);
        } else {
          bg = t.surface;
          fg = t.textPrimary;
          side = BorderSide(color: t.border);
        }
      case AppButtonVariant.text:
        bg = Colors.transparent;
        fg = onAccent
            ? t.onAccent
            : (onPanel ? t.onPanel : t.textPrimary);
      case AppButtonVariant.destructive:
        if (onAccent) {
          bg = t.surface;
          fg = t.error;
          side = BorderSide(color: t.error.withValues(alpha: 0.45));
        } else if (onPanel) {
          bg = t.panelInnerSurface;
          fg = t.error;
          side = BorderSide(color: t.error.withValues(alpha: 0.55));
        } else {
          bg = t.errorSurface;
          fg = t.onErrorSurface;
          side = BorderSide(color: t.error.withValues(alpha: 0.35));
        }
    }

    final child = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: compact ? 16 : 18),
                const SizedBox(width: AppSpace.x2),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          );

    final style = ButtonStyle(
      minimumSize: WidgetStateProperty.all(
        Size(expand ? double.infinity : 44, minHeight),
      ),
      padding: WidgetStateProperty.all(
        EdgeInsets.symmetric(
          horizontal: compact ? AppSpace.x3 : AppSpace.x5,
          vertical: compact ? AppSpace.x2 : AppSpace.x3,
        ),
      ),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (variant == AppButtonVariant.text) return Colors.transparent;
        if (states.contains(WidgetState.disabled)) {
          return bg.withValues(alpha: 0.45);
        }
        return bg;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return fg.withValues(alpha: 0.55);
        }
        return fg;
      }),
      side: side != null ? WidgetStateProperty.all(side) : null,
      elevation: WidgetStateProperty.all(0),
      shape: WidgetStateProperty.all(const StadiumBorder()),
      textStyle: WidgetStateProperty.all(
        TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: compact ? 13.5 : 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    final button = variant == AppButtonVariant.text
        ? TextButton(
            onPressed: effectiveOnPressed,
            style: style,
            child: child,
          )
        : ElevatedButton(
            onPressed: effectiveOnPressed,
            style: style,
            child: child,
          );

    if (expand) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}
