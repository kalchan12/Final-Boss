import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for authentication and current user profile loading.
abstract class AuthRepository {
  Stream<bool> get onAuthStateChanged;

  Future<Result<UserProfile?>> loadCurrentProfile();

  Future<Result<UserProfile>> signIn({
    required String email,
    required String password,
  });

  Future<Result<void>> signOut();
}

/// Supabase-backed implementation of [AuthRepository].
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  Stream<bool> get onAuthStateChanged =>
      _client.auth.onAuthStateChange.map((event) => event.session != null);

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const Success(null);
    }

    try {
      final profile = await _fetchProfile(user.id);
      if (profile == null) {
        await _clearLocalSessionAndCache();
        return const Failure(AppStrings.authProfileMissing);
      }
      return Success(profile);
    } catch (error) {
      return Failure(_mapFriendlyError(error));
    }
  }

  @override
  Future<Result<UserProfile>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        return const Failure(AppStrings.authGenericError);
      }

      final profile = await _fetchProfile(user.id);
      if (profile == null) {
        await _clearLocalSessionAndCache();
        return const Failure(AppStrings.authProfileMissing);
      }

      return Success(profile);
    } catch (error) {
      return Failure(_mapFriendlyError(error));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _clearLocalSessionAndCache();
      return const Success(null);
    } catch (error) {
      return Failure(_mapFriendlyError(error));
    }
  }

  Future<UserProfile?> _fetchProfile(String userId) async {
    final row = await _client
        .from('profiles')
        .select(
          'id, role, display_name, nickname, avatar_key, mentor_id, timezone',
        )
        .eq('id', userId)
        .maybeSingle();

    if (row == null) return null;
    return UserProfile.fromJson(row);
  }

  Future<void> _clearLocalSessionAndCache() async {
    await _client.auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await clearUserSessionPrefs(prefs);
  }

  /// Removes account-scoped cache keys on sign-out while preserving device-level
  /// UI preferences (theme, sound) and the on-device Parent PIN.
  static Future<void> clearUserSessionPrefs(SharedPreferences prefs) async {
    const preservedKeys = <String>{
      'app_theme_preset_v1',
      'sound_effects_enabled_v1',
      'parent_pin_hash_v1',
      'parent_pin_salt_v1',
    };
    for (final key in prefs.getKeys().toList()) {
      if (!preservedKeys.contains(key)) {
        await prefs.remove(key);
      }
    }
  }

  String _mapFriendlyError(Object error) {
    if (error is AuthException) {
      final lower = error.message.toLowerCase();
      if (lower.contains('invalid login credentials')) {
        return AppStrings.authInvalidCredentials;
      }
      if (lower.contains('network') || lower.contains('socket')) {
        return AppStrings.networkOfflineError;
      }
      return AppStrings.authGenericError;
    }
    if (error is SocketException) {
      return AppStrings.networkOfflineError;
    }
    if (error is PostgrestException) {
      return AppStrings.authProfileLoadError;
    }
    return AppStrings.authGenericError;
  }
}

/// Offline/unconfigured repository used when `--dart-define` keys are missing.
class UnconfiguredAuthRepository implements AuthRepository {
  const UnconfiguredAuthRepository();

  @override
  Stream<bool> get onAuthStateChanged => const Stream<bool>.empty();

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async {
    return Success(DemoStore.instance.currentUser);
  }

  @override
  Future<Result<UserProfile>> signIn({
    required String email,
    required String password,
  }) async {
    return Success(DemoStore.instance.signInDemo(email));
  }

  @override
  Future<Result<void>> signOut() async {
    DemoStore.instance.currentUser = null;
    return const Success(null);
  }
}
