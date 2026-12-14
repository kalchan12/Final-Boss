import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reusable subject chip selector used in study planning and work submissions.
class SubjectPicker extends ConsumerWidget {
  const SubjectPicker({
    super.key,
    required this.selectedSubjectId,
    required this.onSelected,
  });

  final String? selectedSubjectId;
  final ValueChanged<Subject> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final subjectsAsync = ref.watch(subjectsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(AppStrings.selectSubjectLabel, style: AppTextStyles.subtitle),
        const SizedBox(height: AppSpacing.sm),
        subjectsAsync.when(
          loading: () => LinearProgressIndicator(
            color: p.primary,
            backgroundColor: p.surfaceHigh,
          ),
          error: (_, _) => Text(
            AppStrings.loadSubjectsError,
            style: AppTextStyles.caption.copyWith(color: p.danger),
          ),
          data: (subjects) {
            if (subjects.isEmpty) {
              return const Text(
                AppStrings.noSubjectsAvailable,
                style: AppTextStyles.caption,
              );
            }

            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final subject in subjects)
                  ChoiceChip(
                    selected: subject.id == selectedSubjectId,
                    onSelected: (_) => onSelected(subject),
                    avatar: Icon(
                      subject.iconData,
                      size: 18,
                      color: subject.id == selectedSubjectId
                          ? (ThemeData.estimateBrightnessForColor(subject.color) ==
                                    Brightness.dark
                                ? Colors.white
                                : context.palette.textHigh)
                          : subject.color,
                    ),
                    label: Text(subject.name),
                    selectedColor: subject.color,
                    backgroundColor: context.palette.surfaceHigh,
                    labelStyle: AppTextStyles.caption.copyWith(
                      color: subject.id == selectedSubjectId
                          ? (ThemeData.estimateBrightnessForColor(subject.color) ==
                                    Brightness.dark
                                ? Colors.white
                                : context.palette.textHigh)
                          : context.palette.textHigh,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                      side: BorderSide(
                        color: subject.color.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
