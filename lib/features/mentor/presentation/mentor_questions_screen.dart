import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/practice/domain/practice_models.dart';
import 'package:final_boss/features/practice/presentation/practice_providers.dart';
import 'package:final_boss/features/subjects/presentation/subject_picker.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mentor screen to create and manage MCQ questions for student practice mode.
class MentorQuestionsScreen extends ConsumerStatefulWidget {
  const MentorQuestionsScreen({super.key});

  @override
  ConsumerState<MentorQuestionsScreen> createState() =>
      _MentorQuestionsScreenState();
}

class _MentorQuestionsScreenState extends ConsumerState<MentorQuestionsScreen> {
  String? _selectedSubjectId;

  Future<void> _openCreateDialog() async {
    await showDialog<void>(
      context: context,
      builder: (_) => const _CreateQuestionDialog(),
    );
  }

  Future<void> _deleteQuestion(String questionId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.deleteQuestionConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancelButton),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              AppStrings.deleteButton,
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final res = await ref
        .read(mentorQuestionsProvider.notifier)
        .deleteQuestion(questionId);
    if (!mounted) return;
    if (res case Failure(:final message)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final questionsAsync = ref.watch(mentorQuestionsProvider);
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.mentorQuestionsTitle),
        actions: [
          IconButton(
            tooltip: AppStrings.addQuestionButton,
            onPressed: _openCreateDialog,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: questionsAsync.when(
          loading: () => const SkeletonList(itemCount: 3, linesPerCard: 3),
          error: (_, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: ErrorState(
                message: AppStrings.loadPracticeError,
                onRetry: () =>
                    ref.read(mentorQuestionsProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (questions) {
            if (questions.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const EmptyState(
                        icon: Icons.quiz_rounded,
                        title: AppStrings.mentorQuestionsEmptyTitle,
                        subtitle: AppStrings.mentorQuestionsEmptySubtitle,
                        accentColor: AppColors.primary,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      BigButton(
                        label: AppStrings.addQuestionButton,
                        icon: Icons.add_rounded,
                        onPressed: _openCreateDialog,
                      ),
                    ],
                  ),
                ),
              );
            }

            final filtered = _selectedSubjectId == null
                ? questions
                : questions
                      .where((q) => q.subjectId == _selectedSubjectId)
                      .toList();

            return Column(
              children: [
                if (subjects.isNotEmpty)
                  SizedBox(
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
                            selected: _selectedSubjectId == null,
                            onSelected: (_) =>
                                setState(() => _selectedSubjectId = null),
                          ),
                        ),
                        for (final s in subjects)
                          Padding(
                            padding: const EdgeInsets.only(
                              right: AppSpacing.sm,
                            ),
                            child: ChoiceChip(
                              label: Text(s.name),
                              selected: _selectedSubjectId == s.id,
                              onSelected: (_) =>
                                  setState(() => _selectedSubjectId = s.id),
                            ),
                          ),
                      ],
                    ),
                  ),
                Expanded(
                  child: filtered.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          child: Center(
                            child: EmptyState(
                              icon: Icons.filter_list_off_rounded,
                              title: AppStrings.noFilteredQuestionsTitle,
                              subtitle: AppStrings.noFilteredQuestionsSubtitle,
                              accentColor: AppColors.primary,
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => ref
                              .read(mentorQuestionsProvider.notifier)
                              .refresh(),
                          child: ListView.separated(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.md),
                            itemBuilder: (context, index) {
                              final q = filtered[index];
                              final accent = q.subjectColor != null
                                  ? AppColors.fromSubjectHex(q.subjectColor!)
                                  : AppColors.primary;
                              final correctIdx = q.correctIndex;
                              final correctLabel =
                                  correctIdx != null &&
                                      correctIdx >= 0 &&
                                      correctIdx < q.options.length
                                  ? '${String.fromCharCode(65 + correctIdx)}: '
                                        '${q.options[correctIdx]}'
                                  : '';

                              return GameCard(
                                accentColor: accent,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        if (q.subjectName != null)
                                          Expanded(
                                            child: Text(
                                              q.subjectName!,
                                              style: AppTextStyles.caption
                                                  .copyWith(
                                                    color: accent,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          )
                                        else
                                          const Spacer(),
                                        IconButton(
                                          tooltip: AppStrings.deleteButton,
                                          onPressed: () =>
                                              _deleteQuestion(q.id),
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: AppColors.danger,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(q.text, style: AppTextStyles.subtitle),
                                    if (correctLabel.isNotEmpty) ...[
                                      const SizedBox(height: AppSpacing.sm),
                                      Text(
                                        '${AppStrings.correctOptionLabel}: '
                                        '$correctLabel',
                                        style: AppTextStyles.caption.copyWith(
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ],
                                  ],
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text(AppStrings.addQuestionButton),
      ),
    );
  }
}

class _CreateQuestionDialog extends ConsumerStatefulWidget {
  const _CreateQuestionDialog();

  @override
  ConsumerState<_CreateQuestionDialog> createState() =>
      _CreateQuestionDialogState();
}

class _CreateQuestionDialogState extends ConsumerState<_CreateQuestionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _promptCtrl = TextEditingController();
  final _explanationCtrl = TextEditingController();
  final _optionCtrls = List.generate(4, (_) => TextEditingController());

  String? _subjectId;
  int _correctIndex = 0;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _promptCtrl.dispose();
    _explanationCtrl.dispose();
    for (final c in _optionCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final options = _optionCtrls
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    if (options.length < 2) {
      setState(() => _error = AppStrings.optionsRequiredError);
      return;
    }

    final safeCorrectIndex = _correctIndex.clamp(0, options.length - 1);

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final res = await ref
        .read(mentorQuestionsProvider.notifier)
        .createQuestion(
          CreateQuestionInput(
            subjectId: _subjectId,
            text: _promptCtrl.text,
            options: options,
            correctIndex: safeCorrectIndex,
            explanation: _explanationCtrl.text,
          ),
        );

    if (!mounted) return;
    switch (res) {
      case Success():
        Navigator.of(context).pop();
      case Failure(:final message):
        setState(() {
          _isSaving = false;
          _error = message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.addQuestionButton),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SubjectPicker(
                selectedSubjectId: _subjectId,
                onSelected: (subject) =>
                    setState(() => _subjectId = subject.id),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _promptCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: AppStrings.questionPromptLabel,
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 4) {
                    return AppStrings.questionPromptError;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < _optionCtrls.length; i++) ...[
                TextFormField(
                  controller: _optionCtrls[i],
                  decoration: InputDecoration(
                    labelText:
                        '${AppStrings.optionPrefix} ${String.fromCharCode(65 + i)}',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              const SizedBox(height: AppSpacing.xs),
              const Text(
                AppStrings.correctOptionLabel,
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: AppSpacing.xs),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('A')),
                  ButtonSegment(value: 1, label: Text('B')),
                  ButtonSegment(value: 2, label: Text('C')),
                  ButtonSegment(value: 3, label: Text('D')),
                ],
                selected: {_correctIndex},
                onSelectionChanged: (sel) {
                  setState(() => _correctIndex = sel.first);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _explanationCtrl,
                decoration: const InputDecoration(
                  labelText: AppStrings.explanationLabel,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _error!,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.danger,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancelButton),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: const Text(AppStrings.saveQuestionButton),
        ),
      ],
    );
  }
}
