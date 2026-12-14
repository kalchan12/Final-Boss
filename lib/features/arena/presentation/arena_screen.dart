import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/features/arena/presentation/arena_providers.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/rivalry_card.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Arena leaderboard screen with This week / All time toggle and RivalryCard.
class ArenaScreen extends ConsumerWidget {
  const ArenaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(arenaPeriodProvider);
    final boardAsync = ref.watch(arenaLeaderboardProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.arenaTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppBreakpoints.contentMaxWidth,
              ),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<LeaderboardPeriod>(
                  segments: const [
                    ButtonSegment(
                      value: LeaderboardPeriod.week,
                      label: Text(AppStrings.arenaThisWeek),
                      icon: Icon(Icons.calendar_view_week_rounded),
                    ),
                    ButtonSegment(
                      value: LeaderboardPeriod.all,
                      label: Text(AppStrings.arenaAllTime),
                      icon: Icon(Icons.emoji_events_rounded),
                    ),
                  ],
                  selected: {period},
                  onSelectionChanged: (selection) {
                    ref
                        .read(arenaPeriodProvider.notifier)
                        .select(selection.first);
                  },
                ),
              ),
            ),
          ),
          Expanded(
            child: boardAsync.when(
              loading: () => const SkeletonList(itemCount: 3, linesPerCard: 3),
              error: (_, _) => Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Center(
                  child: ErrorState(
                    message: AppStrings.loadArenaError,
                    onRetry: () =>
                        ref.read(arenaLeaderboardProvider.notifier).refresh(),
                  ),
                ),
              ),
              data: (data) {
                if (data.entries.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Center(
                      child: EmptyState(
                        icon: Icons.emoji_events_rounded,
                        title: AppStrings.arenaEmptyTitle,
                        subtitle: AppStrings.arenaEmptySubtitle,
                        accentColor: context.palette.xpGold,
                      ),
                    ),
                  );
                }

                final leftChildren = <Widget>[
                  if (data.prize != null) ...[
                    _WeeklyPrizeBanner(
                      prize: data.prize!,
                      weekEnd: data.weekEnd,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (data.entries.length >= 2)
                    RivalryCard(entries: data.entries),
                ];

                final rightChildren = <Widget>[
                  for (final entry in data.entries) ...[
                    _LeaderboardRowCard(entry: entry),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ];

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(arenaLeaderboardProvider.notifier).refresh(),
                  child: ResponsiveTwoColumn(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    gap: AppSpacing.lg,
                    leftFlex: 4,
                    rightFlex: 6,
                    leftChildren: leftChildren,
                    rightChildren: rightChildren,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyPrizeBanner extends StatelessWidget {
  const _WeeklyPrizeBanner({required this.prize, this.weekEnd});

  final WeeklyPrize prize;
  final String? weekEnd;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasWinner = prize.winnerNickname != null;
    final accent = hasWinner ? p.success : p.xpGold;

    return GameCard(
      accentColor: accent,
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: accent.withValues(alpha: 0.18),
            child: Icon(
              hasWinner
                  ? Icons.celebration_rounded
                  : Icons.card_giftcard_rounded,
              color: accent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasWinner
                      ? '${AppStrings.winnerAnnouncedPrefix} @${prize.winnerNickname}'
                      : '${AppStrings.winnerBannerPrefix} ${prize.title}',
                  style: AppTextStyles.subtitle,
                ),
                if (hasWinner)
                  Text('Prize: ${prize.title}', style: AppTextStyles.caption)
                else if (weekEnd != null)
                  Text('Ends $weekEnd', style: AppTextStyles.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardRowCard extends StatelessWidget {
  const _LeaderboardRowCard({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isFirst = entry.rank == 1;
    final accent = isFirst ? p.xpGold : p.primary;

    return GameCard(
      accentColor: entry.isMe ? p.info : accent,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Text(
              '#${entry.rank}',
              style: AppTextStyles.statNumber.copyWith(
                fontSize: 15,
                color: accent,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      entry.nickname,
                      style: AppTextStyles.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (entry.isMe)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: p.info.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(AppRadius.chip),
                        ),
                        child: Text(
                          AppStrings.arenaYouBadge,
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 11,
                            color: p.info,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${AppStrings.levelPrefix} ${entry.level} · '
                  '${entry.streak} ${AppStrings.streakDaysLabel}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          Text(
            '${entry.xp} XP',
            style: AppTextStyles.statNumber.copyWith(color: p.xpGold),
          ),
        ],
      ),
    );
  }
}
