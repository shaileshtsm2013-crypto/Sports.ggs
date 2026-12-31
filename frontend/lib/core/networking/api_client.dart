import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';

/// Base HTTP client wrapper with dynamic base URL, timeouts, error handling, and JSON parsing.
class ApiClient {
  final String? _overrideBaseUrl;
  final Duration timeout;

  ApiClient({
    String? baseUrl,
    this.timeout = const Duration(seconds: 4),
  }) : _overrideBaseUrl = baseUrl;

  String get baseUrl => _overrideBaseUrl ?? AppConstants.apiBaseUrl;

  Future<dynamic> get(String endpoint, {Duration? customTimeout}) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final response = await http.get(uri).timeout(customTimeout ?? timeout);
    return _handleResponse(response);
  }

  Future<dynamic> post(String endpoint, {Map<String, dynamic>? body, Duration? customTimeout}) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(customTimeout ?? timeout);
    return _handleResponse(response);
  }

  Future<dynamic> delete(String endpoint, {Duration? customTimeout}) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final response = await http.delete(uri).timeout(customTimeout ?? timeout);
    return _handleResponse(response);
  }

  Future<bool> pingRoot({Duration customTimeout = const Duration(seconds: 2)}) async {
    try {
      final uri = Uri.parse('${AppConstants.serverOrigin}/');
      final response = await http.get(uri).timeout(customTimeout);
      return response.statusCode >= 200 && response.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    } else {
      throw Exception('HTTP Error ${response.statusCode}: ${response.body}');
    }
  }
}
