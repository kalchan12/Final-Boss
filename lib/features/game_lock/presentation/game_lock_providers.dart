import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/game_lock/data/game_lock_channel.dart';
import 'package:final_boss/features/game_lock/data/game_lock_repository.dart';
import 'package:final_boss/features/game_lock/data/parent_pin_store.dart';
import 'package:final_boss/features/game_lock/domain/daily_lock_question.dart';
import 'package:final_boss/features/game_lock/domain/game_lock_models.dart';
import 'package:final_boss/features/practice/data/practice_repository.dart';
import 'package:final_boss/features/practice/domain/practice_models.dart';
import 'package:final_boss/features/practice/presentation/practice_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final gameLockBridgeProvider = Provider<GameLockBridge>(
  (ref) => GameLockBridge(),
);

final parentPinStoreProvider = Provider<ParentPinStore>(
  (ref) => ParentPinStore(bridge: ref.watch(gameLockBridgeProvider)),
);

final gameLockRepositoryProvider = Provider<GameLockRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredGameLockRepository();
  }
  return SupabaseGameLockRepository(Supabase.instance.client);
});

/// Verifies a mentor-issued 1-day fallback code against Supabase RPC.
typedef FallbackCodeVerifier = Future<Result<bool>> Function(String code);

final gameLockFallbackVerifierProvider = Provider<FallbackCodeVerifier>((ref) {
  return (String code) =>
      ref.read(gameLockRepositoryProvider).verifyFallbackCode(code);
});

class GameLockState {
  const GameLockState({
    this.status = const GameLockStatus(),
    this.challenge,
    this.questionOffset = 0,
    this.isLoading = false,
    this.isSubmitting = false,
    this.unlockedJustNow = false,
    this.feedbackMessage,
    this.errorMessage,
  });

  final GameLockStatus status;
  final DailyLockQuestion? challenge;
  final int questionOffset;
  final bool isLoading;
  final bool isSubmitting;
  final bool unlockedJustNow;
  final String? feedbackMessage;
  final String? errorMessage;

