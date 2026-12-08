import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/domain/review_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_review_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mentor review queue: pinch-zoom worksheet viewer, bonus XP slider, and quick feedback.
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
        final message = approve
            ? 'Approved! Awarded +${data.xpAwarded} XP.'
            : 'Sent back to student.';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      case Failure(:final message):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final queueAsync = ref.watch(mentorReviewQueueProvider);
    final pendingItems =
        queueAsync.asData?.value ?? const <PendingReviewItem>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.mentorReviewTitle),
        actions: [
          if (pendingItems.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: Chip(
                label: Text('${pendingItems.length} pending'),
                backgroundColor: AppColors.flame.withValues(alpha: 0.2),
                side: BorderSide.none,
              ),
            ),
        ],
      ),
      body: queueAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: GameCard(
              accentColor: AppColors.danger,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    AppStrings.loadReviewError,
                    style: AppTextStyles.body,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BigButton(
                    label: AppStrings.retryButton,
                    onPressed: () =>
                        ref.read(mentorReviewQueueProvider.notifier).refresh(),
                  ),
                ],
              ),
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: EmptyState(
                  icon: Icons.fact_check_rounded,
                  title: AppStrings.reviewQueueEmptyTitle,
                  subtitle: AppStrings.reviewQueueEmptySubtitle,
                  accentColor: AppColors.success,
                ),
              ),
            );
          }

          final current = items.first;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              GameCard(
                accentColor: AppColors.primary,
                padding: EdgeInsets.zero,
                child: SizedBox(
                  height: 260,
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: current.signedImageUrl != null
                        ? Image.network(
                            current.signedImageUrl!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const _PhotoFallback(),
                          )
                        : const _PhotoFallback(),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              GameCard(
                accentColor: AppColors.flame,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            current.studentName,
                            style: AppTextStyles.title,
                          ),
                        ),
                        if (current.subjectName != null)
                          Chip(
                            label: Text(current.subjectName!),
                            backgroundColor: AppColors.surfaceHigh,
                            side: BorderSide.none,
                          ),
                      ],
                    ),
                    Text(
                      '@${current.studentNickname}',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.xpGold,
                      ),
                    ),
                    if (current.note != null && current.note!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(current.note!, style: AppTextStyles.body),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              GameCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          AppStrings.bonusXpLabel,
                          style: AppTextStyles.subtitle,
                        ),
                        Text(
                          '+${_bonusXp.round()} XP',
                          style: AppTextStyles.statNumber.copyWith(
                            color: AppColors.xpGold,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _bonusXp,
                      min: 0,
                      max: 30,
                      divisions: 6,
                      label: '+${_bonusXp.round()}',
                      activeColor: AppColors.xpGold,
                      onChanged: _isSubmitting
                          ? null
                          : (value) => setState(() => _bonusXp = value),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final chip in AppStrings.quickFeedbackChips)
                          ActionChip(
                            label: Text(chip),
                            backgroundColor: AppColors.surfaceHigh,
                            side: BorderSide.none,
                            onPressed: _isSubmitting
                                ? null
                                : () => setState(
                                    () => _feedbackController.text = chip,
                                  ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _feedbackController,
                      enabled: !_isSubmitting,
                      decoration: const InputDecoration(
                        labelText: AppStrings.feedbackLabel,
                        hintText: AppStrings.feedbackHint,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isSubmitting
                                ? null
                                : () => _submitReview(current, false),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              side: const BorderSide(color: AppColors.danger),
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
                              backgroundColor: AppColors.success,
                              foregroundColor: AppColors.bg,
                            ),
                            icon: const Icon(Icons.check_rounded),
                            label: const Text(AppStrings.approveButton),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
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
    return Container(
      color: AppColors.surfaceHigh,
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        size: 56,
        color: AppColors.textMid,
      ),
    );
  }
}
