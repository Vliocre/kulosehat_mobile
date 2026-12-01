import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kulosehat/models/health_article.dart';
import 'package:kulosehat/services/api_service.dart';
import 'package:kulosehat/screens/explore_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({'token': 'test-token'}));

  test(
    'Laravel article list becomes a real article with reachable image URL',
    () async {
      final api = ApiService(
        client: MockClient((request) async {
          expect(request.url.path, '/api/articles');
          expect(request.url.queryParameters['limit'], '100');
          expect(request.headers['Authorization'], 'Bearer test-token');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 42,
                  'title': 'Artikel SQL Baru',
                  'content': 'Konten dari tabel articles',
                  'image': 'articles/foto.jpg',
                  'image_url': 'http://localhost/storage/articles/foto.jpg',
                  'category': {'id': 2, 'name': 'Remaja'},
                  'created_at': '2026-10-01T12:00:00.000000Z',
                },
              ],
              'meta': {'total': 1},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final rows = await api.getArticles();
      final article = HealthArticle.fromJson(
        Map<String, dynamic>.from(rows.single),
      );
      expect(article.id, 42);
      expect(article.title, 'Artikel SQL Baru');
      expect(article.category, 'Remaja');
      expect(article.content, 'Konten dari tabel articles');
      expect(article.publishedAt, '01/10/2026');
      expect(
        article.imageUrl,
        'http://127.0.0.1:8000/storage/articles/foto.jpg',
      );
    },
  );

  test('API failure is distinguishable from an empty article table', () async {
    final api = ApiService(
      client: MockClient(
        (_) async => http.Response(
          '{"success":false,"message":"Database unavailable"}',
          500,
        ),
      ),
    );
    await expectLater(api.getArticles(), throwsException);
  });

  test('Relative storage image is resolved against API server', () {
    expect(
      ApiService.articleImageUrl('', imagePath: 'articles/a.jpg'),
      'http://127.0.0.1:8000/storage/articles/a.jpg',
    );
  });

  testWidgets('Article tab shows SQL rows and no Figma sample rows', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ExploreScreen(
          loadArticles: () async => [
            {
              'id': 42,
              'title': 'Artikel SQL Baru',
              'content': 'Isi SQL',
              'category': {'name': 'Remaja'},
              'image': null,
            },
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Artikel SQL Baru'), findsOneWidget);
    expect(find.text('Artikel Terbaru'), findsOneWidget);
    expect(find.textContaining('Tahun 2026 Pemerintah Target'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
