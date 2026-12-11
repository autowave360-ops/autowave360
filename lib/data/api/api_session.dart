import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// The signed-in person's tokens, as the API's auth endpoints return them.
class ApiSession {
  final String accessToken;
  final String refreshToken;
  final DateTime accessExpiresAt;
  final String userId;
  final String? email;

  const ApiSession({
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
    required this.userId,
    this.email,
  });

  /// From `{ access_token, refresh_token, expires_in, user: { id, email } }`.
  factory ApiSession.fromResponse(Map<String, dynamic> m) {
    final user = Map<String, dynamic>.from(m['user'] as Map);
    return ApiSession(
      accessToken: m['access_token'] as String,
      refreshToken: m['refresh_token'] as String,
      accessExpiresAt: DateTime.now().add(Duration(seconds: (m['expires_in'] as num).toInt())),
      userId: user['id'] as String,
      email: user['email'] as String?,
    );
  }

  /// Refresh a little early, so a request never leaves with a token about to expire.
  bool get accessExpiringSoon => DateTime.now().isAfter(accessExpiresAt.subtract(const Duration(seconds: 60)));

  Map<String, dynamic> _toJson() => {
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'access_expires_at': accessExpiresAt.toIso8601String(),
        'user_id': userId,
        'email': email,
      };

  static ApiSession? _fromJson(Map<String, dynamic> j) {
    try {
      return ApiSession(
        accessToken: j['access_token'] as String,
        refreshToken: j['refresh_token'] as String,
        accessExpiresAt: DateTime.parse(j['access_expires_at'] as String),
        userId: j['user_id'] as String,
        email: j['email'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Keeps the session across app restarts and tells listeners who is signed in.
class ApiSessionStore {
  static const _key = 'autowave.api_session';

  ApiSession? _current;
  final _changes = StreamController<String?>.broadcast();

  ApiSession? get current => _current;

  /// The signed-in user id whenever it changes (null when signed out).
  Stream<String?> get userChanges => _changes.stream;

  Future<void> restore() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw != null) _current = ApiSession._fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      _current = null; // unreadable storage: just start signed out
    }
  }

  Future<void> save(ApiSession session) async {
    final changedUser = _current?.userId != session.userId;
    _current = session;
    try {
      await (await SharedPreferences.getInstance()).setString(_key, jsonEncode(session._toJson()));
    } catch (_) {
      // Still signed in for this run; they'll sign in again next launch.
    }
    if (changedUser) _changes.add(session.userId);
  }

  Future<void> clear() async {
    final hadUser = _current != null;
    _current = null;
    try {
      await (await SharedPreferences.getInstance()).remove(_key);
    } catch (_) {}
    if (hadUser) _changes.add(null);
  }
}
