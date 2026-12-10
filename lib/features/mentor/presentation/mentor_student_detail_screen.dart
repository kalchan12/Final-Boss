import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/game_lock/data/game_lock_repository.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_providers.dart';
import 'package:final_boss/features/mentor/data/student_detail_repository.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/mentor/presentation/add_mock_test_sheet.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_providers.dart';
import 'package:final_boss/features/mentor/presentation/mock_test_providers.dart';
import 'package:final_boss/features/mentor/presentation/student_detail_charts.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/quest_score_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final studentQuestScoreProvider = FutureProvider.family<QuestScore, String>((
  ref,
  studentId,
) async {
  final repo = ref.read(profileRepositoryProvider);
  final result = await repo.fetchQuestScore(studentId: studentId);
  switch (result) {
    case Success(:final data):
      return data;
    case Failure(:final message):
      throw Exception(message);
  }
}, retry: (_, _) => null);

/// Mentor student detail: Quest Score, 14-day adherence heatmap, mock chart,
/// upcoming schedule, XP history, and exam/baseline settings.
class MentorStudentDetailScreen extends ConsumerWidget {
  const MentorStudentDetailScreen({
    super.key,
    required this.studentId,
    this.studentName,
  });

  final String studentId;
  final String? studentName;

  Future<void> _openAddMock(BuildContext context, WidgetRef ref) async {
    final outcome = await showModalBottomSheet<MockTestOutcome>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (_) => AddMockTestSheet(studentId: studentId),
    );

    if (outcome != null && context.mounted) {
      ref.invalidate(studentQuestScoreProvider(studentId));
      ref.invalidate(studentDetailProvider(studentId));
      final msg = outcome.bossBonus
          ? '${AppStrings.bossBonusLabel} (+${outcome.xpAwarded} XP)'
          : 'Saved! Awarded +${outcome.xpAwarded} XP.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scoreAsync = ref.watch(studentQuestScoreProvider(studentId));
    final mocksAsync = ref.watch(studentMockTestsProvider(studentId));
    final detailAsync = ref.watch(studentDetailProvider(studentId));

    return Scaffold(
      appBar: AppBar(title: Text(studentName ?? AppStrings.studentDetailTitle)),
      body: ResponsiveCenter(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(studentQuestScoreProvider(studentId));
            ref.invalidate(studentMockTestsProvider(studentId));
            ref.invalidate(studentDetailProvider(studentId));
          },
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              scoreAsync.when(
                loading: () => const SkeletonCard(lines: 4),
                error: (_, _) => ErrorState(
                  message: AppStrings.loadQuestScoreError,
                  onRetry: () =>
                      ref.invalidate(studentQuestScoreProvider(studentId)),
                ),
                data: (score) => QuestScoreCard(score: score),
              ),
              const SizedBox(height: AppSpacing.lg),
              detailAsync.when(
                loading: () => const SkeletonCard(lines: 3),
                error: (_, _) => const SizedBox.shrink(),
                data: (detail) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (detail.adherence14d.isNotEmpty) ...[
                      AdherenceHeatmapCard(days: detail.adherence14d),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ],
                ),
              ),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      AppStrings.mockTestsTitle,
                      style: AppTextStyles.title,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _openAddMock(context, ref),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text(AppStrings.addMockTestButton),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              mocksAsync.when(
                loading: () => const SkeletonCard(lines: 2),
                error: (_, _) => ErrorState(
                  message: AppStrings.loadMockTestsError,
                  onRetry: () =>
                      ref.invalidate(studentMockTestsProvider(studentId)),
                ),
                data: (mocks) {
                  if (mocks.isEmpty) {
                    return const EmptyState(
                      icon: Icons.assessment_rounded,
                      title: AppStrings.mockTestsTitle,
                      subtitle: AppStrings.noMockTestsYet,
                      accentColor: AppColors.info,
                    );
                  }

                  return Column(
                    children: [
                      MockScoreChartCard(mocks: mocks),
                      const SizedBox(height: AppSpacing.md),
                      for (final m in mocks) ...[
                        GameCard(
                          accentColor: AppColors.info,
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.title,
                                      style: AppTextStyles.subtitle,
                                    ),
                                    Text(
                                      '${m.takenOn}'
                                      '${m.subjectName != null ? ' · ${m.subjectName}' : ''}',
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${m.scorePct.toStringAsFixed(0)}%',
                                style: AppTextStyles.statNumber.copyWith(
                                  color: AppColors.xpGold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  );
                },
              ),
              if (detailAsync.asData?.value case final detail?) ...[
                const SizedBox(height: AppSpacing.lg),
                _UpcomingScheduleCard(blocks: detail.upcomingBlocks),
                const SizedBox(height: AppSpacing.lg),
                _XpHistoryCard(entries: detail.xpHistory),
                const SizedBox(height: AppSpacing.lg),
                _StudentSettingsCard(
                  studentId: studentId,
                  initial: detail.settings,
                ),
                const SizedBox(height: AppSpacing.lg),
                _MentorGameLockCard(studentId: studentId),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MentorGameLockCard extends ConsumerStatefulWidget {
  const _MentorGameLockCard({required this.studentId});

  final String studentId;

  @override
  ConsumerState<_MentorGameLockCard> createState() =>
      _MentorGameLockCardState();
}

class _MentorGameLockCardState extends ConsumerState<_MentorGameLockCard> {
  GameLockRemoteSettings? _settings;
  bool _isIssuing = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final res = await ref
        .read(gameLockRepositoryProvider)
        .fetchSettings(studentId: widget.studentId);
    if (!mounted) return;
    if (res case Success(:final data)) {
      setState(() => _settings = data);
    }
  }

  Future<void> _issueFallbackCode() async {
    setState(() => _isIssuing = true);
    final res = await ref
        .read(gameLockRepositoryProvider)
        .issueFallbackCode(widget.studentId);
    if (!mounted) return;
    setState(() => _isIssuing = false);

    switch (res) {
      case Success(:final data):
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text(AppStrings.gameLockFallbackCodeDialogTitle),
            content: SelectableText(
              data,
              style: AppTextStyles.display.copyWith(color: AppColors.xpGold),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text(AppStrings.cancelButton),
              ),
            ],
          ),
        );
      case Failure(:final message):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _settings;

    return GameCard(
      accentColor: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            AppStrings.gameLockMentorSectionTitle,
            style: AppTextStyles.subtitle,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            s == null
                ? AppStrings.gameLockMentorOffLabel
                : '${s.enabled ? AppStrings.gameLockMentorActiveLabel : AppStrings.gameLockMentorOffLabel}'
                      ' · ${s.blockedPackages.length} apps'
                      ' · ${AppStrings.gameLockBlockedEventsLabel}: ${s.blockedEventCount}',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _isIssuing ? null : _issueFallbackCode,
            icon: const Icon(Icons.vpn_key_rounded),
            label: const Text(AppStrings.gameLockIssueFallbackButton),
          ),
        ],
      ),
    );
  }
}

class _UpcomingScheduleCard extends StatelessWidget {
  const _UpcomingScheduleCard({required this.blocks});

