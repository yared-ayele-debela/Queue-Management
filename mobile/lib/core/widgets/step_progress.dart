import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class StepProgress extends StatelessWidget {
  const StepProgress({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.stepLabels,
  });

  final int currentStep;
  final int totalSteps;
  final List<String> stepLabels;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Step $currentStep of $totalSteps',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTypography.tabular,
                    color: t.textPrimary,
                  ),
            ),
            if (currentStep >= 1 && currentStep <= stepLabels.length)
              Text(
                stepLabels[currentStep - 1],
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        const SizedBox(height: AppSpace.x2),
        Row(
          children: [
            for (var i = 1; i <= totalSteps; i++) ...[
              Expanded(
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: i <= currentStep ? t.accent : t.secondarySurface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: i <= currentStep
                          ? t.onAccent.withValues(alpha: 0.2)
                          : t.border,
                    ),
                  ),
                ),
              ),
              if (i < totalSteps) const SizedBox(width: AppSpace.x2),
            ],
          ],
        ),
      ],
    );
  }
}
