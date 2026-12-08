import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Displays the current streak count and available streak freeze chips.
class StreakFlame extends StatelessWidget {
  const StreakFlame({
    super.key,
    required this.streakDays,
    this.freezes = 0,
  });

  final int streakDays;
  final int freezes;

  @override
  Widget build(BuildContext context) {
    final isActive = streakDays > 0;
    final flameColor = isActive ? AppColors.flame : AppColors.textMid;
    final clampedFreezes = freezes.clamp(0, 2);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(AppRadius.chip),
            border: Border.all(
              color: flameColor.withValues(alpha: isActive ? 0.5 : 0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                color: flameColor,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '$streakDays',
                style: AppTextStyles.statNumber.copyWith(color: flameColor),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                AppStrings.streakDaysLabel,
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
        if (clampedFreezes > 0) ...[
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: AppColors.info.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < clampedFreezes; i++)
                  const Icon(
                    Icons.ac_unit_rounded,
                    size: 14,
                    color: AppColors.info,
                  ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '$clampedFreezes ${AppStrings.freezesLabel}',
                  style: AppTextStyles.caption.copyWith(color: AppColors.info),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
