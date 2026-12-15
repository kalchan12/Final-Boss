import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/core/utils/startup_cache.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Optional fast cache reader implemented by [SupabaseAuthRepository].
abstract interface class CachedAuthProfileReader {
  Future<UserProfile?> readCachedProfile();
}

/// Optional multi-role self-registration contract.
abstract interface class RegistrationRepository {
  Future<Result<List<MentorOption>>> fetchAvailableMentors();

  Future<Result<UserProfile>> registerUser({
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
  });
}

/// Optional profile avatar upload & signed-URL resolution contract.
abstract interface class AvatarRepository {
  Future<Result<UserProfile>> updateMyAvatar(Uint8List? avatarBytes);

  Future<String?> resolveAvatarUrl(String? avatarPath);
}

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
class SupabaseAuthRepository
    implements
        AuthRepository,
        CachedAuthProfileReader,
        RegistrationRepository,
        AvatarRepository {
  SupabaseAuthRepository(this._client);

  static const String _cachedProfileKey = 'cached_user_profile_v1';
  static const String _avatarsBucket = 'avatars';

  final SupabaseClient _client;

  @override
  Stream<bool> get onAuthStateChanged =>
      _client.auth.onAuthStateChange.map((event) => event.session != null);

  @override
  Future<UserProfile?> readCachedProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    try {
      final prefs = await AppStartupCache.getPrefs();
      final raw = prefs.getString(_cachedProfileKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final profile = UserProfile.fromJson(decoded);
        if (profile.id == user.id) return profile;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _cacheProfile(UserProfile profile) async {
    try {
      final prefs = await AppStartupCache.getPrefs();
      await prefs.setString(_cachedProfileKey, jsonEncode(profile.toJson()));
    } catch (_) {}
  }

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const Success(null);
    }

    try {
      final profile = await _fetchProfile(user.id).timeout(
        const Duration(seconds: 6),
      );
      if (profile == null) {
        await _clearLocalSessionAndCache();
        return const Failure(AppStrings.authProfileMissing);
      }
      await _cacheProfile(profile);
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

      var profile = await _fetchProfile(user.id);
      if (profile == null) {
        final meta = user.userMetadata;
        if (meta != null && meta['pending_registration'] == true) {
          final role =
              AppRole.tryParse(meta['role'] as String?) ?? AppRole.student;
          profile = await _completePendingRegistration(
            role: role,
            displayName: (meta['display_name'] as String?) ?? '',
            nickname: (meta['nickname'] as String?) ?? '',
            mentorId: meta['mentor_id'] as String?,
            mentorCode: meta['mentor_code'] as String?,
            studentNickname: meta['student_nickname'] as String?,
            avatarKey: (meta['avatar_key'] as String?) ?? 'default',
          );
        }
      }
      if (profile == null) {
        await _clearLocalSessionAndCache();
        return const Failure(AppStrings.authProfileMissing);
      }
      await _cacheProfile(profile);

      return Success(profile);
    } catch (error) {
      return Failure(_mapFriendlyError(error));
    }
  }

  @override
  Future<Result<List<MentorOption>>> fetchAvailableMentors() async {
    try {
      final raw = await _client
          .rpc('list_available_mentors')
          .timeout(const Duration(seconds: 6));
      final list = raw is List ? raw : const <dynamic>[];
      final mentors = list
          .whereType<Map<String, dynamic>>()
          .map(MentorOption.fromJson)
          .toList(growable: false);
      return Success(mentors);
    } catch (error) {
      return Failure(_mapFriendlyError(error));
    }
  }

  @override
  Future<Result<UserProfile>> registerUser({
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
    try {
      final cleanName = displayName.trim();
      final cleanNick = nickname.trim();

      final validationRaw = await _client.rpc(
        'validate_registration_input',
        params: {
          'p_role': role.name,
          'p_nickname': cleanNick,
          if (mentorId != null && mentorId.isNotEmpty) 'p_mentor_id': mentorId,
          if (mentorCode != null && mentorCode.trim().isNotEmpty)
            'p_mentor_code': mentorCode.trim(),
          if (studentNickname != null && studentNickname.trim().isNotEmpty)
            'p_student_nickname': studentNickname.trim(),
        },
      );
      if (validationRaw is Map<String, dynamic> &&
          validationRaw['valid'] == false) {
        final msg = (validationRaw['error'] as String?)?.trim();
        return Failure(
          msg != null && msg.isNotEmpty ? msg : AppStrings.registerGenericError,
        );
      }

      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: <String, dynamic>{
          'pending_registration': true,
          'role': role.name,
          'display_name': cleanName,
          'nickname': cleanNick,
          'avatar_key': avatarKey,
          if (mentorId != null && mentorId.isNotEmpty) 'mentor_id': mentorId,
          if (mentorCode != null && mentorCode.trim().isNotEmpty)
            'mentor_code': mentorCode.trim(),
          if (studentNickname != null && studentNickname.trim().isNotEmpty)
            'student_nickname': studentNickname.trim(),
        },
      );

      final user = response.user;
      if (user == null) {
        return const Failure(AppStrings.registerGenericError);
      }

      if (response.session == null) {
        return const Failure(AppStrings.registerCheckEmailNotice);
      }

      String? avatarPath;
      if (avatarBytes != null && avatarBytes.isNotEmpty) {
        avatarPath = await _tryUploadAvatar(user.id, avatarBytes);
      }

      final profile = await _completePendingRegistration(
        role: role,
        displayName: cleanName,
        nickname: cleanNick,
        mentorId: mentorId,
        mentorCode: mentorCode,
        studentNickname: studentNickname,
        avatarKey: avatarKey,
        avatarPath: avatarPath,
      );
      if (profile == null) {
        await _clearLocalSessionAndCache();
        return const Failure(AppStrings.registerGenericError);
      }
      await _cacheProfile(profile);
      return Success(profile);
    } catch (error) {
      return Failure(_mapFriendlyRegistrationError(error));
    }
  }

  Future<String?> _tryUploadAvatar(String userId, Uint8List bytes) async {
    final path = '$userId/avatar.jpg';
    try {
      await _client.storage
          .from(_avatarsBucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );
      return path;
    } catch (_) {
      // Optional avatar upload failure should never block registration.
      return null;
    }
  }

  Future<UserProfile?> _completePendingRegistration({
    required AppRole role,
    required String displayName,
    required String nickname,
    String? mentorId,
    String? mentorCode,
    String? studentNickname,
    String avatarKey = 'default',
    String? avatarPath,
  }) async {
    final raw = await _client.rpc(
      'complete_user_registration',
      params: {
        'p_role': role.name,
        'p_display_name': displayName.trim(),
        'p_nickname': nickname.trim(),
        'p_avatar_key': avatarKey,
        'p_avatar_path': ?avatarPath,
        if (mentorId != null && mentorId.isNotEmpty) 'p_mentor_id': mentorId,
        if (mentorCode != null && mentorCode.trim().isNotEmpty)
          'p_mentor_code': mentorCode.trim(),
        if (studentNickname != null && studentNickname.trim().isNotEmpty)
          'p_student_nickname': studentNickname.trim(),
      },
    );
    if (raw is Map<String, dynamic>) {
      return UserProfile.fromJson(raw);
    }
    return null;
  }

  @override
  Future<Result<UserProfile>> updateMyAvatar(Uint8List? avatarBytes) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const Failure(AppStrings.authGenericError);
    }

    try {
      String? newPath;
      if (avatarBytes != null && avatarBytes.isNotEmpty) {
        newPath = await _tryUploadAvatar(user.id, avatarBytes);
        if (newPath == null) {
          return const Failure(AppStrings.uploadError);
        }
      }

      final raw = await _client.rpc(
        'update_my_avatar_path',
        params: {'p_avatar_path': newPath},
      );
      if (raw is Map<String, dynamic>) {
        final profile = UserProfile.fromJson(raw);
        await _cacheProfile(profile);
        return Success(profile);
      }
      return const Failure(AppStrings.uploadError);
    } catch (error) {
      return Failure(_mapFriendlyError(error));
    }
  }

  @override
  Future<String?> resolveAvatarUrl(String? avatarPath) async {
    if (avatarPath == null || avatarPath.trim().isEmpty) return null;
    try {
      return await _client.storage
          .from(_avatarsBucket)
          .createSignedUrl(avatarPath, 60);
    } catch (_) {
      return null;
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
          'id, role, display_name, nickname, avatar_key, avatar_path, mentor_id, linked_student_id, timezone',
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
    if (error is SocketException || error is TimeoutException) {
      return AppStrings.networkOfflineError;
    }
    if (error is PostgrestException) {
      return AppStrings.authProfileLoadError;
    }
    return AppStrings.authGenericError;
  }

  String _mapFriendlyRegistrationError(Object error) {
    if (error is AuthException) {
      final lower = error.message.toLowerCase();
      if (lower.contains('already registered') ||
          lower.contains('already exists')) {
        return AppStrings.registerEmailTaken;
      }
      if (lower.contains('network') || lower.contains('socket')) {
        return AppStrings.networkOfflineError;
      }
      return AppStrings.registerGenericError;
    }
    if (error is PostgrestException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('nickname') && msg.contains('taken')) {
        return AppStrings.registerNicknameTaken;
      }
      if (msg.contains('invite code')) {
        return AppStrings.registerInvalidMentorCode;
      }
      if (msg.contains('no student found')) {
        return AppStrings.registerStudentNotFound;
      }
      if (msg.contains('no mentor account')) {
        return AppStrings.noMentorsAvailable;
      }
      return AppStrings.registerGenericError;
    }
    if (error is SocketException || error is TimeoutException) {
      return AppStrings.networkOfflineError;
    }
    return AppStrings.registerGenericError;
  }
}

