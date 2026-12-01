import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulosehat/widgets/kulosehat_ui.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'));
    await loader.load();
  });

  for (final width in [320.0, 393.0, 430.0]) {
    testWidgets('All tabs use BMI dimensions at width $width', (tester) async {
      tester.view.physicalSize = Size(width, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (var selected = 0; selected < 4; selected++) {
        int? tapped;
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              bottomNavigationBar: KuloBottomNavigation(
                currentIndex: selected,
                onTap: (value) => tapped = value,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final nav = find.byType(KuloBottomNavigation);
        expect(tester.getSize(nav).height, closeTo(56 * width / 393, .01));
        final active = tester.getRect(
          find.byKey(const ValueKey('bottom-nav-active')),
        );
        expect(active.width, closeTo(88 * width / 393, .01));
        expect(active.height, closeTo(34 * width / 393, .01));
        Rect? previous;
        for (var tab = 0; tab < 4; tab++) {
          final item = find.byKey(ValueKey('bottom-nav-$tab'));
          final rect = tester.getRect(item);
          if (previous != null) {
            expect(rect.left, greaterThanOrEqualTo(previous.right));
          }
          expect(rect.right, lessThanOrEqualTo(width));
          previous = rect;
          await tester.tap(item);
          expect(tapped, tab);
        }
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('Pill slides, press scales, and rapid taps settle on final tab', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, update) => Scaffold(
            bottomNavigationBar: KuloBottomNavigation(
              currentIndex: selected,
              onTap: (value) => update(() => selected = value),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bmi = find.byKey(const ValueKey('bottom-nav-2'));
    final press = await tester.startGesture(tester.getCenter(bmi));
    await tester.pump(const Duration(milliseconds: 150));
    final scale = tester.widget<AnimatedScale>(
      find.ancestor(of: bmi, matching: find.byType(AnimatedScale)),
    );
    expect(scale.scale, .9);
    await press.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final pill = find.byKey(const ValueKey('bottom-nav-active'));
    expect(tester.getTopLeft(pill).dx, inExclusiveRange(59, 187));
    await tester.tap(find.byKey(const ValueKey('bottom-nav-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('bottom-nav-3')));
    await tester.pumpAndSettle();
    expect(selected, 3);
    expect(tester.getTopLeft(pill).dx, 250);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Reduced motion disables navigation animation', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            bottomNavigationBar: KuloBottomNavigation(
              currentIndex: 1,
              onTap: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final item in tester.widgetList<AnimatedPositioned>(
      find.byType(AnimatedPositioned),
    )) {
      expect(item.duration, Duration.zero);
    }
    for (final item in tester.widgetList<AnimatedScale>(
      find.byType(AnimatedScale),
    )) {
      expect(item.duration, Duration.zero);
    }
  });

  testWidgets('Four tab appearances match shared design', (tester) async {
    tester.view.physicalSize = const Size(393, 224);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Material(
          child: RepaintBoundary(
            key: const ValueKey('navigation-preview'),
            child: Column(
              children: [
                for (var index = 0; index < 4; index++)
                  KuloBottomNavigation(currentIndex: index, onTap: (_) {}),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('navigation-preview')),
      matchesGoldenFile('goldens/bottom_navigation.png'),
    );
  });
}
