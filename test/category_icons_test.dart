import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulosehat/widgets/kulosehat_ui.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'));
    await font.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  for (final width in [320.0, 393.0]) {
    testWidgets('Category icons display and retain taps at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 420);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? tapped;
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Inter'),
          home: Scaffold(
            body: RepaintBoundary(
              key: const ValueKey('header-preview'),
              child: KuloHeader(
                name: 'Rakha',
                showCategories: true,
                onCategoryTap: (category) => tapped = category,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in ['Bayi', 'Remaja', 'Dewasa', 'Lansia']) {
        final icon = find.byKey(ValueKey('category-icon-$label'));
        expect(icon, findsOneWidget);
        expect(tester.widget<Icon>(icon).icon, isNotNull);
        await tester.tap(icon);
        await tester.pumpAndSettle();
        expect(tapped, label);
      }
      expect(tester.takeException(), isNull);
      if (width == 393) {
        await expectLater(
          find.byKey(const ValueKey('header-preview')),
          matchesGoldenFile('goldens/category_icons.png'),
        );
      }
    });
  }
}
