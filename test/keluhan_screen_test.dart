import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulosehat/screens/keluhan_screen.dart';
import 'package:kulosehat/services/api_service.dart';

class FakeKeluhanApi extends ApiService {
  bool fail = false;
  int sends = 0;
  final List<dynamic> items = [];
  @override
  Future<List<dynamic>> getKeluhan({bool throwOnError = false}) async {
    if (fail) throw Exception('offline');
    return items;
  }

  @override
  Future<Map<String, dynamic>> createKeluhan(
    String title,
    String description,
  ) async {
    sends++;
    if (fail) throw Exception('offline');
    items.add({
      'id': 1,
      'title': title,
      'description': description,
      'status': 'Menunggu',
      'created_at': '2026-10-21T10:00:00Z',
    });
    return {'success': true};
  }

  @override
  Future<Map<String, dynamic>> deleteKeluhan(dynamic id) async {
    items.removeWhere((item) => item['id'] == id);
    return {'success': true};
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Inter',
    )..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  Future<void> open(
    WidgetTester tester,
    FakeKeluhanApi api, {
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Inter'),
        home: KeluhanScreen(api: api),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> history(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu keluhan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riwayat Keluhan'));
    await tester.pumpAndSettle();
  }

  testWidgets('PNG form and honest attachment message', (tester) async {
    await open(tester, FakeKeluhanApi());
    await expectLater(
      find.byType(KeluhanScreen),
      matchesGoldenFile('goldens/keluhan_form.png'),
    );
    await tester.tap(find.text('Lampirkan File'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lampiran belum didukung'), findsOneWidget);
  });
  testWidgets('validate, submit, history, detail and confirmed deletion', (
    tester,
  ) async {
    final api = FakeKeluhanApi();
    await open(tester, api);
    await tester.tap(find.byKey(const ValueKey('keluhan-send')));
    await tester.pumpAndSettle();
    expect(api.sends, 0);
    await tester.enterText(find.byType(TextField), 'Batuk sejak dua hari');
    await tester.tap(find.byKey(const ValueKey('keluhan-send')));
    await tester.pumpAndSettle();
    expect(api.sends, 1);
    await history(tester);
    expect(find.text('Lihat detail'), findsOneWidget);
    await expectLater(
      find.byType(Scaffold).last,
      matchesGoldenFile('goldens/keluhan_history.png'),
    );
    await tester.tap(find.text('Lihat detail'));
    await tester.pumpAndSettle();
    expect(find.text('Jawaban dokter'), findsOneWidget);
    await expectLater(
      find.byType(Scaffold).last,
      matchesGoldenFile('goldens/keluhan_detail.png'),
    );
    await tester.tap(find.text('Hapus keluhan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(api.items, hasLength(1));
    await tester.tap(find.text('Hapus keluhan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada keluhan'), findsOneWidget);
  });
  testWidgets('network errors retain draft and history can retry', (
    tester,
  ) async {
    final api = FakeKeluhanApi()..fail = true;
    await open(tester, api);
    await tester.enterText(find.byType(TextField), 'Keluhan saya');
    await tester.tap(find.byKey(const ValueKey('keluhan-send')));
    await tester.pumpAndSettle();
    expect(find.text('Keluhan saya'), findsOneWidget);
    expect(find.text('Mengirim...'), findsNothing);
    await history(tester);
    expect(find.text('Belum berhasil terhubung'), findsOneWidget);
    api.fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada keluhan'), findsOneWidget);
  });
  testWidgets('small viewport has no overflow', (tester) async {
    await open(tester, FakeKeluhanApi(), size: const Size(320, 640));
    await tester.ensureVisible(find.byKey(const ValueKey('keluhan-send')));
    expect(tester.takeException(), isNull);
  });
  testWidgets('history and detail read Laravel judul, isi, and jawaban keys', (
    tester,
  ) async {
    final api = FakeKeluhanApi()
      ..items.add({
        'id': 42,
        'judul': 'Demam dan batuk berdahak',
        'isi': 'Demam sejak dua hari disertai batuk berdahak.',
        'jawaban': 'Perbanyak minum air hangat dan istirahat cukup.',
        'status': 'dijawab',
        'created_at': '2026-10-21T06:50:00Z',
      });
    await open(tester, api);
    await history(tester);
    expect(find.text('Demam dan batuk berdahak'), findsOneWidget);
    expect(
      find.text('Demam sejak dua hari disertai batuk berdahak.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Lihat detail'));
    await tester.pumpAndSettle();
    expect(
      find.text('Perbanyak minum air hangat dan istirahat cukup.'),
      findsOneWidget,
    );
  });
}
