import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/features/arena/presentation/arena_providers.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/rivalry_card.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:final_boss/shared/widgets/weekly_prize_card.dart';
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
                  if (data.entries.length >= 2) ...[
                    RivalryCard(entries: data.entries),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (data.prize != null)
                    WeeklyPrizeCard(
                      prize: data.prize!,
                      weekEnd: data.weekEnd,
                    ),
                ];

                final rightChildren = <Widget>[
                  GameCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < data.entries.length; i++) ...[
                          if (i > 0)
                            Divider(height: 1, color: context.palette.border),
                          _SimpleStandingRow(entry: data.entries[i]),
                        ],
                      ],
                    ),
                  ),
                ];

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(arenaLeaderboardProvider.notifier).refresh(),
                  child: ResponsiveTwoColumn(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    gap: AppSpacing.lg,
                    leftFlex: 6,
                    rightFlex: 4,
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

class _SimpleStandingRow extends StatelessWidget {
  const _SimpleStandingRow({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isFirst = entry.rank == 1;
    final rankColor = isFirst ? p.xpGold : p.textMid;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '#${entry.rank}',
              style: AppTextStyles.statNumber.copyWith(
                fontSize: 16,
                color: rankColor,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  entry.nickname,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (entry.isMe)
                  StatusPill(
                    label: AppStrings.arenaYouBadge,
                    color: p.info,
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '${entry.xp} XP',
            style: AppTextStyles.statNumber.copyWith(
              color: isFirst ? p.xpGold : p.textHigh,
            ),
          ),
        ],
      ),
    );
  }
}
