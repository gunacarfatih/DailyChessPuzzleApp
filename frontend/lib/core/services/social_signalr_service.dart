import 'dart:async';

import 'package:signalr_netcore/signalr_client.dart';

import '../../features/friendship/models/social_notification.dart';
import '../../features/messaging/models/messaging_event.dart';
import '../constants/api_constants.dart';
import '../network/api_client.dart';
import '../storage/auth_storage.dart';

class SocialSignalRService {
  SocialSignalRService._();

  static final instance = SocialSignalRService._();

  final _notifications = StreamController<SocialNotification>.broadcast();

  final _restored = StreamController<void>.broadcast();

  final _messagingEvents =
      StreamController<MessagingEvent>.broadcast();

  Stream<MessagingEvent> get messagingEvents =>
      _messagingEvents.stream;

  Stream<SocialNotification> get notifications => _notifications.stream;

  Stream<void> get connectionRestored => _restored.stream;

  HubConnection? _connection;

  Timer? _timer;

  int? _generation;

  HubConnection? _heartbeatOwner;

  Future<void> _queue = Future<void>.value();

  bool get isConnected => _connection?.state == HubConnectionState.Connected;

  bool _isCurrent(HubConnection connection, int generation) {
    return identical(_connection, connection) &&
        _generation == generation &&
        AuthStorage.instance.isCurrentGeneration(generation);
  }

  Future<void> _enqueue(Future<void> Function() operation) {
    final result = _queue.then((_) => operation());

    _queue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return result;
  }

  Future<void> connect(int generation) {
    return _enqueue(() async {
      if (!AuthStorage.instance.isCurrentGeneration(generation)) {
        return;
      }

      if (_generation == generation && _connection != null) {
        await _tick(_connection!, generation);
        return;
      }

      await _disconnectInternal();

      if (!AuthStorage.instance.isCurrentGeneration(generation)) {
        return;
      }

      _generation = generation;

      final connection = HubConnectionBuilder()
          .withUrl(
            '${ApiConstants.baseUrl}/hubs/social',
            options: HttpConnectionOptions(
              accessTokenFactory: () =>
                  ApiClient.getSignalRAccessToken(generation),
            ),
          )
          .withAutomaticReconnect()
          .build();

      _connection = connection;

      connection.on('SocialChanged', (arguments) {
        if (!_isCurrent(connection, generation)) return;

        if (arguments == null || arguments.isEmpty) return;

        final payload = arguments.first;

        if (payload is! Map) return;

        try {
          final notification = SocialNotification.fromJson(
            Map<String, dynamic>.from(payload),
          );

          _notifications.add(notification);
        } catch (_) {
          // Invalid notifications must not interrupt the connection.
        }
      });

      connection.on('MessagingChanged', (arguments) {
        if (!_isCurrent(connection, generation)) return;

        if (arguments == null || arguments.isEmpty) return;

        final payload = arguments.first;

        if (payload is! Map) return;

        try {
          final event = MessagingEvent.fromJson(
            Map<String, dynamic>.from(payload),
          );

          _messagingEvents.add(event);
        } catch (_) {
          // Invalid messaging events must not interrupt the connection.
        }
      });

      connection.onreconnected(({connectionId}) {
        if (!_isCurrent(connection, generation)) return;

        _restored.add(null);
      });

      connection.onclose(({error}) {
        // The periodic recovery loop handles exhausted reconnects.
      });

      _timer = Timer.periodic(const Duration(seconds: 30), (_) {
        unawaited(_tick(connection, generation));
      });

      await _tick(connection, generation);
    });
  }

  Future<void> _tick(HubConnection connection, int generation) async {
    if (!_isCurrent(connection, generation)) return;

    if (identical(_heartbeatOwner, connection)) return;

    _heartbeatOwner = connection;

    try {
      if (connection.state == HubConnectionState.Disconnected) {
        await connection.start();

        if (!_isCurrent(connection, generation)) {
          await connection.stop();
          return;
        }

        _restored.add(null);
      }

      if (_isCurrent(connection, generation) &&
          connection.state == HubConnectionState.Connected) {
        await connection.invoke('Heartbeat');
      }
    } catch (_) {
      // Temporary connection failures are retried on the next tick.
    } finally {
      if (identical(_heartbeatOwner, connection)) {
        _heartbeatOwner = null;
      }
    }
  }

  Future<void> disconnect() {
    return _enqueue(_disconnectInternal);
  }

  Future<void> _disconnectInternal() async {
    _timer?.cancel();
    _timer = null;

    final connection = _connection;

    _connection = null;
    _generation = null;

    if (connection == null) return;

    try {
      await connection.stop();
    } catch (_) {
      // Local connection ownership has already been cleared.
    }
  }
}
