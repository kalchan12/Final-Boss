import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/game_lock/data/game_lock_repository.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_providers.dart';
import 'package:final_boss/features/mentor/data/student_detail_repository.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/mentor/presentation/add_mock_test_sheet.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_providers.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_providers.dart';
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
import 'package:final_boss/shared/widgets/xp_history_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final studentQuestScoreProvider = FutureProvider.family<QuestScore, String>((
  ref,
  studentId,
) async {
  ref.watch(authControllerProvider.select((s) => s.profile?.id));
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
    final p = context.palette;
    final outcome = await showModalBottomSheet<MockTestOutcome>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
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
      ref.invalidate(mentorDashboardProvider);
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
                  final p = context.palette;
                  if (mocks.isEmpty) {
                    return EmptyState(
                      icon: Icons.assessment_rounded,
                      title: AppStrings.mockTestsTitle,
                      subtitle: AppStrings.noMockTestsYet,
                      accentColor: p.info,
                    );
                  }

                  return Column(
                    children: [
                      MockScoreChartCard(mocks: mocks),
                      const SizedBox(height: AppSpacing.md),
                      for (final m in mocks) ...[
                        GameCard(
                          accentColor: p.info,
                          style: GameCardStyle.tonal,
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
                                  color: p.xpGold,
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
                XpHistoryCard(entries: detail.xpHistory),
                const SizedBox(height: AppSpacing.lg),
                _StudentSettingsCard(
                  studentId: studentId,
                  initial: detail.settings,
                ),
                const SizedBox(height: AppSpacing.lg),
                _MentorGameLockCard(studentId: studentId),
                const SizedBox(height: AppSpacing.lg),
                _StudentAccountActionsCard(
                  studentId: studentId,
                  studentName: studentName ?? AppStrings.studentDetailTitle,
                ),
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
              style: AppTextStyles.display.copyWith(
                color: Theme.of(ctx).colorScheme.secondary,
              ),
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
    final p = context.palette;
    final s = _settings;

    return GameCard(
      accentColor: p.primary,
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
      style: GameCardStyle.tonal,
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
  late int _weeklyTarget;
  double? _finalExamScore;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _examDate = widget.initial.examDate;
    _weeklyTarget = widget.initial.weeklySubmissionTarget.clamp(1, 14);
    _finalExamScore = widget.initial.finalExamScore;
    _baselineController = TextEditingController(
      text: widget.initial.baselineReadiness.toStringAsFixed(0),
    );
  }

  @override
  void didUpdateWidget(covariant _StudentSettingsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initial.examDate != widget.initial.examDate ||
        oldWidget.initial.weeklySubmissionTarget !=
            widget.initial.weeklySubmissionTarget ||
        oldWidget.initial.baselineReadiness !=
            widget.initial.baselineReadiness ||
        oldWidget.initial.finalExamScore != widget.initial.finalExamScore) {
      _examDate = widget.initial.examDate;
      _weeklyTarget = widget.initial.weeklySubmissionTarget.clamp(1, 14);
      _finalExamScore = widget.initial.finalExamScore;
      _baselineController.text =
          widget.initial.baselineReadiness.toStringAsFixed(0);
    }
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

  Future<void> _editFinalExamScore() async {
    final scoreCtrl = TextEditingController(
      text: _finalExamScore != null ? _finalExamScore!.toStringAsFixed(0) : '',
    );
    final result = await showDialog<double?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.setFinalExamButton),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              AppStrings.finalExamLockHint,
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: scoreCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: AppStrings.finalExamScoreLabel,
                hintText: '0 - 100',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(AppStrings.cancelButton),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(scoreCtrl.text.trim());
              if (parsed != null && parsed >= 0 && parsed <= 100) {
                Navigator.of(ctx).pop(parsed);
              }
            },
            child: const Text(AppStrings.confirmButton),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => scoreCtrl.dispose());
    if (result != null && mounted) {
      setState(() => _finalExamScore = result);
      await _save();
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
          weeklySubmissionTarget: _weeklyTarget,
          baselineReadiness: baseline.clamp(0, 100),
          finalExamScore: _finalExamScore,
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
    final p = context.palette;
    return GameCard(
      accentColor: p.primary,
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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      AppStrings.weeklyTargetLabel,
                      style: AppTextStyles.body,
                    ),
                    Text(
                      AppStrings.weeklyTargetHint,
                      style: AppTextStyles.caption.copyWith(color: p.textMid),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Decrease target',
                onPressed: _saving || _weeklyTarget <= 1
                    ? null
                    : () => setState(() => _weeklyTarget--),
                icon: const Icon(Icons.remove_circle_outline_rounded),
              ),
              Text(
                '$_weeklyTarget',
                style: AppTextStyles.statNumber.copyWith(color: p.primary),
              ),
              IconButton(
                tooltip: 'Increase target',
                onPressed: _saving || _weeklyTarget >= 14
                    ? null
                    : () => setState(() => _weeklyTarget++),
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            ],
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
          if (_finalExamScore != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${AppStrings.finalExamScoreLabel}: '
                    '${_finalExamScore!.toStringAsFixed(0)}%',
                    style: AppTextStyles.caption.copyWith(
                      color: p.xpGold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _saving
                      ? null
                      : () async {
                          setState(() => _finalExamScore = null);
                          await _save();
                        },
                  child: const Text(AppStrings.clearFinalExamButton),
                ),
              ],
            ),
          ] else
            OutlinedButton.icon(
              onPressed: _saving ? null : _editFinalExamScore,
              icon: const Icon(Icons.lock_outline_rounded),
              label: const Text(AppStrings.setFinalExamButton),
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

class _StudentAccountActionsCard extends ConsumerStatefulWidget {
  const _StudentAccountActionsCard({
    required this.studentId,
    required this.studentName,
  });

  final String studentId;
  final String studentName;

  @override
  ConsumerState<_StudentAccountActionsCard> createState() =>
      _StudentAccountActionsCardState();
}

class _StudentAccountActionsCardState
    extends ConsumerState<_StudentAccountActionsCard> {
  bool _isBusy = false;

  Future<void> _resetPassword() async {
    final formKey = GlobalKey<FormState>();
    final pwdCtrl = TextEditingController();
    var obscure = true;

    final newPassword = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(AppStrings.resetPasswordTitle),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: pwdCtrl,
              obscureText: obscure,
              decoration: InputDecoration(
                labelText: AppStrings.passwordLabel,
                hintText: AppStrings.passwordHint,
                suffixIcon: IconButton(
                  tooltip: obscure
                      ? AppStrings.showPasswordTooltip
                      : AppStrings.hidePasswordTooltip,
                  onPressed: () => setDialogState(() => obscure = !obscure),
                  icon: Icon(
                    obscure
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                ),
              ),
              validator: (v) {
                if ((v ?? '').length < 8) {
                  return AppStrings.passwordTooShortError;
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(AppStrings.cancelButton),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(ctx).pop(pwdCtrl.text);
                }
              },
              child: const Text(AppStrings.confirmButton),
            ),
          ],
        ),
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => pwdCtrl.dispose());
    if (newPassword == null || !mounted) return;

    setState(() => _isBusy = true);
    final res = await ref
        .read(mentorStudentsProvider.notifier)
        .resetPassword(
          studentId: widget.studentId,
          newPassword: newPassword,
        );
    if (!mounted) return;
    setState(() => _isBusy = false);

    switch (res) {
      case Success():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.resetPasswordSuccess)),
        );
      case Failure(:final message):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _deleteStudent() async {
    final p = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.deleteStudentTitle),
        content: Text(
          '${widget.studentName}: ${AppStrings.deleteStudentWarning}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancelButton),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              AppStrings.deleteButton,
              style: TextStyle(color: p.danger),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    final res = await ref
        .read(mentorStudentsProvider.notifier)
        .deleteStudent(widget.studentId);
    if (!mounted) return;

    switch (res) {
      case Success():
        ref.invalidate(mentorDashboardProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.deleteStudentSuccess)),
        );
        context.pop();
      case Failure(:final message):
        setState(() => _isBusy = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GameCard(
      accentColor: p.danger,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            AppStrings.studentAccountTitle,
            style: AppTextStyles.subtitle,
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _isBusy ? null : _resetPassword,
            icon: const Icon(Icons.lock_reset_rounded),
            label: const Text(AppStrings.resetPasswordButton),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _isBusy ? null : _deleteStudent,
            style: OutlinedButton.styleFrom(
              foregroundColor: p.danger,
              side: BorderSide(color: p.danger),
            ),
            icon: const Icon(Icons.delete_forever_rounded),
            label: const Text(AppStrings.deleteStudentButton),
          ),
        ],
      ),
    );
  }
}
