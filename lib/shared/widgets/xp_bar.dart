import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Displays the student's level badge and XP progress toward the next level.
class XpBar extends StatelessWidget {
  const XpBar({
    super.key,
    required this.level,
    required this.currentXp,
    required this.nextLevelXp,
  });

  final int level;
  final int currentXp;
  final int nextLevelXp;

  @override
  Widget build(BuildContext context) {
    final progress = nextLevelXp > 0
        ? (currentXp / nextLevelXp).clamp(0.0, 1.0)
        : 0.0;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: AppColors.xpGold,
            borderRadius: BorderRadius.circular(AppRadius.chip),
          ),
          child: Text(
            '${AppStrings.levelPrefix} $level',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.bg,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.chip),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: AppColors.surfaceHigh,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.xpGold,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '$currentXp / $nextLevelXp XP',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
