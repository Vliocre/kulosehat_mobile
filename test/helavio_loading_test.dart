import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulosehat/screens/home_screen.dart';
import 'package:kulosehat/widgets/helavio_home_skeleton.dart';
import 'package:kulosehat/widgets/helavio_ui.dart';

void main() {
  setUpAll(() async {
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
    Future<List<dynamic>> Function() articles, {
    bool reduced = false,
    Size size = const Size(393, 852),
    Future<Map<String, dynamic>?> Function()? user,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: MediaQueryData(size: size, disableAnimations: reduced),
          child: RepaintBoundary(
            key: const ValueKey('loading-preview'),
            child: Scaffold(
              extendBody: true,
              body: Padding(
                padding: EdgeInsets.only(bottom: 63 * size.width / 393),
                child: HomeScreen(
                  greeting: 'Selamat pagi,',
                  loadArticles: articles,
                  loadUser: user ?? () async => {'name': 'Vlio'},
                ),
              ),
              bottomNavigationBar: HelavioHomeNavigation(onTap: (_) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets(
    'skeleton sweeps, then reveals real data without lingering ticker',
    (tester) async {
      final request = Completer<List<dynamic>>();
      await open(tester, () => request.future);
      expect(find.byKey(const ValueKey('article-skeleton')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 650));
      await expectLater(
        find.byKey(const ValueKey('loading-preview')),
        matchesGoldenFile('goldens/helavio_loading.png'),
      );
      await tester.pump(homeShimmerDuration);
      expect(tester.takeException(), isNull);
      request.complete([
        {'id': 1, 'title': 'Artikel dari database'},
      ]);
      await tester.pumpAndSettle();
      expect(find.byType(HelavioHomeSkeleton), findsNothing);
      expect(find.text('Artikel dari database'), findsOneWidget);
    },
  );

  testWidgets('timeout exits skeleton; refresh can recover', (tester) async {
    var requests = 0;
    await open(tester, () {
      requests++;
      return requests == 1
          ? Completer<List<dynamic>>().future
          : Future.value([
              {'id': 1, 'title': 'Pulih'},
            ]);
    });
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.byType(HelavioHomeSkeleton), findsNothing);
    expect(find.textContaining('Artikel gagal dimuat.'), findsOneWidget);
    final refresh = tester.widget<RefreshIndicator>(
      find.byType(RefreshIndicator),
    );
    await refresh.onRefresh();
    await tester.pumpAndSettle();
    expect(find.text('Pulih'), findsOneWidget);
  });

  testWidgets('failed refresh preserves articles', (tester) async {
    var requests = 0;
    await open(tester, () async {
      if (++requests > 1) throw Exception('offline');
      return [
        {'id': 1, 'title': 'Artikel tersimpan'},
      ];
    });
    await tester.pumpAndSettle();
    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();
    expect(find.text('Artikel tersimpan'), findsOneWidget);
    expect(find.byType(HelavioHomeSkeleton), findsNothing);
    expect(find.textContaining('Artikel sebelumnya tetap'), findsOneWidget);
  });

  testWidgets('reduced motion is static and account cannot block articles', (
    tester,
  ) async {
    await open(
      tester,
      () async => [],
      reduced: true,
      user: () => Completer<Map<String, dynamic>?>().future,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('article-skeleton')), findsNothing);
    expect(find.byKey(const ValueKey('balance-skeleton')), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.byType(HelavioHomeSkeleton), findsNothing);
  });

  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('loading fits $size and disposes safely mid-request', (
      tester,
    ) async {
      final request = Completer<List<dynamic>>();
      await open(tester, () => request.future, size: size);
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      request.complete([]);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
