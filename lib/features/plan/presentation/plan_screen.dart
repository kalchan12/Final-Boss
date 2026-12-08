import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/plan/domain/study_block.dart';
import 'package:final_boss/features/plan/presentation/plan_providers.dart';
import 'package:final_boss/features/plan/presentation/study_block_editor_sheet.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Weekly Mon-Sun study planner. Past days are read-only.
class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  Future<void> _openEditor(
    BuildContext context,
    DateTime selectedDay, {
    StudyBlock? existing,
  }) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (_) => StudyBlockEditorSheet(
        initialDate: selectedDay,
        existingBlock: existing,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayDateProvider);
    final selectedDay = ref.watch(selectedPlanDayProvider);
    final monday = DateHelpers.mondayOfWeek(selectedDay);
    final isPast = DateHelpers.isPastDay(selectedDay, today);
    final blocksAsync = ref.watch(planWeekProvider);
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const [];
    final subjectById = {for (final s in subjects) s.id: s};

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.planTitle),
        actions: [
          if (!DateHelpers.isSameDay(selectedDay, today))
            TextButton(
              onPressed: () =>
                  ref.read(selectedPlanDayProvider.notifier).selectDay(today),
              child: const Text(AppStrings.todayChip),
            ),
        ],
      ),
      floatingActionButton: isPast
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openEditor(context, selectedDay),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textHigh,
              icon: const Icon(Icons.add_rounded),
              label: const Text(AppStrings.addBlockButton),
            ),
      body: Column(
        children: [
          _WeekHeaderStrip(
            monday: monday,
            selectedDay: selectedDay,
            today: today,
            onPrevWeek: () =>
                ref.read(selectedPlanDayProvider.notifier).shiftWeek(-1),
            onNextWeek: () =>
                ref.read(selectedPlanDayProvider.notifier).shiftWeek(1),
            onSelectDay: (d) =>
                ref.read(selectedPlanDayProvider.notifier).selectDay(d),
          ),
          if (isPast)
            Container(
              width: double.infinity,
              color: AppColors.surfaceHigh,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: const Text(
                AppStrings.planPastReadOnly,
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
            ),
          Expanded(
            child: blocksAsync.when(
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
                          AppStrings.loadPlanError,
                          style: AppTextStyles.body,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        BigButton(
                          label: AppStrings.retryButton,
                          onPressed: () =>
                              ref.read(planWeekProvider.notifier).refresh(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              data: (weekBlocks) {
                final selectedIso = DateHelpers.toIsoDate(selectedDay);
                final dayBlocks = weekBlocks
                    .where((b) => b.plannedDate == selectedIso)
                    .toList();

                if (dayBlocks.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Center(
                      child: EmptyState(
                        icon: Icons.calendar_month_rounded,
                        title: AppStrings.planEmptyTitle,
                        subtitle: isPast
                            ? AppStrings.planPastReadOnly
                            : AppStrings.planEmptySubtitle,
                        accentColor: AppColors.info,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    96,
                  ),
                  itemCount: dayBlocks.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final block = dayBlocks[index];
                    final subject = block.subjectId == null
                        ? null
                        : subjectById[block.subjectId!];

                    return _PlanBlockCard(
                      block: block,
                      subject: subject,
                      isPast: isPast,
                      onEdit: () => _openEditor(
                        context,
                        selectedDay,
                        existing: block,
                      ),
                      onDelete: () async {
                        final res = await ref
                            .read(planWeekProvider.notifier)
                            .deleteBlock(block.id);
                        if (context.mounted) {
                          if (res case Failure(:final message)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(message)),
                            );
                          }
                        }
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekHeaderStrip extends StatelessWidget {
  const _WeekHeaderStrip({
    required this.monday,
    required this.selectedDay,
    required this.today,
    required this.onPrevWeek,
    required this.onNextWeek,
    required this.onSelectDay,
  });

  final DateTime monday;
  final DateTime selectedDay;
  final DateTime today;
  final VoidCallback onPrevWeek;
  final VoidCallback onNextWeek;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Previous week',
                onPressed: onPrevWeek,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(
                DateHelpers.formatWeekRange(monday),
                style: AppTextStyles.subtitle,
              ),
              IconButton(
                tooltip: 'Next week',
                onPressed: onNextWeek,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: _DayPill(
                    day: monday.add(Duration(days: i)),
                    isSelected: DateHelpers.isSameDay(
                      monday.add(Duration(days: i)),
                      selectedDay,
                    ),
                    isToday: DateHelpers.isSameDay(
                      monday.add(Duration(days: i)),
                      today,
                    ),
                    onTap: () => onSelectDay(monday.add(Duration(days: i))),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.day,
    required this.isSelected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime day;
  final bool isSelected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.button),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(AppRadius.button),
          border: isToday && !isSelected
              ? Border.all(color: AppColors.xpGold, width: 1.5)
              : null,
        ),
        child: Column(
          children: [
            Text(
              DateHelpers.weekdayShort(day.weekday),
              style: AppTextStyles.caption.copyWith(
                fontSize: 11,
                color: isSelected ? AppColors.textHigh : AppColors.textMid,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${day.day}',
              style: AppTextStyles.subtitle.copyWith(
                fontSize: 15,
                color: isSelected ? AppColors.textHigh : AppColors.textHigh,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanBlockCard extends StatelessWidget {
  const _PlanBlockCard({
    required this.block,
    required this.subject,
    required this.isPast,
    required this.onEdit,
    required this.onDelete,
  });

  final StudyBlock block;
  final Subject? subject;
  final bool isPast;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final accent = subject?.color ?? AppColors.primary;

    return GameCard(
      accentColor: accent,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (subject != null) ...[
                      Icon(subject!.iconData, size: 16, color: accent),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        subject!.name,
                        style: AppTextStyles.caption.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Text(
                      '${block.shortStartTime} · ${block.durationMin} min',
                      style: AppTextStyles.caption,
                    ),
                    if (block.seriesId != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(
                        Icons.repeat_rounded,
                        size: 14,
                        color: AppColors.textMid,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(block.title, style: AppTextStyles.subtitle),
              ],
            ),
          ),
          if (!isPast) ...[
            IconButton(
              tooltip: 'Edit',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, color: AppColors.textMid),
            ),
            IconButton(
              tooltip: 'Delete',
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
