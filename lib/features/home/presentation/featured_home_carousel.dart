import 'dart:async';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Swipeable, auto-advancing hero spotlight carousel at the top of Student Home.
class FeaturedHomeCarousel extends StatefulWidget {
  const FeaturedHomeCarousel({
    super.key,
    required this.summary,
    required this.onArenaTap,
    required this.onPlanTap,
    required this.onPracticeTap,
    this.autoPlay = true,
    this.autoPlayInterval = const Duration(seconds: 4),
  });

  final HomeSummary summary;
  final VoidCallback onArenaTap;
  final VoidCallback onPlanTap;
  final VoidCallback onPracticeTap;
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
    final slideHeight = 156.0 * scale;

    final slides = _buildSlides(p, s);
    final activeAccent = slides[_currentPage].accent;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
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
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: GameCard(
                    accentColor: slide.accent,
                    style: GameCardStyle.spotlight,
                    onTap: slide.onTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            AppIconBadge(
                              icon: slide.icon,
                              color: slide.accent,
                              size: 40,
                              iconSize: 20,
                              filled: true,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                slide.eyebrow,
                                style: AppTextStyles.caption.copyWith(
                                  color: slide.accent,
                                  fontWeight: FontWeight.w800,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            StatusPill(
                              label: slide.badgeLabel,
                              color: slide.accent,
                              solid: slide.solidBadge,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    slide.title,
                                    style: AppTextStyles.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    slide.subtitle,
                                    style: AppTextStyles.caption,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 20,
                              color: slide.accent,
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
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < slides.length; i++)
              GestureDetector(
                onTap: () => _jumpToPage(i),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xs,
                  ),
                  child: AnimatedContainer(
                    duration: MediaQuery.of(context).disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    width: i == _currentPage ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == _currentPage ? activeAccent : p.border,
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  List<_SpotlightSlide> _buildSlides(AppPalette p, HomeSummary s) {
    final prize = s.weeklyPrize;
    final hasWinner = prize?.winnerNickname != null;

    final prizeSlide = _SpotlightSlide(
      eyebrow: AppStrings.weeklyPrizeTitle,
      badgeLabel: prize != null && prize.hasMoney
          ? prize.formattedMoney
          : 'COMPETE',
      solidBadge: prize != null && prize.hasMoney,
      title: hasWinner
          ? '${AppStrings.winnerAnnouncedPrefix} @${prize!.winnerNickname}'
          : (prize != null && prize.hasMoney
                ? AppStrings.weeklyWinnerTakesLabel
                : (prize?.title ?? AppStrings.rivalryTitle)),
      subtitle: prize != null
          ? (prize.weekEnd != null
                ? '${prize.title} · Ends ${prize.weekEnd}'
                : prize.title)
          : 'Compete this week in the Arena for top spot.',
      icon: hasWinner ? Icons.celebration_rounded : Icons.payments_rounded,
      accent: hasWinner ? p.success : p.xpGold,
      onTap: widget.onArenaTap,
    );

    final doneBlocks = s.todayDoneBlocks > 0
        ? s.todayDoneBlocks
        : s.todayBlocks.where((b) => b.isDone).length;
    final totalTarget = s.sprintActive
        ? s.dailyTargetBlocks
        : (s.todayBlocks.isNotEmpty ? s.todayBlocks.length : 1);

    final missionSlide = _SpotlightSlide(
      eyebrow: s.sprintActive ? AppStrings.finalSprintTitle : 'TODAY\'S MISSION',
      badgeLabel: '$doneBlocks / $totalTarget done',
      solidBadge: false,
      title: s.todayBlocks.isEmpty
          ? 'Plan Your Study Blocks'
          : 'Stay Consistent Today',
      subtitle: s.daysUntilExam != null
          ? '${s.daysUntilExam} ${AppStrings.examCountdownDays} left until exam'
          : 'Complete scheduled blocks to protect your streak.',
      icon: s.sprintActive ? Icons.bolt_rounded : Icons.calendar_today_rounded,
      accent: s.sprintActive ? p.flame : p.primary,
      onTap: widget.onPlanTap,
    );

    final questsDone = s.dailyQuests.where((q) => q.completed).length;
    final questsTotal = s.dailyQuests.length;

    final practiceSlide = _SpotlightSlide(
      eyebrow: 'PRACTICE & QUESTS',
      badgeLabel: questsTotal > 0 ? '$questsDone / $questsTotal quests' : '+XP',
      solidBadge: s.chestReady,
      title: s.chestReady
          ? 'Mystery Chest Unlocked!'
          : AppStrings.practiceCardTitle,
      subtitle: s.chestReady
          ? 'Open your daily reward chest for bonus XP.'
          : AppStrings.practiceCardSubtitle,
      icon: s.chestReady ? Icons.auto_awesome_rounded : Icons.quiz_rounded,
      accent: s.chestReady ? p.xpGold : p.info,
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
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String eyebrow;
  final String badgeLabel;
  final bool solidBadge;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;
}
