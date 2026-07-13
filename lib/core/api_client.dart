import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    required this.baseUrl,
    required http.Client client,
    this.onTokensChanged,
    this.onTokensCleared,
  }) : _client = client;

  final http.Client _client;
  final Future<void> Function({
    required String accessToken,
    required String refreshToken,
  })?
  onTokensChanged;
  final Future<void> Function()? onTokensCleared;

  String baseUrl;
  String? accessToken;
  String? refreshToken;

  void updateBaseUrl(String value) {
    baseUrl = value.endsWith('/')
        ? value.substring(0, value.length - 1)
        : value;
  }

  void setTokens({String? accessToken, String? refreshToken}) {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) {
    return _request('GET', path, query: query);
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) {
    return _request('POST', path, body: body);
  }

  Future<dynamic> patch(String path, Map<String, dynamic> body) {
    return _request('PATCH', path, body: body);
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) {
    return _request('PUT', path, body: body);
  }

  Future<dynamic> delete(String path) {
    return _request('DELETE', path);
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
    bool canRefresh = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters: {
        if (query != null)
          for (final entry in query.entries)
            if (entry.value != null && entry.value.toString().isNotEmpty)
              entry.key: entry.value.toString(),
      },
    );
    final request = http.Request(method, uri);
    request.headers.addAll({
      'accept': 'application/json',
      'content-type': 'application/json',
      if (accessToken != null) 'authorization': 'Bearer $accessToken',
    });
    if (body != null) {
      request.body = jsonEncode(body);
    }

    final streamed = await _client.send(request);
    final response = await http.Response.fromStream(streamed);
    final decoded = _decode(response.body);

    if (response.statusCode == 401 &&
        canRefresh &&
        refreshToken != null &&
        path != '/auth/refresh') {
      final refreshed = await _refresh();
      if (refreshed) {
        return _request(
          method,
          path,
          body: body,
          query: query,
          canRefresh: false,
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(response.statusCode, _messageFrom(decoded));
    }
    return decoded;
  }

  Future<bool> _refresh() async {
    try {
      final response =
          await _request(
                'POST',
                '/auth/refresh',
                body: {'refresh_token': refreshToken},
                canRefresh: false,
              )
              as Map<String, dynamic>;
      final nextAccessToken = response['access_token']?.toString();
      final nextRefreshToken = response['refresh_token']?.toString();
      if (nextAccessToken == null || nextRefreshToken == null) return false;

      setTokens(accessToken: nextAccessToken, refreshToken: nextRefreshToken);
      await onTokensChanged?.call(
        accessToken: nextAccessToken,
        refreshToken: nextRefreshToken,
      );
      return true;
    } catch (_) {
      setTokens();
      await onTokensCleared?.call();
      return false;
    }
  }

  dynamic _decode(String text) {
    if (text.isEmpty) return null;
    return jsonDecode(text);
  }

  String _messageFrom(dynamic decoded) {
    if (decoded is Map && decoded['detail'] != null) {
      final detail = decoded['detail'];
      if (detail is String) return detail;
      return jsonEncode(detail);
    }
    return 'Request failed';
  }
}
