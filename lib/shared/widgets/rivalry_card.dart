import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Bold head-to-head Arena showcase with fighter crests, live tug-of-war bar, and gap hint.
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

    final totalArenaXp = me.xp + rival.xp;
    final myShare = totalArenaXp > 0
        ? (me.xp / totalArenaXp).clamp(0.12, 0.88)
        : 0.5;

    return GameCard(
      accentColor: accent,
      hero: true,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: AppStrings.rivalryTitle,
            icon: Icons.bolt_rounded,
            accent: p.xpGold,
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: _ArenaFighterPanel(
                  entry: me,
                  alignEnd: false,
                  isLeading: diff < 0,
                  accent: p.primary,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        p.xpGold.withValues(alpha: 0.24),
                        p.xpGold.withValues(alpha: 0.10),
                      ],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: p.xpGold.withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'VS',
                      style: AppTextStyles.body.copyWith(
                        color: p.xpGold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _ArenaFighterPanel(
                  entry: rival,
                  alignEnd: true,
                  isLeading: diff > 0,
                  accent: p.flame,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.chip),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  Expanded(
                    flex: (myShare * 1000).round(),
                    child: Container(color: p.primary),
                  ),
                  Container(width: 2, color: p.bg),
                  Expanded(
                    flex: ((1 - myShare) * 1000).round(),
                    child: Container(color: p.flame),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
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

class _ArenaFighterPanel extends StatelessWidget {
  const _ArenaFighterPanel({
    required this.entry,
    required this.alignEnd,
    required this.isLeading,
    required this.accent,
  });

  final LeaderboardEntry entry;
  final bool alignEnd;
  final bool isLeading;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final crossAlign = alignEnd
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start;

    return Column(
      crossAxisAlignment: crossAlign,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent.withValues(alpha: 0.28),
                    accent.withValues(alpha: 0.12),
                  ],
                ),
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(
                  color: isLeading
                      ? p.xpGold
                      : accent.withValues(alpha: 0.45),
                  width: isLeading ? 2 : 1.25,
                ),
              ),
              child: Center(
                child: Text(
                  entry.nickname.isNotEmpty
                      ? entry.nickname[0].toUpperCase()
                      : '?',
                  style: AppTextStyles.display.copyWith(color: accent),
                ),
              ),
            ),
            if (isLeading)
              Positioned(
                top: -8,
                right: alignEnd ? null : -8,
                left: alignEnd ? -8 : null,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: p.xpGold,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.workspace_premium_rounded,
                    size: 14,
                    color: p.onXpGold,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          entry.nickname,
          style: AppTextStyles.subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          '${entry.xp} XP',
          style: AppTextStyles.display.copyWith(
            color: accent,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${AppStrings.levelPrefix} ${entry.level} · ${entry.streak}d',
          style: AppTextStyles.caption,
        ),
      ],
    );
  }
}
