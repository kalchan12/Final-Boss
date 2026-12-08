/// Local Android game-lock state mirrored across Kotlin MethodChannel & Flutter.
class GameLockStatus {
  const GameLockStatus({
    this.enabled = false,
    this.accessibilityEnabled = false,
    this.deviceAdminEnabled = false,
    this.blockedPackages = const <String>[],
    this.unlockedUntilMs = 0,
    this.blockedCount = 0,
    this.launchRequested = false,
    this.lastBlockedPackage,
  });

  final bool enabled;
  final bool accessibilityEnabled;
  final bool deviceAdminEnabled;
  final List<String> blockedPackages;
  final int unlockedUntilMs;
  final int blockedCount;
  final bool launchRequested;
  final String? lastBlockedPackage;

  bool isUnlockedAt(DateTime now) =>
      unlockedUntilMs > 0 && now.millisecondsSinceEpoch < unlockedUntilMs;

  GameLockStatus copyWith({
    bool? enabled,
    bool? accessibilityEnabled,
    bool? deviceAdminEnabled,
    List<String>? blockedPackages,
    int? unlockedUntilMs,
    int? blockedCount,
    bool? launchRequested,
    String? lastBlockedPackage,
  }) {
    return GameLockStatus(
      enabled: enabled ?? this.enabled,
      accessibilityEnabled: accessibilityEnabled ?? this.accessibilityEnabled,
      deviceAdminEnabled: deviceAdminEnabled ?? this.deviceAdminEnabled,
      blockedPackages: blockedPackages ?? this.blockedPackages,
      unlockedUntilMs: unlockedUntilMs ?? this.unlockedUntilMs,
      blockedCount: blockedCount ?? this.blockedCount,
      launchRequested: launchRequested ?? this.launchRequested,
      lastBlockedPackage: lastBlockedPackage ?? this.lastBlockedPackage,
    );
  }

  factory GameLockStatus.fromMap(Map<Object?, Object?> map) {
    final rawPackages = map['blockedPackages'] as List<Object?>? ?? const [];
    return GameLockStatus(
      enabled: map['enabled'] as bool? ?? false,
      accessibilityEnabled: map['accessibilityEnabled'] as bool? ?? false,
      deviceAdminEnabled: map['deviceAdminEnabled'] as bool? ?? false,
      blockedPackages: rawPackages.whereType<String>().toList(),
      unlockedUntilMs: (map['unlockedUntilMs'] as num?)?.toInt() ?? 0,
      blockedCount: (map['blockedCount'] as num?)?.toInt() ?? 0,
      launchRequested: map['launchRequested'] as bool? ?? false,
      lastBlockedPackage: map['lastBlockedPackage'] as String?,
    );
  }
}

/// Launchable app metadata queried via PackageManager for parent block selection.
class InstalledAppInfo {
  const InstalledAppInfo({required this.packageName, required this.appName});

  final String packageName;
  final String appName;

  factory InstalledAppInfo.fromMap(Map<Object?, Object?> map) {
    return InstalledAppInfo(
      packageName: map['packageName'] as String? ?? '',
      appName: map['appName'] as String? ?? '',
    );
  }
}
