import 'dart:async';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/shared/widgets/featured_spotlight_card.dart';
import 'package:flutter/material.dart';

/// Swipeable, social-media-grade spotlight carousel at the top of Student Home.
class FeaturedHomeCarousel extends StatefulWidget {
  const FeaturedHomeCarousel({
    super.key,
    required this.summary,
    required this.onArenaTap,
    required this.onPlanTap,
    required this.onPracticeTap,
    this.onNextBlockTap,
    this.autoPlay = true,
    this.autoPlayInterval = const Duration(seconds: 4),
  });

  final HomeSummary summary;
  final VoidCallback onArenaTap;
  final VoidCallback onPlanTap;
  final VoidCallback onPracticeTap;
  final VoidCallback? onNextBlockTap;
  final bool autoPlay;
  final Duration autoPlayInterval;

  @override
  State<FeaturedHomeCarousel> createState() => _FeaturedHomeCarouselState();
}

class _FeaturedHomeCarouselState extends State<FeaturedHomeCarousel> {
  late final PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;

  static const int _slideCount = 3;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAutoPlay();
  }

  @override
  void didUpdateWidget(FeaturedHomeCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoPlay != widget.autoPlay ||
        oldWidget.autoPlayInterval != widget.autoPlayInterval) {
      _syncAutoPlay();
    }
  }

  void _syncAutoPlay() {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (!widget.autoPlay || reduceMotion) {
      _pauseTimer();
      return;
    }
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(widget.autoPlayInterval, (_) {
      if (!mounted || !_pageController.hasClients) return;
      final next = (_currentPage + 1) % _slideCount;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _jumpToPage(int index) {
    _pauseTimer();
    setState(() => _currentPage = index);
    if (_pageController.hasClients) {
      final reduceMotion = MediaQuery.of(context).disableAnimations;
      if (reduceMotion) {
        _pageController.jumpToPage(index);
      } else {
        _pageController.animateToPage(
          index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
    }
    _syncAutoPlay();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = widget.summary;
    final scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.45);
    final slideHeight = 160.0 * scale;

    final slides = _buildSlides(p, s);
    final activeAccent = FeaturedSpotlightCard.brighten(
      slides[_currentPage].accent,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Social-story style segmented indicator bar across the top.
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Row(
            children: [
              for (var i = 0; i < slides.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _jumpToPage(i),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: AnimatedContainer(
                        duration: MediaQuery.of(context).disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        height: 4,
                        decoration: BoxDecoration(
                          color: i == _currentPage
                              ? activeAccent
                              : p.border.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(AppRadius.chip),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(
          height: slideHeight,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollStartNotification) {
                _pauseTimer();
              } else if (notification is ScrollEndNotification) {
                if (_pageController.hasClients &&
                    _pageController.page != null) {
                  final settled = _pageController.page!.round() % _slideCount;
                  if (settled != _currentPage && mounted) {
                    setState(() => _currentPage = settled);
                  }
                }
                _syncAutoPlay();
              }
              return false;
            },
            child: PageView.builder(
              controller: _pageController,
              itemCount: slides.length,
              onPageChanged: (index) {
                if (mounted) {
                  setState(() => _currentPage = index);
                }
              },
              itemBuilder: (context, index) {
                final slide = slides[index];
                final bright = FeaturedSpotlightCard.brighten(slide.accent);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: FeaturedSpotlightCard(
                    accent: slide.accent,
                    secondaryAccent: slide.secondaryAccent,
                    watermarkIcon: slide.watermarkIcon,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    onTap: slide.onTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: bright.withValues(alpha: 0.20),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.card,
                                ),
                                border: Border.all(
                                  color: bright.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Icon(
                                slide.icon,
                                size: 15,
                                color: bright,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                slide.eyebrow,
                                style: AppTextStyles.caption.copyWith(
                                  color: bright,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            SpotlightTagPill(
                              label: slide.badgeLabel,
                              accent: slide.accent,
                              solid: slide.solidBadge,
                            ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    slide.headline,
                                    style: slide.largeHeadline
                                        ? AppTextStyles.display.copyWith(
                                            fontSize: 28,
                                            height: 1.08,
                                            color: bright,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          )
                                        : AppTextStyles.title.copyWith(
                                            color: FeaturedSpotlightCard
                                                .spotlightInk,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    slide.subtitle,
                                    style: AppTextStyles.caption.copyWith(
                                      color:
                                          FeaturedSpotlightCard.spotlightMuted,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            if (slide.trailingVisual != null) ...[
                              const SizedBox(width: AppSpacing.md),
                              slide.trailingVisual!,
                            ],
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: slide.footerVisual ??
                                  Text(
                                    slide.footerHint,
                                    style: AppTextStyles.caption.copyWith(
                                      color: FeaturedSpotlightCard
                                          .spotlightMuted,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            SpotlightCtaPill(
                              label: slide.ctaLabel,
                              accent: slide.accent,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  List<_SpotlightSlide> _buildSlides(AppPalette p, HomeSummary s) {
    final prize = s.weeklyPrize;
    final hasWinner = prize?.winnerNickname != null;
    final prizeAccent = hasWinner ? p.success : p.xpGold;

    final prizeSlide = _SpotlightSlide(
      eyebrow: AppStrings.weeklyPrizeTitle.toUpperCase(),
      badgeLabel: hasWinner
          ? 'WINNER'
          : (prize?.weekEnd != null ? 'Ends ${prize!.weekEnd}' : 'COMPETE'),
      solidBadge: hasWinner,
      headline: hasWinner
          ? '${AppStrings.winnerAnnouncedPrefix} @${prize!.winnerNickname}'
          : (prize != null && prize.hasMoney
                ? prize.formattedMoney
                : (prize?.title ?? AppStrings.rivalryTitle)),
      largeHeadline: !hasWinner && prize != null && prize.hasMoney,
      subtitle: prize != null && prize.hasMoney && !hasWinner
          ? AppStrings.weeklyWinnerTakesLabel
          : (prize?.title ?? 'Compete this week in the Arena for top spot.'),
      footerHint: hasWinner
          ? 'New weekly race starts Monday'
          : 'Climb ranks with verified study XP',
      ctaLabel: 'Leaderboard',
      icon: hasWinner ? Icons.celebration_rounded : Icons.emoji_events_rounded,
      watermarkIcon: Icons.emoji_events_rounded,
      accent: prizeAccent,
      secondaryAccent: p.flame,
      trailingVisual: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: prizeAccent.withValues(alpha: 0.18),
          shape: BoxShape.circle,
          border: Border.all(
            color: prizeAccent.withValues(alpha: 0.55),
            width: 1.5,
          ),
        ),
        child: Icon(
          hasWinner ? Icons.verified_rounded : Icons.workspace_premium_rounded,
          size: 25,
          color: FeaturedSpotlightCard.brighten(prizeAccent),
        ),
      ),
      onTap: widget.onArenaTap,
    );

    final doneBlocks = s.todayDoneBlocks > 0
        ? s.todayDoneBlocks
        : s.todayBlocks.where((b) => b.isDone).length;
    final totalTarget = s.sprintActive
        ? s.dailyTargetBlocks
        : (s.todayBlocks.isNotEmpty ? s.todayBlocks.length : 1);
    final pendingCount = s.todayBlocks.where((b) => !b.isDone).length;
    final nextBlock = s.todayBlocks.where((b) => !b.isDone).firstOrNull;
    final focusAccent = s.sprintActive ? p.flame : p.primary;
    final focusProgress = totalTarget > 0 ? doneBlocks / totalTarget : 0.0;

    final missionSlide = _SpotlightSlide(
      eyebrow: s.sprintActive ? 'SPRINT TARGET' : 'TODAY\'S FOCUS',
      badgeLabel: '$doneBlocks / $totalTarget done',
      solidBadge: false,
      headline: s.todayBlocks.isEmpty
          ? 'Plan Your Study Blocks'
          : (pendingCount == 0
                ? 'All Today\'s Blocks Done!'
                : '$pendingCount Study Block${pendingCount == 1 ? '' : 's'} Left'),
      largeHeadline: false,
      subtitle: nextBlock != null
          ? 'Next: ${nextBlock.subjectName ?? 'Focus'} · '
                '${nextBlock.shortTime} · ${nextBlock.durationMin} min'
          : (s.daysUntilExam != null
                ? '${s.daysUntilExam} ${AppStrings.examCountdownDays} left until exam'
                : 'Schedule blocks to protect your streak.'),
      footerHint: s.streak > 0
          ? '${s.streak}-day streak active'
          : 'Start your first block today',
      ctaLabel: nextBlock != null ? 'Focus' : 'Schedule',
      icon: s.sprintActive ? Icons.bolt_rounded : Icons.calendar_today_rounded,
      watermarkIcon: s.sprintActive
          ? Icons.bolt_rounded
          : Icons.track_changes_rounded,
      accent: focusAccent,
      secondaryAccent: p.info,
      trailingVisual: MetricRing(
        progress: focusProgress,
        color: FeaturedSpotlightCard.brighten(focusAccent),
        centerLabel: '$doneBlocks/$totalTarget',
        subLabel: 'blocks',
        size: 52,
        strokeWidth: 5,
        labelColor: FeaturedSpotlightCard.spotlightInk,
      ),
      onTap: nextBlock != null && widget.onNextBlockTap != null
          ? widget.onNextBlockTap!
          : widget.onPlanTap,
    );

    final questsDone = s.dailyQuests.where((q) => q.completed).length;
    final questsTotal = s.dailyQuests.length;
    final questAccent = s.chestReady ? p.xpGold : p.info;
    final questProgress = questsTotal > 0 ? questsDone / questsTotal : 0.0;

    final practiceSlide = _SpotlightSlide(
      eyebrow: 'PRACTICE & QUESTS',
      badgeLabel: questsTotal > 0 ? '$questsDone / $questsTotal quests' : '+XP',
      solidBadge: s.chestReady,
      headline: s.chestReady
          ? 'Mystery Chest Unlocked!'
          : AppStrings.practiceCardTitle,
      largeHeadline: false,
      subtitle: s.chestReady
          ? 'Open your daily reward chest for bonus XP.'
          : AppStrings.practiceCardSubtitle,
      footerHint: 'Bonus XP awaits in Quick Quiz',
      footerVisual: questsTotal > 0
          ? Row(
              children: [
                for (var i = 0; i < questsTotal; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: i < questsDone
                            ? FeaturedSpotlightCard.brighten(questAccent)
                            : Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: AppSpacing.md),
              ],
            )
          : null,
      ctaLabel: s.chestReady ? 'Claim' : 'Quiz',
      icon: s.chestReady ? Icons.auto_awesome_rounded : Icons.quiz_rounded,
      watermarkIcon: s.chestReady
          ? Icons.auto_awesome_rounded
          : Icons.psychology_rounded,
      accent: questAccent,
      secondaryAccent: p.success,
      trailingVisual: MetricRing(
        progress: s.chestReady ? 1.0 : questProgress,
        color: FeaturedSpotlightCard.brighten(questAccent),
        centerLabel: questsTotal > 0 ? '$questsDone/$questsTotal' : '+5',
        subLabel: questsTotal > 0 ? 'quests' : 'XP',
        size: 52,
        strokeWidth: 5,
        labelColor: FeaturedSpotlightCard.spotlightInk,
      ),
      onTap: widget.onPracticeTap,
    );

    return [prizeSlide, missionSlide, practiceSlide];
  }
}

class _SpotlightSlide {
  const _SpotlightSlide({
    required this.eyebrow,
    required this.badgeLabel,
    required this.solidBadge,
    required this.headline,
    required this.largeHeadline,
    required this.subtitle,
    required this.footerHint,
    required this.ctaLabel,
    required this.icon,
    required this.watermarkIcon,
    required this.accent,
    required this.secondaryAccent,
    required this.onTap,
    this.footerVisual,
    this.trailingVisual,
  });

  final String eyebrow;
  final String badgeLabel;
  final bool solidBadge;
  final String headline;
  final bool largeHeadline;
  final String subtitle;
  final String footerHint;
  final Widget? footerVisual;
  final Widget? trailingVisual;
  final String ctaLabel;
  final IconData icon;
  final IconData watermarkIcon;
  final Color accent;
  final Color secondaryAccent;
  final VoidCallback onTap;
}
