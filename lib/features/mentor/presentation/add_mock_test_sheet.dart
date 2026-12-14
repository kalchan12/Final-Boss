import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_providers.dart';
import 'package:final_boss/features/mentor/presentation/mock_test_providers.dart';
import 'package:final_boss/features/subjects/presentation/subject_picker.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom sheet allowing the mentor to record a mock test score (0-100%).
class AddMockTestSheet extends ConsumerStatefulWidget {
  const AddMockTestSheet({
    super.key,
    required this.studentId,
  });

  final String studentId;

  @override
  ConsumerState<AddMockTestSheet> createState() => _AddMockTestSheetState();
}

class _AddMockTestSheetState extends ConsumerState<AddMockTestSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _scoreController = TextEditingController();
  final _notesController = TextEditingController();

  String? _subjectId;
  late DateTime _takenOn;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _takenOn = DateHelpers.addisToday();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _scoreController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final score = double.parse(_scoreController.text.trim());
    final repo = ref.read(mockTestRepositoryProvider);
    final result = await repo.addMockTest(
      AddMockTestInput(
        studentId: widget.studentId,
        title: _titleController.text.trim(),
        takenOn: DateHelpers.toIsoDate(_takenOn),
        scorePct: score,
        subjectId: _subjectId,
        notes: _notesController.text.trim(),
      ),
    );

    if (!mounted) return;

    switch (result) {
      case Success(:final data):
        ref.invalidate(studentMockTestsProvider(widget.studentId));
        ref.invalidate(mentorDashboardProvider);
        Navigator.of(context).pop(data);
      case Failure(:final message):
        setState(() {
          _isSaving = false;
          _errorMessage = message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                AppStrings.addMockTestButton,
                style: AppTextStyles.title,
              ),
              const SizedBox(height: AppSpacing.md),
              if (_errorMessage != null) ...[
                Text(
                  _errorMessage!,
                  style: AppTextStyles.caption.copyWith(
                    color: context.palette.danger,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              SubjectPicker(
                selectedSubjectId: _subjectId,
                onSelected: (subject) => setState(() => _subjectId = subject.id),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _titleController,
                enabled: !_isSaving,
                decoration: const InputDecoration(
                  labelText: AppStrings.mockTestTitleLabel,
                  hintText: AppStrings.mockTestTitleHint,
                ),
                validator: (value) {
                  if ((value?.trim() ?? '').length < 2) {
                    return AppStrings.mockTestTitleError;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _scoreController,
                enabled: !_isSaving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: AppStrings.mockTestScoreLabel,
                  hintText: '0 - 100',
                ),
                validator: (value) {
                  final parsed = double.tryParse(value?.trim() ?? '');
                  if (parsed == null || parsed < 0 || parsed > 100) {
                    return AppStrings.mockTestScoreError;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _notesController,
                enabled: !_isSaving,
                decoration: const InputDecoration(
                  labelText: AppStrings.mockTestNotesLabel,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              BigButton(
                label: AppStrings.addMockTestButton,
                icon: Icons.check_rounded,
                onPressed: _isSaving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
