import 'dart:async';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:final_boss/features/mentor/presentation/student_detail_charts.dart';
import 'package:final_boss/features/parent/domain/parent_overview.dart';
import 'package:final_boss/features/parent/presentation/parent_providers.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/countdown_pill.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/featured_spotlight_card.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/quest_score_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:final_boss/shared/widgets/theme_selector_card.dart';
import 'package:final_boss/shared/widgets/user_avatar.dart';
import 'package:final_boss/shared/widgets/weekly_goal_card.dart';
import 'package:final_boss/shared/widgets/xp_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Read-only progress dashboard for a parent linked to a student.
class ParentHomeScreen extends ConsumerWidget {
  const ParentHomeScreen({super.key});

  Future<void> _openThemeSheet(BuildContext context) async {
    final p = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      builder: (_) => const SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: ThemeSelectorCard(),
        ),
      ),
    );
  }

  Future<void> _openSwitchStudentDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final formKey = GlobalKey<FormState>();
    final nickCtrl = TextEditingController();
    String? errorMsg;
    var submitting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(AppStrings.parentLinkTitle),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.parentLinkSubtitle,
                  style: AppTextStyles.caption.copyWith(
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: nickCtrl,
                  enabled: !submitting,
                  decoration: const InputDecoration(
                    labelText: AppStrings.studentNicknameLinkLabel,
                    hintText: AppStrings.studentNicknameLinkHint,
                  ),
                  validator: (v) {
                    if ((v?.trim() ?? '').length < 2) {
                      return AppStrings.studentNicknameLinkError;
                    }
                    return null;
                  },
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    errorMsg!,
                    style: AppTextStyles.caption.copyWith(
                      color: Theme.of(ctx).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text(AppStrings.cancelButton),
            ),
            FilledButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setDialogState(() {
                        submitting = true;
                        errorMsg = null;
                      });
                      final res = await linkParentToStudent(ref, nickCtrl.text);
                      if (!ctx.mounted) return;
                      switch (res) {
                        case Success():
                          Navigator.of(ctx).pop();
                        case Failure(:final message):
                          setDialogState(() {
                            submitting = false;
                            errorMsg = message;
                          });
                      }
                    },
              child: const Text(AppStrings.parentLinkButton),
            ),
          ],
        ),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => nickCtrl.dispose());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final overviewAsync = ref.watch(parentOverviewProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIconBadge(
              icon: Icons.family_restroom_rounded,
              color: p.primary,
              size: 32,
              iconSize: 18,
              filled: true,
            ),
            const SizedBox(width: AppSpacing.sm),
            const Flexible(
              child: Text(
                AppStrings.parentOverviewTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.parentSwitchStudentTooltip,
            onPressed: () => _openSwitchStudentDialog(context, ref),
            icon: const Icon(Icons.swap_horiz_rounded),
          ),
          IconButton(
            tooltip: AppStrings.themePickerTitle,
            onPressed: () => _openThemeSheet(context),
            icon: const Icon(Icons.palette_outlined),
          ),
          IconButton(
            tooltip: AppStrings.signOut,
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(parentOverviewProvider.future),
        child: overviewAsync.when(
          loading: () => ResponsiveCenter(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: const SkeletonList(itemCount: 4),
          ),
          error: (error, _) => ResponsiveCenter(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ErrorState(
              message: error.toString().replaceFirst('Bad state: ', ''),
              onRetry: () => ref.invalidate(parentOverviewProvider),
            ),
          ),
          data: (overview) => overview.isLinked
              ? _ParentOverviewBody(overview: overview)
              : const _ParentLinkRecoveryBody(),
        ),
      ),
    );
  }
}

class _ParentLinkRecoveryBody extends ConsumerStatefulWidget {
  const _ParentLinkRecoveryBody();

  @override
  ConsumerState<_ParentLinkRecoveryBody> createState() =>
      _ParentLinkRecoveryBodyState();
}

