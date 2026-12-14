import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/app_feedback.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Full-screen study gate shown when a parent-blocked app is opened.
class GameLockOverlayScreen extends ConsumerStatefulWidget {
  const GameLockOverlayScreen({super.key});

  @override
  ConsumerState<GameLockOverlayScreen> createState() =>
      _GameLockOverlayScreenState();
}

class _GameLockOverlayScreenState extends ConsumerState<GameLockOverlayScreen> {
  final _codeCtrl = TextEditingController();
  bool _showFallbackCode = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(gameLockProvider.notifier).loadOverlayChallenge();
    });
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _answerOption(int index) async {
    final soundEnabled = AppFeedback.readSoundEnabled(context);
    AppFeedback.tap(soundEnabled: soundEnabled);
    final unlocked = await ref
        .read(gameLockProvider.notifier)
        .submitAnswer(index);
    if (!mounted) return;
    if (unlocked) {
      AppFeedback.celebrate(levelUp: false, soundEnabled: soundEnabled);
    }
  }

  Future<void> _submitFallbackCode() async {
    final soundEnabled = AppFeedback.readSoundEnabled(context);
    AppFeedback.tap(soundEnabled: soundEnabled);
    final unlocked = await ref
        .read(gameLockProvider.notifier)
        .unlockWithFallbackCode(_codeCtrl.text);
    if (!mounted) return;
    if (unlocked) {
      AppFeedback.celebrate(levelUp: false, soundEnabled: soundEnabled);
    }
  }

  Future<void> _studyInApp() async {
    await ref.read(gameLockProvider.notifier).dismissToStudy();
    if (!mounted) return;
    context.go(AppRoutes.studentHome);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final lockState = ref.watch(gameLockProvider);
    final challenge = lockState.challenge;

    return PopScope(
      canPop: lockState.unlockedJustNow,
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ResponsiveCenter(
              maxWidth: AppBreakpoints.contentMaxWidth,
              child: ListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  GameCard(
                    accentColor: lockState.unlockedJustNow
                        ? p.success
                        : p.flame,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              lockState.unlockedJustNow
                                  ? Icons.lock_open_rounded
                                  : Icons.lock_rounded,
                              color: lockState.unlockedJustNow
                                  ? p.success
                                  : p.flame,
                              size: 28,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            const Expanded(
                              child: Text(
                                AppStrings.gameLockTitle,
                                style: AppTextStyles.title,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          lockState.unlockedJustNow
                              ? AppStrings.gameLockUnlockedBanner
                              : AppStrings.gameLockSubtitle,
                          style: AppTextStyles.body,
                        ),
                        if (!lockState.unlockedJustNow &&
                            lockState.status.lastBlockedPackage != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            lockState.status.lastBlockedPackage!,
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (lockState.unlockedJustNow) ...[
                    BigButton(
                      label: AppStrings.gameLockStudyInstead,
                      icon: Icons.home_rounded,
                      onPressed: _studyInApp,
                    ),
                  ] else if (challenge != null) ...[
                    GameCard(
                      accentColor: p.primary,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.primary.withValues(
                                      alpha: 0.16,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.chip,
                                    ),
                                  ),
                                  child: Text(
                                    challenge.subjectLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption.copyWith(
                                      color: p.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: lockState.isSubmitting
                                    ? null
                                    : () => ref
                                          .read(gameLockProvider.notifier)
                                          .nextChallenge(),
                                child: const Text(
                                  AppStrings.gameLockTryAnother,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(challenge.text, style: AppTextStyles.title),
                          const SizedBox(height: AppSpacing.md),
                          for (
                            var i = 0;
                            i < challenge.options.length;
                            i++
                          ) ...[
                            OutlinedButton(
                              onPressed: lockState.isSubmitting
                                  ? null
                                  : () => _answerOption(i),
                              style: OutlinedButton.styleFrom(
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.all(AppSpacing.md),
                              ),
                              child: Text(
                                '${String.fromCharCode(65 + i)}. ${challenge.options[i]}',
                                style: AppTextStyles.body,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                        ],
                      ),
                    ),
                    if (lockState.feedbackMessage != null ||
                        lockState.errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      GameCard(
                        accentColor: p.danger,
                        child: Text(
                          lockState.errorMessage ?? lockState.feedbackMessage!,
                          style: AppTextStyles.body.copyWith(
                            color: p.danger,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: () => setState(
                        () => _showFallbackCode = !_showFallbackCode,
                      ),
                      child: const Text(AppStrings.gameLockFallbackPrompt),
                    ),
                    if (_showFallbackCode)
                      GameCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _codeCtrl,
                              decoration: const InputDecoration(
                                labelText: AppStrings.gameLockFallbackHint,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            BigButton(
                              label: AppStrings.gameLockFallbackSubmit,
                              icon: Icons.vpn_key_rounded,
                              onPressed: lockState.isSubmitting
                                  ? null
                                  : _submitFallbackCode,
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    OutlinedButton.icon(
                      onPressed: _studyInApp,
                      icon: const Icon(Icons.menu_book_rounded),
                      label: const Text(AppStrings.gameLockStudyInstead),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
