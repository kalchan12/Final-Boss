import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/mentor/domain/mentor_student_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Mentor screen showing all assigned students and an action to add new ones.
class MentorStudentsScreen extends ConsumerWidget {
  const MentorStudentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentsAsync = ref.watch(mentorStudentsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.mentorStudentsTitle),
        actions: [
          IconButton(
            tooltip: AppStrings.manageSubjectsButton,
            onPressed: () => context.push(AppRoutes.mentorSubjects),
            icon: const Icon(Icons.menu_book_rounded),
          ),
          IconButton(
            tooltip: AppStrings.addStudentButton,
            onPressed: () => context.push(AppRoutes.mentorAddStudent),
            icon: const Icon(Icons.person_add_rounded),
          ),
        ],
      ),
      body: studentsAsync.when(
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
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 40,
                    color: AppColors.danger,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    AppStrings.loadStudentsError,
                    style: AppTextStyles.body,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BigButton(
                    label: AppStrings.retryButton,
                    icon: Icons.refresh_rounded,
                    onPressed: () {
                      ref.read(mentorStudentsProvider.notifier).refresh();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        data: (students) {
          if (students.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const EmptyState(
                      icon: Icons.groups_rounded,
                      title: AppStrings.mentorStudentsEmptyTitle,
                      subtitle: AppStrings.mentorStudentsSubtitle,
                      accentColor: AppColors.info,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    BigButton(
                      label: AppStrings.addStudentButton,
                      icon: Icons.person_add_rounded,
                      onPressed: () => context.push(AppRoutes.mentorAddStudent),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.mentorSubjects),
                      icon: const Icon(Icons.menu_book_rounded),
                      label: const Text(AppStrings.manageSubjectsButton),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(mentorStudentsProvider.notifier).refresh(),
            child: ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: students.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                if (index == students.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Column(
                      children: [
                        BigButton(
                          label: AppStrings.addStudentButton,
                          icon: Icons.person_add_rounded,
                          onPressed: () =>
                              context.push(AppRoutes.mentorAddStudent),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton.icon(
                          onPressed: () =>
                              context.push(AppRoutes.mentorSubjects),
                          icon: const Icon(Icons.menu_book_rounded),
                          label: const Text(AppStrings.manageSubjectsButton),
                        ),
                      ],
                    ),
                  );
                }
                return _StudentRowCard(student: students[index]);
              },
            ),
          );
        },
      ),
    );
  }
}

class _StudentRowCard extends StatelessWidget {
  const _StudentRowCard({required this.student});

  final StudentSummary student;

  @override
  Widget build(BuildContext context) {
    return GameCard(
      accentColor: AppColors.primary,
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primary.withValues(alpha: 0.2),
            child: Text(
              student.nickname.isNotEmpty
                  ? student.nickname[0].toUpperCase()
                  : '?',
              style: AppTextStyles.title.copyWith(color: AppColors.primary),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(student.displayName, style: AppTextStyles.subtitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '@${student.nickname}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.xpGold,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMid),
        ],
      ),
    );
  }
}
