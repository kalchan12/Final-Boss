import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Compact unified trophy shelf displaying earned badges and locked silhouettes.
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
            bottom: i + 2 < badges.length ? AppSpacing.sm : 0,
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _CompactBadgeTile(badge: left)),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: right != null
                      ? _CompactBadgeTile(badge: right)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
    }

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
          ...rows,
        ],
      ),
    );
  }
}

class _CompactBadgeTile extends StatelessWidget {
  const _CompactBadgeTile({required this.badge});

  final BadgeItem badge;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isEarned = badge.earned;
    final accent = isEarned ? p.xpGold : p.textMid;

    return Tooltip(
      message: badge.description,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isEarned
              ? p.xpGold.withValues(
                  alpha: p.brightness == Brightness.dark ? 0.10 : 0.07,
                )
              : p.surfaceHigh.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: isEarned ? p.xpGold.withValues(alpha: 0.35) : p.border,
          ),
        ),
        child: Row(
          children: [
            AppIconBadge(
              icon: badge.iconData,
              color: accent,
              size: 32,
              iconSize: 16,
              filled: isEarned,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                badge.title,
                style: AppTextStyles.caption.copyWith(
                  color: isEarned ? p.textHigh : p.textMid,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (!isEarned) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(
                Icons.lock_outline_rounded,
                size: 14,
                color: p.textMid,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
