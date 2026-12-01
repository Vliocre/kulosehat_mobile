import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulosehat/screens/bmi_calculator_screen.dart';
import 'package:kulosehat/widgets/helavio_ui.dart';
import 'package:kulosehat/widgets/figma_loading_indicator.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader(
      '42dot Sans',
    )..addFont(rootBundle.load('assets/fonts/42dotSans.ttf'))).load();
    final font = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'));
    await font.load();
  });

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Inter'),
        home: RepaintBoundary(
          key: const ValueKey('capture'),
          child: Scaffold(
            extendBody: true,
            body: Padding(
              padding: EdgeInsets.only(bottom: 63 * size.width / 393),
              child: const BmiCalculatorScreen(),
            ),
            bottomNavigationBar: HelavioHomeNavigation(
              currentIndex: 3,
              onTap: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> edit(WidgetTester tester, String field, String value) async {
    await tester.tap(find.byKey(ValueKey('bmi-$field')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('bmi-edit-input')), value);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
  }

  Future<void> calculate(WidgetTester tester) async {
    await tester.tap(find.text('Hitung Sekarang'));
    await tester.pump();
    expect(find.byKey(const ValueKey('bmi-loading')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bmi-loading')), findsNothing);
  }

  testWidgets('Loading covers navigation and finishes without server', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Hitung Sekarang'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/bmi_loading.png'),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bmi-score')), findsOneWidget);
  });

  testWidgets('Loading turns clockwise and honors reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: FigmaLoadingIndicator()));
    final rotation = tester.widget<RotationTransition>(
      find.byType(RotationTransition),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(rotation.turns.value, closeTo(.25, .01));
    await tester.pump(const Duration(milliseconds: 1000));
    expect(rotation.turns.value, closeTo(.25, .01));
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: FigmaLoadingIndicator(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<RotationTransition>(find.byType(RotationTransition))
          .turns
          .value,
      0,
    );
  });

  testWidgets(
    'Figma input, obese and normal states render; repeat calculation completes',
    (tester) async {
      await open(tester);
      await expectLater(
        find.byKey(const ValueKey('capture')),
        matchesGoldenFile('goldens/bmi_input.png'),
      );
      await calculate(tester);
      expect(find.text('50.0'), findsOneWidget);
      await expectLater(
        find.byKey(const ValueKey('capture')),
        matchesGoldenFile('goldens/bmi_obese.png'),
      );
      await tester.tap(find.text('Hitung ulang'));
      await tester.pumpAndSettle();
      await edit(tester, 'weight', '70');
      await edit(tester, 'height', '180');
      await calculate(tester);
      expect(find.text('21.6'), findsOneWidget);
      await expectLater(
        find.byKey(const ValueKey('capture')),
        matchesGoldenFile('goldens/bmi_normal.png'),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Units preserve BMI; invalid values rejected; gender and slider work',
    (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('bmi-female')));
      await tester.tap(find.byKey(const ValueKey('bmi-unit-LB')));
      await tester.tap(find.byKey(const ValueKey('bmi-unit-FT')));
      await tester.pumpAndSettle();
      expect(find.text('440.9'), findsOneWidget);
      expect(find.text('6.56'), findsOneWidget);
      await calculate(tester);
      expect(find.text('50.0'), findsOneWidget);
      await tester.tap(find.text('Hitung ulang'));
      await tester.pumpAndSettle();
      await edit(tester, 'height', '0');
      expect(find.text('Masukkan tinggi setara 100–250 cm.'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('bmi-height-slider')),
        const Offset(0, 60),
      );
      await tester.pumpAndSettle();
      expect(find.text('6.56'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(320, 640),
    const Size(360, 740),
    const Size(430, 932),
  ]) {
    testWidgets('No overflow at $size', (tester) async {
      await open(tester, size: size);
      await tester.ensureVisible(find.text('Hitung Sekarang'));
      await calculate(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Hitung ulang'));
      await tester.tap(find.text('Hitung ulang'));
      await tester.pumpAndSettle();
      expect(find.text('Hitung Sekarang'), findsOneWidget);
    });
    testWidgets('Height thumb stays within track at both limits on $size', (
      tester,
    ) async {
      await open(tester, size: size);
      final track = find.byKey(const ValueKey('bmi-height-track'));
      final thumb = find.byKey(const ValueKey('bmi-height-thumb'));
      final slider = find.byKey(const ValueKey('bmi-height-slider'));
      for (final height in ['100', '250']) {
        await edit(tester, 'height', height);
        final rail = tester.getRect(track);
        final handle = tester.getRect(thumb);
        expect(handle.top, greaterThanOrEqualTo(rail.top - .01));
        expect(handle.bottom, lessThanOrEqualTo(rail.bottom + .01));
        expect(
          height == '100' ? handle.bottom : handle.top,
          closeTo(height == '100' ? rail.bottom : rail.top, .01),
        );
        await tester.tapAt(handle.center);
        await tester.pumpAndSettle();
        expect(find.text(height), findsOneWidget);
      }
      final hitArea = tester.getRect(slider);
      await tester.tapAt(Offset(hitArea.center.dx, hitArea.bottom - 1));
      await tester.pumpAndSettle();
      expect(find.text('100'), findsOneWidget);
      await tester.tapAt(Offset(hitArea.center.dx, hitArea.top + 1));
      await tester.pumpAndSettle();
      expect(find.text('250'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
