import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preloads [SharedPreferences] once at boot to avoid repeated platform-channel stalls.
class AppStartupCache {
  const AppStartupCache._();

  static SharedPreferences? _prefs;
  static Future<SharedPreferences>? _pending;
  static AppThemePreset initialTheme = AppThemePreset.navyDark;

  /// Returns cached [SharedPreferences] or opens it once safely.
  static Future<SharedPreferences> getPrefs() async {
    final existing = _prefs;
    if (existing != null) return existing;

    final pending = _pending;
    if (pending != null) return pending;

    final future = SharedPreferences.getInstance().then((instance) {
      _prefs = instance;
      _pending = null;
      return instance;
    });
    _pending = future;
    return future;
  }

  /// Preloads device preferences and theme preset in parallel with backend init.
  static Future<void> preload() async {
    try {
      final prefs = await getPrefs();
      final savedTheme = prefs.getString('app_theme_preset_v1');
      if (savedTheme != null) {
        initialTheme = AppThemePreset.fromStorage(savedTheme);
      }
    } catch (_) {
      // Ignore storage errors so startup never crashes.
    }
  }

  /// Synchronous peek used when [preload] already warmed preferences.
  static SharedPreferences? get prefsIfReady => _prefs;
}
