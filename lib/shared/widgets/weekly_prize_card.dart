import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Shared Weekly Cash & Prize Spotlight card rendered on Student Home and Arena.
class WeeklyPrizeCard extends StatelessWidget {
  const WeeklyPrizeCard({
    super.key,
    required this.prize,
    this.weekEnd,
    this.onArenaTap,
  });

  final WeeklyPrize prize;
  final String? weekEnd;
  final VoidCallback? onArenaTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasWinner = prize.winnerNickname != null;
    final accent = hasWinner ? p.success : p.xpGold;
    final effectiveEnd = weekEnd ?? prize.weekEnd;

    return GameCard(
      accentColor: accent,
      hero: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconBadge(
                icon: hasWinner
                    ? Icons.celebration_rounded
                    : (prize.hasMoney
                          ? Icons.payments_rounded
                          : Icons.card_giftcard_rounded),
                color: accent,
                size: 46,
                iconSize: 22,
                filled: true,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasWinner
                          ? '${AppStrings.winnerAnnouncedPrefix} @${prize.winnerNickname}'
                          : (prize.hasMoney
                                ? AppStrings.weeklyWinnerTakesLabel
                                : '${AppStrings.winnerBannerPrefix} ${prize.title}'),
                      style: AppTextStyles.subtitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasWinner
                          ? 'Prize: ${prize.title}'
                          : (prize.hasMoney
                                ? prize.title
                                : (effectiveEnd != null
                                      ? 'Ends $effectiveEnd'
                                      : AppStrings.weeklyPrizeTitle)),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              if (prize.hasMoney) ...[
                const SizedBox(width: AppSpacing.sm),
                StatusPill(
                  label: prize.formattedMoney,
                  icon: Icons.payments_rounded,
                  color: accent,
                  solid: true,
                ),
              ],
            ],
          ),
          if ((hasWinner || prize.hasMoney) &&
              (effectiveEnd != null || onArenaTap != null)) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                if (effectiveEnd != null)
                  Expanded(
                    child: Text(
                      hasWinner ? 'Awarded this week' : 'Ends $effectiveEnd',
                      style: AppTextStyles.caption,
                    ),
                  )
                else
                  const Spacer(),
                if (onArenaTap != null)
                  TextButton.icon(
                    onPressed: onArenaTap,
                    icon: const Icon(Icons.emoji_events_rounded, size: 18),
                    label: const Text(AppStrings.viewArenaButton),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
