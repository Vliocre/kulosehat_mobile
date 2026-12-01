import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kulosehat/providers/auth_provider.dart';
import 'package:kulosehat/screens/login_screen.dart';
import 'package:kulosehat/widgets/helavio_feature_icon.dart';

class TestAuth extends AuthProvider {
  int calls = 0;
  Completer<bool>? pending;
  @override
  Future<bool> loginWithEmail(String email, String password) async {
    calls++;
    isLoading = true;
    notifyListeners();
    await pending?.future;
    isLoading = false;
    errorMessage = 'Email atau password salah';
    notifyListeners();
    return false;
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    for (final font in [
      ('Inter', 'Inter-Variable.ttf'),
      ('Tilt Warp', 'TiltWarp.ttf'),
    ]) {
      await (FontLoader(
        font.$1,
      )..addFont(rootBundle.load('assets/fonts/${font.$2}'))).load();
    }
  });
  Future<TestAuth> open(
    WidgetTester tester, {
    bool reduced = true,
    Size size = const Size(393, 852),
    double keyboard = 0,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final auth = TestAuth();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            fontFamily: 'Inter',
            colorSchemeSeed: const Color(0xFF0F796B),
          ),
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              disableAnimations: reduced,
              viewInsets: EdgeInsets.only(bottom: keyboard),
            ),
            child: const RepaintBoundary(
              key: ValueKey('login-preview'),
              child: LoginScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/icon/helavio_welcome_flat.png'),
        tester.element(find.byType(LoginScreen)),
      );
    });
    await tester.pump();
    addTearDown(auth.dispose);
    return auth;
  }

  for (final size in [
    const Size(320, 640),
    const Size(360, 740),
    const Size(430, 800),
  ]) {
    testWidgets('green background reaches both edges at $size without scroll', (
      tester,
    ) async {
      await open(tester, size: size);
      expect(find.byType(Scrollable), findsNothing);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('login-preview')),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        for (final x in [0, image.width - 1]) {
          final index = (100 * image.width + x) * 4;
          expect(
            [
              bytes.getUint8(index),
              bytes.getUint8(index + 1),
              bytes.getUint8(index + 2),
            ],
            [25, 181, 161],
          );
        }
        image.dispose();
      });
      final login = find.byKey(const ValueKey('welcome-login'));
      final before = tester.getRect(login);
      await tester.drag(
        find.byKey(const ValueKey('login-fixed-canvas')),
        const Offset(0, -150),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(login), before);
      expect(before.bottom, lessThanOrEqualTo(size.height));
    });
  }
  testWidgets('welcome illustration and four icons match reference layout', (
    tester,
  ) async {
    await open(tester);
    expect(find.byKey(const ValueKey('welcome-character')), findsOneWidget);
    expect(find.byType(HelavioFeatureIcon), findsNWidgets(4));
    await expectLater(
      find.byKey(const ValueKey('login-preview')),
      matchesGoldenFile('goldens/login_welcome.png'),
    );
    await tester.tap(find.byKey(const ValueKey('welcome-login')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
    await expectLater(
      find.byKey(const ValueKey('login-preview')),
      matchesGoldenFile('goldens/login_sheet.png'),
    );
    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsNothing);
  });
  testWidgets(
    'login validates and failed request stops loading, allows retry',
    (tester) async {
      final auth = await open(tester);
      await tester.tap(find.byKey(const ValueKey('welcome-login')));
      await tester.pump();
      await tester.tap(find.text('Masuk'));
      await tester.pump();
      expect(auth.calls, 0);
      expect(find.text('Email wajib diisi.'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'test@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'password');
      auth.pending = Completer<bool>();
      await tester.tap(find.text('Masuk'));
      await tester.pump();
      expect(find.byKey(const ValueKey('auth-loading')), findsOneWidget);
      auth.pending!.complete(false);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('auth-loading')), findsNothing);
      expect(find.text('Email atau password salah'), findsOneWidget);
      expect(auth.calls, 1);
    },
  );
  testWidgets('register remains reachable and validates confirmation', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('welcome-login')));
    await tester.pump();
    await tester.tap(find.text('Daftar'));
    await tester.pump();
    expect(find.byType(TextFormField), findsNWidgets(4));
    for (var i = 0; i < 4; i++) {
      await tester.enterText(
        find.byType(TextFormField).at(i),
        ['Rakha', 'test@example.com', 'password', 'different'][i],
      );
    }
    await tester.tap(find.text('Buat akun'));
    await tester.pump();
    expect(find.text('Konfirmasi kata sandi tidak sama.'), findsOneWidget);
  });
  testWidgets('welcome cannot scroll and both form titles remain centered', (
    tester,
  ) async {
    await open(tester, size: const Size(360, 780));
    expect(find.byType(Scrollable), findsNothing);
    final login = find.byKey(const ValueKey('welcome-login'));
    final before = tester.getCenter(login);
    await tester.drag(
      find.byKey(const ValueKey('login-fixed-canvas')),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(tester.getCenter(login), before);
    await tester.tap(login);
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('Login').last).dx, closeTo(180, 1));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('Daftar')).dx, closeTo(180, 1));
  });
  testWidgets('hero moves, freezes with sheet and respects reduced motion', (
    tester,
  ) async {
    await open(tester, reduced: false);
    Matrix4 transform() => tester
        .widget<Transform>(find.byKey(const ValueKey('hero-motion')))
        .transform;
    final initial = transform().clone();
    await tester.pump(const Duration(milliseconds: 700));
    expect(transform(), isNot(initial));
    await tester.tap(find.byKey(const ValueKey('welcome-login')));
    await tester.pump();
    final stopped = transform().clone();
    await tester.pump(const Duration(seconds: 1));
    expect(transform(), stopped);
    await tester.pumpWidget(const SizedBox());
    await open(tester);
    final reduced = transform().clone();
    await tester.pump(const Duration(seconds: 1));
    expect(transform(), reduced);
  });
  testWidgets(
    'small screen and keyboard keep form scrollable without overflow',
    (tester) async {
      await open(tester, size: const Size(320, 640), keyboard: 280);
      await tester.ensureVisible(find.byKey(const ValueKey('welcome-login')));
      await tester.tap(find.byKey(const ValueKey('welcome-login')));
      await tester.pump();
      await tester.ensureVisible(find.text('Masuk'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Masuk'));
      await tester.pump();
      expect(find.text('Email wajib diisi.'), findsOneWidget);
    },
  );
}
