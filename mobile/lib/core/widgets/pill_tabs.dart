import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class PillTabItem<T> {
  const PillTabItem({required this.value, required this.label});

  final T value;
  final String label;
}

class PillTabs<T> extends StatelessWidget {
  const PillTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final List<PillTabItem<T>> items;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedBg = isDark ? t.accent : t.dark;
    final selectedFg = isDark ? t.onAccent : t.onDark;

    return Container(
      padding: const EdgeInsets.all(AppSpace.x1),
      decoration: BoxDecoration(
        color: t.secondarySurface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: items.map((item) {
          final isSelected = item.value == selected;
          return Expanded(
            child: Semantics(
              selected: isSelected,
              button: true,
              child: Material(
                color: isSelected ? selectedBg : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onSelected(item.value),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.x3,
                      vertical: AppSpace.x2,
                    ),
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTypography.tabular,
                            color: isSelected ? selectedFg : t.textPrimary,
                          ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
