import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Displays earned badges in bright gold/accent and locked ones as muted silhouettes.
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
    final rows = <Widget>[];
    for (var i = 0; i < badges.length; i += 2) {
      final left = badges[i];
      final right = i + 1 < badges.length ? badges[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(
            bottom: i + 2 < badges.length ? AppSpacing.md : 0,
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _BadgeCard(badge: left)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: right != null
                      ? _BadgeCard(badge: right)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: AppStrings.badgesTitle,
          icon: Icons.military_tech_rounded,
          accent: p.xpGold,
          trailing: StatusPill(
            label: '$earnedCount / ${badges.length}',
            color: p.xpGold,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...rows,
      ],
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.badge});

  final BadgeItem badge;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = badge.earned ? p.xpGold : p.textMid;

    return GameCard(
      accentColor: badge.earned ? p.xpGold : null,
      elevated: !badge.earned,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconBadge(
                icon: badge.iconData,
                color: color,
                size: 36,
                iconSize: 18,
                filled: badge.earned,
              ),
              const Spacer(),
              Icon(
                badge.earned
                    ? Icons.verified_rounded
                    : Icons.lock_outline_rounded,
                size: 16,
                color: badge.earned ? p.xpGold : p.textMid,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            badge.title,
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w800,
              color: badge.earned ? p.textHigh : p.textMid,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            badge.description,
            style: AppTextStyles.caption.copyWith(color: p.textMid),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
