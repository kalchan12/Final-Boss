import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/theme/theme_provider.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Root widget configuring Riverpod, Material 3 dark theme, go_router, and lock trigger listener.
class FinalBossApp extends ConsumerStatefulWidget {
  const FinalBossApp({super.key});

  @override
  ConsumerState<FinalBossApp> createState() => _FinalBossAppState();
}

class _FinalBossAppState extends ConsumerState<FinalBossApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      if (!mounted) return;
      ref.read(gameLockBridgeProvider).attachTriggerListener(_openOverlayIfNeeded);
      _openOverlayIfNeeded();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _openOverlayIfNeeded();
    }
  }

  Future<void> _openOverlayIfNeeded() async {
    final status = await ref
        .read(gameLockProvider.notifier)
        .refreshNativeStatus();
    if (!mounted || !status.launchRequested) return;

    final role = ref.read(authControllerProvider).role;
    if (role != AppRole.student) return;

    final router = ref.read(appRouterProvider);
    if (router.state.matchedLocation != AppRoutes.studentGameLock) {
      router.go(AppRoutes.studentGameLock);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSessionState>(authControllerProvider, (prev, next) {
      if (prev?.role != AppRole.student && next.role == AppRole.student) {
        _openOverlayIfNeeded();
      }
    });

    final router = ref.watch(appRouterProvider);
    final preset = ref.watch(themePresetProvider);

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.forPreset(preset),
      routerConfig: router,
    );
  }
}
