import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/app_feedback.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/arena/presentation/arena_providers.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/features/practice/domain/practice_models.dart';
import 'package:final_boss/features/practice/presentation/practice_providers.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Student MCQ practice mode over mentor-written questions.
class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key});

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  int _index = 0;
  int? _chosenIndex;
  QuestionAttemptOutcome? _outcome;
  bool _isSubmitting = false;

  void _selectSubject(String? subjectId) {
    setState(() {
      _index = 0;
      _chosenIndex = null;
      _outcome = null;
    });
    ref.read(practiceSubjectFilterProvider.notifier).select(subjectId);
  }

  Future<void> _submitChoice(PracticeQuestion q, int optionIndex) async {
    if (_isSubmitting || _outcome != null) return;

    final soundEnabled = AppFeedback.readSoundEnabled(context);
    AppFeedback.tap(soundEnabled: soundEnabled);
    setState(() {
      _isSubmitting = true;
      _chosenIndex = optionIndex;
    });

    final res = await ref
        .read(practiceRepositoryProvider)
        .submitAttempt(questionId: q.id, chosenIndex: optionIndex);

    if (!mounted) return;

    switch (res) {
      case Success(:final data):
        setState(() {
          _isSubmitting = false;
          _outcome = data;
        });
        ref
            .read(practiceQuestionsProvider.notifier)
            .markAttempted(q.id, correct: data.correct);
        if (data.xpGained > 0) {
          AppFeedback.celebrate(levelUp: false, soundEnabled: soundEnabled);
          ref.invalidate(questScoreProvider);
          ref.invalidate(studentBadgesProvider);
          ref.invalidate(myXpHistoryProvider);
          ref.invalidate(arenaLeaderboardProvider);
          ref.read(homeControllerProvider.notifier).refresh();
        }
      case Failure(:final message):
        setState(() {
          _isSubmitting = false;
          _chosenIndex = null;
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _nextQuestion(int total) {
    if (total <= 0) return;
    setState(() {
      _index = (_index + 1) % total;
      _chosenIndex = null;
      _outcome = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final selectedSubjectId = ref.watch(practiceSubjectFilterProvider);
    final subjectsAsync = ref.watch(subjectsProvider);
    final questionsAsync = ref.watch(practiceQuestionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.practiceTitle)),
      body: ResponsiveCenter(
        child: Column(
          children: [
            subjectsAsync.maybeWhen(
              data: (subjects) {
                if (subjects.isEmpty) return const SizedBox.shrink();
                return SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: ChoiceChip(
                          label: const Text(AppStrings.allSubjectsFilter),
                          selected: selectedSubjectId == null,
                          onSelected: (_) => _selectSubject(null),
                        ),
                      ),
                      for (final s in subjects)
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: ChoiceChip(
                            label: Text(s.name),
                            selected: selectedSubjectId == s.id,
                            onSelected: (_) => _selectSubject(s.id),
                          ),
                        ),
                    ],
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
            Expanded(
              child: questionsAsync.when(
                loading: () =>
                    const SkeletonList(itemCount: 2, linesPerCard: 4),
                error: (_, _) => Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Center(
                    child: ErrorState(
                      message: AppStrings.loadPracticeError,
                      onRetry: () => ref
                          .read(practiceQuestionsProvider.notifier)
                          .refresh(),
                    ),
                  ),
                ),
                data: (questions) {
                  if (questions.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Center(
                        child: EmptyState(
                          icon: Icons.quiz_rounded,
                          title: AppStrings.practiceEmptyTitle,
                          subtitle: AppStrings.practiceEmptySubtitle,
                          accentColor: p.primary,
                        ),
                      ),
                    );
                  }

                  final safeIndex = _index % questions.length;
                  final q = questions[safeIndex];
                  final subjectColor = q.subjectColor != null
                      ? AppColors.fromSubjectHex(q.subjectColor!)
                      : p.primary;
                  final outcome = _outcome;

                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      Row(
                        children: [
                          if (q.subjectName != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: subjectColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.chip,
                                ),
                              ),
                              child: Text(
                                q.subjectName!,
                                style: AppTextStyles.caption.copyWith(
                                  color: subjectColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          const Spacer(),
                          if (q.alreadyCorrect)
                            Container(
                              margin: const EdgeInsets.only(
                                right: AppSpacing.sm,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: p.success.withValues(
                                  alpha: 0.16,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.chip,
                                ),
                              ),
                              child: Text(
                                AppStrings.alreadyMasteredTag,
                                style: AppTextStyles.caption.copyWith(
                                  color: p.success,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          Text(
                            '${safeIndex + 1} / ${questions.length}',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      GameCard(
                        accentColor: subjectColor,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(q.text, style: AppTextStyles.title),
                            const SizedBox(height: AppSpacing.lg),
                            for (var i = 0; i < q.options.length; i++) ...[
                              _OptionTile(
                                label: String.fromCharCode(65 + i),
                                text: q.options[i],
                                isSelected: _chosenIndex == i,
                                isCorrect: outcome != null
                                    ? outcome.correctIndex == i
                                    : null,
                                isWrongSelected: outcome != null
                                    ? (_chosenIndex == i && !outcome.correct)
                                    : false,
                                onTap: _isSubmitting || outcome != null
                                    ? null
                                    : () => _submitChoice(q, i),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                          ],
                        ),
                      ),
                      if (outcome != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        GameCard(
                          accentColor: outcome.correct
                              ? p.success
                              : p.danger,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    outcome.correct
                                        ? Icons.check_circle_rounded
                                        : Icons.cancel_rounded,
                                    color: outcome.correct
                                        ? p.success
                                        : p.danger,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      outcome.correct
                                          ? AppStrings.correctAnswerBanner
                                          : AppStrings.wrongAnswerBanner,
                                      style: AppTextStyles.subtitle.copyWith(
                                        color: outcome.correct
                                            ? p.success
                                            : p.danger,
                                      ),
                                    ),
                                  ),
                                  if (outcome.xpGained > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.sm,
                                        vertical: AppSpacing.xs,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p.xpGold.withValues(
                                          alpha: 0.2,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.chip,
                                        ),
                                      ),
                                      child: Text(
                                        '+${outcome.xpGained} XP',
                                        style: AppTextStyles.caption.copyWith(
                                          color: p.xpGold,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (outcome.explanation.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  outcome.explanation,
                                  style: AppTextStyles.body,
                                ),
                              ],
                              const SizedBox(height: AppSpacing.md),
                              BigButton(
                                label: AppStrings.nextQuestionButton,
                                icon: Icons.arrow_forward_rounded,
                                onPressed: () =>
                                    _nextQuestion(questions.length),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.text,
    required this.isSelected,
    required this.isCorrect,
    required this.isWrongSelected,
    required this.onTap,
  });

  final String label;
  final String text;
  final bool isSelected;
  final bool? isCorrect;
  final bool isWrongSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    var borderColor = p.border;
    var bgColor = p.surfaceHigh;
    var badgeTextColor = p.textHigh;

    if (isCorrect == true) {
      borderColor = p.success;
      bgColor = p.success.withValues(alpha: 0.14);
      badgeTextColor = Colors.white;
    } else if (isWrongSelected) {
      borderColor = p.danger;
      bgColor = p.danger.withValues(alpha: 0.14);
      badgeTextColor = Colors.white;
    } else if (isSelected) {
      borderColor = p.primary;
      bgColor = p.primary.withValues(alpha: 0.14);
      badgeTextColor = p.onPrimary;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.button),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppRadius.button),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: borderColor,
              child: Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: badgeTextColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(text, style: AppTextStyles.body)),
          ],
        ),
      ),
    );
  }
}
