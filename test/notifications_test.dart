import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kulosehat/services/notification_inbox.dart';
import 'package:kulosehat/screens/notifications_screen.dart';
import 'package:kulosehat/widgets/helavio_ui.dart';

const fixture = HelavioNotice(
  id: 'figma-fixture',
  title: 'Update Versi Terbaru V.1.0.0.1',
  description: 'Note : Fixed bugs, dan fitur tambahan lainnya',
  dateLabel: '21:00. 12 Sep 2026',
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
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
  Future<NotificationInbox> open(
    WidgetTester tester, {
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final inbox = NotificationInbox(accountKey: 'test', notices: [fixture]);
    await inbox.load();
    addTearDown(inbox.dispose);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Inter'),
        home: Scaffold(
          extendBody: true,
          body: Padding(
            padding: EdgeInsets.only(bottom: 63 * size.width / 393),
            child: NotificationsScreen(inbox: inbox, onBack: () {}),
          ),
          bottomNavigationBar: HelavioHomeNavigation(
            currentIndex: -1,
            onTap: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return inbox;
  }

  testWidgets('Notification list, filters, details and read settings', (
    tester,
  ) async {
    debugDisableShadows = false;
    try {
      final inbox = await open(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/notifications_all.png'),
      );
      await tester.tap(find.byKey(const ValueKey('notification-tab-1')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/notifications_updates.png'),
      );
      await tester.tap(find.byKey(const ValueKey('notification-settings')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/notifications_settings.png'),
      );
      await tester.tap(
        find.byKey(const ValueKey('notification-mark-all-read')),
      );
      await tester.pumpAndSettle();
      expect(inbox.unreadCount, 0);
      await tester.tap(
        find.byKey(const ValueKey('notification-figma-fixture')),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/notifications_detail.png'),
      );
      await tester.tap(find.byKey(const ValueKey('notification-detail-ok')));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('notification-tab-1')),
        const Offset(-90, 0),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('notification-tab-2')));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada notifikasi transaksi.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      debugDisableShadows = true;
    }
  });

  test('Read state survives reload and is scoped to account', () async {
    final inbox = NotificationInbox(accountKey: 'one', notices: [fixture]);
    await inbox.load();
    expect(inbox.unreadCount, 1);
    await inbox.markRead(fixture);
    final restored = NotificationInbox(accountKey: 'one', notices: [fixture]);
    final other = NotificationInbox(accountKey: 'two', notices: [fixture]);
    await restored.load();
    await other.load();
    expect(restored.unreadCount, 0);
    expect(other.unreadCount, 1);
    inbox.dispose();
    restored.dispose();
    other.dispose();
  });

  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('Notification layout fits $size', (tester) async {
      await open(tester, size: size);
      await tester.tap(
        find.byKey(const ValueKey('notification-figma-fixture')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
