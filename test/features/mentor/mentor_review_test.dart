import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/data/mentor_review_repository.dart';
import 'package:final_boss/features/mentor/domain/review_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_review_providers.dart';
import 'package:final_boss/features/mentor/presentation/mentor_review_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeReviewRepository implements MentorReviewRepository {
  _FakeReviewRepository(this.queue);

  final List<PendingReviewItem> queue;
  String? lastFeedback;
  bool? lastApproved;
  int? lastBonusXp;

  @override
  Future<Result<List<PendingReviewItem>>> fetchPendingQueue() async =>
      Success(List<PendingReviewItem>.unmodifiable(queue));

  @override
  Future<Result<ReviewOutcome>> reviewSubmission({
    required String submissionId,
    required bool approve,
    int bonusXp = 0,
    String? feedback,
  }) async {
    lastApproved = approve;
    lastBonusXp = bonusXp;
    lastFeedback = feedback;
    queue.removeWhere((item) => item.id == submissionId);
    return Success(
      ReviewOutcome(
        id: submissionId,
        status: approve ? 'approved' : 'rejected',
        xpAwarded: approve ? 20 + bonusXp : 0,
      ),
    );
  }
}

void main() {
  testWidgets(
    'MentorReviewScreen approves with quick feedback and advances queue',
    (tester) async {
      final repo = _FakeReviewRepository([
        PendingReviewItem(
          id: 'sub-1',
          studentId: 'stu-1',
          studentName: 'Abebe Kebede',
          studentNickname: 'FlashAbebe',
          storagePath: 'stu-1/a.jpg',
          createdAt: DateTime(2026, 12, 8),
          subjectName: 'Physics',
          note: 'Worksheet #1',
        ),
        PendingReviewItem(
          id: 'sub-2',
          studentId: 'stu-2',
          studentName: 'Sara T.',
          studentNickname: 'AceSara',
          storagePath: 'stu-2/b.jpg',
          createdAt: DateTime(2026, 12, 8),
          subjectName: 'Math',
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [mentorReviewRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const MentorReviewScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 pending'), findsOneWidget);
      expect(find.text('Abebe Kebede'), findsOneWidget);
      expect(find.text('Worksheet #1'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Great work'));
      await tester.tap(find.text(AppStrings.approveButton));
      await tester.pumpAndSettle();

      expect(repo.lastApproved, isTrue);
      expect(repo.lastBonusXp, 0);
      expect(repo.lastFeedback, 'Great work');

      // Queue automatically advances to Sara T.
      expect(find.text('1 pending'), findsOneWidget);
      expect(find.text('Sara T.'), findsOneWidget);

      // Reject second item -> shows empty caught up state
      await tester.tap(find.text(AppStrings.rejectButton));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.reviewQueueEmptyTitle), findsOneWidget);
    },
  );
}
