import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Displays days remaining until `exam_date` with Final Sprint highlight <= 14d.
class CountdownPill extends StatelessWidget {
  const CountdownPill({super.key, required this.daysLeft});

  final int daysLeft;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isSprint = daysLeft <= 14;
    final accent = isSprint ? p.flame : p.info;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.chip),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSprint ? Icons.local_fire_department_rounded : Icons.flag_rounded,
            size: 16,
            color: accent,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              isSprint
                  ? '${AppStrings.finalSprintBadge} · $daysLeft '
                        '${AppStrings.examCountdownDays}'
                  : '${AppStrings.examCountdownPrefix} $daysLeft '
                        '${AppStrings.examCountdownDays}',
              style: AppTextStyles.caption.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
