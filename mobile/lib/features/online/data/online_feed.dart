import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'online.dart';

class OnlineFeed {
  OnlineFeed(
    this.repository,
    this.onRefresh, {
    this.gameId,
    this.onConnection,
  }) {
    _poll = Timer.periodic(const Duration(seconds: 15), (_) => onRefresh());
    unawaited(_connect());
  }

  final OnlineRepository repository;
  final void Function() onRefresh;
  final String? gameId;
  final void Function(bool)? onConnection;
  late final Timer _poll;
  Timer? _retry;
  WebSocketChannel? _socket;
  StreamSubscription<dynamic>? _subscription;
  bool _disposed = false;
  int _attempt = 0;
  int _version = 0;

  Future<void> _connect() async {
    try {
      final socket = await repository.subscribe();
      if (_disposed) {
        unawaited(socket.sink.close());
        return;
      }
      _socket = socket;
      _subscription = socket.stream.listen(
        (raw) {
          final event = jsonDecode(raw as String);
          if (event case {'type': 'couple.changed'}) {
            onRefresh();
          } else if (event case {
            'gameId': final String id,
            'version': final int version,
          }) {
            if (gameId == null || (gameId == id && version > _version)) {
              if (gameId != null) _version = version;
              onRefresh();
            }
          }
        },
        onError: (Object _) => _reconnect(),
        onDone: _reconnect,
      );
      await socket.ready;
      if (!_disposed && _socket == socket) {
        _attempt = 0;
        onConnection?.call(true);
        onRefresh();
      }
    } catch (_) {
      _reconnect();
    }
  }

  void _reconnect() {
    if (_disposed || _retry != null) return;
    onConnection?.call(false);
    unawaited(_subscription?.cancel());
    unawaited(_socket?.sink.close().catchError((Object _) {}));
    _socket = null;
    final delay = Duration(
      milliseconds: (500 << min(_attempt++, 5)) + Random().nextInt(300),
    );
    _retry = Timer(delay, () {
      _retry = null;
      unawaited(_connect());
    });
  }

  void dispose() {
    _disposed = true;
    _poll.cancel();
    _retry?.cancel();
    unawaited(_subscription?.cancel());
    unawaited(_socket?.sink.close().catchError((Object _) {}));
  }
}
