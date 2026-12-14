import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Shows progress toward the student's weekly approved worksheet goal.
class WeeklyGoalCard extends StatelessWidget {
  const WeeklyGoalCard({
    super.key,
    required this.approved,
    required this.target,
    this.onUploadTap,
    this.grouped = false,
  });

  final int approved;
  final int target;
  final VoidCallback? onUploadTap;
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final safeTarget = target <= 0 ? 1 : target;
    final clampedProgress = (approved / safeTarget).clamp(0.0, 1.0);
    final goalReached = approved >= safeTarget;
    final accent = goalReached ? palette.success : palette.primary;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIconBadge(
              icon: goalReached
                  ? Icons.verified_rounded
                  : Icons.camera_alt_rounded,
              color: accent,
              size: grouped ? 30 : 38,
              iconSize: grouped ? 16 : 18,
              filled: goalReached,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                AppStrings.weeklyGoalTitle,
                style: (grouped ? AppTextStyles.caption : AppTextStyles.subtitle)
                    .copyWith(
                      color: palette.textHigh,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
            StatusPill(
              label: '$approved / $safeTarget',
              color: accent,
            ),
          ],
        ),
        SizedBox(height: grouped ? AppSpacing.xs : AppSpacing.md),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.chip),
          child: LinearProgressIndicator(
            value: clampedProgress,
            minHeight: grouped ? 6 : 10,
            backgroundColor: palette.surfaceHigh,
            valueColor: AlwaysStoppedAnimation<Color>(accent),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: Text(
                goalReached
                    ? AppStrings.weeklyGoalCompleted
                    : '$approved / $safeTarget ${AppStrings.weeklyGoalRemaining}',
                style: AppTextStyles.caption,
              ),
            ),
            if (onUploadTap != null && !goalReached) ...[
              const SizedBox(width: AppSpacing.sm),
              TextButton.icon(
                onPressed: onUploadTap,
                style: grouped
                    ? TextButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      )
                    : null,
                icon: const Icon(Icons.upload_rounded, size: 16),
                label: const Text(AppStrings.uploadWorkFab),
              ),
            ],
          ],
        ),
      ],
    );

    if (grouped) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: body,
      );
    }

    return GameCard(
      accentColor: accent,
      child: body,
    );
  }
}
