import 'dart:convert';
import 'dart:typed_data';

import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/shared/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// 1x1 transparent PNG so MemoryImage decodes without error in widget tests.
final Uint8List _testPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

void main() {
  testWidgets(
    'UserAvatar renders uppercase initial fallback without ProviderScope',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Center(
              child: UserAvatar(
                displayName: 'abebe',
                size: 48,
              ),
            ),
          ),
        ),
      );

      expect(find.text('A'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    },
  );

  testWidgets(
    'UserAvatar renders memoryBytes, edit badge, and fires onTap',
    (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: UserAvatar(
                displayName: 'Sara',
                memoryBytes: _testPngBytes,
                size: 56,
                showEditBadge: true,
                tooltip: 'Edit photo',
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(Image), findsOneWidget);
      expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);

      await tester.tap(find.byType(UserAvatar));
      await tester.pump();
      expect(tapped, isTrue);
    },
  );
}
