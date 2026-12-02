import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kulosehat/providers/auth_provider.dart';
import 'package:kulosehat/screens/account_screen.dart';
import 'package:kulosehat/screens/alice_ai_screen.dart';
import 'package:kulosehat/screens/atur_fitur_screen.dart';
import 'package:kulosehat/screens/bmi_calculator_screen.dart';
import 'package:kulosehat/screens/faskes_terdekat_screen.dart';
import 'package:kulosehat/screens/home_screen.dart';
import 'package:kulosehat/screens/login_screen.dart';
import 'package:kulosehat/screens/pesan_masuk_screen.dart';
import 'package:kulosehat/screens/premium_plans_screen.dart';
import 'package:kulosehat/screens/register_screen.dart';
import 'package:kulosehat/services/api_service.dart';
import 'package:kulosehat/widgets/helavio_ui.dart';

class _FakeLiveApi extends ApiService {
  String? lastCreatedPlan;
  String? lastCheckoutMethod;
  bool statusRefreshed = false;
  int captchaCalls = 0;
  bool failFirstCaptchaConfig = false;
  String? lastSentDoctorMessage;
  String? lastSentAiPrompt;
  Completer<void>? aiReplyGate;
  final List<Map<String, dynamic>> _aiMessages = [];
  final List<Map<String, dynamic>> _doctorMessages = [
    {
      'id': 101,
      'sender_id': 7,
      'sender_name': 'dr. Sinta Wulandari, Sp.PD',
      'sender_role': 'dokter',
      'is_mine': false,
      'pesan': 'Halo, bagaimana keluhan demam Anda hari ini?',
      'image_url': null,
      'dibaca_at': '2026-12-01T09:05:00Z',
      'created_at': '2026-12-01T09:00:00Z',
    },
  ];

  @override
  Future<Map<String, dynamic>> getCaptchaConfig() async {
    captchaCalls += 1;
    if (failFirstCaptchaConfig && captchaCalls == 1) {
      return {'enabled': false};
    }
    return {
      'enabled': true,
      'site_key': '1x00000000000000000000AA',
      'widget_url': 'http://127.0.0.1:8000/captcha/turnstile',
    };
  }

  @override
  Future<Map<String, dynamic>> getProfile() async => {
    'success': true,
    'data': {
      'name': 'Rakha',
      'email': 'rakha@example.com',
      'phone': '085922069016',
      'age': 24,
      'is_premium': statusRefreshed,
      'premium_until': statusRefreshed ? '2027-03-01T12:00:00Z' : null,
    },
  };

  @override
  Future<Map<String, dynamic>> getPremiumPlans() async => {
    'success': true,
    'data': {
      'payment_available': true,
      'is_premium': statusRefreshed,
      'premium_until': statusRefreshed ? '2027-03-01T12:00:00Z' : null,
      'pending_payment': null,
      'plans': [
        {
          'key': 'monthly',
          'name': 'Premium Bulanan',
          'days': 30,
          'amount': 49000,
          'description': 'Cocok untuk konsultasi rutin selama 30 hari.',
          'recommended': false,
        },
        {
          'key': 'quarterly',
          'name': 'Premium 3 Bulan',
          'days': 90,
          'amount': 129000,
          'description': 'Pendampingan kesehatan berkelanjutan selama 90 hari.',
          'recommended': true,
        },
        {
          'key': 'yearly',
          'name': 'Premium Tahunan',
          'days': 365,
          'amount': 399000,
          'description': 'Akses penuh kebutuhan keluarga setahun.',
          'recommended': false,
        },
      ],
    },
  };

  @override
  Future<Map<String, dynamic>> createPremiumPayment(
    String plan, {
    int? doctorId,
  }) async {
    lastCreatedPlan = plan;
    return {
      'success': true,
      'data': {
        'payment': {
          'order_id': 'premium-live-001',
          'plan': plan,
          'plan_name': 'Premium 3 Bulan',
          'days': 90,
          'amount': 129000,
          'status': 'pending',
        },
      },
    };
  }

