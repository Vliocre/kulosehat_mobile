import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kulosehat/providers/auth_provider.dart';
import 'package:kulosehat/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<AuthProvider> provider(http.Client client) async {
    final auth = AuthProvider(
      api: ApiService(
        client: client,
        requestTimeout: const Duration(milliseconds: 20),
      ),
    );
    while (!auth.isInitialized) {
      await Future<void>.delayed(Duration.zero);
    }
    addTearDown(auth.dispose);
    return auth;
  }

  test(
    'Timeout clears loading; late response cannot persist token; retry works',
    () async {
      final pending = Completer<http.Response>();
      var attempt = 0;
      final auth = await provider(
        MockClient((request) async {
          if (request.url.path.endsWith('/profile')) {
            return http.Response('{}', 200);
          }
          if (attempt++ == 0) return pending.future;
          return http.Response(
            jsonEncode({
              'access_token': 'new-token',
              'user': {'name': 'Test'},
            }),
            200,
          );
        }),
      );
      expect(await auth.loginWithEmail('test@example.com', 'password'), false);
      expect(auth.isLoading, false);
      expect(auth.errorMessage, contains('Server tidak merespons'));
      pending.complete(
        http.Response('{"success":true,"token":"late-token"}', 200),
      );
      await Future<void>.delayed(Duration.zero);
      expect(await ApiService().getToken(), isNull);
      expect(await auth.loginWithEmail('test@example.com', 'password'), true);
      expect(auth.token, 'new-token');
      expect(auth.isLoading, false);
    },
  );

  test('Successful login survives profile timeout', () async {
    final auth = await provider(
      MockClient((request) async {
        if (request.url.path.endsWith('/profile')) {
          return Completer<http.Response>().future;
        }
        return http.Response(
          '{"success":true,"token":"valid","user":{"name":"Test"}}',
          200,
        );
      }),
    );
    expect(await auth.loginWithEmail('test@example.com', 'password'), true);
    expect(auth.user?['name'], 'Test');
    expect(auth.isLoading, false);
  });

  test('Invalid credentials stop loading without granting session', () async {
    final auth = await provider(
      MockClient(
        (_) async =>
            http.Response('{"message":"Email atau password salah"}', 401),
      ),
    );
    expect(await auth.loginWithEmail('test@example.com', 'wrong'), false);
    expect(auth.token, isNull);
    expect(auth.isLoading, false);
    expect(auth.errorMessage, 'Email atau password salah');
  });

  test('Corrupt stored session does not trap startup', () async {
    SharedPreferences.setMockInitialValues({
      'user': 'invalid json',
      'token': 'old',
    });
    final auth = await provider(
      MockClient((_) async => http.Response('{}', 200)),
    );
    expect(auth.isInitialized, true);
    expect(auth.token, isNull);
  });
}
