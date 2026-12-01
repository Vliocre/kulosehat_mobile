import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulosehat/screens/category_screen.dart';
import 'package:kulosehat/screens/home_screen.dart';
import 'package:kulosehat/widgets/helavio_ui.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    for (final font in [
      ('Inter', 'Inter-Variable.ttf'),
      ('Tilt Warp', 'TiltWarp.ttf'),
      ('42dot Sans', '42dotSans.ttf'),
    ]) {
      await (FontLoader(
        font.$1,
      )..addFont(rootBundle.load('assets/fonts/${font.$2}'))).load();
    }
  });

  Future<void> open(
    WidgetTester tester,
    Size size, {
    bool offline = false,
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
          key: const ValueKey('helavio-preview'),
          child: Scaffold(
            extendBody: true,
            body: Padding(
              padding: EdgeInsets.only(bottom: 63 * size.width / 393),
              child: HomeScreen(
                greeting: 'Selamat malam,',
                loadUser: () async => {'name': 'Vlio', 'token_balance': 120},
                loadArticles: () async {
                  if (offline) throw Exception('offline');
                  return [
                    {
                      'title':
                          'Siswi Diduga Hilang Ingatan Usai Keracunan MBG, BGN Diminta Beri Kompensasi Penuh',
                      'published_at': '11 menit lalu',
                      'content': 'Isi artikel dari server',
                    },
                  ];
                },
              ),
            ),
            bottomNavigationBar: HelavioHomeNavigation(onTap: (_) {}),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      final context = tester.element(find.byType(HomeScreen));
      for (final name in [
        'intersect',
        'rectangle85',
        'rectangle86',
        'rectangle88',
        'rectangle89',
        'rectangle91',
        'rectangle92',
        'rectangle93',
      ]) {
        await precacheImage(AssetImage(helavioAsset(name, 'png')), context);
      }
    });
    await tester.pumpAndSettle();
  }

  testWidgets('New home matches Figma and scrolls to doctors', (tester) async {
    debugDisableShadows = false;
    try {
      await open(tester, const Size(393, 852));
      expect(find.text('Helavio'), findsOneWidget);
      await expectLater(
        find.byKey(const ValueKey('helavio-preview')),
        matchesGoldenFile('goldens/helavio_home.png'),
      );
      await tester.drag(
        find.byKey(const ValueKey('helavio-content-scroll')),
        const Offset(0, -360),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('helavio-preview')),
        matchesGoldenFile('goldens/helavio_home_scrolled.png'),
      );
      await tester.tap(find.byKey(const ValueKey('helavio-Chat dr. Ironi')));
      await tester.pumpAndSettle();
      expect(
        find.text('Fitur ini belum tersedia. Layanan backend belum terhubung.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Mengerti'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    } finally {
      debugDisableShadows = true;
    }
  });

  testWidgets('Green header extends behind status bar and content stays safe', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 28);
    tester.view.viewPadding = const FakeViewPadding(top: 28);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await open(tester, const Size(393, 852));
    final background = tester.getRect(
      find.byKey(const ValueKey('helavio-edge-header')),
    );
    expect(background.top, -131);
    expect(background.bottom, 177 + 28);
    expect(tester.getTopLeft(find.text('Helavio')).dy, 20 + 28);
    final overlay = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
    );
    expect(overlay.value.statusBarColor, Colors.transparent);
    expect(overlay.value.statusBarIconBrightness, Brightness.light);
    await expectLater(
      find.byKey(const ValueKey('helavio-preview')),
      matchesGoldenFile('goldens/helavio_home_status_bar.png'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Offline state is explicit and guide/logout cancel work', (
    tester,
  ) async {
    await open(tester, const Size(393, 852), offline: true);
    expect(find.text('Gagal memuat artikel'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('helavio-Panduan')));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('helavio-Keluar')));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari Helavio?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 640),
    const Size(430, 932),
    const Size(740, 360),
  ]) {
    testWidgets('Home has no overflow at $size', (tester) async {
      await open(tester, size);
      expect(tester.takeException(), isNull);
    });
  }
}
