import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/data/student_detail_repository.dart';
import 'package:final_boss/features/mentor/domain/review_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_providers.dart';
import 'package:final_boss/features/mentor/presentation/mentor_review_providers.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_detail_screen.dart';
import 'package:final_boss/features/submissions/domain/submission.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mentor review queue: focused 2-panel worksheet viewer and unified grading controls.
class MentorReviewScreen extends ConsumerStatefulWidget {
  const MentorReviewScreen({super.key});

  @override
  ConsumerState<MentorReviewScreen> createState() => _MentorReviewScreenState();
}

class _MentorReviewScreenState extends ConsumerState<MentorReviewScreen> {
  final _feedbackController = TextEditingController();
  double _bonusXp = 0;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _submitReview(PendingReviewItem item, bool approve) async {
    setState(() => _isSubmitting = true);

    final result = await ref
        .read(mentorReviewQueueProvider.notifier)
        .submitReview(
          submissionId: item.id,
          approve: approve,
          bonusXp: approve ? _bonusXp.round() : 0,
          feedback: _feedbackController.text.trim(),
        );

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      if (result is Success<ReviewOutcome>) {
        _bonusXp = 0;
        _feedbackController.clear();
      }
    });

    switch (result) {
      case Success(:final data):
        ref.invalidate(mentorDashboardProvider);
        ref.invalidate(studentDetailProvider(item.studentId));
        ref.invalidate(studentQuestScoreProvider(item.studentId));
        final message = approve
            ? 'Approved! Awarded +${data.xpAwarded} XP.'
            : 'Sent back to student.';
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(message),
              duration: const Duration(seconds: 2),
            ),
          );
      case Failure(:final message):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(message),
              duration: const Duration(seconds: 3),
            ),
          );
    }
  }

  String _formatSubmittedAt(DateTime dt) {
    final addis = dt.toUtc().add(const Duration(hours: 3));
    return '${DateHelpers.monthShort(addis.month)} ${addis.day} · '
        '${DateHelpers.formatTime24(addis.hour, addis.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final queueAsync = ref.watch(mentorReviewQueueProvider);
    final pendingItems =
        queueAsync.asData?.value ?? const <PendingReviewItem>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.mentorReviewTitle),
        actions: [
          if (pendingItems.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: StatusPill(
                label: '${pendingItems.length} pending',
                color: p.flame,
              ),
            ),
          IconButton(
            tooltip: AppStrings.refreshTooltip,
            onPressed: _isSubmitting
                ? null
                : () =>
                      ref.read(mentorReviewQueueProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: queueAsync.when(
        loading: () => const SkeletonList(itemCount: 2, linesPerCard: 4),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ErrorState(
              message: AppStrings.loadReviewError,
              onRetry: () =>
                  ref.read(mentorReviewQueueProvider.notifier).refresh(),
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: EmptyState(
                  icon: Icons.fact_check_rounded,
                  title: AppStrings.reviewQueueEmptyTitle,
                  subtitle: AppStrings.reviewQueueEmptySubtitle,
                  accentColor: p.success,
                ),
              ),
            );
          }

          final current = items.first;

          return LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= AppBreakpoints.twoColumn;
              final photoHeight = isWide ? 380.0 : 240.0;

              final photoCard = GameCard(
                accentPlacement: GameCardAccent.none,
                padding: EdgeInsets.zero,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  child: SizedBox(
                    height: photoHeight,
                    child: RepaintBoundary(
                      child: InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 4.0,
                        child: current.signedImageUrl != null
                            ? Image.network(
                                current.signedImageUrl!,
                                cacheWidth: 1400,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) =>
                                    const _PhotoFallback(),
                              )
                            : const _PhotoFallback(),
                      ),
                    ),
                  ),
                ),
              );

              final sourceColor = switch (current.workSource) {
                WorkSource.schoolWorksheet => p.info,
                WorkSource.mentorWorksheet => p.primary,
                WorkSource.studentQuestion => p.flame,
              };

              final reviewCard = GameCard(
                accentPlacement: GameCardAccent.none,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            current.studentName,
                            style: AppTextStyles.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (current.subjectName != null)
                          StatusPill(
                            label: current.subjectName!,
                            color: p.primary,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '@${current.studentNickname} · '
                          '${_formatSubmittedAt(current.createdAt)}',
                          style: AppTextStyles.caption.copyWith(
                            color: p.textMid,
                          ),
                        ),
                        StatusPill(
                          label: current.workSource.mentorLabel,
                          icon: current.workSource.icon,
                          color: sourceColor,
                        ),
                      ],
                    ),
                    if (current.workSource == WorkSource.studentQuestion) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        AppStrings.questionReviewHint,
                        style: AppTextStyles.caption.copyWith(
                          color: sourceColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    if (current.note != null && current.note!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(current.note!, style: AppTextStyles.body),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Divider(height: 1, color: p.border),
                    const SizedBox(height: AppSpacing.sm),
                    SectionHeader(
                      title: AppStrings.bonusXpLabel,
                      icon: Icons.bolt_rounded,
                      accent: p.xpGold,
                      trailing: StatusPill(
                        label: '+${_bonusXp.round()} XP',
                        color: p.xpGold,
                      ),
                    ),
                    Slider(
                      value: _bonusXp,
                      min: 0,
                      max: 30,
                      divisions: 6,
                      label: '+${_bonusXp.round()}',
                      activeColor: p.xpGold,
                      onChanged: _isSubmitting
                          ? null
                          : (value) => setState(() => _bonusXp = value),
                    ),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final chip in AppStrings.quickFeedbackChips)
                          ActionChip(
                            label: Text(chip),
                            backgroundColor: p.surfaceHigh,
                            side: BorderSide.none,
                            onPressed: _isSubmitting
                                ? null
                                : () => setState(
                                    () => _feedbackController.text = chip,
                                  ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _feedbackController,
                      enabled: !_isSubmitting,
                      decoration: const InputDecoration(
                        labelText: AppStrings.feedbackLabel,
                        hintText: AppStrings.feedbackHint,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isSubmitting
                                ? null
                                : () => _submitReview(current, false),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: p.danger,
                              side: BorderSide(color: p.danger),
                            ),
                            icon: const Icon(Icons.close_rounded),
                            label: const Text(AppStrings.rejectButton),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isSubmitting
                                ? null
                                : () => _submitReview(current, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: p.success,
                              foregroundColor:
                                  ThemeData.estimateBrightnessForColor(
                                            p.success,
                                          ) ==
                                          Brightness.dark
                                      ? Colors.white
                                      : p.onXpGold,
                            ),
                            icon: const Icon(Icons.check_rounded),
                            label: const Text(AppStrings.approveButton),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );

              return ResponsiveTwoColumn(
                padding: const EdgeInsets.all(AppSpacing.lg),
                gap: AppSpacing.md,
                leftChildren: [photoCard],
                rightChildren: [reviewCard],
              );
            },
          );
        },
      ),
    );
  }
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      color: p.surfaceHigh,
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined, size: 56, color: p.textMid),
    );
  }
}
