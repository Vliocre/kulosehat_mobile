import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulosehat/screens/category_screen.dart';
import 'package:kulosehat/screens/home_screen.dart';
import 'package:kulosehat/widgets/helavio_customer_service.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Inter',
    )..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();
  });

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    Future<bool> Function(Uri)? dialer,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('customer-service-preview'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            backgroundColor: const Color(0xFFE7F4F1),
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () =>
                      showHelavioCustomerService(context, openDialer: dialer),
                  child: const Text('Bantuan'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Bantuan'));
    await tester.pumpAndSettle();
  }

  testWidgets('Figma sheet opens the admin number and dismisses by back', (
    tester,
  ) async {
    Uri? launched;
    await open(
      tester,
      dialer: (uri) async {
        launched = uri;
        return true;
      },
    );
    final sheet = find.byKey(const ValueKey('customer-service-sheet'));
    expect(tester.getTopLeft(sheet).dy, 675);
    expect(tester.getSize(sheet), const Size(393, 177));
    await expectLater(
      find.byKey(const ValueKey('customer-service-preview')),
      matchesGoldenFile('goldens/customer_service.png'),
    );
    await tester.tap(find.byKey(const ValueKey('customer-service-contact')));
    await tester.pumpAndSettle();
    expect(launched.toString(), 'tel:+6285922069016');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Costumer Service'), findsNothing);
  });

  testWidgets('missing dialer offers copying the real contact number', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await open(tester, dialer: (_) async => false);
    await tester.tap(find.byKey(const ValueKey('customer-service-contact')));
    await tester.pumpAndSettle();
    expect(find.text('Salin nomor'), findsOneWidget);
    await tester.tap(find.text('Salin nomor'));
    await tester.pumpAndSettle();
    expect(copied, '+6285922069016');
    expect(find.text('Nomor admin disalin'), findsOneWidget);
  });

  testWidgets('home headset opens customer service, guide still opens guide', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeScreen(
            loadArticles: () async => [],
            loadUser: () async => {'name': 'Vlio'},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('helavio-Bantuan')));
    await tester.pumpAndSettle();
    expect(find.text('Costumer Service'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('helavio-Panduan')));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryScreen), findsOneWidget);
    expect(find.text('Topik Penyakit'), findsOneWidget);
  });

  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('contact remains reachable at $size', (tester) async {
      var opened = false;
      await open(
        tester,
        size: size,
        dialer: (_) async {
          opened = true;
          return true;
        },
      );
      await tester.tap(find.byKey(const ValueKey('customer-service-contact')));
      await tester.pumpAndSettle();
      expect(opened, isTrue);
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byKey(const ValueKey('customer-service-sheet')),
        const Offset(0, 300),
      );
      await tester.pumpAndSettle();
      expect(find.text('Costumer Service'), findsNothing);
    });
  }
}
