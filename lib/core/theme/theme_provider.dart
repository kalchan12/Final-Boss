import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/startup_cache.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Persists active Gen-Z theme preset (Navy Dark, Clean Light, or Pinkish).
class ThemePresetNotifier extends Notifier<AppThemePreset> {
  static const String _prefsKey = 'app_theme_preset_v1';

  @override
  AppThemePreset build() {
    if (AppStartupCache.prefsIfReady == null) {
      Future.microtask(_load);
    }
    return AppStartupCache.initialTheme;
  }

  Future<void> _load() async {
    try {
      final prefs = await AppStartupCache.getPrefs();
      final saved = prefs.getString(_prefsKey);
      if (saved != null && ref.mounted) {
        final preset = AppThemePreset.fromStorage(saved);
        AppStartupCache.initialTheme = preset;
        state = preset;
      }
    } catch (_) {}
  }

  Future<void> select(AppThemePreset preset) async {
    AppStartupCache.initialTheme = preset;
    state = preset;
    try {
      final prefs = await AppStartupCache.getPrefs();
      await prefs.setString(_prefsKey, preset.storageKey);
    } catch (_) {}
  }
}

final themePresetProvider =
    NotifierProvider<ThemePresetNotifier, AppThemePreset>(
      ThemePresetNotifier.new,
    );