  final List<UpcomingBlock> blocks;

  @override
  Widget build(BuildContext context) {
    return GameCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            AppStrings.upcomingBlocksTitle,
            style: AppTextStyles.subtitle,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (blocks.isEmpty)
            const Text(
              AppStrings.noUpcomingBlocks,
              style: AppTextStyles.caption,
            )
          else
            for (final b in blocks)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(child: Text(b.title, style: AppTextStyles.body)),
                    Text(
                      '${b.plannedDate} · ${b.shortTime}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _XpHistoryCard extends StatelessWidget {
  const _XpHistoryCard({required this.entries});

  final List<XpHistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    return GameCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(AppStrings.xpHistoryTitle, style: AppTextStyles.subtitle),
          const SizedBox(height: AppSpacing.sm),
          if (entries.isEmpty)
            const Text(AppStrings.noXpHistory, style: AppTextStyles.caption)
          else
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${e.reason} · ${e.localDay}',
                        style: AppTextStyles.caption,
                      ),
                    ),
                    Text(
                      '+${e.amount} XP',
                      style: AppTextStyles.statNumber.copyWith(
                        fontSize: 15,
                        color: AppColors.xpGold,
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

class _StudentSettingsCard extends ConsumerStatefulWidget {
  const _StudentSettingsCard({required this.studentId, required this.initial});

  final String studentId;
  final StudentDetailSettings initial;

  @override
  ConsumerState<_StudentSettingsCard> createState() =>
      _StudentSettingsCardState();
}

class _StudentSettingsCardState extends ConsumerState<_StudentSettingsCard> {
  late final TextEditingController _baselineController;
  String? _examDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _examDate = widget.initial.examDate;
    _baselineController = TextEditingController(
      text: widget.initial.baselineReadiness.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _baselineController.dispose();
    super.dispose();
  }

  Future<void> _pickExamDate() async {
    final now = DateHelpers.addisToday();
    final initial = _examDate != null
        ? DateHelpers.parseIsoDate(_examDate!)
        : now.add(const Duration(days: 50));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() => _examDate = DateHelpers.toIsoDate(picked));
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final baseline =
        double.tryParse(_baselineController.text.trim()) ??
        widget.initial.baselineReadiness;

    final res = await ref
        .read(studentDetailRepositoryProvider)
        .updateSettings(
          studentId: widget.studentId,
          examDate: _examDate,
          weeklySubmissionTarget: widget.initial.weeklySubmissionTarget,
          baselineReadiness: baseline.clamp(0, 100),
        );

    if (!mounted) return;
    setState(() => _saving = false);

    switch (res) {
      case Success():
        ref.invalidate(studentDetailProvider(widget.studentId));
        ref.invalidate(studentQuestScoreProvider(widget.studentId));
        ref.invalidate(mentorDashboardProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.settingsSavedMessage)),
        );
      case Failure(:final message):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameCard(
      accentColor: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            AppStrings.studentSettingsTitle,
            style: AppTextStyles.subtitle,
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _saving ? null : _pickExamDate,
            icon: const Icon(Icons.event_rounded),
            label: Text(
              '${AppStrings.examDateLabel}: ${_examDate ?? '50-day default'}',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _baselineController,
            enabled: !_saving,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: AppStrings.baselineReadinessLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          BigButton(
            label: AppStrings.saveSettingsButton,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}
