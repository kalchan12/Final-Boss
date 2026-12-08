import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists active Gen-Z theme preset (Navy Dark, Clean Light, or Pinkish).
class ThemePresetNotifier extends Notifier<AppThemePreset> {
  static const String _prefsKey = 'app_theme_preset_v1';

  @override
  AppThemePreset build() {
    Future.microtask(_load);
    return AppThemePreset.navyDark;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null && ref.mounted) {
        state = AppThemePreset.fromStorage(saved);
      }
    } catch (_) {}
  }

  Future<void> select(AppThemePreset preset) async {
    state = preset;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, preset.storageKey);
    } catch (_) {}
  }
}

final themePresetProvider =
    NotifierProvider<ThemePresetNotifier, AppThemePreset>(
      ThemePresetNotifier.new,
    );
