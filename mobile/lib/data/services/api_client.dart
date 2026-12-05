import 'dart:convert';
import 'package:http/http.dart' as http;

/// Backend API configuration.
/// Pass `--dart-define=API_BASE_URL=http://localhost:4000` to connect to the live backend.
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static bool get isConfigured => baseUrl.trim().isNotEmpty;
}

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Lightweight REST client for RIANA WANGI Phase 4 backend endpoints.
/// Never stores secret keys or gateway credentials on the client.
class ApiClient {
  final String baseUrl;
  String? accessToken;

  ApiClient({String? baseUrl, this.accessToken})
      : baseUrl = (baseUrl ?? ApiConfig.baseUrl).replaceAll(RegExp(r'/+$'), '');

  bool get isEnabled => baseUrl.isNotEmpty;

  Map<String, String> _headers({String? idempotencyKey}) {
    final map = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (accessToken != null && accessToken!.isNotEmpty) {
      map['Authorization'] = 'Bearer $accessToken';
    }
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      map['Idempotency-Key'] = idempotencyKey;
    }
    return map;
  }

  Future<Map<String, dynamic>> get(String path) async {
    final res = await http
        .get(Uri.parse('$baseUrl$path'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    return _decode(res);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl$path'),
          headers: _headers(idempotencyKey: idempotencyKey),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(const Duration(seconds: 12));
    return _decode(res);
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final res = await http
        .patch(
          Uri.parse('$baseUrl$path'),
          headers: _headers(),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(const Duration(seconds: 10));
    return _decode(res);
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final res = await http
        .delete(Uri.parse('$baseUrl$path'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    return _decode(res);
  }

  Map<String, dynamic> _decode(http.Response res) {
    final decoded = res.body.isNotEmpty
        ? jsonDecode(res.body) as Map<String, dynamic>
        : <String, dynamic>{};
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final err = decoded['error'];
      final msg = err is Map<String, dynamic>
          ? (err['message'] ?? 'HTTP ${res.statusCode}').toString()
          : 'HTTP ${res.statusCode}';
      throw ApiException(res.statusCode, msg);
    }
    return decoded;
  }
}
