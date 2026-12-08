import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:final_boss/features/mentor/presentation/add_mock_test_sheet.dart';
import 'package:final_boss/features/mentor/presentation/mock_test_providers.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/quest_score_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final studentQuestScoreProvider =
    FutureProvider.family<QuestScore, String>((ref, studentId) async {
      final repo = ref.read(profileRepositoryProvider);
      final result = await repo.fetchQuestScore(studentId: studentId);
      switch (result) {
        case Success(:final data):
          return data;
        case Failure(:final message):
          throw Exception(message);
      }
    });

/// Mentor view of a single student's Quest Score and Mock Tests (expanded in Task 10).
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

    return Scaffold(
      appBar: AppBar(
        title: Text(studentName ?? AppStrings.studentDetailTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          scoreAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            error: (_, _) => GameCard(
              accentColor: AppColors.danger,
              child: const Text(
                AppStrings.loadQuestScoreError,
                style: AppTextStyles.caption,
              ),
            ),
            data: (score) => QuestScoreCard(score: score),
          ),
          const SizedBox(height: AppSpacing.xl),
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
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            error: (_, _) => GameCard(
              accentColor: AppColors.danger,
              child: Column(
                children: [
                  const Text(
                    AppStrings.loadMockTestsError,
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  BigButton(
                    label: AppStrings.retryButton,
                    onPressed: () =>
                        ref.invalidate(studentMockTestsProvider(studentId)),
                  ),
                ],
              ),
            ),
            data: (mocks) {
              if (mocks.isEmpty) {
                return const GameCard(
                  child: Text(
                    AppStrings.noMockTestsYet,
                    style: AppTextStyles.caption,
                  ),
                );
              }

              return Column(
                children: [
                  for (final m in mocks) ...[
                    GameCard(
                      accentColor: AppColors.info,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.title, style: AppTextStyles.subtitle),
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
        ],
      ),
    );
  }
}
