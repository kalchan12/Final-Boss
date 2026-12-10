import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Shows progress toward the student's weekly approved worksheet goal.
class WeeklyGoalCard extends StatelessWidget {
  const WeeklyGoalCard({
    super.key,
    required this.approved,
    required this.target,
    this.onUploadTap,
  });

  final int approved;
  final int target;
  final VoidCallback? onUploadTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final safeTarget = target <= 0 ? 1 : target;
    final clampedProgress = (approved / safeTarget).clamp(0.0, 1.0);
    final goalReached = approved >= safeTarget;
    final accent = goalReached ? palette.success : palette.primary;

    return GameCard(
      accentColor: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                goalReached ? Icons.verified_rounded : Icons.camera_alt_rounded,
                size: 20,
                color: accent,
              ),
              const SizedBox(width: AppSpacing.sm),
              const Expanded(
                child: Text(
                  AppStrings.weeklyGoalTitle,
                  style: AppTextStyles.subtitle,
                ),
              ),
              Text(
                '$approved / $safeTarget',
                style: AppTextStyles.statNumber.copyWith(
                  fontSize: 16,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.chip),
            child: LinearProgressIndicator(
              value: clampedProgress,
              minHeight: 8,
              backgroundColor: palette.surfaceHigh,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                goalReached
                    ? AppStrings.weeklyGoalCompleted
                    : '$approved / $safeTarget ${AppStrings.weeklyGoalRemaining}',
                style: AppTextStyles.caption,
              ),
              if (onUploadTap != null && !goalReached)
                TextButton(
                  onPressed: onUploadTap,
                  child: const Text(AppStrings.uploadWorkFab),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
