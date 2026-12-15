import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Compact horizontal medal shelf displaying earned badges and locked silhouettes.
class BadgesGrid extends StatelessWidget {
  const BadgesGrid({super.key, required this.badges});

  final List<BadgeItem> badges;

  @override
  Widget build(BuildContext context) {
    if (badges.isEmpty) {
      return const SizedBox.shrink();
    }

    final p = context.palette;
    final earnedCount = badges.where((b) => b.earned).length;

    return GameCard(
      accentPlacement: GameCardAccent.none,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: AppStrings.badgesTitle,
            icon: Icons.military_tech_rounded,
            accent: p.xpGold,
            trailing: Text(
              '$earnedCount / ${badges.length}',
              style: AppTextStyles.statNumber.copyWith(
                fontSize: 14,
                color: p.xpGold,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < badges.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.md),
                  _MedalTile(badge: badges[i]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MedalTile extends StatelessWidget {
  const _MedalTile({required this.badge});

  final BadgeItem badge;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isEarned = badge.earned;
    final accent = isEarned ? p.xpGold : p.textMid;

    return Tooltip(
      message: badge.description,
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AppIconBadge(
                  icon: badge.iconData,
                  color: accent,
                  size: 44,
                  iconSize: 20,
                  filled: isEarned,
                ),
                if (!isEarned)
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: p.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.border),
                      ),
                      child: Icon(
                        Icons.lock_outline_rounded,
                        size: 11,
                        color: p.textMid,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              badge.title,
              style: AppTextStyles.caption.copyWith(
                color: isEarned ? p.textHigh : p.textMid,
                fontWeight: isEarned ? FontWeight.w700 : FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
