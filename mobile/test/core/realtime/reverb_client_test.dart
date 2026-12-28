import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:virtual_queue_mobile/core/realtime/reverb_client.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _FakeWebSocketSink implements WebSocketSink {
  _FakeWebSocketSink(this._controller);

  final StreamController<dynamic> _controller;
  final List<Map<String, dynamic>> sentMessages = [];
  bool closed = false;

  @override
  void add(dynamic data) {
    final decoded = jsonDecode(data.toString()) as Map<String, dynamic>;
    sentMessages.add(decoded);
    _controller.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<dynamic> addStream(Stream<dynamic> stream) =>
      _controller.addStream(stream);

  @override
  Future<dynamic> close([int? closeCode, String? closeReason]) async {
    closed = true;
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }

  @override
  Future<dynamic> get done => _controller.done;
}

class _FakeWebSocketChannel extends StreamChannelMixin<dynamic>
    implements WebSocketChannel {
  _FakeWebSocketChannel()
      : incoming = StreamController<dynamic>.broadcast(),
        outgoing = StreamController<dynamic>.broadcast() {
    _sink = _FakeWebSocketSink(outgoing);
  }

  final StreamController<dynamic> incoming;
  final StreamController<dynamic> outgoing;
  late final _FakeWebSocketSink _sink;

  @override
  Stream<dynamic> get stream => incoming.stream;

  @override
  WebSocketSink get sink => _sink;

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;

  @override
  Future<void> get ready => Future<void>.value();

  List<Map<String, dynamic>> get sentMessages => _sink.sentMessages;
}

void main() {
  group('ReverbClient', () {
    test('subscribes to public channel and dispatches ticket.updated events',
        () async {
      final fakeWs = _FakeWebSocketChannel();
      final received = <Map<String, dynamic>>[];
      final states = <bool>[];

      final client = ReverbClient(
        channelName: 'ticket.abc-123',
        eventName: 'ticket.updated',
        appKey: 'test-key',
        host: 'localhost',
        port: 8080,
        useTls: false,
        channelFactory: (_) => fakeWs,
        onEvent: received.add,
        onConnectionChanged: states.add,
      );

      expect(
        client.buildUri().toString(),
        'ws://localhost:8080/app/test-key?protocol=7&client=flutter&version=1.0.0&flash=false',
      );

      client.connect();

      // Server sends connection_established
      fakeWs.incoming.add(
        jsonEncode({
          'event': 'pusher:connection_established',
          'data': jsonEncode({'socket_id': '123.456', 'activity_timeout': 30}),
        }),
      );
      await Future<void>.delayed(Duration.zero);

      expect(fakeWs.sentMessages.length, 1);
      expect(fakeWs.sentMessages.first['event'], 'pusher:subscribe');
      expect(
        (fakeWs.sentMessages.first['data'] as Map)['channel'],
        'ticket.abc-123',
      );

      // Subscription succeeded
      fakeWs.incoming.add(
        jsonEncode({
          'event': 'pusher_internal:subscription_succeeded',
          'channel': 'ticket.abc-123',
          'data': '{}',
        }),
      );
      await Future<void>.delayed(Duration.zero);
      expect(states, [true]);
      expect(client.isConnected, isTrue);

      // Server broadcasts ticket.updated with stringified JSON data
      fakeWs.incoming.add(
        jsonEncode({
          'event': 'ticket.updated',
          'channel': 'ticket.abc-123',
          'data': jsonEncode({
            'ticket': {'uuid': 'abc-123', 'status': 'called', 'position': 0},
          }),
        }),
      );
      await Future<void>.delayed(Duration.zero);

      expect(received.length, 1);
      expect((received.first['ticket'] as Map)['status'], 'called');

      // Server ping -> client replies pong
      fakeWs.incoming.add(jsonEncode({'event': 'pusher:ping', 'data': {}}));
      await Future<void>.delayed(Duration.zero);
      expect(fakeWs.sentMessages.last['event'], 'pusher:pong');

      client.dispose();
      await fakeWs.incoming.close();
    });

    test('authorizes private shop channel before subscribing', () async {
      final fakeWs = _FakeWebSocketChannel();
      String? authSocketId;
      String? authChannelName;

      final client = ReverbClient(
        channelName: 'private-shop.42',
        eventName: 'queue.updated',
        appKey: 'test-key',
        host: 'localhost',
        port: 8080,
        useTls: false,
        channelFactory: (_) => fakeWs,
        onEvent: (_) {},
        authProvider: (socketId, channelName) async {
          authSocketId = socketId;
          authChannelName = channelName;
          return 'test-key:signed-signature';
        },
      );

      client.connect();

      fakeWs.incoming.add(
        jsonEncode({
          'event': 'pusher:connection_established',
          'data': jsonEncode({'socket_id': '999.111'}),
        }),
      );
      await Future<void>.delayed(Duration.zero);

      expect(authSocketId, '999.111');
      expect(authChannelName, 'private-shop.42');
      expect(fakeWs.sentMessages.length, 1);
      final data = fakeWs.sentMessages.first['data'] as Map;
      expect(data['channel'], 'private-shop.42');
      expect(data['auth'], 'test-key:signed-signature');

      client.dispose();
      await fakeWs.incoming.close();
    });
  });
}
