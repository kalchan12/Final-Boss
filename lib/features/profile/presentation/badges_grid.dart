import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Displays earned badges in bright gold/accent and locked ones as silhouettes.
class BadgesGrid extends StatelessWidget {
  const BadgesGrid({super.key, required this.badges});

  final List<BadgeItem> badges;

  @override
  Widget build(BuildContext context) {
    if (badges.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(AppStrings.badgesTitle, style: AppTextStyles.title),
        const SizedBox(height: AppSpacing.md),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: badges.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: AppSpacing.md,
            mainAxisSpacing: AppSpacing.md,
            childAspectRatio: 1.45,
          ),
          itemBuilder: (context, index) {
            final badge = badges[index];
            final color = badge.earned ? AppColors.xpGold : AppColors.textMid;

            return GameCard(
              accentColor: badge.earned ? AppColors.xpGold : null,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Opacity(
                opacity: badge.earned ? 1.0 : 0.45,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Icon(badge.iconData, color: color, size: 22),
                        const Spacer(),
                        if (!badge.earned)
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 16,
                            color: AppColors.textMid,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      badge.title,
                      style: AppTextStyles.subtitle.copyWith(fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      badge.description,
                      style: AppTextStyles.caption.copyWith(fontSize: 11),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
