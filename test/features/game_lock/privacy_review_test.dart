import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android manifest & XML policies satisfy SECURITY.md section 7 and 9', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:usesCleartextTraffic="false"'));
    expect(manifest, isNot(contains('QUERY_ALL_PACKAGES')));
    expect(manifest, isNot(contains('SYSTEM_ALERT_WINDOW')));
    expect(manifest, isNot(contains('ACCESS_FINE_LOCATION')));
    expect(manifest, isNot(contains('READ_SMS')));

    final a11yXml = File(
      'android/app/src/main/res/xml/accessibility_service_config.xml',
    ).readAsStringSync();
    expect(a11yXml, contains('android:canRetrieveWindowContent="false"'));
    expect(a11yXml, contains('android:accessibilityEventTypes="typeWindowStateChanged"'));

    final adminXml = File(
      'android/app/src/main/res/xml/device_admin_policies.xml',
    ).readAsStringSync();
    expect(adminXml, isNot(contains('wipe-data')));
    expect(adminXml, isNot(contains('force-lock')));
    expect(adminXml, isNot(contains('limit-password')));

    final a11yKt = File(
      'android/app/src/main/kotlin/com/finalboss/app/AppBlockerAccessibilityService.kt',
    ).readAsStringSync();
    expect(a11yKt, isNot(contains('rootInActiveWindow')));
    expect(a11yKt, isNot(contains('getText')));
    expect(a11yKt, contains('setOngoing(true)'));

    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('firebase_analytics')));
    expect(pubspec, isNot(contains('google_mobile_ads')));
    expect(pubspec, isNot(contains('sentry_flutter')));
  });
}
