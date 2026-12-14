import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/subjects/presentation/subject_picker.dart';
import 'package:final_boss/features/submissions/data/image_processor.dart';
import 'package:final_boss/features/submissions/data/upload_queue.dart';
import 'package:final_boss/features/submissions/domain/submission.dart';
import 'package:final_boss/features/submissions/presentation/submissions_providers.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Student screen to pick/compress/strip EXIF, upload worksheet photos, and track review status.
class UploadWorkScreen extends ConsumerStatefulWidget {
  const UploadWorkScreen({super.key, this.initialSubjectId});

  final String? initialSubjectId;

  @override
  ConsumerState<UploadWorkScreen> createState() => _UploadWorkScreenState();
}

class _UploadWorkScreenState extends ConsumerState<UploadWorkScreen> {
  final _noteController = TextEditingController();
  ProcessedPhoto? _photo;
  String? _selectedSubjectId;
  String? _selectedSubjectName;
  WorkSource _workSource = WorkSource.schoolWorksheet;
  bool _isBusy = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedSubjectId = widget.initialSubjectId;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    final result = await ref
        .read(imageProcessorProvider)
        .pickAndCompress(source);
    if (!mounted) return;

    switch (result) {
      case Success(:final data):
        setState(() {
          _isBusy = false;
          if (data != null) _photo = data;
        });
      case Failure(:final message):
        setState(() {
          _isBusy = false;
          _errorMessage = message;
        });
    }
  }

  Future<void> _submit() async {
    final photo = _photo;
    if (photo == null) {
      setState(() => _errorMessage = AppStrings.photoRequiredError);
      return;
    }

    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    final result = await ref
        .read(mySubmissionsProvider.notifier)
        .submitWork(
          photo: photo,
          subjectId: _selectedSubjectId,
          note: _noteController.text.trim(),
          workSource: _workSource,
        );

    if (!mounted) return;

    switch (result) {
      case Success():
        setState(() {
          _isBusy = false;
          _photo = null;
          _noteController.clear();
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(AppStrings.uploadSuccess)));
      case Failure(:final message):
        if (message == AppStrings.networkOfflineError) {
          await ref
              .read(uploadQueueProvider.notifier)
              .enqueue(
                photo: photo,
                subjectId: _selectedSubjectId,
                subjectName: _selectedSubjectName,
                note: _noteController.text.trim(),
                workSource: _workSource,
                lastError: message,
              );
          if (!mounted) return;
          setState(() {
            _isBusy = false;
            _photo = null;
            _noteController.clear();
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text(AppStrings.queuedOfflineMessage)),
          );
          return;
        }
        setState(() {
          _isBusy = false;
          _errorMessage = message;
        });
    }
  }

  Future<void> _retryAll() async {
    setState(() => _isBusy = true);
    final sent = await ref.read(uploadQueueProvider.notifier).retryAll();
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (sent > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Uploaded $sent queued photo(s).')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final submissionsAsync = ref.watch(mySubmissionsProvider);
    final queuedItems =
        ref.watch(uploadQueueProvider).asData?.value ??
        const <QueuedSubmission>[];

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.uploadTitle)),
      body: SafeArea(
        child: ResponsiveCenter(
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(mySubmissionsProvider.notifier).refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              GameCard(
                accentColor: p.info,
                style: GameCardStyle.tonal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.privacy_tip_outlined,
                      size: 18,
                      color: p.info,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        AppStrings.uploadPrivacyNote,
                        style: AppTextStyles.caption.copyWith(
                          color: p.info,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (_errorMessage != null) ...[
                GameCard(
                  accentColor: p.danger,
                  child: Text(
                    _errorMessage!,
                    style: AppTextStyles.caption.copyWith(
                      color: p.danger,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              GameCard(
                accentColor: p.primary,
                style: GameCardStyle.action,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_photo == null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isBusy
                                  ? null
                                  : () => _pick(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt_rounded),
                              label: const Text(AppStrings.takePhotoButton),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isBusy
                                  ? null
                                  : () => _pick(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_rounded),
                              label: const Text(AppStrings.pickGalleryButton),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isBusy
                                  ? null
                                  : () => _pick(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt_rounded),
                              label: const Text(AppStrings.takePhotoButton),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isBusy
                                  ? null
                                  : () => _pick(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_rounded),
                              label: const Text(AppStrings.pickGalleryButton),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_photo != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.button),
                        child: SizedBox(
                          height: 180,
                          child: Image.memory(
                            _photo!.bytes,
                            cacheWidth: 800,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: context.palette.surfaceHigh,
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.image_rounded,
                                size: 48,
                                color: context.palette.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final source in WorkSource.values)
                          ChoiceChip(
                            avatar: Icon(source.icon, size: 16),
                            label: Text(source.studentLabel),
                            selected: _workSource == source,
                            onSelected: _isBusy
                                ? null
                                : (_) => setState(() => _workSource = source),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SubjectPicker(
                      selectedSubjectId: _selectedSubjectId,
                      onSelected: (subject) {
                        setState(() {
                          _selectedSubjectId = subject.id;
                          _selectedSubjectName = subject.name;
                        });
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _noteController,
                      enabled: !_isBusy,
                      maxLines: 1,
                      decoration: InputDecoration(
                        labelText: AppStrings.noteLabel,
                        hintText: _workSource == WorkSource.studentQuestion
                            ? AppStrings.questionNoteHint
                            : AppStrings.noteHint,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    BigButton(
                      label: _isBusy
                          ? AppStrings.submittingWork
                          : AppStrings.submitWorkButton,
                      icon: Icons.cloud_upload_rounded,
                      onPressed: _isBusy ? null : _submit,
                    ),
                  ],
                ),
              ),
              if (queuedItems.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${AppStrings.queuedOfflineTitle} (${queuedItems.length})',
                        style: AppTextStyles.title,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _isBusy ? null : _retryAll,
                      icon: const Icon(Icons.sync_rounded),
                      label: const Text(AppStrings.retryAllButton),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final item in queuedItems) ...[
                  GameCard(
                    accentColor: p.flame,
                    child: Row(
                      children: [
                        Icon(
                          Icons.cloud_off_rounded,
                          color: p.flame,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.subjectName ??
                                    AppStrings.selectSubjectLabel,
                                style: AppTextStyles.subtitle,
                              ),
                              if (item.note != null && item.note!.isNotEmpty)
                                Text(item.note!, style: AppTextStyles.caption),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _isBusy
                              ? null
                              : () => ref
                                    .read(uploadQueueProvider.notifier)
                                    .retryItem(item),
                          child: const Text(AppStrings.retryButton),
                        ),
                        IconButton(
                          tooltip: AppStrings.discardButton,
                          onPressed: _isBusy
                              ? null
                              : () => ref
                                    .read(uploadQueueProvider.notifier)
                                    .discard(item.id),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: context.palette.textMid,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
              const SizedBox(height: AppSpacing.md),
              const Text(
                AppStrings.recentSubmissionsTitle,
                style: AppTextStyles.title,
              ),
              const SizedBox(height: AppSpacing.sm),
              submissionsAsync.when(
                loading: () => const SkeletonCard(lines: 3),
                error: (_, _) => ErrorState(
                  message: AppStrings.loadSubmissionsError,
                  onRetry: () =>
                      ref.read(mySubmissionsProvider.notifier).refresh(),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return EmptyState(
                      icon: Icons.photo_library_rounded,
                      title: AppStrings.recentSubmissionsTitle,
                      subtitle: AppStrings.noSubmissionsYet,
                      accentColor: p.info,
                    );
                  }

                  return Column(
                    children: [
                      for (final item in items) ...[
                        _SubmissionHistoryCard(
                          submission: item,
                          onTryAgain: () {
                            setState(() {
                              _selectedSubjectId = item.subjectId;
                              _selectedSubjectName = item.subjectName;
                              _workSource = item.workSource;
                            });
                            _pick(ImageSource.camera);
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

class _SubmissionHistoryCard extends StatelessWidget {
  const _SubmissionHistoryCard({
    required this.submission,
    required this.onTryAgain,
  });

  final Submission submission;
  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (label, color) = switch (submission.status) {
      SubmissionStatus.pending => (AppStrings.statusPending, p.info),
      SubmissionStatus.approved => (
        '${AppStrings.statusApproved} (+${20 + submission.bonusXp} XP)',
        p.success,
      ),
      SubmissionStatus.rejected => (
        AppStrings.statusRejected,
        p.danger,
      ),
    };

    final style = switch (submission.status) {
      SubmissionStatus.approved => GameCardStyle.tonal,
      SubmissionStatus.rejected => GameCardStyle.action,
      SubmissionStatus.pending => GameCardStyle.standard,
    };

    return GameCard(
      accentColor: color,
      style: style,
      accentPlacement: GameCardAccent.leftBar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      submission.subjectName ?? AppStrings.selectSubjectLabel,
                      style: AppTextStyles.subtitle,
                    ),
                    Text(
                      submission.workSource.studentLabel,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusPill(label: label, color: color),
            ],
          ),
          if (submission.note != null && submission.note!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(submission.note!, style: AppTextStyles.body),
          ],
          if (submission.feedback != null &&
              submission.feedback!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              submission.feedback!,
              style: AppTextStyles.caption.copyWith(color: color),
            ),
          ],
          if (submission.status == SubmissionStatus.rejected) ...[
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: onTryAgain,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text(AppStrings.tryAgainButton),
            ),
          ],
        ],
      ),
    );
  }
}
