import 'dart:convert';

import 'package:http/http.dart' as http;

/// Cliente HTTP mínimo hacia `nb-backend`. Centraliza la URL base y el
/// manejo de errores para que los `Http...Repository` solo se preocupen
/// de mapear JSON a modelos — mismo rol que `supabase_client.py` cumple
/// del lado del backend.
class ApiClient {
  /// `10.0.2.2` es `localhost` del host visto desde el emulador Android;
  /// en un dispositivo físico o desktop/web, usar la IP real de la
  /// máquina que corre `uvicorn`.
  static const String defaultBaseUrl = 'http://localhost:8000';

  final String baseUrl;
  final http.Client _client;

  ApiClient({this.baseUrl = defaultBaseUrl, http.Client? client})
      : _client = client ?? http.Client();

  Future<dynamic> getJson(String path) async {
    final res = await _client.get(Uri.parse('$baseUrl$path'));
    return _decode(res);
  }

  Future<dynamic> postJson(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final res = await _client.post(uri);
    return _decode(res);
  }

  Future<dynamic> deleteJson(String path) async {
    final res = await _client.delete(Uri.parse('$baseUrl$path'));
    return _decode(res);
  }

  dynamic _decode(http.Response res) {
    if (res.statusCode >= 400) {
      throw ApiException(res.statusCode, res.body);
    }
    if (res.body.isEmpty) return null;
    return jsonDecode(res.body);
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String body;
  ApiException(this.statusCode, this.body);

  @override
  String toString() => 'ApiException($statusCode): $body';
}
