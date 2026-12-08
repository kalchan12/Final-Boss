import 'dart:math';

/// Date and time formatting helpers using Addis Ababa (UTC+3, no DST) as default.
class DateHelpers {
  const DateHelpers._();

  static final Random _random = Random.secure();

  /// Current date in `Africa/Addis_Ababa` (UTC+3). Used for UI display only;
  /// security rules always enforce server time in Postgres.
  static DateTime addisToday([DateTime? nowOverride]) {
    final utc = (nowOverride ?? DateTime.now()).toUtc();
    final addis = utc.add(const Duration(hours: 3));
    return DateTime(addis.year, addis.month, addis.day);
  }

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime mondayOfWeek(DateTime d) {
    final clean = dateOnly(d);
    return clean.subtract(Duration(days: clean.weekday - DateTime.monday));
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isPastDay(DateTime day, DateTime today) =>
      dateOnly(day).isBefore(dateOnly(today));

  static String toIsoDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static DateTime parseIsoDate(String raw) {
    final parts = raw.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static String formatTime24(int hour, int minute) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String formatPgTime(int hour, int minute) =>
      '${formatTime24(hour, minute)}:00';

  static String shortTimeLabel(String pgTime) {
    final parts = pgTime.split(':');
    if (parts.length < 2) return pgTime;
    return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
  }

  static String weekdayShort(int weekday) {
    return switch (weekday) {
      DateTime.monday => 'Mon',
      DateTime.tuesday => 'Tue',
      DateTime.wednesday => 'Wed',
      DateTime.thursday => 'Thu',
      DateTime.friday => 'Fri',
      DateTime.saturday => 'Sat',
      DateTime.sunday => 'Sun',
      _ => '',
    };
  }

  static String monthShort(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[(month - 1).clamp(0, 11)];
  }

  static String formatWeekRange(DateTime monday) {
    final sunday = monday.add(const Duration(days: 6));
    if (monday.month == sunday.month) {
      return '${monthShort(monday.month)} ${monday.day}–${sunday.day}';
    }
    return '${monthShort(monday.month)} ${monday.day} – '
        '${monthShort(sunday.month)} ${sunday.day}';
  }

  /// Generates a random RFC 4122 v4 UUID without extra package imports.
  static String generateUuidV4() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-'
        '${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }
}
