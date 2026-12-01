import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulosehat/widgets/helavio_ui.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      '42dot Sans',
    )..addFont(rootBundle.load('assets/fonts/42dotSans.ttf'))).load();
  });

  for (final width in [320.0, 393.0, 430.0]) {
    testWidgets('Shared nav selects all tabs at width $width', (tester) async {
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
      final initialHeight = tester
          .getSize(find.byType(HelavioHomeNavigation))
          .height;
      for (final index in [1, 3, 4, 0, 2]) {
        await tester.tap(find.byKey(ValueKey('helavio-nav-$index')));
        await tester.pumpAndSettle();
        expect(selected, index);
        expect(
          tester.getSize(find.byType(HelavioHomeNavigation)).height,
          initialHeight,
        );
        final marker = tester.widget<AnimatedPositioned>(
          find.byType(AnimatedPositioned),
        );
        expect(marker.left, [20.0, 91.0, 169.0, 248.0, 319.0][index]);
        final selectedLabels = tester
            .widgetList<Semantics>(
              find.descendant(
                of: find.byType(HelavioHomeNavigation),
                matching: find.byType(Semantics),
              ),
            )
            .where((item) => item.properties.selected == true);
        expect(selectedLabels.length, 1);
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('All main-tab navbar appearances', (tester) async {
    tester.view.physicalSize = const Size(393, 348);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Material(
          child: RepaintBoundary(
            key: const ValueKey('nav-preview'),
            child: Column(
              children: [
                for (final index in [0, 1, 3, 4])
                  HelavioHomeNavigation(currentIndex: index, onTap: (_) {}),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('nav-preview')),
      matchesGoldenFile('goldens/helavio_navigation.png'),
    );
  });
}
