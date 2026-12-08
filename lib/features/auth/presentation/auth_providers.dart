import 'package:final_boss/features/auth/domain/app_role.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Stubbed role state for Phase 0 routing. Replaced by Supabase session + profile
/// role in Phase 1.
class StubRoleNotifier extends Notifier<AppRole> {
  @override
  AppRole build() => AppRole.none;

  void setRole(AppRole role) => state = role;

  void signOut() => state = AppRole.none;
}

final stubRoleProvider = NotifierProvider<StubRoleNotifier, AppRole>(
  StubRoleNotifier.new,
);
