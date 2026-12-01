import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kulosehat/providers/auth_provider.dart';
import 'package:kulosehat/screens/account_screen.dart';
import 'package:kulosehat/services/api_service.dart';
import 'package:kulosehat/widgets/helavio_ui.dart';

class _ProfileApi extends ApiService {
  @override
  Future<Map<String, dynamic>> getProfile() async =>
      throw StateError('Offline fixture');
  @override
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async =>
      {
        'success': true,
        'user': {...data, 'role': 'user'},
      };
}

void main() {
  setUpAll(() async {
    for (final font in [
      ('Inter', 'Inter-Variable.ttf'),
      ('42dot Sans', '42dotSans.ttf'),
    ]) {
      await (FontLoader(
        font.$1,
      )..addFont(rootBundle.load('assets/fonts/${font.$2}'))).load();
    }
  });

  Future<AuthProvider> open(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    VoidCallback? notification,
    Map<String, dynamic>? user,
  }) async {
    SharedPreferences.setMockInitialValues({
      'token': 'test-session',
      'user': jsonEncode(
        user ??
            {
              'name': 'Rakha',
              'email': 'rakha@example.com',
              'role': 'user',
              'phone': '085922069016',
              'age': 20,
            },
      ),
    });
    final auth = AuthProvider(api: _ProfileApi());
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('account-preview'),
        child: ChangeNotifierProvider.value(
          value: auth,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'Inter'),
            home: Scaffold(
              backgroundColor: Colors.white,
              extendBody: true,
              body: Padding(
                padding: EdgeInsets.only(bottom: 63 * size.width / 393),
                child: AccountScreen(onNotifications: notification ?? () {}),
              ),
              bottomNavigationBar: HelavioHomeNavigation(
                currentIndex: 4,
                onTap: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return auth;
  }

  testWidgets('account matches Figma layout with real session data', (
    tester,
  ) async {
    debugDisableShadows = false;
    try {
      await open(tester);
      expect(find.text('Rakha'), findsOneWidget);
      expect(find.text('rakha@example.com'), findsOneWidget);
      final emailRow = find
          .ancestor(
            of: find.byKey(const ValueKey('account-email')),
            matching: find.byType(Row),
          )
          .first;
      expect(tester.getCenter(emailRow).dx, closeTo(197, 1));
      expect(find.text('Prabowo subianto'), findsNothing);
      expect(find.text('Langganan'), findsOneWidget);
      expect(find.text('Masukan'), findsOneWidget);
      await expectLater(
        find.byKey(const ValueKey('account-preview')),
        matchesGoldenFile('goldens/helavio_account.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  });

  testWidgets('status bar and header share a seamless Figma gradient', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 28);
    tester.view.viewPadding = const FakeViewPadding(top: 28);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await open(tester);
    final header = find.byKey(const ValueKey('account-header-gradient'));
    expect(tester.getRect(header).top, -126);
    expect(tester.getRect(header).bottom, 182 + 28);
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('account-preview')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      for (final x in [8, 196, 380]) {
        for (var channel = 0; channel < 3; channel++) {
          final above = bytes.getUint8((27 * image.width + x) * 4 + channel);
          final below = bytes.getUint8((28 * image.width + x) * 4 + channel);
          expect(
            (above - below).abs(),
            lessThanOrEqualTo(2),
            reason:
                'Color should continue smoothly across the status-bar boundary',
          );
        }
      }
      image.dispose();
    });
    await expectLater(
      find.byKey(const ValueKey('account-preview')),
      matchesGoldenFile('goldens/helavio_account_status_bar.png'),
    );
  });

  testWidgets('notifications, account details and feedback work', (
    tester,
  ) async {
    var opened = false;
    await open(tester, notification: () => opened = true);
    await tester.tap(find.byKey(const ValueKey('account-Notifikasi')));
    expect(opened, isTrue);
    await tester.tap(find.byKey(const ValueKey('account-Informasi akun')));
    await tester.pumpAndSettle();
    expect(find.text('Informasi Akun'), findsOneWidget);
    expect(find.text('085922069016'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-Masukan')));
    await tester.pumpAndSettle();
    expect(find.text('Costumer Service'), findsOneWidget);
  });

  testWidgets(
    'holding a menu row highlights it until release without opening it',
    (tester) async {
      var opens = 0;
      await open(tester, notification: () => opens++);
      final row = find.byKey(const ValueKey('account-Notifikasi'));
      final highlight = find.byKey(const ValueKey('pressed-Notifikasi'));
      final gesture = await tester.startGesture(tester.getCenter(row));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 120));
      expect(opens, 0);
      final container = tester.widget<AnimatedContainer>(highlight);
      expect(
        (container.decoration as BoxDecoration).color,
        const Color(0x200F6055),
      );
      expect(tester.getSize(highlight).width, 393);
      await expectLater(
        find.byKey(const ValueKey('account-preview')),
        matchesGoldenFile('goldens/helavio_account_held.png'),
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(opens, 0);
      final normal = tester.widget<AnimatedContainer>(highlight);
      expect((normal.decoration as BoxDecoration).color, Colors.transparent);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(opens, 1);
    },
  );

  testWidgets('scroll cancels menu highlight and does not open it', (
    tester,
  ) async {
    var opens = 0;
    await open(tester, size: const Size(320, 640), notification: () => opens++);
    final row = find.byKey(const ValueKey('account-Notifikasi'));
    final gesture = await tester.startGesture(tester.getCenter(row));
    await tester.pump(const Duration(milliseconds: 150));
    await gesture.moveBy(const Offset(0, -90));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(opens, 0);
    final container = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('pressed-Notifikasi')),
    );
    expect((container.decoration as BoxDecoration).color, Colors.transparent);
  });

  testWidgets('editing saves real profile and returns to new account screen', (
    tester,
  ) async {
    final auth = await open(tester);
    await tester.tap(find.byKey(const ValueKey('account-Edit profil')));
    await tester.pumpAndSettle();
    expect(find.text('Edit Profil'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Rakha Baru');
    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();
    expect(auth.user?['name'], 'Rakha Baru');
    expect(find.text('Rakha Baru'), findsOneWidget);
    expect(find.text('Edit Profil'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('user'), contains('Rakha Baru'));
  });

  testWidgets(
    'switching account requires confirmation; cancel preserves session',
    (tester) async {
      final auth = await open(tester);
      await tester.tap(find.byKey(const ValueKey('account-Tambah akun')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Masuk dengan akun lain'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk dengan akun lain?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(auth.token, 'test-session');
      expect(find.text('Rakha'), findsOneWidget);
    },
  );

  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('account fits $size and feedback is reachable by scroll', (
      tester,
    ) async {
      await open(
        tester,
        size: size,
        user: {
          'name': 'Pengguna dengan nama sangat panjang sekali',
          'email': 'alamat.email.yang.sangat.panjang@example.com',
        },
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('account-Masukan')),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const ValueKey('account-Masukan')));
      await tester.pumpAndSettle();
      expect(find.text('Costumer Service'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