  @override
  Future<Map<String, dynamic>> createPremiumCheckout(
    String orderId, {
    String? paymentMethod,
  }) async {
    lastCheckoutMethod = paymentMethod;
    return {
      'success': true,
      'data': {
        'snap_token': 'snap-live-token',
        'redirect_url':
            'https://app.sandbox.midtrans.com/snap/v4/redirection/snap-live-token',
        'return_url':
            'http://127.0.0.1:8000/payments/midtrans/mobile-return?order_id=$orderId',
        'payment': {
          'order_id': orderId,
          'plan': 'quarterly',
          'plan_name': 'Premium 3 Bulan',
          'days': 90,
          'amount': 129000,
          'status': 'pending',
        },
      },
    };
  }

  @override
  Future<Map<String, dynamic>> refreshPremiumPaymentStatus(
    String orderId,
  ) async {
    statusRefreshed = true;
    return {
      'success': true,
      'message': 'Pembayaran berhasil dikonfirmasi. Akun Premium sudah aktif.',
      'data': {
        'is_premium': true,
        'premium_until': '2027-03-01T12:00:00Z',
        'payment': {
          'order_id': orderId,
          'plan': 'quarterly',
          'plan_name': 'Premium 3 Bulan',
          'days': 90,
          'amount': 129000,
          'status': 'paid',
        },
      },
    };
  }

  @override
  Future<Map<String, dynamic>> getDoctors() async => {
    'success': true,
    'data': {
      'is_premium': true,
      'active_conversation_id': 42,
      'active_doctor_id': 7,
      'doctors': [
        {
          'id': 7,
          'name': 'dr. Sinta Wulandari, Sp.PD',
          'specialty': 'Penyakit Dalam',
          'workplace': 'RS Medika Utama',
        },
      ],
    },
  };

  @override
  Future<Map<String, dynamic>> getPremiumConversations() async => {
    'success': true,
    'data': {
      'is_premium': true,
      'conversations': [
        {
          'id': 42,
          'judul': 'Demam 2 hari',
          'premium_status': 'active',
          'doctor_id': 7,
          'doctor_name': 'dr. Sinta Wulandari, Sp.PD',
          'doctor_specialty': 'Penyakit Dalam',
          'partner_name': 'dr. Sinta Wulandari, Sp.PD',
          'last_message': _doctorMessages.last['pesan'],
          'last_message_at': '2026-12-01T09:00:00Z',
          'last_message_is_mine': _doctorMessages.last['is_mine'],
          'last_message_read': true,
          'unread_count': 1,
          'can_send': true,
        },
      ],
    },
  };

  @override
  Future<Map<String, dynamic>> getPremiumConversationDetail(
    int conversationId,
  ) async => {
    'success': true,
    'data': {
      'conversation': {
        'id': conversationId,
        'judul': 'Demam 2 hari',
        'premium_status': 'active',
        'doctor_id': 7,
        'doctor_name': 'dr. Sinta Wulandari, Sp.PD',
        'doctor_specialty': 'Penyakit Dalam',
        'partner_name': 'dr. Sinta Wulandari, Sp.PD',
        'can_send': true,
      },
      'messages': List<Map<String, dynamic>>.from(_doctorMessages),
    },
  };

  @override
  Future<Map<String, dynamic>> sendPremiumMessage(
    int conversationId, {
    String? pesan,
    String? imagePath,
  }) async {
    lastSentDoctorMessage = pesan;
    final msg = {
      'id': 102,
      'sender_id': 1,
      'sender_name': 'Rakha',
      'sender_role': 'pengguna',
      'is_mine': true,
      'pesan': pesan ?? '',
      'image_url': null,
      'dibaca_at': null,
      'created_at': '2026-12-01T09:10:00Z',
    };
    _doctorMessages.add(msg);
    return {'success': true, 'data': msg};
  }

  @override
  Future<Map<String, dynamic>> getAiAssistant() async => {
    'success': true,
    'data': {
      'ai_available': false,
      'notice':
          'Pesan dan gambar tersimpan serta sinkron dengan website. Integrasi model AI belum dikonfigurasi di server.',
      'messages': List<Map<String, dynamic>>.from(_aiMessages),
    },
  };