  GameLockState copyWith({
    GameLockStatus? status,
    DailyLockQuestion? challenge,
    int? questionOffset,
    bool? isLoading,
    bool? isSubmitting,
    bool? unlockedJustNow,
    String? feedbackMessage,
    bool clearFeedback = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return GameLockState(
      status: status ?? this.status,
      challenge: challenge ?? this.challenge,
      questionOffset: questionOffset ?? this.questionOffset,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      unlockedJustNow: unlockedJustNow ?? this.unlockedJustNow,
      feedbackMessage: clearFeedback
          ? null
          : (feedbackMessage ?? this.feedbackMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class GameLockController extends Notifier<GameLockState> {
  List<PracticeQuestion> _cachedOnlineQuestions = const [];

  @override
  GameLockState build() {
    final role = ref.watch(authControllerProvider.select((s) => s.role));
    if (role == AppRole.student) {
      Future.microtask(loadOverlayChallenge);
    }
    return GameLockState(
      challenge: BuiltInLockQuestions.forDate(DateTime.now()),
    );
  }

  Future<GameLockStatus> refreshNativeStatus() async {
    final status = await ref.read(gameLockBridgeProvider).getStatus();
    if (!ref.mounted) return status;
    state = state.copyWith(status: status);
    return status;
  }

  /// Reconciles local Kotlin lock state with Supabase (counts, blocked list, midnight unlock).
  Future<void> syncWithRemote() async {
    final bridge = ref.read(gameLockBridgeProvider);
    final repo = ref.read(gameLockRepositoryProvider);
    final local = await bridge.getStatus();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final activeUnlockMs = local.unlockedUntilMs > nowMs
        ? local.unlockedUntilMs
        : null;

    final syncRes = await repo.syncStudentSettings(
      enabled: local.enabled,
      blockedPackages: local.blockedPackages,
      blockedEventCount: local.blockedCount,
      unlockedUntilMs: activeUnlockMs,
    );
    if (!ref.mounted) return;

    if (syncRes case Success(:final data)) {
      final mergedUnlockMs = data.unlockedUntilMs > local.unlockedUntilMs
          ? data.unlockedUntilMs
          : local.unlockedUntilMs;
      final normalizedUnlockMs = mergedUnlockMs > nowMs ? mergedUnlockMs : 0;

      final updated = await bridge.updateConfig(
        enabled: local.enabled,
        blockedPackages: local.blockedPackages,
        unlockedUntilMs: normalizedUnlockMs,
      );
      if (!ref.mounted) return;
      state = state.copyWith(status: updated);
    }
  }

  Future<void> loadOverlayChallenge() async {
    state = state.copyWith(
      isLoading: true,
      unlockedJustNow: false,
      clearFeedback: true,
      clearError: true,
    );

    final status = await ref.read(gameLockBridgeProvider).getStatus();
    final isStudent = ref.read(authControllerProvider).role == AppRole.student;
    final practiceRepo = ref.read(practiceRepositoryProvider);
    if (isStudent && practiceRepo is! UnconfiguredPracticeRepository) {
      final onlineRes = await practiceRepo.fetchPracticeQuestions();
      if (!ref.mounted) return;
      if (onlineRes case Success(:final data) when data.isNotEmpty) {
        _cachedOnlineQuestions = data;
      }
    }
    if (!ref.mounted) return;

    state = state.copyWith(
      status: status,
      challenge: _pickChallenge(state.questionOffset),
      isLoading: false,
    );
  }

  void nextChallenge() {
    final nextOffset = state.questionOffset + 1;
    state = state.copyWith(
      questionOffset: nextOffset,
      challenge: _pickChallenge(nextOffset),
      clearFeedback: true,
      clearError: true,
    );
  }

  DailyLockQuestion _pickChallenge(int offset) {
    final now = DateTime.now();
    if (_cachedOnlineQuestions.isNotEmpty) {
      final idx = offset % _cachedOnlineQuestions.length;
      final q = _cachedOnlineQuestions[idx];
      return DailyLockQuestion(
        questionId: q.id,
        subjectLabel: q.subjectName ?? 'Review',
        text: q.text,
        options: q.options,
        fallbackCorrectIndex: null,
        fallbackExplanation: null,
      );
    }
    return BuiltInLockQuestions.forDate(now, offset: offset);
  }

  Future<bool> submitAnswer(int chosenIndex) async {
    final challenge = state.challenge;
    if (challenge == null || state.isSubmitting) return false;

    state = state.copyWith(
      isSubmitting: true,
      clearFeedback: true,
      clearError: true,
    );

    bool isCorrect = false;
    String? explanation = challenge.fallbackExplanation;

    if (challenge.questionId != null) {
      final res = await ref
          .read(practiceRepositoryProvider)
          .submitAttempt(
            questionId: challenge.questionId!,
            chosenIndex: chosenIndex,
          );
      if (!ref.mounted) return false;

      switch (res) {
        case Success(:final data):
          isCorrect = data.correct;
          if (data.explanation.isNotEmpty) {
            explanation = data.explanation;
          }
        case Failure(:final message):
          state = state.copyWith(isSubmitting: false, errorMessage: message);
          return false;
      }
    } else {
      isCorrect = chosenIndex == challenge.fallbackCorrectIndex;
    }

    if (!isCorrect) {
      state = state.copyWith(
        isSubmitting: false,
        feedbackMessage: explanation != null && explanation.isNotEmpty
            ? '${AppStrings.gameLockWrongAnswer} ($explanation)'
            : AppStrings.gameLockWrongAnswer,
      );
      return false;
    }

    await _unlockUntilMidnight();
    return true;
  }

  Future<bool> unlockWithFallbackCode(String rawCode) async {
    final trimmed = rawCode.trim();
    if (trimmed.isEmpty || state.isSubmitting) return false;

    state = state.copyWith(
      isSubmitting: true,
      clearFeedback: true,
      clearError: true,
    );

    final verify = ref.read(gameLockFallbackVerifierProvider);
    final res = await verify(trimmed);
    if (!ref.mounted) return false;

    switch (res) {
      case Success(data: true):
        await _unlockUntilMidnight();
        return true;
      case Success(data: false):
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: AppStrings.gameLockFallbackInvalid,
        );
        return false;
      case Failure(:final message):
        state = state.copyWith(isSubmitting: false, errorMessage: message);
        return false;
    }
  }

  Future<bool> disableBlockerWithPin(String pin) async {
    final pinValid = await ref.read(parentPinStoreProvider).verifyPin(pin);
    if (!pinValid) {
      return false;
    }

    final bridge = ref.read(gameLockBridgeProvider);
    final updated = await bridge.updateConfig(
      enabled: false,
      blockedPackages: state.status.blockedPackages,
      unlockedUntilMs: 0,
    );
    await bridge.removeDeviceAdmin();
    await bridge.clearLaunchRequest();

    await ref
        .read(gameLockRepositoryProvider)
        .syncStudentSettings(
          enabled: false,
          blockedPackages: updated.blockedPackages,
          blockedEventCount: updated.blockedCount,
          unlockedUntilMs: null,
        );

    final refreshed = await bridge.getStatus();
    if (!ref.mounted) return true;
    state = state.copyWith(status: refreshed, clearError: true);
    return true;
  }

  Future<void> dismissToStudy() async {
    await ref.read(gameLockBridgeProvider).clearLaunchRequest();
    if (!ref.mounted) return;
    state = state.copyWith(
      status: state.status.copyWith(launchRequested: false),
    );
  }

  Future<void> _unlockUntilMidnight() async {
    final bridge = ref.read(gameLockBridgeProvider);
    final repo = ref.read(gameLockRepositoryProvider);
    final untilMs = endOfTodayEpochMs(DateTime.now());
    final updated = await bridge.updateConfig(
      enabled: state.status.enabled,
      blockedPackages: state.status.blockedPackages,
      unlockedUntilMs: untilMs,
    );
    await bridge.clearLaunchRequest();

    // Sync today's midnight unlock back to Supabase (best-effort when offline).
    await repo.syncStudentSettings(
      enabled: updated.enabled,
      blockedPackages: updated.blockedPackages,
      blockedEventCount: updated.blockedCount,
      unlockedUntilMs: untilMs,
    );
    if (!ref.mounted) return;

    state = state.copyWith(
      status: updated.copyWith(launchRequested: false),
      isSubmitting: false,
      unlockedJustNow: true,
      feedbackMessage: AppStrings.gameLockUnlockedBanner,
      clearError: true,
    );
  }
}

final gameLockProvider = NotifierProvider<GameLockController, GameLockState>(
  GameLockController.new,
);
