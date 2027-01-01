import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../../core/network/api_client.dart';

/// Thin-signal WebSocket client listening for `SYNC_REQUIRED` wake-up messages.
/// Automatically ignores self-originating signals and reconnects with backoff.
class PlannerWsClient {
  final VoidCallback onRemoteSyncRequired;

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _reconnectTimer;
  String? _localDeviceId;
  bool _disposed = false;
  int _attempt = 0;

  PlannerWsClient({required this.onRemoteSyncRequired});

  Future<void> connect() async {
    if (_disposed) return;
    final token = ApiClient.getAuthToken();
    if (token == null || token.isEmpty) {
      return;
    }
    _localDeviceId = await ApiClient.getOrCreateDeviceId();

    final uri = _buildWsUri(token, _localDeviceId!);
    _disconnectSocketOnly();

    try {
      _channel = WebSocketChannel.connect(uri);
      _subscription = _channel!.stream.listen(
        (message) {
          _attempt = 0;
          _handleMessage(message);
        },
        onError: (_) => _scheduleReconnect(),
        onDone: () => _scheduleReconnect(),
        cancelOnError: true,
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _handleMessage(dynamic message) {
    try {
      final decoded = jsonDecode(message.toString());
      if (decoded is Map<String, dynamic> && decoded['type'] == 'SYNC_REQUIRED') {
        final origin = decoded['origin_device_id']?.toString();
        if (origin != null && origin != _localDeviceId) {
          onRemoteSyncRequired();
        }
      }
    } catch (_) {}
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _reconnectTimer?.cancel();
    final delaySec = (2 << _attempt.clamp(0, 5));
    _attempt = (_attempt + 1).clamp(0, 6);
    _reconnectTimer = Timer(Duration(seconds: delaySec), () {
      if (!_disposed) {
        connect();
      }
    });
  }

  void _disconnectSocketOnly() {
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _disconnectSocketOnly();
  }

  static Uri _buildWsUri(String token, String deviceId) {
    final httpUri = Uri.parse(ApiClient.baseUrl);
    final scheme = httpUri.scheme == 'https' ? 'wss' : 'ws';
    return Uri(
      scheme: scheme,
      host: httpUri.host,
      port: httpUri.hasPort ? httpUri.port : null,
      path: '/api/v1/planner/ws',
      queryParameters: {
        'token': token,
        'device_id': deviceId,
      },
    );
  }
}
