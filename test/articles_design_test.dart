import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kulosehat/screens/explore_screen.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() async {
    await (FontLoader(
      'Inter',
    )..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  final rows = List.generate(
    9,
    (i) => <String, dynamic>{
      'id': i + 1,
      'title': [
        'Zat Gizi untuk Kesehatan Keluarga',
        'Aktivitas Sehat untuk Bayi',
        'Cara Menjaga Kesehatan Lansia',
      ][i % 3],
      'content': 'Isi artikel dari database',
      'author': 'Tim Helavio',
      'category': {'name': i % 2 == 0 ? 'Dewasa' : 'Bayi'},
      'created_at': '2026-10-${(9 - i).toString().padLeft(2, '0')}T12:00:00Z',
    },
  );
  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    Future<List<dynamic>> Function()? loader,
    String query = '',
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
          key: const ValueKey('articles-preview'),
          child: ExploreScreen(
            initialQuery: query,
            loadArticles: loader ?? () async => rows,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('new article layout uses large card and two carousels', (
    tester,
  ) async {
    debugDisableShadows = false;
    await open(tester);
    expect(find.text('Artikel Terbaru'), findsOneWidget);
    expect(find.byKey(const ValueKey('article-open-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('article-open-6')), findsOneWidget);
    await expectLater(
      find.byKey(const ValueKey('articles-preview')),
      matchesGoldenFile('goldens/articles_new.png'),
    );
    debugDisableShadows = true;
    expect(tester.takeException(), isNull);
  });
  testWidgets('category, search, clear and sort operate on actual data', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('article-category-Bayi')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('article-open-1')), findsNothing);
    expect(find.byKey(const ValueKey('article-open-2')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('article-search')), 'xyz');
    await tester.pumpAndSettle();
    expect(find.text('Artikel tidak ditemukan.'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Urutkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terlama'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('article-save-8')), findsOneWidget);
  });
  testWidgets('bookmark persists and saved filter can remove it', (
    tester,
  ) async {
    await open(tester);
    final saveRect = tester.getRect(
      find.byKey(const ValueKey('article-save-1')),
    );
    final moreRect = tester.getRect(
      find.byKey(const ValueKey('article-more-1')),
    );
    expect(saveRect.width, greaterThanOrEqualTo(48));
    expect(saveRect.height, greaterThanOrEqualTo(48));
    expect(moreRect.width, greaterThanOrEqualTo(48));
    expect(saveRect.overlaps(moreRect), isFalse);
    await tester.tap(find.byKey(const ValueKey('article-save-1')));
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getStringList(
        'helavio.article.saved.guest',
      ),
      ['1'],
    );
    await tester.tap(find.byTooltip('Pengaturan artikel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Artikel tersimpan'));
    await tester.pumpAndSettle();
    expect(find.text('Artikel Tersimpan'), findsOneWidget);
    expect(find.byKey(const ValueKey('article-open-2')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('article-save-1')));
    await tester.pumpAndSettle();
    expect(
      find.text('Belum ada artikel tersimpan yang cocok.'),
      findsOneWidget,
    );
  });
  testWidgets('failure offers retry and successful retry loads SQL rows', (
    tester,
  ) async {
    var attempts = 0;
    await open(
      tester,
      loader: () async {
        if (attempts++ == 0) throw Exception('offline');
        return rows;
      },
    );
    expect(find.text('Coba lagi'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('article-open-1')), findsOneWidget);
  });
  testWidgets('small screen preserves initial query and opens detail', (
    tester,
  ) async {
    await open(tester, size: const Size(320, 640), query: 'Gizi');
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('article-open-1')));
    await tester.pumpAndSettle();
    expect(find.text('Detail Artikel'), findsOneWidget);
    expect(find.text('Isi artikel dari database'), findsOneWidget);
    // Existing detail screen uses a remote demo avatar; widget tests block HTTP.
    // Keep that out-of-scope screen unchanged, but assert this exact known error.
    final detailError = tester.takeException();
    if (detailError != null) {
      expect(detailError, isA<NetworkImageLoadException>());
      expect(
        detailError.toString(),
        contains('images.unsplash.com/photo-1500648767791-00dcc994a43e'),
      );
    }
  });
}
