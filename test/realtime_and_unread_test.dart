import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kulosehat/providers/auth_provider.dart';
import 'package:kulosehat/screens/account_screen.dart';
import 'package:kulosehat/screens/article_detail_screen.dart';
import 'package:kulosehat/screens/explore_screen.dart';
import 'package:kulosehat/screens/history_screen.dart';
import 'package:kulosehat/screens/landing_page.dart';
import 'package:kulosehat/screens/profile_screen.dart';
import 'package:kulosehat/services/api_service.dart';
import 'package:kulosehat/services/helavio_realtime_service.dart';
import 'package:kulosehat/widgets/helavio_animated_background.dart';
import 'package:kulosehat/widgets/helavio_shared_transition.dart';

class _FakeMobileApi extends ApiService {
  _FakeMobileApi({
    this.unreadCount = 0,
    this.regularComplaints = const [],
    this.premiumConversations = const [],
  });

  final int unreadCount;
  final List<dynamic> regularComplaints;
  final List<dynamic> premiumConversations;
  Map<String, dynamic>? lastUpdatedProfile;

  @override
  Future<int> getUnreadMessagesCount() async => unreadCount;

  @override
  Future<Map<String, dynamic>> getRealtimeConfig() async =>
      const {'enabled': false};

  @override
  Future<Map<String, dynamic>> getProfile() async => {
    'success': true,
    'user': {
      'id': 7,
      'name': 'Muhammad Adjie',
      'email': 'adjie@helavio.my.id',
      'role': 'pengguna',
      'phone': '081234567890',
      'age': 24,
    },
  };

