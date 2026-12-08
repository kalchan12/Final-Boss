import 'package:final_boss/core/strings.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';

/// A single local notification scheduled for the student's device.
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.scheduledLocal,
    required this.title,
    required this.body,
  });

  final int id;
  final DateTime scheduledLocal; // Addis Ababa wall-clock time
  final String title;
  final String body;
}

/// Pure notification planner enforcing quiet hours (21:30–06:30) and max 2/day.
class NotificationPlanner {
  const NotificationPlanner._();

  static const int maxPerDay = 2;

  /// Quiet hours: 21:30 through 06:29 inclusive.
  static bool isQuietHour(DateTime localTime) {
    final minutes = localTime.hour * 60 + localTime.minute;
    const quietStart = 21 * 60 + 30; // 21:30
    const quietEnd = 6 * 60 + 30; // 06:30
    return minutes >= quietStart || minutes < quietEnd;
  }

  /// Plans up to [maxPerDay] friendly notifications for today in Addis Ababa time.
  static List<PlannedNotification> planForToday({
    required List<TodayStudyBlock> blocks,
    required int streak,
    required DateTime nowAddis,
  }) {
    final candidates = <PlannedNotification>[];
    final dayBase = DateTime(nowAddis.year, nowAddis.month, nowAddis.day);

    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      if (block.isDone) continue;

      final parts = block.startTime.split(':');
      final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
      final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
      final blockStart = dayBase.add(Duration(hours: hour, minutes: minute));
      final remindAt = blockStart.subtract(const Duration(minutes: 5));

      final effectiveTime = remindAt.isAfter(nowAddis)
          ? remindAt
          : (blockStart.isAfter(nowAddis) ? blockStart : null);
      if (effectiveTime == null || isQuietHour(effectiveTime)) continue;

      final subjectPrefix = block.subjectName != null
          ? '${block.subjectName}: '
          : '';
      candidates.add(
        PlannedNotification(
          id: 100 + i,
          scheduledLocal: effectiveTime,
          title: AppStrings.notifBlockTitle,
          body: '$subjectPrefix${block.title} starts at ${block.shortTime}.',
        ),
      );
    }

    // Streak-at-risk reminder at 19:30 if streak > 0 and no block finished today.
    final anyDoneToday = blocks.any((b) => b.isDone);
    if (streak > 0 && !anyDoneToday) {
      final streakRemindAt = dayBase.add(const Duration(hours: 19, minutes: 30));
      if (streakRemindAt.isAfter(nowAddis) && !isQuietHour(streakRemindAt)) {
        candidates.add(
          PlannedNotification(
            id: 999,
            scheduledLocal: streakRemindAt,
            title: AppStrings.notifStreakTitle,
            body:
                'Day $streak is waiting. Complete 1 study block before evening!',
          ),
        );
      }
    }

    candidates.sort((a, b) => a.scheduledLocal.compareTo(b.scheduledLocal));
    return candidates.take(maxPerDay).toList();
  }
}
