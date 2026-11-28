import 'dart:async';
import 'dart:developer' as dev;
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb, VoidCallback;
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../utils/constants.dart';
import 'auth_service.dart';

class SocketService {
  /// Protocol-level pings so half-open sockets close instead of looking connected.
  static const pingInterval = Duration(seconds: 30);

  /// If no application message arrives for this long while "connected", force
  /// reconnect. Large fleets normally push far more often than this.
  static const staleAfter = Duration(minutes: 2);

  final _messageController = StreamController<dynamic>.broadcast();
  Stream<dynamic> get stream => _messageController.stream;

  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _reconnectTimer;
  Timer? _staleTimer;

  bool _disposed = false;
  bool _connected = false;
  int _reconnectAttempts = 0;
  DateTime? lastMessageTime;
  DateTime? _connectedAt;

  bool get isConnected => _connected;

  /// Connected but no message for [staleAfter] (or never received one).
  bool get isStale {
    if (!_connected) return false;
    final last = lastMessageTime ?? _connectedAt;
    if (last == null) return false;
    return DateTime.now().difference(last) >= staleAfter;
  }

  VoidCallback? onStatusChanged;

  Future<bool> connect() async {
    if (_disposed || kIsWeb) return false;

    var wsUrl = String.fromEnvironment('WEBSOCKET_URL');
    if (wsUrl.isEmpty) {
      final base = traccarBaseUrl;
      if (base.isEmpty) return false;
      final wsScheme = base.startsWith('https') ? 'wss' : 'ws';
      wsUrl = '${base.replaceFirst(RegExp('^https?'), wsScheme)}/api/socket';
    }

    try {
      final cookie = await AuthService().getCookie();
      final headers = <String, dynamic>{};
      if (cookie != null && cookie.isNotEmpty) headers['Cookie'] = cookie;

      await _tearDownChannel();

      _channel = IOWebSocketChannel.connect(
        Uri.parse(wsUrl),
        headers: headers,
        pingInterval: pingInterval,
      );
      _sub = _channel!.stream.listen(
        (message) {
          lastMessageTime = DateTime.now();
          _messageController.add(message);
        },
        onError: (e) {
          dev.log('[WS] Error: $e', name: 'WS');
          _setConnected(false);
          _scheduleReconnect();
        },
        onDone: () {
          dev.log('[WS] Closed', name: 'WS');
          _setConnected(false);
          _scheduleReconnect();
        },
      );

      _reconnectAttempts = 0;
      _connectedAt = DateTime.now();
      _setConnected(true);
      _startStaleWatchdog();
      dev.log('[WS] Connected to $wsUrl', name: 'TraccarWS');
      return true;
    } catch (e) {
      dev.log('[WS] Connection error: $e', name: 'TraccarWS', level: 1000);
      _channel = null;
      _setConnected(false);
      _scheduleReconnect();
      return false;
    }
  }

  void _startStaleWatchdog() {
    _staleTimer?.cancel();
    _staleTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_disposed || !_connected) return;
      if (!isStale) return;
      final last = lastMessageTime ?? _connectedAt;
      dev.log(
        '[WS] Stale connection (last message ${last?.toIso8601String()}); reconnecting',
        name: 'WS',
      );
      _setConnected(false);
      _scheduleReconnect();
    });
  }

  void _setConnected(bool value) {
    if (_connected == value) return;
    _connected = value;
    if (!value) _staleTimer?.cancel();
    onStatusChanged?.call();
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _reconnectTimer?.cancel();
    final seconds = min(30, pow(2, _reconnectAttempts).toInt());
    _reconnectAttempts++;
    dev.log(
      '[WS] Reconnecting in ${seconds}s (attempt $_reconnectAttempts)',
      name: 'WS',
    );
    _reconnectTimer = Timer(Duration(seconds: seconds), () async {
      if (_disposed) return;
      await _tearDownChannel();
      await connect();
    });
  }

  Future<void> _tearDownChannel() async {
    await _sub?.cancel();
    _sub = null;
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }

  Future<void> close() async {
    _disposed = true;
    _reconnectTimer?.cancel();
    _staleTimer?.cancel();
    await _tearDownChannel();
    await _messageController.close();
  }
}