class _ParentLinkRecoveryBodyState
    extends ConsumerState<_ParentLinkRecoveryBody> {
  final _formKey = GlobalKey<FormState>();
  final _nickController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _nickController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    final res = await linkParentToStudent(ref, _nickController.text);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (res case Failure(:final message)) {
        _error = message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        ResponsiveCenter(
          maxWidth: AppBreakpoints.formMaxWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FeaturedSpotlightCard(
                accent: p.primary,
                secondaryAccent: p.info,
                watermarkIcon: Icons.family_restroom_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SpotlightTagPill(
                      label: AppStrings.parentReadOnlyBadge,
                      accent: p.info,
                      icon: Icons.visibility_outlined,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      AppStrings.parentOverviewTitle,
                      style: AppTextStyles.title.copyWith(
                        color: FeaturedSpotlightCard.spotlightInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Follow daily study streaks, verified proofs, adherence rhythm, and mock scores in real time.',
                      style: AppTextStyles.caption.copyWith(
                        color: FeaturedSpotlightCard.spotlightMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              GameCard(
                accentPlacement: GameCardAccent.none,
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: AppIconBadge(
                          icon: Icons.link_rounded,
                          color: p.primary,
                          size: 50,
                          iconSize: 24,
                          filled: true,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        AppStrings.parentLinkTitle,
                        style: AppTextStyles.title.copyWith(color: p.textHigh),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        AppStrings.parentLinkSubtitle,
                        style: AppTextStyles.caption.copyWith(color: p.textMid),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TextFormField(
                        controller: _nickController,
                        enabled: !_submitting,
                        decoration: const InputDecoration(
                          labelText: AppStrings.studentNicknameLinkLabel,
                          hintText: AppStrings.studentNicknameLinkHint,
                          prefixIcon: Icon(Icons.alternate_email_rounded),
                        ),
                        validator: (value) {
                          if ((value?.trim() ?? '').length < 2) {
                            return AppStrings.studentNicknameLinkError;
                          }
                          return null;
                        },
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _error!,
                          style: AppTextStyles.caption.copyWith(
                            color: p.danger,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      BigButton(
                        label: AppStrings.parentLinkButton,
                        onPressed: _submitting ? null : _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ParentOverviewBody extends StatelessWidget {
  const _ParentOverviewBody({required this.overview});

  final ParentOverview overview;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    final heroSpotlight = FeaturedSpotlightCard(
      accent: p.primary,
      secondaryAccent: p.xpGold,
      watermarkIcon: Icons.family_restroom_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SpotlightTagPill(
                  label: AppStrings.parentReadOnlyBadge,
                  accent: p.info,
                  icon: Icons.visibility_outlined,
                ),
                if (overview.isFinalSprint)
                  SpotlightTagPill(
                    label: AppStrings.finalSprintBadge,
                    accent: p.flame,
                    icon: Icons.bolt_rounded,
                    solid: true,
                  )
                else if (overview.streak > 0)
                  SpotlightTagPill(
                    label: '${overview.streak}d streak',
                    accent: p.flame,
                    icon: Icons.local_fire_department_rounded,
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              UserAvatar(
                displayName: overview.studentDisplayName,
                avatarPath: overview.avatarPath,
                accentColor: FeaturedSpotlightCard.brighten(p.primary),
                size: 56,
                borderWidth: 2,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      overview.studentDisplayName,
                      style: AppTextStyles.title.copyWith(
                        color: FeaturedSpotlightCard.spotlightInk,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${overview.studentNickname}'
                      '${overview.mentorDisplayName != null ? ' · ${AppStrings.parentMentorPrefix}${overview.mentorDisplayName}' : ''}',
                      style: AppTextStyles.caption.copyWith(
                        color: FeaturedSpotlightCard.spotlightMuted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              MetricRing(
                progress: (overview.questScore.total / 100).clamp(0.0, 1.0),
                color: FeaturedSpotlightCard.brighten(p.xpGold),
                centerLabel: '${overview.questScore.total}',
                subLabel: 'score',
                size: 58,
                strokeWidth: 5.5,
                labelColor: FeaturedSpotlightCard.spotlightInk,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _HeroMiniStat(
                  value: '${AppStrings.levelPrefix} ${overview.level}',
                  label: '${overview.totalXp} XP',
                  accent: FeaturedSpotlightCard.brighten(p.xpGold),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _HeroMiniStat(
                  value: '${overview.longestStreak}d',
                  label: 'Best streak',
                  accent: FeaturedSpotlightCard.brighten(p.flame),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _HeroMiniStat(
                  value:
                      '${overview.weeklyApprovedSubmissions}/${overview.weeklySubmissionTarget}',
                  label: 'Weekly proofs',
                  accent: FeaturedSpotlightCard.brighten(p.success),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final progressCard = GameCard(
      accentColor: p.primary,
      hero: true,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          XpBar(
            level: overview.level,
            currentXp: overview.totalXp,
            levelStartXp: overview.levelStartXp,
            nextLevelXp: overview.nextLevelXp,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              StreakFlame(
                streakDays: overview.streak,
                freezes: overview.freezes,
              ),
              if (overview.daysUntilExam != null)
                CountdownPill(daysLeft: overview.daysUntilExam!),
              StatusPill(
                label:
                    '${AppStrings.parentTodayBlocksLabel}: ${overview.todayDoneBlocks}/${overview.todayPlannedBlocks}',
                icon: Icons.check_circle_outline_rounded,
                color: p.success,
              ),
            ],
          ),
        ],
      ),
    );

    final leftChildren = <Widget>[
      heroSpotlight,
      const SizedBox(height: AppSpacing.md),
      _ParentSpotlightCarousel(overview: overview),
      const SizedBox(height: AppSpacing.md),
      progressCard,
    ];

    final rightChildren = <Widget>[
      QuestScoreCard(score: overview.questScore),
      const SizedBox(height: AppSpacing.md),
      WeeklyGoalCard(
        approved: overview.weeklyApprovedSubmissions,
        target: overview.weeklySubmissionTarget,
      ),
      const SizedBox(height: AppSpacing.md),
      AdherenceHeatmapCard(days: overview.adherenceLast14),
      const SizedBox(height: AppSpacing.md),
      _ParentMockTestsSection(mocks: overview.recentMockTests),
    ];

    return ResponsiveTwoColumn(
      padding: const EdgeInsets.all(AppSpacing.lg),
      gap: AppSpacing.md,
      leftFlex: 6,
      rightFlex: 5,
      leftChildren: leftChildren,
      rightChildren: rightChildren,
    );
  }
}

class _HeroMiniStat extends StatelessWidget {
  const _HeroMiniStat({
    required this.value,
    required this.label,
    required this.accent,
  });

  final String value;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: AppTextStyles.subtitle.copyWith(
              color: accent,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: FeaturedSpotlightCard.spotlightMuted,
              fontSize: 11,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// View-only spotlight insights carousel summarizing daily focus, 14-day study
/// rhythm, and latest mock test momentum.
class _ParentSpotlightCarousel extends StatefulWidget {
  const _ParentSpotlightCarousel({required this.overview});

  final ParentOverview overview;

  @override
  State<_ParentSpotlightCarousel> createState() =>
      _ParentSpotlightCarouselState();
}

class _ParentSpotlightCarouselState extends State<_ParentSpotlightCarousel> {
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

  void _syncAutoPlay() {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _pauseTimer();
      return;
    }
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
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
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    }
    _syncAutoPlay();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final o = widget.overview;
    final scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.45);
    final slideHeight = 162.0 * scale;

    final slides = _buildSlides(p, o);
    final activeAccent = FeaturedSpotlightCard.brighten(
      slides[_currentPage].accent,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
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
                _syncAutoPlay();
              }
              return false;
            },
            child: PageView.builder(
              controller: _pageController,
              itemCount: slides.length,
              onPageChanged: (index) {
                if (mounted) setState(() => _currentPage = index);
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SpotlightTagPill(
                                label: slide.eyebrow,
                                accent: slide.accent,
                                icon: slide.icon,
                              ),
                              SpotlightTagPill(
                                label: slide.badgeLabel,
                                accent: slide.accent,
                                solid: slide.solidBadge,
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    slide.headline,
                                    style: AppTextStyles.title.copyWith(
                                      color: FeaturedSpotlightCard.spotlightInk,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    slide.subtitle,
                                    style: AppTextStyles.caption.copyWith(
                                      color:
                                          FeaturedSpotlightCard.spotlightMuted,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            MetricRing(
                              progress: slide.ringProgress,
                              color: bright,
                              centerLabel: slide.ringLabel,
                              subLabel: slide.ringSubLabel,
                              size: 54,
                              strokeWidth: 5,
                              labelColor: FeaturedSpotlightCard.spotlightInk,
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

  List<_ParentInsightSlide> _buildSlides(AppPalette p, ParentOverview o) {
    final plannedToday = o.todayPlannedBlocks > 0 ? o.todayPlannedBlocks : 1;
    final todayRatio = o.todayPlannedBlocks > 0
        ? (o.todayDoneBlocks / plannedToday).clamp(0.0, 1.0)
        : 0.0;

    final todaySlide = _ParentInsightSlide(
      eyebrow: 'DAILY SNAPSHOT',
      badgeLabel: o.todayPlannedBlocks == 0
          ? 'Rest day'
          : (o.todayDoneBlocks >= o.todayPlannedBlocks
                ? 'Complete'
                : 'In progress'),
      solidBadge:
          o.todayPlannedBlocks > 0 && o.todayDoneBlocks >= o.todayPlannedBlocks,
      headline: o.todayPlannedBlocks == 0
          ? 'No Blocks Scheduled Today'
          : (o.todayDoneBlocks >= o.todayPlannedBlocks
                ? 'All Today\'s Study Done!'
                : '${o.todayPlannedBlocks - o.todayDoneBlocks} Study Block${(o.todayPlannedBlocks - o.todayDoneBlocks) == 1 ? '' : 's'} Remaining'),
      subtitle: o.daysUntilExam != null
          ? '${o.daysUntilExam} ${AppStrings.examCountdownDays} until exam · ${o.freezes} freeze${o.freezes == 1 ? '' : 's'} saved'
          : '${o.streak}-day active streak · Best ${o.longestStreak}d',
      ringProgress: todayRatio,
      ringLabel: '${o.todayDoneBlocks}/${o.todayPlannedBlocks}',
      ringSubLabel: 'today',
      icon: Icons.today_rounded,
      watermarkIcon: Icons.track_changes_rounded,
      accent: o.isFinalSprint ? p.flame : p.success,
      secondaryAccent: p.primary,
    );

    final activeDays = o.adherenceLast14.where((d) => d.done > 0).length;
    final total14Planned = o.adherenceLast14.fold<int>(
      0,
      (sum, d) => sum + d.planned,
    );
    final total14Done = o.adherenceLast14.fold<int>(
      0,
      (sum, d) => sum + d.done,
    );
    final adherenceRatio = total14Planned > 0
        ? (total14Done / total14Planned).clamp(0.0, 1.0)
        : 0.0;
    final adherencePct = (adherenceRatio * 100).round();

    final rhythmSlide = _ParentInsightSlide(
      eyebrow: '14-DAY RHYTHM',
      badgeLabel: '$activeDays/14 days active',
      solidBadge: false,
      headline: total14Planned == 0
          ? 'Building Study Routine'
          : '$adherencePct% Plan Adherence',
      subtitle: total14Planned == 0
          ? 'Completed study sessions appear here over a 14-day window.'
          : '$total14Done of $total14Planned planned blocks finished in 2 weeks.',
      ringProgress: adherenceRatio,
      ringLabel: '$adherencePct%',
      ringSubLabel: '14d',
      icon: Icons.calendar_view_week_rounded,
      watermarkIcon: Icons.insights_rounded,
      accent: p.info,
      secondaryAccent: p.primary,
    );

    final mocks = o.recentMockTests;
    final latestMock = mocks.firstOrNull;
    final prevMock = mocks.length > 1 ? mocks[1] : null;
    final delta = latestMock != null && prevMock != null
        ? (latestMock.scorePct - prevMock.scorePct).round()
        : null;

    final mockSlide = _ParentInsightSlide(
      eyebrow: 'EXAM READINESS',
      badgeLabel: delta != null
          ? '${delta >= 0 ? '+' : ''}$delta% trend'
          : (latestMock != null ? latestMock.takenOn : 'Weekly goal'),
      solidBadge: delta != null && delta > 0,
      headline: latestMock != null
          ? latestMock.title
          : '${o.weeklyApprovedSubmissions}/${o.weeklySubmissionTarget} Weekly Proofs',
      subtitle: latestMock != null
          ? '${latestMock.subjectName ?? 'Mock exam'} · Recorded ${latestMock.takenOn}'
          : AppStrings.parentNoMocksYet,
      ringProgress: latestMock != null
          ? (latestMock.scorePct / 100).clamp(0.0, 1.0)
          : (o.weeklySubmissionTarget > 0
                ? (o.weeklyApprovedSubmissions / o.weeklySubmissionTarget).clamp(
                    0.0,
                    1.0,
                  )
                : 0.0),
      ringLabel: latestMock != null
          ? '${latestMock.scorePct.round()}%'
          : '${o.weeklyApprovedSubmissions}/${o.weeklySubmissionTarget}',
      ringSubLabel: latestMock != null ? 'mock' : 'proofs',
      icon: Icons.school_rounded,
      watermarkIcon: Icons.workspace_premium_rounded,
      accent: p.xpGold,
      secondaryAccent: p.flame,
    );

    return [todaySlide, rhythmSlide, mockSlide];
  }
}

class _ParentInsightSlide {
  const _ParentInsightSlide({
    required this.eyebrow,
    required this.badgeLabel,
    required this.solidBadge,
    required this.headline,
    required this.subtitle,
    required this.ringProgress,
    required this.ringLabel,
    required this.ringSubLabel,
    required this.icon,
    required this.watermarkIcon,
    required this.accent,
    required this.secondaryAccent,
  });

  final String eyebrow;
  final String badgeLabel;
  final bool solidBadge;
  final String headline;
  final String subtitle;
  final double ringProgress;
  final String ringLabel;
  final String ringSubLabel;
  final IconData icon;
  final IconData watermarkIcon;
  final Color accent;
  final Color secondaryAccent;
}

class _ParentMockTestsSection extends StatelessWidget {
  const _ParentMockTestsSection({required this.mocks});

  final List<MockTest> mocks;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    if (mocks.isEmpty) {
      return GameCard(
        style: GameCardStyle.tonal,
        child: Row(
          children: [
            AppIconBadge(
              icon: Icons.assessment_outlined,
              color: p.info,
              size: 38,
              iconSize: 19,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    AppStrings.parentRecentMocksLabel,
                    style: AppTextStyles.subtitle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppStrings.parentNoMocksYet,
                    style: AppTextStyles.caption.copyWith(color: p.textMid),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final recent = mocks.take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MockScoreChartCard(mocks: mocks),
        const SizedBox(height: AppSpacing.md),
        GameCard(
          accentPlacement: GameCardAccent.none,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        AppStrings.parentRecentMocksLabel,
                        style: AppTextStyles.subtitle,
                      ),
                    ),
                    StatusPill(
                      label: '${mocks.length} recorded',
                      color: p.info,
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.border),
              for (var i = 0; i < recent.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      AppIconBadge(
                        icon: Icons.quiz_outlined,
                        color: p.info,
                        size: 34,
                        iconSize: 17,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              recent[i].title,
                              style: AppTextStyles.body.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${recent[i].subjectName ?? 'General'} · ${recent[i].takenOn}',
                              style: AppTextStyles.caption.copyWith(
                                color: p.textMid,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      StatusPill(
                        label: '${recent[i].scorePct.round()}%',
                        color: recent[i].scorePct >= 75
                            ? p.success
                            : (recent[i].scorePct >= 50
                                  ? p.xpGold
                                  : p.flame),
                      ),
                    ],
                  ),
                ),
                if (i < recent.length - 1)
                  Divider(height: 1, color: p.border.withValues(alpha: 0.45)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
