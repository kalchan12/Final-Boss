import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Head-to-head rivalry card showing XP gap and a concrete way to catch up.
class RivalryCard extends StatelessWidget {
  const RivalryCard({
    super.key,
    required this.entries,
  });

  final List<LeaderboardEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.length < 2) {
      return const SizedBox.shrink();
    }

    final meIndex = entries.indexWhere((e) => e.isMe);
    final me = meIndex >= 0 ? entries[meIndex] : entries.first;
    final rival = entries.firstWhere(
      (e) => e.studentId != me.studentId,
      orElse: () => entries[1],
    );

    final diff = rival.xp - me.xp;
    final String hintLine;
    final Color accent;

    if (diff > 0) {
      final blocksNeeded = (diff / 10).ceil();
      final blockWord = blocksNeeded == 1 ? 'block' : 'blocks';
      hintLine =
          'You are $diff XP behind ${rival.nickname}. '
          '$blocksNeeded $blockWord would take the lead.';
      accent = AppColors.flame;
    } else if (diff < 0) {
      final lead = -diff;
      hintLine = 'You lead ${rival.nickname} by $lead XP. Keep the pressure on!';
      accent = AppColors.success;
    } else {
      hintLine =
          'Tied with ${rival.nickname} at ${me.xp} XP! Next block breaks the tie.';
      accent = AppColors.xpGold;
    }

    return GameCard(
      accentColor: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt_rounded, color: AppColors.xpGold, size: 18),
              const SizedBox(width: AppSpacing.xs),
              const Flexible(
                child: Text(
                  AppStrings.rivalryTitle,
                  style: AppTextStyles.subtitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: _FighterBadge(entry: me, isRight: false)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text(
                  'VS',
                  style: AppTextStyles.title.copyWith(color: AppColors.xpGold),
                ),
              ),
              Expanded(child: _FighterBadge(entry: rival, isRight: true)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            hintLine,
            style: AppTextStyles.body.copyWith(color: accent),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _FighterBadge extends StatelessWidget {
  const _FighterBadge({required this.entry, required this.isRight});

  final LeaderboardEntry entry;
  final bool isRight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
      child: Column(
        crossAxisAlignment: isRight
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(
            entry.nickname,
            style: AppTextStyles.subtitle,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${entry.xp} XP',
            style: AppTextStyles.statNumber.copyWith(color: AppColors.xpGold),
          ),
        ],
      ),
    );
  }
}
