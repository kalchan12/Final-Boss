import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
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

    final p = context.palette;
    final diff = rival.xp - me.xp;
    final String hintLine;
    final Color accent;
    final IconData statusIcon;

    if (diff > 0) {
      final blocksNeeded = (diff / 10).ceil();
      final blockWord = blocksNeeded == 1 ? 'block' : 'blocks';
      hintLine =
          'You are $diff XP behind ${rival.nickname}. '
          '$blocksNeeded $blockWord would take the lead.';
      accent = p.flame;
      statusIcon = Icons.local_fire_department_rounded;
    } else if (diff < 0) {
      final lead = -diff;
      hintLine = 'You lead ${rival.nickname} by $lead XP. Keep the pressure on!';
      accent = p.success;
      statusIcon = Icons.trending_up_rounded;
    } else {
      hintLine =
          'Tied with ${rival.nickname} at ${me.xp} XP! Next block breaks the tie.';
      accent = p.xpGold;
      statusIcon = Icons.bolt_rounded;
    }

    return GameCard(
      accentColor: accent,
      hero: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: AppStrings.rivalryTitle,
            icon: Icons.bolt_rounded,
            accent: p.xpGold,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _FighterBadge(
                  entry: me,
                  isRight: false,
                  isAhead: diff < 0,
                  accent: p.primary,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.xpGold.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: p.xpGold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'VS',
                      style: AppTextStyles.caption.copyWith(
                        color: p.xpGold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _FighterBadge(
                  entry: rival,
                  isRight: true,
                  isAhead: diff > 0,
                  accent: p.flame,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(color: accent.withValues(alpha: 0.28)),
            ),
            child: Row(
              children: [
                Icon(statusIcon, size: 18, color: accent),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    hintLine,
                    style: AppTextStyles.caption.copyWith(
                      color: p.textHigh,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FighterBadge extends StatelessWidget {
  const _FighterBadge({
    required this.entry,
    required this.isRight,
    required this.isAhead,
    required this.accent,
  });

  final LeaderboardEntry entry;
  final bool isRight;
  final bool isAhead;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: isAhead ? p.xpGold.withValues(alpha: 0.55) : p.border,
          width: isAhead ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: isRight
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isRight
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: [
              if (isAhead) ...[
                Icon(Icons.workspace_premium_rounded, size: 16, color: p.xpGold),
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(
                  entry.nickname,
                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${entry.xp} XP',
            style: AppTextStyles.statNumber.copyWith(color: accent),
          ),
        ],
      ),
    );
  }
}
