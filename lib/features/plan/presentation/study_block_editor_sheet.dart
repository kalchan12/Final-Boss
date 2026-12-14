import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/plan/domain/study_block.dart';
import 'package:final_boss/features/plan/presentation/plan_providers.dart';
import 'package:final_boss/features/subjects/presentation/subject_picker.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Modal bottom sheet to create or edit a study block.
class StudyBlockEditorSheet extends ConsumerStatefulWidget {
  const StudyBlockEditorSheet({
    super.key,
    required this.initialDate,
    this.existingBlock,
  });

  final DateTime initialDate;
  final StudyBlock? existingBlock;

  @override
  ConsumerState<StudyBlockEditorSheet> createState() =>
      _StudyBlockEditorSheetState();
}

class _StudyBlockEditorSheetState extends ConsumerState<StudyBlockEditorSheet> {
  static const List<int> _presetDurations = [25, 45, 60, 90, 120];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  String? _selectedSubjectId;
  late TimeOfDay _startTime;
  late int _durationMin;
  bool _repeatWeekly = false;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.existingBlock != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingBlock;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _selectedSubjectId = existing?.subjectId;
    _durationMin = existing?.durationMin ?? 45;

    if (existing != null) {
      final parts = existing.startTime.split(':');
      final h = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 16 : 16;
      final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
      _startTime = TimeOfDay(hour: h, minute: m);
    } else {
      _startTime = const TimeOfDay(hour: 16, minute: 0);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked != null && mounted) {
      setState(() => _startTime = picked);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final draft = StudyBlockDraft(
      subjectId: _selectedSubjectId,
      title: _titleController.text.trim(),
      plannedDate: widget.existingBlock?.plannedDateValue ?? widget.initialDate,
      startTime: DateHelpers.formatPgTime(_startTime.hour, _startTime.minute),
      durationMin: _durationMin,
      repeatWeekly: !_isEditing && _repeatWeekly,
    );

    final notifier = ref.read(planWeekProvider.notifier);
    final Result<Object?> result = _isEditing
        ? await notifier.updateBlock(
            blockId: widget.existingBlock!.id,
            draft: draft,
          )
        : await notifier.createBlock(draft);

    if (!mounted) return;

    switch (result) {
      case Success():
        Navigator.of(context).pop(true);
      case Failure(:final message):
        setState(() {
          _isSaving = false;
          _errorMessage = message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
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
              Text(
                _isEditing
                    ? AppStrings.editBlockTitle
                    : AppStrings.newBlockTitle,
                style: AppTextStyles.title,
              ),
              const SizedBox(height: AppSpacing.md),
              if (_errorMessage != null) ...[
                Text(
                  _errorMessage!,
                  style: AppTextStyles.caption.copyWith(
                    color: p.danger,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              SubjectPicker(
                selectedSubjectId: _selectedSubjectId,
                onSelected: (subject) {
                  setState(() => _selectedSubjectId = subject.id);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _titleController,
                enabled: !_isSaving,
                decoration: const InputDecoration(
                  labelText: AppStrings.blockTitleLabel,
                  hintText: AppStrings.blockTitleHint,
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.length < 2) return AppStrings.blockTitleError;
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: _isSaving ? null : _pickTime,
                icon: const Icon(Icons.schedule_rounded),
                label: Text(
                  '${AppStrings.startTimeLabel}: '
                  '${DateHelpers.formatTime24(_startTime.hour, _startTime.minute)}',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                AppStrings.durationLabel,
                style: AppTextStyles.subtitle,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final mins in _presetDurations)
                    ChoiceChip(
                      selected: _durationMin == mins,
                      onSelected: _isSaving
                          ? null
                          : (_) => setState(() => _durationMin = mins),
                      label: Text('$mins min'),
                      selectedColor: p.primary,
                      labelStyle: AppTextStyles.caption.copyWith(
                        color: _durationMin == mins ? p.onPrimary : p.textHigh,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              if (!_isEditing) ...[
                const SizedBox(height: AppSpacing.sm),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _repeatWeekly,
                  onChanged: _isSaving
                      ? null
                      : (v) => setState(() => _repeatWeekly = v),
                  title: const Text(
                    AppStrings.repeatWeeklyLabel,
                    style: AppTextStyles.body,
                  ),
                  activeTrackColor: p.primary,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              BigButton(
                label: AppStrings.saveBlockButton,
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
