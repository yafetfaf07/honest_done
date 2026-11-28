import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// A reminder pushed by the backend for a task that is about to start.
class RealtimeTaskReminder {
  const RealtimeTaskReminder({
    required this.taskId,
    required this.title,
    required this.message,
    required this.scheduleTime,
    required this.timestamp,
  });

  final String taskId;
  final String title;
  final String message;

  /// The task's scheduled start. The backend sends UTC, so this is converted to
  /// the device's zone on arrival.
  final DateTime scheduleTime;

  /// When the server emitted the reminder.
  final DateTime timestamp;

  factory RealtimeTaskReminder.fromJson(Map<String, dynamic> json) {
    return RealtimeTaskReminder(
      taskId: json['task_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      scheduleTime:
          DateTime.tryParse(json['schedule_time'] as String? ?? '')?.toLocal() ??
              DateTime.now(),
      timestamp:
          DateTime.tryParse(json['timestamp'] as String? ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }
}

/// Listens for task reminders over the backend's WebSocket.
///
/// This is the live-while-open channel only. The reminder that actually has to
/// arrive when the app is backgrounded or killed is an on-device alarm owned by
/// NotificationService, so nothing here raises a system notification and the
/// two paths cannot double-notify.
class RealtimeService {
  RealtimeService({required this.baseUrl, required this.readAccessToken});

  /// Same origin as the REST client, e.g. `http://127.0.0.1:8080`.
  final String baseUrl;

  /// Read per connect so a refreshed access token is picked up on reconnect.
  final Future<String?> Function() readAccessToken;

  final _reminders = StreamController<RealtimeTaskReminder>.broadcast();
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _retry;
  int _attempt = 0;
  bool _disposed = false;
  bool _wantConnection = false;

  /// Reminders received while the app is in the foreground.
  Stream<RealtimeTaskReminder> get reminders => _reminders.stream;

  bool get isConnected => _channel != null;

  /// The REST origin's WebSocket equivalent.
  ///
  /// Derived from [baseUrl] so `adb reverse` and the emulator override keep
  /// working with no extra configuration.
  Uri get endpoint {
    final uri = Uri.parse(baseUrl);
    return uri.replace(
      scheme: uri.scheme == 'https' ? 'wss' : 'ws',
      path: '/api/v1/ws',
      query: null,
    );
  }

  /// Opens the socket, retrying with a capped backoff.
  ///
  /// The endpoint sits behind AuthMiddleWare, which reads the bearer token from
  /// the Authorization header, so the token is sent as a header rather than a
  /// query parameter where it would end up in proxy logs.
  Future<void> connect() async {
    _wantConnection = true;
    _disposed = false;
    await _open();
  }

  Future<void> _open() async {
    if (_disposed || !_wantConnection) return;
    await _teardown();

    final token = await readAccessToken();
    if (token == null || token.isEmpty) {
      _scheduleRetry();
      return;
    }

    try {
      // IOWebSocketChannel rather than WebSocketChannel.connect because only the
      // former can set request headers, which the authenticated route needs.
      final channel = IOWebSocketChannel.connect(
        endpoint,
        headers: {'Authorization': 'Bearer $token'},
        connectTimeout: const Duration(seconds: 10),
      );
      await channel.ready;

      _channel = channel;
      _attempt = 0;
      _subscription = channel.stream.listen(
        _onMessage,
        onError: (Object error) {
          debugPrint('Realtime socket error: $error');
          _scheduleRetry();
        },
        onDone: _scheduleRetry,
        cancelOnError: true,
      );
    } catch (error) {
      debugPrint('Realtime connect failed: $error');
      _scheduleRetry();
    }
  }

  void _onMessage(dynamic raw) {
    if (raw is! String) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      if (decoded['type'] != 'task_reminder') return;
      _reminders.add(RealtimeTaskReminder.fromJson(decoded));
    } catch (error) {
      debugPrint('Ignoring malformed reminder: $error');
    }
  }

  /// Reconnects after a growing delay, capped at 30s so a backend that is down
  /// is not hammered and a brief blip still recovers quickly.
  void _scheduleRetry() {
    if (_disposed || !_wantConnection) return;
    _retry?.cancel();
    final delaySeconds = _attempt < 5 ? 1 << _attempt : 30;
    _attempt++;
    _retry = Timer(Duration(seconds: delaySeconds), _open);
  }

  Future<void> _teardown() async {
    _retry?.cancel();
    _retry = null;
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
  }

  /// Closes the socket on sign-out.
  Future<void> disconnect() async {
    _wantConnection = false;
    await _teardown();
  }

  Future<void> dispose() async {
    _disposed = true;
    await disconnect();
    await _reminders.close();
  }
}
