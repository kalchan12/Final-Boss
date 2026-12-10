import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/mentor/data/mentor_review_repository.dart';
import 'package:final_boss/features/mentor/domain/review_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final mentorReviewRepositoryProvider = Provider<MentorReviewRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredMentorReviewRepository();
  }
  return SupabaseMentorReviewRepository(Supabase.instance.client);
});

class MentorReviewQueueController
    extends AsyncNotifier<List<PendingReviewItem>> {
  @override
  Future<List<PendingReviewItem>> build() {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    return _load();
  }

  Future<List<PendingReviewItem>> _load() async {
    final repo = ref.read(mentorReviewRepositoryProvider);
    final result = await repo.fetchPendingQueue();
    switch (result) {
      case Success(:final data):
        return data;
      case Failure(:final message):
        throw Exception(message);
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<Result<ReviewOutcome>> submitReview({
    required String submissionId,
    required bool approve,
    int bonusXp = 0,
    String? feedback,
  }) async {
    final repo = ref.read(mentorReviewRepositoryProvider);
    final result = await repo.reviewSubmission(
      submissionId: submissionId,
      approve: approve,
      bonusXp: bonusXp,
      feedback: feedback,
    );
    if (!ref.mounted) return result;

    if (result is Success<ReviewOutcome>) {
      final current = state.asData?.value ?? const <PendingReviewItem>[];
      state = AsyncData(
        current.where((item) => item.id != submissionId).toList(),
      );
    }
    return result;
  }
}

final mentorReviewQueueProvider =
    AsyncNotifierProvider<MentorReviewQueueController, List<PendingReviewItem>>(
      MentorReviewQueueController.new,
      retry: (_, _) => null,
    );
