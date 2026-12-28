import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/app_config.dart';
import '../network/api_client.dart';

typedef ReverbChannelFactory = WebSocketChannel Function(Uri uri);
typedef ReverbAuthProvider = Future<String?> Function(
  String socketId,
  String channelName,
);

/// Pure-Dart Laravel Reverb (Pusher Protocol v7) WebSocket client.
/// Works identically across Android, iOS, and Web.
class ReverbClient {
  ReverbClient({
    required this.channelName,
    required this.eventName,
    required this.onEvent,
    this.onConnectionChanged,
    this.authProvider,
    ReverbChannelFactory? channelFactory,
    this.pingInterval = const Duration(seconds: 25),
    this.reconnectDelay = const Duration(seconds: 4),
    String? appKey,
    String? host,
    int? port,
    bool? useTls,
  })  : _channelFactory = channelFactory ?? WebSocketChannel.connect,
        _appKey = appKey ?? AppConfig.reverbAppKey,
        _host = host ?? AppConfig.reverbHost,
        _port = port ?? AppConfig.reverbPort,
        _useTls = useTls ?? AppConfig.reverbUseTls;

  final String channelName;
  final String eventName;
  final void Function(Map<String, dynamic> payload) onEvent;
  final void Function(bool connected)? onConnectionChanged;
  final ReverbAuthProvider? authProvider;
  final ReverbChannelFactory _channelFactory;
  final Duration pingInterval;
  final Duration reconnectDelay;
  final String _appKey;
  final String _host;
  final int _port;
  final bool _useTls;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _pingTimer;
  Timer? _reconnectTimer;
  bool _disposed = false;
  bool _connected = false;
  int _reconnectAttempts = 0;

  bool get isConnected => _connected;

  Uri buildUri() {
    final scheme = _useTls ? 'wss' : 'ws';
    return Uri(
      scheme: scheme,
      host: _host,
      port: _port,
      path: '/app/$_appKey',
      queryParameters: const {
        'protocol': '7',
        'client': 'flutter',
        'version': '1.0.0',
        'flash': 'false',
      },
    );
  }

  void connect() {
    if (_disposed || _appKey.isEmpty) return;
    _cleanupSocket();

    try {
      final ws = _channelFactory(buildUri());
      _channel = ws;
      _subscription = ws.stream.listen(
        _handleMessage,
        onError: (_) => _handleDisconnect(),
        onDone: _handleDisconnect,
        cancelOnError: false,
      );
    } catch (_) {
      _handleDisconnect();
    }
  }

  Future<void> _handleMessage(dynamic raw) async {
    if (_disposed || raw == null) return;
    final Map<String, dynamic> envelope;
    try {
      final decoded = jsonDecode(raw.toString());
      if (decoded is! Map) return;
      envelope = Map<String, dynamic>.from(decoded);
    } catch (_) {
      return;
    }

    final event = envelope['event']?.toString() ?? '';
    final rawData = envelope['data'];

    if (event == 'pusher:connection_established') {
      final data = _decodeData(rawData);
      final socketId = data['socket_id']?.toString();
      if (socketId == null || socketId.isEmpty) return;

      _reconnectAttempts = 0;
      _startPingTimer();
      await _subscribe(socketId);
      return;
    }

    if (event == 'pusher_internal:subscription_succeeded') {
      _setConnected(true);
      return;
    }

    if (event == 'pusher:ping') {
      _send({'event': 'pusher:pong', 'data': <String, dynamic>{}});
      return;
    }

    if (event == 'pusher:pong') {
      return;
    }

    if (event == 'pusher:error') {
      return;
    }

    final targetChannel = envelope['channel']?.toString();
    if (targetChannel == channelName && _matchesEvent(event)) {
      final payload = _decodeData(rawData);
      onEvent(payload);
    }
  }

  bool _matchesEvent(String receivedEvent) {
    final normalizedExpected =
        eventName.startsWith('.') ? eventName.substring(1) : eventName;
    final normalizedReceived = receivedEvent.startsWith('.')
        ? receivedEvent.substring(1)
        : receivedEvent;
    return normalizedReceived == normalizedExpected;
  }

  Future<void> _subscribe(String socketId) async {
    if (_disposed) return;

    if (channelName.startsWith('private-')) {
      final provider = authProvider;
      if (provider == null) return;
      final auth = await provider(socketId, channelName);
      if (_disposed || auth == null || auth.isEmpty) return;

      _send({
        'event': 'pusher:subscribe',
        'data': {
          'channel': channelName,
          'auth': auth,
        },
      });
    } else {
      _send({
        'event': 'pusher:subscribe',
        'data': {
          'channel': channelName,
        },
      });
    }
  }

  Map<String, dynamic> _decodeData(dynamic rawData) {
    if (rawData is Map<String, dynamic>) return rawData;
    if (rawData is Map) return Map<String, dynamic>.from(rawData);
    if (rawData is String && rawData.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawData);
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }
    return <String, dynamic>{};
  }

  void _send(Map<String, dynamic> message) {
    if (_disposed || _channel == null) return;
    try {
      _channel!.sink.add(jsonEncode(message));
    } catch (_) {}
  }

  void _startPingTimer() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(pingInterval, (_) {
      _send({'event': 'pusher:ping', 'data': <String, dynamic>{}});
    });
  }

  void _handleDisconnect() {
    _setConnected(false);
    _cleanupSocket();
    if (_disposed) return;

    _reconnectAttempts++;
    final multiplier = _reconnectAttempts.clamp(1, 5);
    final delay = Duration(
      milliseconds: reconnectDelay.inMilliseconds * multiplier,
    );
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, connect);
  }

  void _setConnected(bool value) {
    if (_connected == value) return;
    _connected = value;
    onConnectionChanged?.call(value);
  }

  void _cleanupSocket() {
    _pingTimer?.cancel();
    _pingTimer = null;
    _subscription?.cancel();
    _subscription = null;
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _cleanupSocket();
    _connected = false;
  }
}

class ReverbFactory {
  ReverbFactory(this._apiClient);

  final ApiClient _apiClient;

  ReverbClient createTicketClient({
    required String ticketUuid,
    required void Function(Map<String, dynamic> payload) onTicketUpdated,
    void Function(bool connected)? onConnectionChanged,
  }) {
    return ReverbClient(
      channelName: 'ticket.$ticketUuid',
      eventName: 'ticket.updated',
      onEvent: onTicketUpdated,
      onConnectionChanged: onConnectionChanged,
    );
  }

  ReverbClient createShopClient({
    required int shopId,
    required void Function(Map<String, dynamic> payload) onQueueUpdated,
    void Function(bool connected)? onConnectionChanged,
  }) {
    return ReverbClient(
      channelName: 'private-shop.$shopId',
      eventName: 'queue.updated',
      onEvent: onQueueUpdated,
      onConnectionChanged: onConnectionChanged,
      authProvider: (socketId, channelName) async {
        try {
          final res = await _apiClient.post(
            '/broadcasting/auth',
            auth: true,
            data: {
              'socket_id': socketId,
              'channel_name': channelName,
            },
          );
          return res['auth']?.toString();
        } catch (_) {
          return null;
        }
      },
    );
  }
}

final reverbFactoryProvider = Provider<ReverbFactory>((ref) {
  return ReverbFactory(ref.watch(apiClientProvider));
});
