import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/mentor/domain/mentor_student_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Mentor screen showing all assigned students and an action to add new ones.
class MentorStudentsScreen extends ConsumerStatefulWidget {
  const MentorStudentsScreen({super.key});

  @override
  ConsumerState<MentorStudentsScreen> createState() =>
      _MentorStudentsScreenState();
}

class _MentorStudentsScreenState extends ConsumerState<MentorStudentsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
      body: ResponsiveCenter(
        child: studentsAsync.when(
          loading: () => const SkeletonList(itemCount: 3, linesPerCard: 2),
          error: (_, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: ErrorState(
                message: AppStrings.loadStudentsError,
                onRetry: () =>
                    ref.read(mentorStudentsProvider.notifier).refresh(),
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
                      EmptyState(
                        icon: Icons.groups_rounded,
                        title: AppStrings.mentorStudentsEmptyTitle,
                        subtitle: AppStrings.mentorStudentsSubtitle,
                        accentColor: context.palette.info,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      BigButton(
                        label: AppStrings.addStudentButton,
                        icon: Icons.person_add_rounded,
                        onPressed: () =>
                            context.push(AppRoutes.mentorAddStudent),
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

            final q = _query.trim().toLowerCase();
            final filtered = q.isEmpty
                ? students
                : students
                      .where(
                        (s) =>
                            s.displayName.toLowerCase().contains(q) ||
                            s.nickname.toLowerCase().contains(q),
                      )
                      .toList();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.xs,
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: AppStrings.searchStudentsHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: AppStrings.clearSearchTooltip,
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.clear_rounded),
                            ),
                    ),
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Center(
                            child: EmptyState(
                              icon: Icons.search_off_rounded,
                              title: AppStrings.noSearchResultsTitle,
                              subtitle: AppStrings.noSearchResultsSubtitle,
                              accentColor: context.palette.info,
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => ref
                              .read(mentorStudentsProvider.notifier)
                              .refresh(),
                          child: ListView.separated(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            itemCount: filtered.length + 1,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.md),
                            itemBuilder: (context, index) {
                              if (index == filtered.length) {
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    top: AppSpacing.sm,
                                  ),
                                  child: Column(
                                    children: [
                                      BigButton(
                                        label: AppStrings.addStudentButton,
                                        icon: Icons.person_add_rounded,
                                        onPressed: () => context.push(
                                          AppRoutes.mentorAddStudent,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      OutlinedButton.icon(
                                        onPressed: () => context.push(
                                          AppRoutes.mentorSubjects,
                                        ),
                                        icon: const Icon(
                                          Icons.menu_book_rounded,
                                        ),
                                        label: const Text(
                                          AppStrings.manageSubjectsButton,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              return _StudentRowCard(
                                student: filtered[index],
                                onTap: () => context.push(
                                  '${AppRoutes.mentorStudentDetail}/${filtered[index].id}',
                                  extra: filtered[index].displayName,
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StudentRowCard extends StatelessWidget {
  const _StudentRowCard({required this.student, required this.onTap});

  final StudentSummary student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GameCard(
      accentColor: p.primary,
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: p.primary.withValues(alpha: 0.2),
                child: Text(
                  student.nickname.isNotEmpty
                      ? student.nickname[0].toUpperCase()
                      : '?',
                  style: AppTextStyles.title.copyWith(color: p.primary),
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
                        color: p.xpGold,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textMid),
            ],
          ),
        ),
      ),
    );
  }
}
