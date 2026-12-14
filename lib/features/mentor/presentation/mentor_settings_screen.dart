import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/arena/presentation/arena_providers.dart';
import 'package:final_boss/features/mentor/data/mentor_settings_repository.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_providers.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/theme_selector_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Mentor settings screen for weekly prizes, announcing winners, and shortcuts.
class MentorSettingsScreen extends ConsumerStatefulWidget {
  const MentorSettingsScreen({super.key});

  @override
  ConsumerState<MentorSettingsScreen> createState() =>
      _MentorSettingsScreenState();
}

class _MentorSettingsScreenState extends ConsumerState<MentorSettingsScreen> {
  final _prizeController = TextEditingController();
  bool _isSaving = false;
  bool _doubleXpEnabled = false;
  String? _currentPrizeTitle;
  String? _currentWinnerNickname;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadInitialSettings);
  }

  Future<void> _loadInitialSettings() async {
    final repo = ref.read(mentorSettingsRepositoryProvider);
    final doubleXpRes = await repo.fetchDoubleXpEnabled();
    final prizeRes = await repo.fetchWeeklyPrizeStatus();
    if (!mounted) return;
    setState(() {
      if (doubleXpRes case Success(:final data)) {
        _doubleXpEnabled = data;
      }
      if (prizeRes case Success(:final data)) {
        _currentPrizeTitle = data.title;
        _currentWinnerNickname = data.winnerNickname;
        if (data.title != null && _prizeController.text.isEmpty) {
          _prizeController.text = data.title!;
        }
      }
    });
  }

  Future<void> _toggleDoubleXp(bool value) async {
    setState(() => _isSaving = true);
    final res = await ref
        .read(mentorSettingsRepositoryProvider)
        .setDoubleXp(value);
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (res case Success(:final data)) {
        _doubleXpEnabled = data;
      }
    });
    if (res case Failure(:final message)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  void dispose() {
    _prizeController.dispose();
    super.dispose();
  }

  Future<void> _savePrize() async {
    final title = _prizeController.text.trim();
    if (title.length < 2) return;

    setState(() => _isSaving = true);
    final res = await ref
        .read(mentorSettingsRepositoryProvider)
        .setWeeklyPrize(title);
    if (!mounted) return;
    setState(() => _isSaving = false);

    switch (res) {
      case Success():
        setState(() => _currentPrizeTitle = title);
        ref.invalidate(arenaLeaderboardProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.prizeSavedMessage)),
        );
      case Failure(:final message):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _awardWinner(String studentId, String nickname) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.confirmWinnerTitle),
        content: Text('${AppStrings.confirmWinnerBodyPrefix}$nickname?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(AppStrings.confirmButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    final res = await ref
        .read(mentorSettingsRepositoryProvider)
        .awardWeeklyPrize(studentId);
    if (!mounted) return;
    setState(() => _isSaving = false);

    switch (res) {
      case Success():
        setState(() => _currentWinnerNickname = nickname);
        ref.invalidate(arenaLeaderboardProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Winner announced: @$nickname!')),
        );
      case Failure(:final message):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final studentsAsync = ref.watch(mentorStudentsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.mentorSettingsTitle)),
      body: ResponsiveCenter(
        child: RefreshIndicator(
          onRefresh: _loadInitialSettings,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              GameCard(
                accentColor: p.xpGold,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(
                      title: AppStrings.weeklyPrizeTitle,
                      icon: Icons.card_giftcard_rounded,
                      accent: p.xpGold,
                    ),
                    if (_currentPrizeTitle != null &&
                        _currentPrizeTitle!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${AppStrings.currentPrizeLabel}: $_currentPrizeTitle',
                        style: AppTextStyles.caption.copyWith(color: p.xpGold),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _prizeController,
                      enabled: !_isSaving,
                      decoration: const InputDecoration(
                        labelText: AppStrings.prizeTitleLabel,
                        hintText: AppStrings.prizeTitleHint,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    BigButton(
                      label: AppStrings.savePrizeButton,
                      icon: Icons.card_giftcard_rounded,
                      onPressed: _isSaving ? null : _savePrize,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              GameCard(
                accentColor: p.success,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: AppStrings.announceWinnerTitle,
                      icon: Icons.emoji_events_rounded,
                      accent: p.success,
                    ),
                    if (_currentWinnerNickname != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${AppStrings.currentWinnerLabel}: @$_currentWinnerNickname',
                        style: AppTextStyles.caption.copyWith(color: p.success),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                  studentsAsync.when(
                    loading: () =>
                        LinearProgressIndicator(color: p.primary),
                    error: (_, _) => const Text(
                      AppStrings.loadStudentsError,
                      style: AppTextStyles.caption,
                    ),
                    data: (students) {
                      if (students.isEmpty) {
                        return const Text(
                          AppStrings.mentorStudentsEmptyTitle,
                          style: AppTextStyles.caption,
                        );
                      }
                      return Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final s in students)
                            ActionChip(
                              avatar: Icon(
                                Icons.emoji_events_rounded,
                                size: 16,
                                color: p.xpGold,
                              ),
                              label: Text('${s.displayName} (@${s.nickname})'),
                              onPressed: _isSaving
                                  ? null
                                  : () => _awardWinner(s.id, s.nickname),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GameCard(
              accentColor: p.primary,
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _doubleXpEnabled,
                onChanged: _isSaving ? null : _toggleDoubleXp,
                title: const Text(
                  AppStrings.doubleXpTitle,
                  style: AppTextStyles.subtitle,
                ),
                subtitle: const Text(
                  AppStrings.doubleXpSubtitle,
                  style: AppTextStyles.caption,
                ),
                activeTrackColor: p.xpGold,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const ThemeSelectorCard(),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.mentorSubjects),
              icon: const Icon(Icons.menu_book_rounded),
              label: const Text(AppStrings.manageSubjectsButton),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.mentorQuestions),
              icon: const Icon(Icons.quiz_rounded),
              label: const Text(AppStrings.manageQuestionsButton),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
