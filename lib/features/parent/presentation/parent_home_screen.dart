import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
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

/// Read-only progress view for a parent linked to a student.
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
            const Text(AppStrings.parentOverviewTitle),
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
            tooltip: AppStrings.refreshTooltip,
            onPressed: () => ref.invalidate(parentOverviewProvider),
            icon: const Icon(Icons.refresh_rounded),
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
          child: GameCard(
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
                      size: 52,
                      iconSize: 26,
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
                      style: AppTextStyles.caption.copyWith(color: p.danger),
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

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        ResponsiveCenter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FeaturedSpotlightCard(
                accent: p.primary,
                secondaryAccent: p.xpGold,
                watermarkIcon: Icons.family_restroom_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        SpotlightTagPill(
                          label: AppStrings.parentReadOnlyBadge,
                          accent: p.info,
                          icon: Icons.visibility_outlined,
                        ),
                        const Spacer(),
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
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        UserAvatar(
                          displayName: overview.studentDisplayName,
                          avatarPath: overview.avatarPath,
                          accentColor: FeaturedSpotlightCard.brighten(
                            p.primary,
                          ),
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
                          progress: (overview.questScore.total / 100)
                              .clamp(0.0, 1.0),
                          color: FeaturedSpotlightCard.brighten(p.xpGold),
                          centerLabel: '${overview.questScore.total}',
                          subLabel: 'score',
                          size: 58,
                          strokeWidth: 5.5,
                          labelColor: FeaturedSpotlightCard.spotlightInk,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              GameCard(
                accentColor: p.primary,
                hero: true,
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
              ),
              const SizedBox(height: AppSpacing.md),
              QuestScoreCard(score: overview.questScore),
              const SizedBox(height: AppSpacing.md),
              WeeklyGoalCard(
                approved: overview.weeklyApprovedSubmissions,
                target: overview.weeklySubmissionTarget,
              ),
              const SizedBox(height: AppSpacing.md),
              AdherenceHeatmapCard(days: overview.adherenceLast14),
              const SizedBox(height: AppSpacing.md),
              if (overview.recentMockTests.isNotEmpty)
                MockScoreChartCard(mocks: overview.recentMockTests)
              else
                GameCard(
                  accentPlacement: GameCardAccent.none,
                  child: Text(
                    AppStrings.parentNoMocksYet,
                    style: AppTextStyles.caption.copyWith(color: p.textMid),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
