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

  testWidgets('Scroll-collapsed mini navbar expands when tapped', (
    tester,
  ) async {
    var collapsed = true;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, update) => Scaffold(
            bottomNavigationBar: HelavioHomeNavigation(
              currentIndex: 0,
              collapsed: collapsed,
              unreadCount: 3,
              onExpand: () => update(() => collapsed = false),
              onTap: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('helavio-nav-expand')), findsOneWidget);
    expect(find.byKey(const ValueKey('helavio-nav-2')), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('helavio-nav-expand')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('helavio-nav-expand')), findsNothing);
    expect(find.byKey(const ValueKey('helavio-nav-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('helavio-nav-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('helavio-nav-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('helavio-nav-4')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
