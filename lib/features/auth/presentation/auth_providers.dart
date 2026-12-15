import 'dart:async';
import 'dart:typed_data';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Authentication state tracked by [AuthController].
class AuthSessionState {
  const AuthSessionState({
    required this.isBootstrapping,
    this.isSubmitting = false,
    this.profile,
    this.errorMessage,
    this.infoMessage,
  });

  final bool isBootstrapping;
  final bool isSubmitting;
  final UserProfile? profile;
  final String? errorMessage;
  final String? infoMessage;

  AppRole? get role => profile?.role;
  bool get isAuthenticated => profile != null;

  AuthSessionState copyWith({
    bool? isBootstrapping,
    bool? isSubmitting,
    UserProfile? profile,
    bool clearProfile = false,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
  }) {
    return AuthSessionState(
      isBootstrapping: isBootstrapping ?? this.isBootstrapping,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      profile: clearProfile ? null : (profile ?? this.profile),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredAuthRepository();
  }
  return SupabaseAuthRepository(Supabase.instance.client);
});

class AuthController extends Notifier<AuthSessionState> {
  StreamSubscription<bool>? _authSubscription;

  @override
  AuthSessionState build() {
    final repo = ref.watch(authRepositoryProvider);

    _authSubscription?.cancel();
    _authSubscription = repo.onAuthStateChanged.listen(_onAuthChanged);
    ref.onDispose(() {
      _authSubscription?.cancel();
    });

    Future.microtask(_restoreSession);
    return const AuthSessionState(isBootstrapping: true);
  }

  Future<void> _restoreSession() async {
    final repo = ref.read(authRepositoryProvider);

    UserProfile? cachedProfile;
    if (repo is CachedAuthProfileReader) {
      cachedProfile = await (repo as CachedAuthProfileReader).readCachedProfile();
      if (!ref.mounted) return;
      if (cachedProfile != null) {
        state = AuthSessionState(
          isBootstrapping: false,
          profile: cachedProfile,
        );
      }
    }

    final result = await repo.loadCurrentProfile();
    if (!ref.mounted) return;

    switch (result) {
      case Success(:final data):
        state = AuthSessionState(
          isBootstrapping: false,
          profile: data,
        );
      case Failure(:final message):
        if (cachedProfile != null && message == AppStrings.networkOfflineError) {
          return;
        }
        state = AuthSessionState(
          isBootstrapping: false,
          errorMessage: message,
        );
    }
  }

  void _onAuthChanged(bool hasSession) {
    if (!ref.mounted) return;

    if (!hasSession) {
      if (state.profile != null || state.isBootstrapping) {
        state = const AuthSessionState(isBootstrapping: false);
      }
      return;
    }

    if (!state.isSubmitting && state.profile == null) {
      unawaited(_restoreSession());
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    state = state.copyWith(isSubmitting: true, clearError: true, clearInfo: true);

    final result = await repo.signIn(email: email, password: password);
    if (!ref.mounted) return;

    switch (result) {
      case Success(:final data):
        state = AuthSessionState(
          isBootstrapping: false,
          profile: data,
        );
      case Failure(:final message):
        state = AuthSessionState(
          isBootstrapping: false,
          errorMessage: message,
        );
    }
  }

  Future<void> registerUser({
    required AppRole role,
    required String email,
    required String password,
    required String displayName,
    required String nickname,
    String? mentorId,
    String? mentorCode,
    String? studentNickname,
    String avatarKey = 'default',
    Uint8List? avatarBytes,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    if (repo is! RegistrationRepository) {
      state = const AuthSessionState(
        isBootstrapping: false,
        errorMessage: AppStrings.registerGenericError,
      );
      return;
    }

    state = state.copyWith(isSubmitting: true, clearError: true, clearInfo: true);
    final result = await (repo as RegistrationRepository).registerUser(
      role: role,
      email: email,
      password: password,
      displayName: displayName,
      nickname: nickname,
      mentorId: mentorId,
      mentorCode: mentorCode,
      studentNickname: studentNickname,
      avatarKey: avatarKey,
      avatarBytes: avatarBytes,
    );
    if (!ref.mounted) return;

    switch (result) {
      case Success(:final data):
        state = AuthSessionState(
          isBootstrapping: false,
          profile: data,
        );
      case Failure(:final message):
        if (message == AppStrings.registerCheckEmailNotice) {
          state = AuthSessionState(
            isBootstrapping: false,
            infoMessage: message,
          );
        } else {
          state = AuthSessionState(
            isBootstrapping: false,
            errorMessage: message,
          );
        }
    }
  }

  Future<Result<void>> updateMyAvatar(Uint8List? avatarBytes) async {
    final repo = ref.read(authRepositoryProvider);
    if (repo is! AvatarRepository) {
      return const Failure(AppStrings.uploadError);
    }
    final result = await (repo as AvatarRepository).updateMyAvatar(avatarBytes);
    if (!ref.mounted) return result;
    if (result case Success(:final data)) {
      state = AuthSessionState(isBootstrapping: false, profile: data);
    }
    return result;
  }

  void setProfile(UserProfile profile) {
    if (!ref.mounted) return;
    state = AuthSessionState(isBootstrapping: false, profile: profile);
  }

  void clearMessages() {
    if (state.errorMessage != null || state.infoMessage != null) {
      state = state.copyWith(clearError: true, clearInfo: true);
    }
  }

  Future<void> signOut() async {
    final repo = ref.read(authRepositoryProvider);
    state = state.copyWith(isSubmitting: true, clearError: true, clearInfo: true);

    await repo.signOut();
    if (!ref.mounted) return;

    state = const AuthSessionState(isBootstrapping: false);
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthSessionState>(AuthController.new);

final availableMentorsProvider = FutureProvider<List<MentorOption>>(
  retry: (_, _) => null,
  (ref) async {
    final repo = ref.watch(authRepositoryProvider);
    if (repo is! RegistrationRepository) {
      return const <MentorOption>[];
    }
    final result = await (repo as RegistrationRepository)
        .fetchAvailableMentors();
    return switch (result) {
      Success(:final data) => data,
      Failure() => const <MentorOption>[],
    };
  },
);

final avatarSignedUrlProvider = FutureProvider.family<String?, String?>(
  retry: (_, _) => null,
  (ref, avatarPath) async {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    if (avatarPath == null || avatarPath.trim().isEmpty) return null;
    final repo = ref.watch(authRepositoryProvider);
    if (repo is! AvatarRepository) return null;
    return (repo as AvatarRepository).resolveAvatarUrl(avatarPath);
  },
);
