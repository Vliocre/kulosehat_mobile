import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  ApiService({
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 12),
  }) : _client = client;

  final http.Client? _client;
  final Duration requestTimeout;

  // Close the transport on timeout as well: a late response must not save a session.
  Future<http.Response> _authRequest(
    Future<http.Response> Function(http.Client) send, {
    Duration? timeout,
  }) async {
    final client = _client ?? http.Client();
    try {
      return await send(client).timeout(timeout ?? requestTimeout);
    } finally {
      if (_client == null) client.close();
    }
  }

  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _normalizeBaseUrl(_configuredBaseUrl);
    }

    return _defaultBaseUrl;
  }

  static String get webBaseUrl {
    final normalized = baseUrl;
    if (normalized.toLowerCase().endsWith('/api')) {
      return normalized.substring(0, normalized.length - 4);
    }
    return Uri.parse(normalized).origin;
  }

  static String get _defaultBaseUrl {
    // Saat debug di HP via USB, `adb reverse` meneruskan localhost HP ke
    // Laravel yang berjalan di komputer. Build release tetap memakai server
    // produksi.
    if (kDebugMode) {
      return 'http://127.0.0.1:8000/api';
    }
    return 'https://helavio.my.id/api';
  }

  static String _normalizeBaseUrl(String url) {
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  /// Laravel may generate image_url with APP_URL=localhost. On an Android
  /// device, that host and the missing port do not point to the API server.
  static String articleImageUrl(String imageUrl, {String imagePath = ''}) {
    final apiOrigin = Uri.parse(baseUrl).origin;
    if (imagePath.isNotEmpty && !imagePath.startsWith('http')) {
      final path = imagePath.startsWith('storage/')
          ? imagePath
          : 'storage/${imagePath.replaceFirst(RegExp(r'^/+'), '')}';
      return '$apiOrigin/$path';
    }
    final parsed = Uri.tryParse(imageUrl);
    if (parsed == null || !parsed.hasScheme) return '';
    if (const ['localhost', '127.0.0.1', '0.0.0.0'].contains(parsed.host)) {
      return '$apiOrigin${parsed.path}${parsed.hasQuery ? '?${parsed.query}' : ''}';
    }
    return imageUrl;
  }

  /// Rewrites protected API attachment URLs returned by Laravel (e.g. localhost)
  /// to match the active mobile API server origin.
  static String resolveApiMediaUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';
    final apiOrigin = Uri.parse(baseUrl).origin;
    if (trimmed.startsWith('/')) {
      return '$apiOrigin$trimmed';
    }
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null || !parsed.hasScheme) return '';
    if (const ['localhost', '127.0.0.1', '0.0.0.0'].contains(parsed.host)) {
      return '$apiOrigin${parsed.path}${parsed.hasQuery ? '?${parsed.query}' : ''}';
    }
    return trimmed;
  }

  Future<Map<String, String>> authMediaHeaders() async {
    String? token;
    try {
      token = await _getToken().timeout(const Duration(seconds: 1));
    } catch (_) {}
    return {
      'Accept': 'image/*, application/octet-stream, */*',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<String?> getToken() async {
    return _getToken();
  }

  Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  Future<void> _saveUser(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user', jsonEncode(user));
  }

  Future<void> saveUser(Map<String, dynamic> user) async {
    return _saveUser(user);
  }

  Future<void> _saveAvatarPath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('avatar_path', path);
  }

  Future<void> saveAvatarPath(String path) async {
    return _saveAvatarPath(path);
  }

  Future<String?> getSavedAvatarPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('avatar_path');
  }

  Future<Map<String, dynamic>?> getSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userString = prefs.getString('user');
    if (userString != null) {
      return jsonDecode(userString);
    }
    return null;
  }

  Future<int?> getCurrentUserId() async {
    final user = await getSavedUser();
    final raw = user?['id'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '');
  }

  String _profileOverrideKey(String email) =>
      'profile_override_${email.trim().toLowerCase()}';

  Future<void> saveProfileOverride(Map<String, dynamic> profile) async {
    final email = profile['email']?.toString();
    if (email == null || email.trim().isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileOverrideKey(email), jsonEncode(profile));
  }

  Future<Map<String, dynamic>?> getProfileOverride(String? email) async {
    if (email == null || email.trim().isEmpty) return null;

    final prefs = await SharedPreferences.getInstance();
    final profileString = prefs.getString(_profileOverrideKey(email));
    if (profileString == null) return null;

    final profile = jsonDecode(profileString);
    if (profile is Map<String, dynamic>) return profile;
    return null;
  }

  Future<void> _clearData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
    await prefs.remove('avatar_path');
  }

  Future<Map<String, String>> _getHeaders() async {
    String? token;
    try {
      token = await _getToken().timeout(const Duration(seconds: 1));
    } catch (_) {}
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> getCaptchaConfig() async {
    final response = await _authRequest(
      (client) => client.get(
        Uri.parse('$baseUrl/auth/captcha-config'),
        headers: const {'Accept': 'application/json'},
      ),
    );
    final data = _decodeMapResponse(response);
    final inner = _extractMap(data);
    if (response.statusCode == 200 && inner.isNotEmpty) {
      final rawUrl = inner['widget_url']?.toString() ?? '';
      final normalizedUrl = resolveApiMediaUrl(rawUrl);
      return {
        ...inner,
        'widget_url': normalizedUrl.isNotEmpty
            ? normalizedUrl
            : '$webBaseUrl/captcha/turnstile',
      };
    }
    return {'enabled': false};
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _authRequest(
      (client) => client.post(
        Uri.parse('$baseUrl/login'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'email': email, 'password': password}),
      ),
    );

    final data = _decodeMapResponse(response);

    if (_isAuthSuccess(response.statusCode, data)) {
      await _saveAuthData(data);
    } else {
      data['success'] = false;
      data.remove('token');
      data.remove('access_token');
      data.remove('data');
    }

    return data;
  }

  Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password, {
    String? phone,
    int? age,
    String? turnstileToken,
  }) async {
    final payload = <String, dynamic>{
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': password,
      'phone': phone,
      'age': age,
      if (turnstileToken != null && turnstileToken.isNotEmpty)
        'turnstile_token': turnstileToken,
    };

    final response = await _authRequest(
      (client) => client.post(
        Uri.parse('$baseUrl/register'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      ),
    );

    final data = _decodeMapResponse(response);

    if (_isAuthSuccess(response.statusCode, data)) {
      await _saveAuthData(data);
    } else {
      data['success'] = false;
      data.remove('token');
      data.remove('access_token');
    }

    return data;
  }

  Future<Map<String, dynamic>> loginWithGoogle({
    required String idToken,
    required String email,
    String? name,
    String? photoUrl,
  }) async {
    final payload = {
      'id_token': idToken,
      'email': email,
      'name': name,
      'avatar': photoUrl,
      'photo_url': photoUrl,
    };

    const endpoints = [
      'auth/google',
      'login/google',
      'google/login',
      'google-login',
    ];

    Map<String, dynamic>? lastData;

    for (final endpoint in endpoints) {
      final response = await _authRequest(
        (client) => client.post(
          Uri.parse('$baseUrl/$endpoint'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        ),
      );

      final data = _decodeMapResponse(response);
      lastData = data;

      if (_isAuthSuccess(response.statusCode, data)) {
        await _saveAuthData(data);
        return data;
      }

      if (!_isRouteNotFound(response.statusCode, data)) {
        return data;
      }
    }

    return lastData ??
        {
          'success': false,
          'message':
              'Route login Google tidak ditemukan di backend. Tambahkan endpoint /api/auth/google atau sesuaikan endpoint aplikasi.',
        };
  }

  Map<String, dynamic> _decodeMapResponse(http.Response response) {
    if (response.body.isEmpty) {
      return {
        'success': response.statusCode >= 200 && response.statusCode < 300,
      };
    }

    try {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) return data;
      return {'success': false, 'message': data.toString()};
    } catch (_) {
      return {
        'success': false,
        'message': 'Respons server tidak valid (HTTP ${response.statusCode}).',
      };
    }
  }

  bool _isAuthSuccess(int statusCode, Map<String, dynamic> data) {
    final token = _extractToken(data);

    return (statusCode == 200 || statusCode == 201) &&
        (data['success'] == true || token != null);
  }

  bool _isRouteNotFound(int statusCode, Map<String, dynamic> data) {
    final message = data['message']?.toString().toLowerCase() ?? '';
    return statusCode == 404 &&
        (message.contains('route') ||
            message.contains('not found') ||
            message.contains('notfound'));
  }

  Future<void> _saveAuthData(Map<String, dynamic> data) async {
    final token = _extractToken(data);
    final user = data['user'] ?? data['data']?['user'];

    if (token != null) {
      await _saveToken(token.toString());
    }
    if (user is Map<String, dynamic>) {
      await _saveUser(user);
    }
  }

  dynamic _extractToken(Map<String, dynamic> data) {
    return data['token'] ??
        data['access_token'] ??
        data['data']?['token'] ??
        data['data']?['access_token'];
  }

  Future<void> logout() async {
    final headers = await _getHeaders();
    try {
      await http
          .post(Uri.parse('$baseUrl/logout'), headers: headers)
          .timeout(const Duration(seconds: 3));
    } catch (e, stackTrace) {
      debugPrint('Logout request failed: $e');
      debugPrint('$stackTrace');
    }
    await _clearData();
  }

  Future<bool> isLoggedIn() async {
    String? token;
    try {
      token = await _getToken().timeout(const Duration(seconds: 1));
    } catch (_) {}
    return token != null;
  }

  Future<Map<String, dynamic>> getProfile() async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.get(Uri.parse('$baseUrl/profile'), headers: headers),
    );
    if (response.statusCode != 200) return {};
    return _decodeMapResponse(response);
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: headers,
      body: jsonEncode(data),
    );
    return jsonDecode(response.body);
  }

  Future<List<dynamic>> getArticles() async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.get(
        Uri.parse('$baseUrl/articles?limit=100'),
        headers: headers,
      ),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is Map && data['success'] == false) {
        throw Exception(data['message'] ?? 'Gagal mengambil artikel');
      }
      if (data is List) {
        return data;
      }
      final articles = data is Map ? (data['data'] ?? data) : data;
      if (articles is List) return articles;
      if (articles is Map<String, dynamic> && articles['data'] is List) {
        return articles['data'];
      }
      throw const FormatException('Format daftar artikel tidak dikenal');
    }
    throw Exception('Gagal mengambil artikel (HTTP ${response.statusCode})');
  }

  Future<Map<String, dynamic>> getArticleDetail(int id) async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) =>
          client.get(Uri.parse('$baseUrl/articles/$id'), headers: headers),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final article = data['data'] ?? data;
      if (article is Map<String, dynamic>) return article;
    }
    return {};
  }

  Future<Map<String, dynamic>> getDashboard() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/dashboard'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data'] ?? {};
    }
    return {};
  }

  Future<List<dynamic>> getCategories() async {
    return _getListFromEndpoint('categories');
  }

  Future<List<dynamic>> getTopicCategories() async {
    return _getListFromEndpoint('topic-categories');
  }

  Future<List<dynamic>> getDiseaseTopics({String? categorySlug}) async {
    if (categorySlug != null && categorySlug.isNotEmpty) {
      final queryItems = await _getListFromEndpoint(
        'topics?category=$categorySlug',
      );
      if (queryItems.isNotEmpty) return queryItems;

      return _getListFromEndpoint('topics/$categorySlug');
    }

    return _getListFromEndpoint('topics');
  }

  Future<Map<String, dynamic>> getDiseaseTopicDetail({
    required String categorySlug,
    required String topicSlug,
  }) async {
    final headers = await _getHeaders();
    final encodedCategory = Uri.encodeComponent(categorySlug);
    final encodedTopic = Uri.encodeComponent(topicSlug);

    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/topics/$encodedCategory/$encodedTopic'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return _extractMap(data);
      }
    } catch (e) {
      debugPrint('GET /topics/$categorySlug/$topicSlug failed: $e');
    }
    return {};
  }

  Future<List<dynamic>> _getListFromEndpoint(String endpoint) async {
    final headers = await _getHeaders();
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/$endpoint'), headers: headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return _extractList(data);
      }
    } catch (e) {
      debugPrint('GET /$endpoint failed: $e');
    }
    return [];
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map<String, dynamic>) {
      final items =
          data['data'] ??
          data['topics'] ??
          data['topic_categories'] ??
          data['categories'] ??
          data['diseases'] ??
          data['penyakit'];

      if (items is List) return items;
      if (items is Map<String, dynamic>) {
        if (items['data'] is List) return items['data'];
        if (items['topics'] is List) return items['topics'];
      }
    }
    return [];
  }

  Map<String, dynamic> _extractMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      final item =
          data['data'] ??
          data['topic'] ??
          data['topics'] ??
          data['disease'] ??
          data['penyakit'];

      if (item is Map<String, dynamic>) return item;
      return data;
    }
    return {};
  }

  Future<List<dynamic>> getKeluhan({bool throwOnError = false}) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/keluhan'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is List) {
        return data;
      }
      return data['data'] ?? [];
    }
    if (throwOnError) {
      throw Exception('Riwayat keluhan gagal dimuat (${response.statusCode}).');
    }
    return [];
  }

  Future<Map<String, dynamic>> createKeluhan(
    String title,
    String description,
  ) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/keluhan'),
      headers: headers,
      body: jsonEncode({
        'title': title,
        'description': description,
        'judul': title,
        'isi': description,
      }),
    );
    return jsonDecode(response.body);
  }

  Future<Map<String, dynamic>> deleteKeluhan(dynamic id) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/keluhan/$id'),
      headers: headers,
    );
    final success = response.statusCode >= 200 && response.statusCode < 300;

    if (response.body.isEmpty) {
      return {'success': success};
    }

    final data = jsonDecode(response.body);
    if (data is Map<String, dynamic>) {
      data['success'] ??= success;
      return data;
    }
    return {'success': success};
  }

  Future<List<dynamic>> getHistory() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/history'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is List) {
        return data;
      }
      return data['data'] ?? [];
    }
    return [];
  }

  Future<Map<String, dynamic>> getPremiumPlans() async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) =>
          client.get(Uri.parse('$baseUrl/premium/plans'), headers: headers),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> createPremiumPayment(
    String plan, {
    int? doctorId,
  }) async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.post(
        Uri.parse('$baseUrl/premium/payments'),
        headers: headers,
        body: jsonEncode({
          'plan': plan,
          if (doctorId != null) 'doctor_id': doctorId,
        }),
      ),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200 || response.statusCode == 201) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> getPremiumPayment(String orderId) async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.get(
        Uri.parse('$baseUrl/premium/payments/$orderId'),
        headers: headers,
      ),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> createPremiumCheckout(
    String orderId, {
    String? paymentMethod,
  }) async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.post(
        Uri.parse('$baseUrl/premium/payments/$orderId/checkout'),
        headers: headers,
        body: jsonEncode({
          if (paymentMethod != null && paymentMethod.isNotEmpty)
            'payment_method': paymentMethod,
        }),
      ),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> refreshPremiumPaymentStatus(
    String orderId,
  ) async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.post(
        Uri.parse('$baseUrl/premium/payments/$orderId/status'),
        headers: headers,
      ),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> _multipartPost(
    Uri uri, {
    Map<String, String> fields = const {},
    String? fileField,
    String? filePath,
    Duration? timeout,
  }) async {
    final headers = await _getHeaders();
    headers.remove('Content-Type');
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll(headers)
      ..fields.addAll(fields);
    if (fileField != null && filePath != null && filePath.isNotEmpty) {
      request.files.add(await http.MultipartFile.fromPath(fileField, filePath));
    }
    final response = await _authRequest((client) async {
      final streamed = await client.send(request);
      return http.Response.fromStream(streamed);
    }, timeout: timeout);
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200 || response.statusCode == 201) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> getDoctors() async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.get(Uri.parse('$baseUrl/doctors'), headers: headers),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> getPremiumConversations() async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.get(
        Uri.parse('$baseUrl/premium/conversations'),
        headers: headers,
      ),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> startPremiumConversation({
    required int doctorId,
    required String judul,
    required String pesan,
    String? imagePath,
  }) async {
    final uri = Uri.parse('$baseUrl/premium/conversations');
    if (imagePath != null && imagePath.isNotEmpty) {
      return _multipartPost(
        uri,
        fields: {
          'doctor_id': '$doctorId',
          'judul': judul,
          'pesan': pesan,
        },
        fileField: 'gambar',
        filePath: imagePath,
      );
    }

    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.post(
        uri,
        headers: headers,
        body: jsonEncode({
          'doctor_id': doctorId,
          'judul': judul,
          'pesan': pesan,
        }),
      ),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200 || response.statusCode == 201) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> getPremiumConversationDetail(
    int conversationId,
  ) async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.get(
        Uri.parse('$baseUrl/premium/conversations/$conversationId'),
        headers: headers,
      ),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> sendPremiumMessage(
    int conversationId, {
    String? pesan,
    String? imagePath,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/premium/conversations/$conversationId/messages',
    );
    final trimmed = (pesan ?? '').trim();
    if (imagePath != null && imagePath.isNotEmpty) {
      return _multipartPost(
        uri,
        fields: {if (trimmed.isNotEmpty) 'pesan': trimmed},
        fileField: 'gambar',
        filePath: imagePath,
      );
    }

    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.post(
        uri,
        headers: headers,
        body: jsonEncode({'pesan': trimmed}),
      ),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200 || response.statusCode == 201) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> closePremiumConversation(
    int conversationId,
  ) async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.patch(
        Uri.parse('$baseUrl/premium/conversations/$conversationId/close'),
        headers: headers,
      ),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> getRealtimeConfig() async {
    final headers = await _getHeaders();
    try {
      final response = await _authRequest(
        (client) =>
            client.get(Uri.parse('$baseUrl/realtime/config'), headers: headers),
        timeout: const Duration(seconds: 6),
      );
      final data = _decodeMapResponse(response);
      if (response.statusCode == 200 && data['data'] is Map) {
        return Map<String, dynamic>.from(data['data'] as Map);
      }
    } catch (e) {
      debugPrint('GET /realtime/config failed: $e');
    }
    return const {'enabled': false};
  }

  Future<int> getUnreadMessagesCount() async {
    final headers = await _getHeaders();
    if (!headers.containsKey('Authorization')) return 0;
    try {
      final response = await _authRequest(
        (client) => client.get(
          Uri.parse('$baseUrl/premium/unread-count'),
          headers: headers,
        ),
        timeout: const Duration(seconds: 6),
      );
      if (response.statusCode == 200) {
        final data = _decodeMapResponse(response);
        final inner = data['data'];
        if (inner is Map && inner['unread_count'] is num) {
          return (inner['unread_count'] as num).toInt();
        }
        if (data['unread_count'] is num) {
          return (data['unread_count'] as num).toInt();
        }
      }
    } catch (e) {
      debugPrint('GET /premium/unread-count failed: $e');
    }
    return 0;
  }

  Future<Map<String, dynamic>> markPremiumConversationRead(
    int conversationId,
  ) async {
    final headers = await _getHeaders();
    try {
      final response = await _authRequest(
        (client) => client.post(
          Uri.parse('$baseUrl/premium/conversations/$conversationId/read'),
          headers: headers,
        ),
        timeout: const Duration(seconds: 6),
      );
      final data = _decodeMapResponse(response);
      if (response.statusCode == 200) {
        data['success'] ??= true;
        return data;
      }
      data['success'] = false;
      data['status_code'] = response.statusCode;
      return data;
    } catch (e) {
      debugPrint('POST /premium/conversations/$conversationId/read failed: $e');
      return const {'success': false};
    }
  }

  Future<String?> authenticateBroadcastChannel({
    required String authEndpoint,
    required String socketId,
    required String channelName,
  }) async {
    final headers = await _getHeaders();
    final targetUrl = resolveApiMediaUrl(
      authEndpoint.isEmpty ? '/api/broadcasting/auth' : authEndpoint,
    );
    if (targetUrl.isEmpty) return null;
    try {
      final response = await _authRequest(
        (client) => client.post(
          Uri.parse(targetUrl),
          headers: headers,
          body: jsonEncode({
            'socket_id': socketId,
            'channel_name': channelName,
          }),
        ),
        timeout: const Duration(seconds: 8),
      );
      if (response.statusCode == 200) {
        final data = _decodeMapResponse(response);
        final auth = data['auth']?.toString();
        if (auth != null && auth.isNotEmpty) return auth;
      }
    } catch (e) {
      debugPrint('Broadcast channel auth failed for $channelName: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>> getAliceUsage() async {
    final headers = await _getHeaders();
    if (!headers.containsKey('Authorization')) return {};
    try {
      final response = await _authRequest(
        (client) => client.get(
          Uri.parse('$baseUrl/ai-assistant/usage'),
          headers: headers,
        ),
        timeout: const Duration(seconds: 6),
      );
      if (response.statusCode == 200) {
        final data = _decodeMapResponse(response);
        if (data['data'] is Map) {
          return Map<String, dynamic>.from(data['data'] as Map);
        }
      }
    } catch (e) {
      debugPrint('GET /ai-assistant/usage failed: $e');
    }
    return {};
  }

  Future<Map<String, dynamic>> getAiAssistant() async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) =>
          client.get(Uri.parse('$baseUrl/ai-assistant'), headers: headers),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> sendAiAssistantMessage({
    String? content,
    String? imagePath,
  }) async {
    final uri = Uri.parse('$baseUrl/ai-assistant/messages');
    final trimmed = (content ?? '').trim();
    if (imagePath != null && imagePath.isNotEmpty) {
      return _multipartPost(
        uri,
        fields: {if (trimmed.isNotEmpty) 'content': trimmed},
        fileField: 'image',
        filePath: imagePath,
        timeout: const Duration(seconds: 55),
      );
    }

    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) => client.post(
        uri,
        headers: headers,
        body: jsonEncode({'content': trimmed}),
      ),
      timeout: const Duration(seconds: 35),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200 || response.statusCode == 201) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }

  Future<Map<String, dynamic>> resetAiAssistant() async {
    final headers = await _getHeaders();
    final response = await _authRequest(
      (client) =>
          client.delete(Uri.parse('$baseUrl/ai-assistant'), headers: headers),
    );
    final data = _decodeMapResponse(response);
    if (response.statusCode == 200) {
      data['success'] ??= true;
      return data;
    }
    data['success'] = false;
    data['status_code'] = response.statusCode;
    return data;
  }
}
