import 'package:final_boss/features/game_lock/data/game_lock_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(GameLockBridge.channelName);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('GameLockBridge parses getStatus and listInstalledApps via channel', () async {
    MethodCall? lastUpdateCall;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'getStatus':
              return <String, Object?>{
                'enabled': true,
                'accessibilityEnabled': true,
                'blockedPackages': <String>['com.example.game'],
                'unlockedUntilMs': 1900000000000,
                'blockedCount': 3,
                'launchRequested': true,
                'lastBlockedPackage': 'com.example.game',
              };
            case 'updateConfig':
              lastUpdateCall = call;
              final args = call.arguments as Map<Object?, Object?>;
              return <String, Object?>{
                'enabled': args['enabled'],
                'accessibilityEnabled': true,
                'blockedPackages': args['blockedPackages'],
                'unlockedUntilMs': args['unlockedUntilMs'],
                'blockedCount': 3,
                'launchRequested': false,
              };
            case 'listInstalledApps':
              return <Map<String, String>>[
                {'packageName': 'com.example.game', 'appName': 'Super Game'},
              ];
            default:
              return null;
          }
        });

    final bridge = GameLockBridge();
    final status = await bridge.getStatus();
    expect(status.enabled, isTrue);
    expect(status.accessibilityEnabled, isTrue);
    expect(status.blockedPackages, ['com.example.game']);
    expect(status.blockedCount, 3);
    expect(status.launchRequested, isTrue);

    final updated = await bridge.updateConfig(
      enabled: true,
      blockedPackages: const ['com.example.game', 'com.example.social'],
      unlockedUntilMs: 2000000000000,
    );
    expect(lastUpdateCall?.method, 'updateConfig');
    expect(updated.blockedPackages.length, 2);

    final apps = await bridge.listInstalledApps();
    expect(apps.length, 1);
    expect(apps.first.appName, 'Super Game');
  });

  test('GameLockBridge fires trigger listener on native onGameLockTriggered', () async {
    final bridge = GameLockBridge();
    var triggered = false;
    bridge.attachTriggerListener(() => triggered = true);

    const codec = StandardMethodCodec();
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          GameLockBridge.channelName,
          codec.encodeMethodCall(const MethodCall('onGameLockTriggered')),
          (_) {},
        );

    expect(triggered, isTrue);
    bridge.detachTriggerListener();
  });
}
