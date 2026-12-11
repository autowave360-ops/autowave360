import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/errors/app_exception.dart';
import 'api_session.dart';

/// Talks JSON to the AutoWave API at `<baseUrl>/api/v1`.
///
/// - Signed-in calls carry the access token, refreshed shortly before it expires.
/// - A 401 on a signed-in call means the session is gone: it signs out locally.
/// - Error replies `{ "error": { "message" } }` become [AppException]s with that message,
///   which the API writes to be shown to people as-is.
class ApiClient {
  ApiClient(this.baseUrl, this.sessions, {http.Client? client}) : _http = client ?? http.Client();

  final String baseUrl;
  final ApiSessionStore sessions;
  final http.Client _http;
  Future<ApiSession?>? _refreshing;

  static const _timeout = Duration(seconds: 30);

  Uri uri(String path, [Map<String, Object?>? query]) {
    final q = <String, String>{
      for (final e in (query ?? const <String, Object?>{}).entries)
        if (e.value != null) e.key: '${e.value}',
    };
    return Uri.parse('$baseUrl/api/v1$path').replace(queryParameters: q.isEmpty ? null : q);
  }

  Future<dynamic> get(String path, {Map<String, Object?>? query, bool auth = true}) =>
      _send('GET', uri(path, query), auth: auth);

  /// `auth: false` for the sign-in endpoints, which work without a session.
  Future<dynamic> post(String path, {Object? body, bool auth = true}) =>
      _send('POST', uri(path), body: body ?? const {}, auth: auth);

  Future<dynamic> put(String path, Object? body) => _send('PUT', uri(path), body: body);

  Future<dynamic> patch(String path, Object? body) => _send('PATCH', uri(path), body: body);

  Future<dynamic> delete(String path) => _send('DELETE', uri(path));

  /// A fresh access token for long-lived connections (the realtime socket).
  Future<String?> accessToken() async => (await _validSession())?.accessToken;

  Future<dynamic> _send(String method, Uri url, {Object? body, bool auth = true}) async {
    final session = auth ? await _validSession() : null;
    if (auth && session == null) throw const AppException('Please sign in again.');

    final request = http.Request(method, url)
      ..headers['Accept'] = 'application/json'
      ..headers.addAll({if (session != null) 'Authorization': 'Bearer ${session.accessToken}'});
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response res;
    try {
      res = await http.Response.fromStream(await _http.send(request).timeout(_timeout));
    } on TimeoutException {
      throw const AppException('The server is taking too long. Try again.');
    } catch (_) {
      throw const AppException('Can\'t reach AutoWave. Check your connection and try again.');
    }

    if (res.statusCode == 204) return null;
    final decoded = res.body.isEmpty ? null : _tryDecode(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) return decoded;

    if (res.statusCode == 401 && auth) {
      await sessions.clear(); // the session is no longer valid anywhere
      throw const AppException('Please sign in again.');
    }
    throw AppException(_message(decoded) ?? 'Something went wrong. Try again.');
  }

  /// The current session, refreshed first when its access token is about to expire.
  /// Concurrent callers share one refresh (refresh tokens are single use).
  Future<ApiSession?> _validSession() async {
    final current = sessions.current;
    if (current == null || !current.accessExpiringSoon) return current;
    return _refreshing ??= _refresh(current).whenComplete(() => _refreshing = null);
  }

  Future<ApiSession?> _refresh(ApiSession current) async {
    try {
      final res = await _http
          .post(
            uri('/auth/refresh'),
            headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
            body: jsonEncode({'refresh_token': current.refreshToken}),
          )
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final session = ApiSession.fromResponse(Map<String, dynamic>.from(jsonDecode(res.body) as Map));
        await sessions.save(session);
        return session;
      }
      if (res.statusCode == 401) await sessions.clear();
      return null;
    } catch (_) {
      // Offline: keep the old token; the call itself will report the connection problem.
      return current;
    }
  }

  static Object? _tryDecode(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  static String? _message(Object? decoded) {
    if (decoded is Map && decoded['error'] is Map) {
      final m = (decoded['error'] as Map)['message'];
      if (m is String && m.isNotEmpty) return m;
    }
    return null;
  }
}
