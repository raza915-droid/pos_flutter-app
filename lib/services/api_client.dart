import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiException implements Exception {
  final int status;
  final String message;
  ApiException(this.status, this.message);

  @override
  String toString() => 'ApiException($status): $message';
}

class ApiClient {
  // On web the app is served by the backend itself, so use the same origin.
  static final String baseUrl =
      kIsWeb ? '${Uri.base.origin}/api' : 'http://localhost:4000/api';

  final _storage = const FlutterSecureStorage();

  static final ApiClient _instance = ApiClient._();
  factory ApiClient() => _instance;
  ApiClient._();

  Future<String?> get token => _storage.read(key: 'jwt_token');

  Future<void> setToken(String? t) async {
    if (t == null) {
      await _storage.delete(key: 'jwt_token');
    } else {
      await _storage.write(key: 'jwt_token', value: t);
    }
  }

  Future<Map<String, String>> _headers() async {
    final t = await token;
    return {
      'Content-Type': 'application/json',
      if (t != null) 'Authorization': 'Bearer $t',
    };
  }

  Uri _resolveUri(dynamic path, [Map<String, dynamic>? query]) {
    Uri uri;
    if (path is Uri) {
      uri = path;
    } else {
      final s = path.toString();
      if (s.startsWith('http://') || s.startsWith('https://')) {
        uri = Uri.parse(s);
      } else if (s.startsWith('/')) {
        uri = Uri.parse('$baseUrl$s');
      } else {
        uri = Uri.parse('$baseUrl/$s');
      }
    }
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: {
        ...uri.queryParameters,
        ...query.map((k, v) => MapEntry(k, v.toString())),
      });
    }
    return uri;
  }

  String? _encodeBody(dynamic body) {
    if (body == null) return null;
    if (body is String) return body;
    return jsonEncode(body);
  }

  Future<dynamic> _handle(http.Response res) async {
    final raw = res.body;
    final isSuccess = res.statusCode >= 200 && res.statusCode < 300;

    // Try to decode JSON. If the body isn't JSON, keep the raw text so we
    // can surface it in the error message instead of crashing on jsonDecode.
    dynamic decoded;
    String? decodeError;
    if (raw.isEmpty) {
      decoded = null;
    } else {
      try {
        decoded = jsonDecode(raw);
      } catch (e) {
        decodeError = e.toString();
        decoded = null;
      }
    }

    // ---- Success path ----
    if (isSuccess) {
      if (decoded == null && raw.isNotEmpty) {
        // Server said OK but sent non-JSON — surface it instead of silently
        // returning null.
        throw ApiException(
          res.statusCode,
          'Server returned non-JSON success response: ${_snippet(raw)}',
        );
      }
      return decoded;
    }

    // ---- Error path ----
    String msg;
    if (decoded is Map && decoded['error'] != null) {
      msg = decoded['error'].toString();
    } else if (decoded is Map && decoded['message'] != null) {
      msg = decoded['message'].toString();
    } else if (raw.isNotEmpty) {
      // Non-JSON error body (HTML, plain text, etc.)
      msg = 'HTTP ${res.statusCode}: ${_snippet(raw)}';
    } else {
      msg = 'Request failed (${res.statusCode})';
    }

    if (decodeError != null) {
      msg = '$msg [decode failed: $decodeError]';
    }

    throw ApiException(res.statusCode, msg);
  }

  /// Short, single-line snippet of a body for error messages.
  String _snippet(String s) {
    final oneLine = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return oneLine.length > 200
        ? '${oneLine.substring(0, 200)}…'
        : oneLine;
  }

  // ---- GET ----
  Future<dynamic> get(dynamic path, {Map<String, dynamic>? query}) async {
    final uri = _resolveUri(path, query);
    print('🚀 FLUTTER IS CALLING: $uri'); // 👈 Add this line!
    final res = await http.get(uri, headers: await _headers());
    return _handle(res);
  }

  // ---- POST ----
  Future<dynamic> post(dynamic path, {dynamic body}) async {
    final uri = _resolveUri(path);
    final res = await http.post(
      uri,
      headers: await _headers(),
      body: _encodeBody(body),
    );
    return _handle(res);
  }

  // ---- PUT ----
  Future<dynamic> put(dynamic path, {dynamic body}) async {
    final uri = _resolveUri(path);
    final res = await http.put(
      uri,
      headers: await _headers(),
      body: _encodeBody(body),
    );
    return _handle(res);
  }

  // ---- PATCH ----
  Future<dynamic> patch(dynamic path, {dynamic body}) async {
    final uri = _resolveUri(path);
    final res = await http.patch(
      uri,
      headers: await _headers(),
      body: _encodeBody(body),
    );
    return _handle(res);
  }

  // ---- DELETE ----
  Future<dynamic> delete(dynamic path, {dynamic body}) async {
    final uri = _resolveUri(path);
    final req = http.Request('DELETE', uri)
      ..headers.addAll(await _headers());
    final encoded = _encodeBody(body);
    if (encoded != null) req.body = encoded;
    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    return _handle(res);
  }
}