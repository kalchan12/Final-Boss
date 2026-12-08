import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('SkeletonList renders SkeletonCards without hanging settle', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SkeletonList(itemCount: 3, linesPerCard: 2)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SkeletonCard), findsNWidgets(3));
    expect(find.byType(SkeletonBox), findsNWidgets(6));
  });

  testWidgets('ErrorState invokes onRetry when Retry button tapped', (
    tester,
  ) async {
    var retried = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ErrorState(
              title: 'Sync failed',
              message: 'No connection right now.',
              onRetry: () => retried = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sync failed'), findsOneWidget);
    expect(find.text('No connection right now.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(retried, isTrue);
  });

  testWidgets('EmptyState shows title, subtitle, and icon', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EmptyState(
            icon: Icons.inbox_rounded,
            title: 'Nothing here',
            subtitle: 'Add something to get started.',
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.inbox_rounded), findsOneWidget);
    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('Add something to get started.'), findsOneWidget);
  });
}
