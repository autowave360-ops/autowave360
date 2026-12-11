import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../core/errors/app_exception.dart';

/// The API's one WebSocket (`/api/v1/realtime`), shared by every screen.
///
/// `channel(name)` gives a stream that first emits the current state, then every change.
/// When the socket drops (lost signal, server restart, expired token) it reconnects with a
/// fresh token and subscribes again, and the fresh snapshot covers anything missed meanwhile.
class ApiRealtime {
  ApiRealtime(this.baseUrl, this._token);

  final String baseUrl;
  final Future<String?> Function() _token;

  final _channels = <String, StreamController<Object?>>{};
  WebSocketChannel? _socket;
  StreamSubscription<dynamic>? _socketSub;
  Timer? _retry;
  int _attempts = 0;
  bool _connecting = false;

  /// Current state, then each change. Errors with an [AppException] if the server refuses.
  Stream<Object?> channel(String name) {
    final existing = _channels[name];
    if (existing != null) return existing.stream;

    late final StreamController<Object?> controller;
    controller = StreamController<Object?>.broadcast(
      onListen: () => _send({'type': 'subscribe', 'channel': name}),
      onCancel: () {
        _channels.remove(name);
        _send({'type': 'unsubscribe', 'channel': name});
        controller.close();
        if (_channels.isEmpty) _disconnect();
      },
    );
    _channels[name] = controller;
    _ensureConnected();
    return controller.stream;
  }

  /// Signing out: drop every subscription and the connection.
  void close() {
    for (final c in _channels.values) {
      c.close();
    }
    _channels.clear();
    _disconnect();
  }

  Future<void> _ensureConnected() async {
    if (_socket != null || _connecting || _channels.isEmpty) return;
    _connecting = true;
    try {
      final token = await _token();
      if (token == null) return; // signed out: nothing to listen for
      final socket = WebSocketChannel.connect(_socketUri(token));
      await socket.ready;
      _socket = socket;
      _attempts = 0;
      _socketSub = socket.stream.listen(_onMessage, onDone: _onDropped, onError: (_) => _onDropped());
      for (final name in _channels.keys) {
        _send({'type': 'subscribe', 'channel': name});
      }
    } catch (_) {
      _scheduleRetry();
    } finally {
      _connecting = false;
    }
  }

  Uri _socketUri(String token) {
    final http = Uri.parse(baseUrl);
    return http.replace(
      scheme: http.scheme == 'https' ? 'wss' : 'ws',
      path: '/api/v1/realtime',
      queryParameters: {'access_token': token},
    );
  }

  void _onMessage(dynamic raw) {
    final Map<String, dynamic> m;
    try {
      m = Map<String, dynamic>.from(jsonDecode(raw as String) as Map);
    } catch (_) {
      return;
    }
    final controller = _channels[m['channel']];
    if (controller == null || controller.isClosed) return;
    switch (m['type']) {
      case 'subscribed' || 'event':
        controller.add(m['data']);
      case 'error':
        controller.addError(AppException((m['message'] as String?) ?? 'Live updates aren\'t available.'));
    }
  }

  void _onDropped() {
    _socketSub?.cancel();
    _socketSub = null;
    _socket = null;
    _scheduleRetry();
  }

  /// 1 s, 2 s, 4 s ... up to 15 s between attempts, while anyone is still listening.
  void _scheduleRetry() {
    if (_channels.isEmpty || _retry != null) return;
    final seconds = [1, 2, 4, 8, 15][_attempts.clamp(0, 4)];
    _attempts++;
    _retry = Timer(Duration(seconds: seconds), () {
      _retry = null;
      _ensureConnected();
    });
  }

  void _send(Map<String, String> message) {
    try {
      _socket?.sink.add(jsonEncode(message));
    } catch (_) {
      // Not connected: subscriptions are sent again on reconnect.
    }
  }

  void _disconnect() {
    _retry?.cancel();
    _retry = null;
    _socketSub?.cancel();
    _socketSub = null;
    _socket?.sink.close();
    _socket = null;
  }
}