/// Offline/unconfigured repository used when `--dart-define` keys are missing.
class UnconfiguredAuthRepository
    implements AuthRepository, RegistrationRepository, AvatarRepository {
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
  Future<Result<List<MentorOption>>> fetchAvailableMentors() async {
    return Success(DemoStore.instance.listDemoMentors());
  }

  @override
  Future<Result<UserProfile>> registerUser({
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
    try {
      return Success(
        DemoStore.instance.registerDemoUser(
          role: role,
          displayName: displayName,
          nickname: nickname,
          mentorId: mentorId,
          mentorCode: mentorCode,
          studentNickname: studentNickname,
          avatarKey: avatarKey,
          avatarPath: avatarBytes != null ? 'demo/avatar.jpg' : null,
        ),
      );
    } on FormatException catch (e) {
      return Failure(e.message);
    }
  }

  @override
  Future<Result<UserProfile>> updateMyAvatar(Uint8List? avatarBytes) async {
    return Success(
      DemoStore.instance.updateDemoAvatar(
        avatarPath: avatarBytes != null ? 'demo/avatar.jpg' : null,
      ),
    );
  }

  @override
  Future<String?> resolveAvatarUrl(String? avatarPath) async => null;

  @override
  Future<Result<void>> signOut() async {
    DemoStore.instance.currentUser = null;
    return const Success(null);
  }
}
