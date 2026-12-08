import 'package:final_boss/core/config/env.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Handles safe Supabase initialization from `--dart-define` values.
class SupabaseBootstrap {
  const SupabaseBootstrap._();

  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  /// Initializes Supabase when `SUPABASE_URL` and `SUPABASE_ANON_KEY` are set.
  /// Returns `true` if initialized, `false` if keys were not provided.
  static Future<bool> initializeIfConfigured() async {
    if (_initialized) return true;
    if (!Env.isConfigured) return false;

    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
    _initialized = true;
    return true;
  }
}
