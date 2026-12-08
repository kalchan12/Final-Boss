import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mentor screen to create, seed, and remove subjects for their students.
class MentorSubjectsScreen extends ConsumerStatefulWidget {
  const MentorSubjectsScreen({super.key});

  @override
  ConsumerState<MentorSubjectsScreen> createState() =>
      _MentorSubjectsScreenState();
}

class _MentorSubjectsScreenState extends ConsumerState<MentorSubjectsScreen> {
  bool _isBusy = false;

  Future<void> _seedStarters() async {
    setState(() => _isBusy = true);
    final result = await ref
        .read(subjectsProvider.notifier)
        .seedStarterSubjects();
    if (!mounted) return;
    setState(() => _isBusy = false);

    if (result case Failure(:final message)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _showAddDialog() async {
    final nameController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var selectedColor = AppColors.subjectPaletteHex.first;
    var selectedIcon = Subject.availableIcons.first.key;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              title: const Text(
                AppStrings.addSubjectButton,
                style: AppTextStyles.title,
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: AppStrings.subjectNameLabel,
                          hintText: AppStrings.subjectNameHint,
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.length < 2 || trimmed.length > 40) {
                            return AppStrings.subjectNameError;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Text(
                        AppStrings.subjectColorLabel,
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          for (final hex in AppColors.subjectPaletteHex)
                            GestureDetector(
                              onTap: () => setDialogState(
                                () => selectedColor = hex,
                              ),
                              child: CircleAvatar(
                                radius: 16,
                                backgroundColor: AppColors.fromSubjectHex(hex),
                                child: selectedColor == hex
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: AppColors.bg,
                                      )
                                    : null,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Text(
                        AppStrings.subjectIconLabel,
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final item in Subject.availableIcons)
                            ChoiceChip(
                              selected: selectedIcon == item.key,
                              onSelected: (_) => setDialogState(
                                () => selectedIcon = item.key,
                              ),
                              avatar: Icon(
                                Subject.iconForKey(item.key),
                                size: 16,
                              ),
                              label: Text(item.label),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (formKey.currentState?.validate() ?? false) {
                      Navigator.of(context).pop(true);
                    }
                  },
                  child: const Text(AppStrings.addSubjectButton),
                ),
              ],
            );
          },
        );
      },
    );

    final name = nameController.text.trim();
    nameController.dispose();

    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    final result = await ref
        .read(subjectsProvider.notifier)
        .createSubject(
          name: name,
          colorHex: selectedColor,
          iconKey: selectedIcon,
        );
    if (!mounted) return;
    setState(() => _isBusy = false);

    if (result case Failure(:final message)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(subjectsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.subjectsTitle),
        actions: [
          IconButton(
            tooltip: AppStrings.addSubjectButton,
            onPressed: _isBusy ? null : _showAddDialog,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: subjectsAsync.when(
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
                    AppStrings.loadSubjectsError,
                    style: AppTextStyles.body,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BigButton(
                    label: AppStrings.retryButton,
                    onPressed: () =>
                        ref.read(subjectsProvider.notifier).refresh(),
                  ),
                ],
              ),
            ),
          ),
        ),
        data: (subjects) {
          if (subjects.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const EmptyState(
                      icon: Icons.menu_book_rounded,
                      title: AppStrings.subjectsEmptyTitle,
                      subtitle: AppStrings.subjectsEmptySubtitle,
                      accentColor: AppColors.xpGold,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    BigButton(
                      label: AppStrings.seedStarterSubjectsButton,
                      icon: Icons.auto_awesome_rounded,
                      onPressed: _isBusy ? null : _seedStarters,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: _isBusy ? null : _showAddDialog,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(AppStrings.addSubjectButton),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: subjects.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              if (index == subjects.length) {
                return BigButton(
                  label: AppStrings.addSubjectButton,
                  icon: Icons.add_rounded,
                  onPressed: _isBusy ? null : _showAddDialog,
                );
              }
              final subject = subjects[index];
              return GameCard(
                accentColor: subject.color,
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: subject.color.withValues(alpha: 0.2),
                      child: Icon(subject.iconData, color: subject.color),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(subject.name, style: AppTextStyles.subtitle),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      onPressed: _isBusy
                          ? null
                          : () => ref
                                .read(subjectsProvider.notifier)
                                .deleteSubject(subject.id),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.textMid,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
