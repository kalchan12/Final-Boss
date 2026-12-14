import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/features/plan/domain/study_block.dart';
import 'package:final_boss/features/plan/presentation/plan_providers.dart';
import 'package:final_boss/features/plan/presentation/study_block_editor_sheet.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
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
    final p = context.palette;
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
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

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    StudyBlock block,
  ) async {
    final p = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.deleteBlockConfirmTitle),
        content: Text('${block.title}: ${AppStrings.deleteBlockConfirmBody}'),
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
    if (confirmed != true || !context.mounted) return;

    final res = await ref
        .read(planWeekProvider.notifier)
        .deleteBlock(block.id);
    if (context.mounted) {
      if (res case Failure(:final message)) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final today = ref.watch(todayDateProvider);
    final selectedDay = ref.watch(selectedPlanDayProvider);
    final monday = DateHelpers.mondayOfWeek(selectedDay);
    final isPast = DateHelpers.isPastDay(selectedDay, today);
    final blocksAsync = ref.watch(planWeekProvider);
    final todayBlocks =
        ref.watch(homeControllerProvider).summary?.todayBlocks ?? const [];
    final lockedStatusByBlockId = {
      for (final b in todayBlocks)
        if (b.isStarted || b.isDone) b.id: b.checkInStatus,
    };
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
              backgroundColor: p.primary,
              foregroundColor: p.onPrimary,
              icon: const Icon(Icons.add_rounded),
              label: const Text(AppStrings.addBlockButton),
            ),
      body: ResponsiveCenter(
        child: Column(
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
                color: p.surfaceHigh,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Text(
                  AppStrings.planPastReadOnly,
                  style: AppTextStyles.caption.copyWith(color: p.textMid),
                  textAlign: TextAlign.center,
                ),
              ),
            Expanded(
              child: blocksAsync.when(
                loading: () =>
                    const SkeletonList(itemCount: 3, linesPerCard: 2),
                error: (_, _) => Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Center(
                    child: ErrorState(
                      message: AppStrings.loadPlanError,
                      onRetry: () =>
                          ref.read(planWeekProvider.notifier).refresh(),
                    ),
                  ),
                ),
                data: (weekBlocks) {
                  final selectedIso = DateHelpers.toIsoDate(selectedDay);
                  final dayBlocks = weekBlocks
                      .where((b) => b.plannedDate == selectedIso)
                      .toList();

                  if (dayBlocks.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: () =>
                          ref.read(planWeekProvider.notifier).refresh(),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          const SizedBox(height: AppSpacing.xl),
                          EmptyState(
                            icon: Icons.calendar_month_rounded,
                            title: AppStrings.planEmptyTitle,
                            subtitle: isPast
                                ? AppStrings.planPastReadOnly
                                : AppStrings.planEmptySubtitle,
                            accentColor: p.info,
                          ),
                        ],
                      ),
                    );
                  }

                  final totalMins = dayBlocks.fold<int>(
                    0,
                    (sum, b) => sum + b.durationMin,
                  );

                  return RefreshIndicator(
                    onRefresh: () =>
                        ref.read(planWeekProvider.notifier).refresh(),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.lg,
                        96,
                      ),
                      itemCount: dayBlocks.length + 1,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Text(
                            '${dayBlocks.length} '
                            'block${dayBlocks.length == 1 ? '' : 's'} · '
                            '$totalMins min planned',
                            style: AppTextStyles.caption.copyWith(
                              color: p.textMid,
                              fontWeight: FontWeight.w700,
                            ),
                          );
                        }
                        final block = dayBlocks[index - 1];
                        final subject = block.subjectId == null
                            ? null
                            : subjectById[block.subjectId!];
                        final lockStatus = lockedStatusByBlockId[block.id];

                        return _PlanBlockCard(
                          block: block,
                          subject: subject,
                          isPast: isPast,
                          lockStatus: lockStatus,
                          onEdit: () => _openEditor(
                            context,
                            selectedDay,
                            existing: block,
                          ),
                          onDelete: () => _confirmDelete(context, ref, block),
                        );
                      },
                    ),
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
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(bottom: BorderSide(color: p.border)),
      ),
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
    final p = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.button),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            color: isSelected ? p.primary : p.surfaceHigh,
            borderRadius: BorderRadius.circular(AppRadius.button),
            border: isToday && !isSelected
                ? Border.all(color: p.xpGold, width: 1.5)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                DateHelpers.weekdayShort(day.weekday),
                style: AppTextStyles.caption.copyWith(
                  color: isSelected ? p.onPrimary : p.textMid,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${day.day}',
                style: AppTextStyles.body.copyWith(
                  fontWeight: FontWeight.w800,
                  color: isSelected ? p.onPrimary : p.textHigh,
                ),
              ),
              if (isToday) ...[
                const SizedBox(height: 3),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: isSelected ? p.onPrimary : p.xpGold,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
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
    this.lockStatus,
    required this.onEdit,
    required this.onDelete,
  });

  final StudyBlock block;
  final Subject? subject;
  final bool isPast;
  final String? lockStatus;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = subject?.color ?? p.primary;

    return GameCard(
      accentColor: accent,
      style: isPast ? GameCardStyle.tonal : GameCardStyle.action,
      accentPlacement: GameCardAccent.leftBar,
      child: Row(
        children: [
          AppIconBadge(
            icon: subject?.iconData ?? Icons.menu_book_rounded,
            color: accent,
            size: 40,
            iconSize: 20,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (subject != null)
                      Text(
                        subject!.name,
                        style: AppTextStyles.caption.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    Text(
                      '${block.shortStartTime} · ${block.durationMin} min',
                      style: AppTextStyles.caption,
                    ),
                    if (block.seriesId != null)
                      Icon(
                        Icons.repeat_rounded,
                        size: 14,
                        color: p.textMid,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(block.title, style: AppTextStyles.subtitle),
              ],
            ),
          ),
          if (lockStatus != null)
            StatusPill(
              label: lockStatus == 'done' ? 'Done' : 'Started',
              icon: lockStatus == 'done'
                  ? Icons.check_circle_rounded
                  : Icons.lock_clock_rounded,
              color: lockStatus == 'done' ? p.success : p.info,
            )
          else if (!isPast) ...[
            IconButton(
              tooltip: 'Edit',
              onPressed: onEdit,
              icon: Icon(Icons.edit_outlined, color: p.textMid),
            ),
            IconButton(
              tooltip: 'Delete',
              onPressed: onDelete,
              icon: Icon(
                Icons.delete_outline_rounded,
                color: p.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
