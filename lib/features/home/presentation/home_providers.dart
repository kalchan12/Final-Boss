import 'dart:async';

import 'package:final_boss/core/notifications/study_notification_service.dart';
import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/home/data/home_repository.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// UI state for the student Home HUD supporting cache-first rendering.
class HomeHudState {
  const HomeHudState({
    this.summary,
    this.isLoading = false,
    this.isOffline = false,
    this.errorMessage,
  });

  final HomeSummary? summary;
  final bool isLoading;
  final bool isOffline;
  final String? errorMessage;

  HomeHudState copyWith({
    HomeSummary? summary,
    bool? isLoading,
    bool? isOffline,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HomeHudState(
      summary: summary ?? this.summary,
      isLoading: isLoading ?? this.isLoading,
      isOffline: isOffline ?? this.isOffline,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredHomeRepository();
  }
  return SupabaseHomeRepository(Supabase.instance.client);
});

class HomeController extends Notifier<HomeHudState> {
  @override
  HomeHudState build() {
    final profile = ref.watch(authControllerProvider).profile;
    if (profile == null) {
      return const HomeHudState();
    }

    Future.microtask(() => load(profile.id));
    return const HomeHudState(isLoading: true);
  }

  Future<void> load(String userId) async {
    final repo = ref.read(homeRepositoryProvider);
    final cached = await repo.readCachedSummary(userId);
    if (!ref.mounted) return;

    if (cached != null) {
      state = HomeHudState(summary: cached, isLoading: true);
    }

    await refresh();
  }

  Future<void> refresh() async {
    final profile = ref.read(authControllerProvider).profile;
    if (profile == null) return;

    final repo = ref.read(homeRepositoryProvider);
    state = state.copyWith(isLoading: true, clearError: true);

    final result = await repo.fetchHomeSummary(profile.id);
    if (!ref.mounted) return;

    switch (result) {
      case Success(:final data):
        state = HomeHudState(summary: data, isLoading: false, isOffline: false);
        unawaited(
          ref.read(studyNotificationServiceProvider).syncDailyReminders(data),
        );
      case Failure(:final message):
        state = state.copyWith(
          isLoading: false,
          isOffline: state.summary != null,
          errorMessage: message,
        );
    }
  }
}

final homeControllerProvider = NotifierProvider<HomeController, HomeHudState>(
  HomeController.new,
);
