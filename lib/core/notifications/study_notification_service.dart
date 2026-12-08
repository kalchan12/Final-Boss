import 'package:final_boss/core/notifications/notification_planner.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Contract for scheduling student study reminders locally on Android.
abstract class StudyNotificationService {
  Future<void> syncDailyReminders(HomeSummary summary);
  Future<void> cancelAll();
}

/// `flutter_local_notifications` v23 implementation anchored to Africa/Addis_Ababa.
class LocalStudyNotificationService implements StudyNotificationService {
  LocalStudyNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'final_boss_study_reminders';
  static const String _addisZone = 'Africa/Addis_Ababa';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(_addisZone));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      settings: const InitializationSettings(android: androidInit),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  @override
  Future<void> syncDailyReminders(HomeSummary summary) async {
    try {
      await _ensureInitialized();
      await _plugin.cancelAll();

      final nowAddis = tz.TZDateTime.now(tz.getLocation(_addisZone));
      final planned = NotificationPlanner.planForToday(
        blocks: summary.todayBlocks,
        streak: summary.streak,
        nowAddis: nowAddis,
      );

      final location = tz.getLocation(_addisZone);
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          AppStrings.notifChannelName,
          channelDescription: AppStrings.notifChannelDesc,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );

      for (final item in planned) {
        final scheduled = tz.TZDateTime(
          location,
          item.scheduledLocal.year,
          item.scheduledLocal.month,
          item.scheduledLocal.day,
          item.scheduledLocal.hour,
          item.scheduledLocal.minute,
        );
        await _plugin.zonedSchedule(
          id: item.id,
          title: item.title,
          body: item.body,
          scheduledDate: scheduled,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {
      // Never block Home HUD on platform notification permission or plugin errors.
    }
  }

  @override
  Future<void> cancelAll() async {
    try {
      await _ensureInitialized();
      await _plugin.cancelAll();
    } catch (_) {}
  }
}

/// No-op implementation used in unit/widget tests or when unconfigured.
class NoopStudyNotificationService implements StudyNotificationService {
  const NoopStudyNotificationService();

  @override
  Future<void> syncDailyReminders(HomeSummary summary) async {}

  @override
  Future<void> cancelAll() async {}
}

final studyNotificationServiceProvider = Provider<StudyNotificationService>((
  ref,
) {
  return LocalStudyNotificationService();
});
