import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists optional sound effects preference (off by default per DESIGN.md).
class SoundEnabledNotifier extends Notifier<bool> {
  static const String _prefsKey = 'sound_effects_enabled_v1';

  @override
  bool build() {
    Future.microtask(_load);
    return false;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_prefsKey);
      if (saved != null && ref.mounted) {
        state = saved;
      }
    } catch (_) {}
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, enabled);
    } catch (_) {}
  }
}

final soundEnabledProvider = NotifierProvider<SoundEnabledNotifier, bool>(
  SoundEnabledNotifier.new,
);

/// Built-in system sound + haptic helpers with zero extra permissions.
class AppFeedback {
  const AppFeedback._();

  static bool readSoundEnabled(BuildContext context) {
    try {
      return ProviderScope.containerOf(
        context,
        listen: false,
      ).read(soundEnabledProvider);
    } catch (_) {
      return false;
    }
  }

  static Future<void> tap({required bool soundEnabled}) async {
    await HapticFeedback.lightImpact();
    if (soundEnabled) {
      await SystemSound.play(SystemSoundType.click);
    }
  }

  static Future<void> celebrate({
    required bool levelUp,
    required bool soundEnabled,
  }) async {
    if (levelUp) {
      await HapticFeedback.heavyImpact();
    } else {
      await HapticFeedback.mediumImpact();
    }
    if (soundEnabled) {
      await SystemSound.play(SystemSoundType.alert);
    }
  }
}
