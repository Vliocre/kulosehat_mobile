import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulosehat/widgets/helavio_ui.dart';

void main() {
  for (final width in [320.0, 393.0, 430.0]) {
    testWidgets('Floating pill navbar selects all tabs at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, update) => Scaffold(
              bottomNavigationBar: HelavioHomeNavigation(
                currentIndex: selected,
                onTap: (index) => update(() => selected = index),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final index in [1, 3, 4, 0, 2]) {
        await tester.tap(find.byKey(ValueKey('helavio-nav-$index')));
        await tester.pumpAndSettle();
        expect(selected, index);

        final selectedSemantics = tester
            .widgetList<Semantics>(
              find.descendant(
                of: find.byType(HelavioHomeNavigation),
                matching: find.byType(Semantics),
              ),
            )
            .where((item) => item.properties.selected == true);
        expect(selectedSemantics.length, 1);
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('Mini navbar animates open and closed without moving Alice', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var collapsed = true;
    var selected = 1;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, update) => Scaffold(
            bottomNavigationBar: HelavioHomeNavigation(
              currentIndex: selected,
              collapsed: collapsed,
              unreadCount: 3,
              onExpand: () => update(() => collapsed = false),
              onCollapse: () => update(() => collapsed = true),
              onTap: (index) => update(() => selected = index),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final aliceRectClosed = tester.getRect(
      find.byKey(const ValueKey('helavio-nav-2')),
    );
    final closedPillWidth = tester
        .getSize(find.byType(ClipRRect).first)
        .width;
    expect(find.byKey(const ValueKey('helavio-nav-expand')), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    // Open animation: width must interpolate smoothly and Alice must not shift.
    await tester.tap(find.byKey(const ValueKey('helavio-nav-expand')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final midOpenPillWidth = tester
        .getSize(find.byType(ClipRRect).first)
        .width;
    final aliceRectMidOpen = tester.getRect(
      find.byKey(const ValueKey('helavio-nav-2')),
    );
    expect(midOpenPillWidth, greaterThan(closedPillWidth));
    expect(aliceRectMidOpen.top, aliceRectClosed.top);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();
    final openPillWidth = tester.getSize(find.byType(ClipRRect).first).width;
    final aliceRectOpen = tester.getRect(
      find.byKey(const ValueKey('helavio-nav-2')),
    );
    expect(openPillWidth, greaterThan(midOpenPillWidth));
    expect(aliceRectOpen.top, aliceRectClosed.top);
    expect(find.byKey(const ValueKey('helavio-nav-expand')), findsNothing);
    expect(find.byKey(const ValueKey('helavio-nav-collapse')), findsOneWidget);

    // Switching tabs (Artikel -> Akun) keeps navbar open.
    await tester.tap(find.byKey(const ValueKey('helavio-nav-4')));
    await tester.pumpAndSettle();
    expect(selected, 4);
    expect(collapsed, isFalse);
    expect(find.byKey(const ValueKey('helavio-nav-collapse')), findsOneWidget);

    // Close animation: width shrinks smoothly and Alice stays still.
    await tester.tap(find.byKey(const ValueKey('helavio-nav-collapse')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final midClosePillWidth = tester
        .getSize(find.byType(ClipRRect).first)
        .width;
    final aliceRectMidClose = tester.getRect(
      find.byKey(const ValueKey('helavio-nav-2')),
    );
    expect(midClosePillWidth, lessThan(openPillWidth));
    expect(midClosePillWidth, greaterThan(closedPillWidth));
    expect(aliceRectMidClose.top, aliceRectClosed.top);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('helavio-nav-expand')), findsOneWidget);
    expect(find.byKey(const ValueKey('helavio-nav-collapse')), findsNothing);
    expect(
      tester.getRect(find.byKey(const ValueKey('helavio-nav-2'))).top,
      aliceRectClosed.top,
    );
    expect(tester.takeException(), isNull);
  });
}
