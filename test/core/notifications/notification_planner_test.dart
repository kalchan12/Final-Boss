import 'package:final_boss/core/notifications/notification_planner.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('NotificationPlanner enforces quiet hours 21:30-06:30', () {
    expect(NotificationPlanner.isQuietHour(DateTime(2026, 12, 8, 21, 30)), isTrue);
    expect(NotificationPlanner.isQuietHour(DateTime(2026, 12, 8, 23, 0)), isTrue);
    expect(NotificationPlanner.isQuietHour(DateTime(2026, 12, 8, 5, 45)), isTrue);
    expect(NotificationPlanner.isQuietHour(DateTime(2026, 12, 8, 6, 29)), isTrue);

    expect(NotificationPlanner.isQuietHour(DateTime(2026, 12, 8, 6, 30)), isFalse);
    expect(NotificationPlanner.isQuietHour(DateTime(2026, 12, 8, 21, 29)), isFalse);
  });

  test('NotificationPlanner caps at 2 per day and skips quiet blocks', () {
    final now = DateTime(2026, 12, 8, 6, 0);
    final blocks = [
      const TodayStudyBlock(
        id: 'early-quiet',
        title: 'Early Bird',
        plannedDate: '2026-12-08',
        startTime: '06:15:00', // 06:10 reminder -> quiet!
        durationMin: 30,
      ),
      const TodayStudyBlock(
        id: 'b1',
        title: 'Math Drills',
        plannedDate: '2026-12-08',
        startTime: '15:00:00',
        durationMin: 45,
        subjectName: 'Math',
      ),
      const TodayStudyBlock(
        id: 'b2',
        title: 'Physics Review',
        plannedDate: '2026-12-08',
        startTime: '17:00:00',
        durationMin: 45,
        subjectName: 'Physics',
      ),
      const TodayStudyBlock(
        id: 'b3',
        title: 'English Essay',
        plannedDate: '2026-12-08',
        startTime: '18:30:00',
        durationMin: 30,
        subjectName: 'English',
      ),
      const TodayStudyBlock(
        id: 'late-quiet',
        title: 'Late Block',
        plannedDate: '2026-12-08',
        startTime: '22:00:00', // quiet!
        durationMin: 30,
      ),
    ];

    final planned = NotificationPlanner.planForToday(
      blocks: blocks,
      streak: 5,
      nowAddis: now,
    );

    expect(planned.length, 2);
    expect(planned[0].scheduledLocal, DateTime(2026, 12, 8, 14, 55));
    expect(planned[1].scheduledLocal, DateTime(2026, 12, 8, 16, 55));
  });

  test('NotificationPlanner adds streak-at-risk reminder when no block done', () {
    final now = DateTime(2026, 12, 8, 18, 0);
    final pendingPlanned = NotificationPlanner.planForToday(
      blocks: const [],
      streak: 6,
      nowAddis: now,
    );
    expect(pendingPlanned.length, 1);
    expect(pendingPlanned.first.id, 999);
    expect(pendingPlanned.first.scheduledLocal, DateTime(2026, 12, 8, 19, 30));

    final donePlanned = NotificationPlanner.planForToday(
      blocks: const [
        TodayStudyBlock(
          id: 'done-1',
          title: 'Chemistry',
          plannedDate: '2026-12-08',
          startTime: '16:00:00',
          durationMin: 45,
          checkInStatus: 'done',
        ),
      ],
      streak: 6,
      nowAddis: now,
    );
    expect(donePlanned, isEmpty);
  });
}