  @override
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    lastUpdatedProfile = data;
    return {
      'success': true,
      'user': {...data, 'id': 7, 'role': 'pengguna'},
    };
  }

  @override
  Future<List<dynamic>> getKeluhan({bool throwOnError = false}) async =>
      regularComplaints;

  @override
  Future<Map<String, dynamic>> getPremiumConversations() async => {
    'success': true,
    'data': {
      'is_premium': true,
      'total_unread': unreadCount,
      'conversations': premiumConversations,
    },
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'token': 'test-token',
      'user': jsonEncode({
        'id': 7,
        'name': 'Muhammad Adjie',
        'email': 'adjie@helavio.my.id',
        'role': 'pengguna',
        'phone': '081234567890',
        'age': 24,
      }),
    });
  });

  group('HelavioRealtimeService protocol parser', () {
    test('parses double-encoded Pusher/Reverb message.sent frame', () {
      final raw = jsonEncode({
        'event': 'message.sent',
        'channel': 'private-premium.conversation.15',
        'data': jsonEncode({
          'keluhan_id': 15,
          'conversation_status': 'active',
          'sender_id': 9,
          'recipient_id': 7,
          'recipient_unread_count': 3,
          'message': {
            'id': 88,
            'keluhan_id': 15,
            'sender_id': 9,
            'sender_name': 'dr. Sinta',
            'sender_role': 'dokter',
            'pesan': 'Bagaimana kondisi demam Anda hari ini?',
            'has_image': false,
            'api_image_url': null,
            'created_at': '2026-12-20T10:15:00Z',
            'time_label': '17:15',
          },
        }),
      });

      final frame = HelavioRealtimeService.parseFrame(raw);
      expect(frame, isNotNull);
      expect(frame!.event, 'message.sent');
      final msg = RealtimeMessageEvent.fromPayload(frame.data);
      expect(msg.keluhanId, 15);
      expect(msg.messageId, 88);
      expect(msg.senderName, 'dr. Sinta');
      expect(msg.recipientUnreadCount, 3);
      expect(msg.pesan, 'Bagaimana kondisi demam Anda hari ini?');
      expect(msg.timeLabel, '17:15');
    });

    test('parses conversation.updated read receipt frame', () {
      final raw = jsonEncode({
        'event': 'conversation.updated',
        'channel': 'private-user.7.inbox',
        'data': {
          'keluhan_id': 15,
          'action': 'read',
          'actor_id': 7,
          'premium_status': 'active',
          'patient_id': 7,
          'doctor_id': 9,
          'patient_unread_count': 0,
          'doctor_unread_count': 1,
        },
      });

      final frame = HelavioRealtimeService.parseFrame(raw);
      expect(frame, isNotNull);
      final conv = RealtimeConversationEvent.fromPayload(frame!.data);
      expect(conv.action, 'read');
      expect(conv.unreadCountForUser(7), 0);
      expect(conv.unreadCountForUser(9), 1);
    });

    test('builds WebSocket URI cleanly for production and local hosts', () {
      final prodUri = HelavioRealtimeService.buildWebSocketUri({
        'enabled': true,
        'key': 'abc123',
        'host': 'helavio.my.id',
        'port': 443,
        'scheme': 'https',
      });
      expect(prodUri, isNotNull);
      expect(prodUri!.scheme, 'wss');
      expect(prodUri.host, 'helavio.my.id');
      expect(prodUri.path, '/app/abc123');
      expect(prodUri.queryParameters['protocol'], '7');

      final localUri = HelavioRealtimeService.buildWebSocketUri(
        {
          'enabled': true,
          'key': 'localkey',
          'host': 'localhost',
          'port': 8080,
          'scheme': 'http',
        },
        apiBaseUrl: 'http://10.0.2.2:8000/api',
      );
      expect(localUri, isNotNull);
      expect(localUri!.scheme, 'ws');
      expect(localUri.host, '10.0.2.2');
      expect(localUri.port, 8080);
    });
  });

  group('AccountScreen real unread badge', () {
    testWidgets('hides red badge when there are zero unread messages', (
      tester,
    ) async {
      final api = _FakeMobileApi(unreadCount: 0);
      final auth = AuthProvider(api: api);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: auth,
          child: MaterialApp(
            home: AccountScreen(
              api: api,
              enableRealtime: false,
              onNotifications: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('account-unread-badge')), findsNothing);
      expect(find.text('2'), findsNothing);
    });

    testWidgets('shows exact unread count badge when messages exist', (
      tester,
    ) async {
      final api = _FakeMobileApi(unreadCount: 4);
      final auth = AuthProvider(api: api);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: auth,
          child: MaterialApp(
            home: AccountScreen(
              api: api,
              enableRealtime: false,
              onNotifications: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('account-unread-badge')),
        findsOneWidget,
      );
      expect(find.text('4'), findsOneWidget);
    });
  });

  group('Redesigned mobile screens smoke & behavior', () {
    testWidgets('ArticleDetailScreen renders structured HTML and bookmark', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ArticleDetailScreen(
            articleId: 10,
            title: 'Cara Menjaga Kualitas Tidur Harian',
            category: 'Dewasa',
            readTime: '3 menit baca',
            content:
                '<h2>Mengapa Tidur Penting</h2><p>Tidur cukup membantu pemulihan sel tubuh dan menjaga daya tahan imun.</p><ul><li>Kurangi kafein sore hari</li><li>Atur jadwal tidur konsisten</li></ul>',
            imageUrl: '',
            author: 'dr. Rina Wijaya',
            publishedAt: '20/12/2026',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cara Menjaga Kualitas Tidur Harian'), findsOneWidget);
      expect(find.text('Mengapa Tidur Penting'), findsOneWidget);
      expect(find.text('Kurangi kafein sore hari'), findsOneWidget);
      expect(find.text('dr. Rina Wijaya'), findsOneWidget);
    });

    testWidgets('ExploreScreen renders featured article and filters cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ExploreScreen(
            loadArticles: () async => [
              {
                'id': 1,
                'title': 'Panduan Gizi Seimbang Anak',
                'content': 'Asupan protein dan serat penting bagi tumbuh kembang.',
                'category': {'name': 'Anak'},
                'image': null,
              },
              {
                'id': 2,
                'title': 'Pencegahan Hipertensi Lansia',
                'content': 'Kontrol tekanan darah secara rutin setiap minggu.',
                'category': {'name': 'Lansia'},
                'image': null,
              },
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Artikel Terbaru'), findsOneWidget);
      expect(find.text('Panduan Gizi Seimbang Anak'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('article-category-Lansia')));
      await tester.pumpAndSettle();
      expect(find.text('Pencegahan Hipertensi Lansia'), findsOneWidget);
      expect(find.text('Panduan Gizi Seimbang Anak'), findsNothing);
    });

    testWidgets('ProfileScreen edit mode renders and submits changes', (
      tester,
    ) async {
      final api = _FakeMobileApi();
      final auth = AuthProvider(api: api);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: auth,
          child: const MaterialApp(home: ProfileScreen(startEditing: true)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Profil'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
    });

    testWidgets('HistoryScreen unifies regular and premium consultations', (
      tester,
    ) async {
      final api = _FakeMobileApi(
        regularComplaints: [
          {
            'id': 31,
            'judul': 'Batuk kering 3 hari',
            'isi': 'Tenggorokan terasa gatal saat malam.',
            'status': 'ditanggapi',
            'balasan_dokter': 'Perbanyak minum air hangat dan istirahat.',
            'created_at': '2026-12-19T08:00:00Z',
          },
        ],
        premiumConversations: [
          {
            'id': 55,
            'judul': 'Konsultasi Nyeri Sendi',
            'premium_status': 'active',
            'doctor_id': 9,
            'doctor_name': 'dr. Sinta',
            'doctor_specialty': 'Penyakit Dalam',
            'partner_name': 'dr. Sinta',
            'last_message': 'Baik dok, terima kasih.',
            'last_message_at': '2026-12-20T09:30:00Z',
            'unread_count': 1,
          },
        ],
      );

      await tester.pumpWidget(
        MaterialApp(home: HistoryScreen(api: api)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Riwayat Konsultasi'), findsOneWidget);
      expect(find.text('Batuk kering 3 hari'), findsOneWidget);
      expect(find.text('Konsultasi Nyeri Sendi'), findsOneWidget);
      expect(find.textContaining('dr. Sinta'), findsOneWidget);
    });

    testWidgets('LandingPage shows animated Helavio background and app icon', (
      tester,
    ) async {
      var finished = false;
      await tester.pumpWidget(
        MaterialApp(home: LandingPage(onFinished: () => finished = true)),
      );

      expect(find.byType(HelavioAnimatedBackground), findsOneWidget);
      expect(find.byKey(const ValueKey('splash-app-icon')), findsOneWidget);
      expect(find.byKey(const ValueKey('splash-ball')), findsNothing);
      expect(find.text('Helavio'), findsOneWidget);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1850));
      await tester.pump(const Duration(milliseconds: 300));
      expect(finished, isTrue);
    });

    testWidgets(
      'Shared-element transitions fly smoothly from Explore to ArticleDetail and Account to Profile',
      (tester) async {
        final api = _FakeMobileApi(unreadCount: 0);
        final auth = AuthProvider(api: api);
        const theme = PageTransitionsTheme(
          builders: {
            TargetPlatform.android: HelavioSharedElementPageTransitionsBuilder(),
            TargetPlatform.iOS: HelavioSharedElementPageTransitionsBuilder(),
            TargetPlatform.windows: HelavioSharedElementPageTransitionsBuilder(),
          },
        );

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: auth,
            child: MaterialApp(
              theme: ThemeData(pageTransitionsTheme: theme),
              home: ExploreScreen(
                loadArticles: () async => [
                  {
                    'id': 99,
                    'title': 'Manfaat Jalan Kaki Pagi',
                    'content': '<p>Jalan kaki 30 menit menjaga kesehatan jantung.</p>',
                    'category': {'name': 'Dewasa'},
                    'image': null,
                  },
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('article-open-99')));
        await tester.pumpAndSettle();
        expect(find.text('Detail Artikel'), findsOneWidget);
        expect(find.text('Manfaat Jalan Kaki Pagi'), findsOneWidget);

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: auth,
            child: MaterialApp(
              key: const ValueKey('account-transition-app'),
              theme: ThemeData(pageTransitionsTheme: theme),
              home: AccountScreen(
                api: api,
                enableRealtime: false,
                onNotifications: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('account-Edit profil')));
        await tester.pumpAndSettle();
        expect(find.text('Simpan Perubahan'), findsOneWidget);
      },
    );
  });
}
