import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulosehat/widgets/kulosehat_ui.dart';

void main() {
  test('Panel has the same cropped corner geometry as BMI', () {
    for (final width in [320.0, 393.0, 430.0]) {
      final scale = width / 393;
      final path = const KuloBottomPanelClipper().getClip(Size(width, 700));
      expect(path.contains(Offset(1, 700 - 60 * scale)), isTrue);
      expect(path.contains(Offset(1, 700 - 20 * scale)), isFalse);
      expect(path.contains(Offset(width - 1, 700 - 20 * scale)), isFalse);
      expect(path.contains(Offset(width / 2, 699)), isTrue);
      expect(path.contains(Offset(1, 1)), isTrue);
    }
  });

  testWidgets('Panel meets navigation without an extra gap', (tester) async {
    tester.view.physicalSize = const Size(393, 256);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: const ValueKey('curve-preview'),
          child: Scaffold(
            body: const KuloBottomPanel(
              child: SizedBox.expand(child: ColoredBox(color: Colors.white)),
            ),
            bottomNavigationBar: KuloBottomNavigation(
              currentIndex: 0,
              onTap: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byType(KuloBottomPanel)).dy,
      tester.getTopLeft(find.byType(KuloBottomNavigation)).dy,
    );
    await expectLater(
      find.byKey(const ValueKey('curve-preview')),
      matchesGoldenFile('goldens/bottom_panel.png'),
    );
  });
}