  @override
  Future<Map<String, dynamic>> sendAiAssistantMessage({
    String? content,
    String? imagePath,
  }) async {
    lastSentAiPrompt = content;
    if (aiReplyGate != null) {
      await aiReplyGate!.future;
    }
    final msg = {
      'id': _aiMessages.length + 1,
      'role': 'user',
      'content': content ?? '',
      'images': <String>[],
      'created_at': '2026-12-01T09:15:00Z',
    };
    _aiMessages.add(msg);
    if (aiReplyGate != null) {
      final reply = {
        'id': _aiMessages.length + 1,
        'role': 'assistant',
        'content': 'Ini tampak seperti ruam kulit ringan, jaga tetap bersih dan kering.',
        'images': <String>[],
        'created_at': '2026-12-01T09:15:05Z',
      };
      _aiMessages.add(reply);
      return {
        'success': true,
        'data': {
          'message': msg,
          'reply': reply,
          'ai_available': true,
        },
      };
    }
    return {
      'success': true,
      'data': {
        'message': msg,
        'ai_available': false,
        'notice':
            'Pesan dan gambar tersimpan serta sinkron dengan website. Integrasi model AI belum dikonfigurasi di server.',
      },
    };
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'token': 'test-token',
      'user': jsonEncode({
        'name': 'Rakha Pratama',
        'email': 'raka.pratama@gmail.com',
        'phone': '+62 812-3456-7890',
        'age': 24,
        'role': 'pengguna',
      }),
    });
  });

  test('ApiService forwards turnstile_token and payment_method to Laravel', () async {
    Map<String, dynamic>? capturedRegisterBody;
    Map<String, dynamic>? capturedCheckoutBody;

    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/api/register')) {
        capturedRegisterBody =
            jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'token': 'mobile-sanctum-token',
              'user': {'name': 'Rakha', 'email': 'rakha@example.com'},
            },
          }),
          201,
        );
      }
      if (request.url.path.endsWith('/api/premium/payments/ord-1/checkout')) {
        capturedCheckoutBody =
            jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'snap_token': 'snap-1',
              'redirect_url': 'https://app.sandbox.midtrans.com/snap/v4/redirection/snap-1',
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'success': false}), 404);
    });

    final api = ApiService(client: mockClient);

    final reg = await api.register(
      'Rakha',
      'rakha@example.com',
      'secret1234',
      turnstileToken: 'cf-token-xyz',
    );
    expect(reg['success'], isTrue);
    expect(capturedRegisterBody?['turnstile_token'], 'cf-token-xyz');

    final checkout = await api.createPremiumCheckout(
      'ord-1',
      paymentMethod: 'bni_va',
    );
    expect(checkout['success'], isTrue);
    expect(capturedCheckoutBody?['payment_method'], 'bni_va');
  });

  testWidgets('PremiumPlansScreen connects live to Midtrans via Pilih Metode Pembayaran', (
    tester,
  ) async {
    final fakeApi = _FakeLiveApi();
    final auth = AuthProvider(api: fakeApi);
    addTearDown(auth.dispose);
    String? launchedSnapUrl;

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          home: PremiumPlansScreen(
            api: fakeApi,
            openExternalUrl: (uri) async {
              launchedSnapUrl = uri.toString();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Helavio Premium'), findsOneWidget);
    expect(find.text('Premium 3 Bulan'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('premium-continue-button')));
    await tester.pumpAndSettle();

    expect(find.text('Pilih Metode Pembayaran'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('payment-group-bank_transfer')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('payment-option-bni_va')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('payment-pay-now-button')));
    await tester.pumpAndSettle();

    expect(fakeApi.lastCreatedPlan, 'quarterly');
    expect(fakeApi.lastCheckoutMethod, 'bni_va');
    expect(
      launchedSnapUrl,
      'https://app.sandbox.midtrans.com/snap/v4/redirection/snap-live-token',
    );
    expect(find.text('Pesanan premium-live-001'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('payment-check-status-button')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('payment-check-status-button')));
    await tester.pumpAndSettle();

    expect(fakeApi.statusRefreshed, isTrue);
    expect(find.text('Selesai & Kembali'), findsOneWidget);
  });

  testWidgets('RegisterScreen shows role switcher, Turnstile card, and blocks submit without token', (
    tester,
  ) async {
    final fakeApi = _FakeLiveApi();
    final auth = AuthProvider(api: fakeApi);
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: const MaterialApp(home: RegisterScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pengguna'), findsOneWidget);
    expect(find.text('Dokter'), findsOneWidget);
    expect(find.byKey(const ValueKey('turnstile-captcha-card')), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Budi Santoso');
    await tester.enterText(fields.at(1), 'budi@example.com');
    await tester.enterText(fields.at(2), 'password123');
    await tester.enterText(fields.at(3), 'password123');

    await tester.ensureVisible(find.text('Daftar Sekarang'));
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();

    expect(
      find.text('Selesaikan verifikasi keamanan terlebih dahulu.'),
      findsOneWidget,
    );
  });

  testWidgets('Floating navbar supports collapsed mini mode and Alice AI circle', (
    tester,
  ) async {
    var expanded = false;
    var tappedTab = -1;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: HelavioHomeNavigation(
            currentIndex: 0,
            collapsed: true,
            unreadCount: 2,
            onExpand: () => expanded = true,
            onTap: (i) => tappedTab = i,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('helavio-nav-expand')));
    expect(expanded, isTrue);

    await tester.tap(find.byKey(const ValueKey('helavio-nav-2')));
    expect(tappedTab, 2);
  });

  testWidgets('New Figma screens (BMI, Faskes, Pesan->Chat, Alice AI, Profil->Info) render without overflow', (
    tester,
  ) async {
    final fakeApi = _FakeLiveApi();
    final auth = AuthProvider(api: fakeApi);
    addTearDown(auth.dispose);

    // 1. BMI Input -> Result
    await tester.pumpWidget(
      const MaterialApp(key: ValueKey('app-bmi'), home: BmiCalculatorScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kalkulator BMI'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('bmi-calculate-button')),
      150,
    );
    await tester.tap(find.byKey(const ValueKey('bmi-calculate-button')));
    await tester.pumpAndSettle();
    expect(find.text('Hasil BMI'), findsOneWidget);
    expect(find.byKey(const ValueKey('bmi-result-score')), findsOneWidget);

    // 2. Faskes Terdekat (live Overpass parser + mocked GPS) -> Detail
    final fakeOverpass = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'elements': [
            {
              'type': 'node',
              'id': 1001,
              'lat': -6.1975,
              'lon': 106.8469,
              'tags': {
                'amenity': 'hospital',
                'name': 'RSUPN Dr. Cipto Mangunkusumo',
                'addr:street': 'Jl. Diponegoro No. 71',
                'addr:city': 'Jakarta Pusat',
                'phone': '+62 21 1500135',
                'emergency': 'yes',
                'opening_hours': '24/7',
              },
            },
            {
              'type': 'node',
              'id': 1002,
              'lat': -6.2010,
              'lon': 106.8420,
              'tags': {
                'amenity': 'pharmacy',
                'name': 'Apotek Sehat Sentosa',
                'addr:street': 'Jl. Salemba Raya',
              },
            },
          ],
        }),
        200,
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('app-faskes'),
        home: FaskesTerdekatScreen(
          client: fakeOverpass,
          resolveLocation: () async => (
            lat: -6.2000,
            lng: 106.8450,
            label: 'Lokasi Anda',
            usingFallback: false,
            statusMessage: null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Fasilitas Terdekat'), findsOneWidget);
    expect(find.text('RSUPN Dr. Cipto Mangunkusumo'), findsOneWidget);
    await tester.tap(find.text('RSUPN Dr. Cipto Mangunkusumo'));
    await tester.pumpAndSettle();
    expect(find.text('Layanan Tercatat'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('+62 21 1500135'), 150);
    expect(find.text('+62 21 1500135'), findsOneWidget);

    // 3. Pesan Masuk (live Laravel sync) -> Chat Dokter + send real message
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('app-pesan'),
        home: PesanMasukScreen(api: fakeApi, enableChatPolling: false),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pesan Masuk'), findsOneWidget);
    expect(find.byKey(const ValueKey('pesan-thread-42')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pesan-thread-42')));
    await tester.pumpAndSettle();
    expect(
      find.text('Halo, bagaimana keluhan demam Anda hari ini?'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byType(TextField),
      'Sudah turun ke 37,2 C dok',
    );
    await tester.tap(find.byKey(const ValueKey('chat-dokter-send-button')));
    await tester.pumpAndSettle();
    expect(fakeApi.lastSentDoctorMessage, 'Sudah turun ke 37,2 C dok');
    expect(find.text('Sudah turun ke 37,2 C dok'), findsOneWidget);

    // 4. Alice AI Welcome -> Send & Persist to Laravel API
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('app-alice'),
        home: AliceAiScreen(api: fakeApi),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ada keluhan apa hari ini?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Sakit kepala sejak pagi');
    await tester.tap(find.byKey(const ValueKey('alice-send-button')));
    await tester.pumpAndSettle();
    expect(fakeApi.lastSentAiPrompt, 'Sakit kepala sejak pagi');
    expect(find.text('Sakit kepala sejak pagi'), findsOneWidget);
    expect(find.text('Status Alice AI'), findsOneWidget);

    // 5. Profil -> Informasi Akun
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          key: const ValueKey('app-account'),
          home: AccountScreen(onNotifications: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Helavio Plus'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('account-Informasi akun')));
    await tester.pumpAndSettle();
    expect(find.text('Data Pribadi'), findsOneWidget);
    expect(find.text('Terverifikasi'), findsOneWidget);
  });

  testWidgets('LoginScreen Daftar retries captcha config and shows Turnstile card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('RenderFlex overflowed')) return;
      prevOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = prevOnError);

    final fakeApi = _FakeLiveApi()..failFirstCaptchaConfig = true;
    final auth = AuthProvider(api: fakeApi);
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: const MaterialApp(
          key: ValueKey('app-login-captcha'),
          home: LoginScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byKey(const ValueKey('welcome-login')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Daftar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const ValueKey('turnstile-captcha-card')), findsOneWidget);
    expect(fakeApi.captchaCalls, greaterThanOrEqualTo(2));
  });

  testWidgets('AliceAiScreen displays animated thinking card while waiting', (
    tester,
  ) async {
    final gate = Completer<void>();
    final fakeApi = _FakeLiveApi()..aiReplyGate = gate;

    await tester.pumpWidget(
      MaterialApp(home: AliceAiScreen(api: fakeApi)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Ruam di sela jari ini kenapa?');
    await tester.tap(find.byKey(const ValueKey('alice-send-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byKey(const ValueKey('alice-thinking-card')), findsOneWidget);
    expect(find.text('Alice sedang berpikir...'), findsWidgets);
    expect(find.text('Mengirim ke server Helavio...'), findsNothing);
    expect(find.text('Ruam di sela jari ini kenapa?'), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('alice-thinking-card')), findsNothing);
    expect(
      find.text(
        'Ini tampak seperti ruam kulit ringan, jaga tetap bersih dan kering.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'HomeScreen hides fake doctors when 0 verified doctors exist and syncs Atur Fitur shortcuts',
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeScreen(
              greeting: 'Selamat sore,',
              loadUser: () async => {'name': 'Vlio', 'token_balance': 50},
              loadArticles: () async => [
                {
                  'title': 'Panduan Menjaga Kesehatan Kulit',
                  'published_at': 'Hari ini',
                  'content': 'Konten artikel.',
                },
              ],
              loadDoctors: () async => const [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default shortcuts appear
      expect(find.text('Langganan'), findsOneWidget);
      expect(find.text('Artikel Sehat'), findsNothing);

      // No fake placeholder meme doctors appear
      expect(find.text('dr. Ironi'), findsNothing);
      expect(find.text('dr. Dokter'), findsNothing);
      expect(find.text('dr. Rusdi'), findsNothing);
      expect(find.byKey(const ValueKey('helavio-doctors-empty')), findsOneWidget);
      expect(find.text('Belum ada dokter terverifikasi'), findsOneWidget);

      // Open Atur Fitur and replace Langganan with Artikel Sehat
      await tester.tap(find.byKey(const ValueKey('helavio-Atur fitur')));
      await tester.pumpAndSettle();
      expect(find.byType(AturFiturScreen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('atur-fitur-edit-button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('fav-feature-langganan')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('all-feature-artikel')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('atur-fitur-save-button')));
      await tester.pumpAndSettle();

      // Returned to HomeScreen: shortcut card updated immediately
      expect(find.text('Artikel Sehat'), findsOneWidget);
      expect(find.text('Langganan'), findsNothing);
    },
  );
}
