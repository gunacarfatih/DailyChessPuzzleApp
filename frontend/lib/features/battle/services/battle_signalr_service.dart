import 'dart:async';

import 'package:signalr_netcore/signalr_client.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/auth_storage.dart';

import '../models/battle.dart';

class BattleSignalRService {
  BattleSignalRService({required this.generation});

  final int generation;

  final _changes = StreamController<BattleChanged>.broadcast();

  final _restored = StreamController<void>.broadcast();

  HubConnection? _connection;
  Timer? _heartbeat;
  String? _matchId;
  String? _joinedMatchId;

  bool _disposed = false;
  bool _ticking = false;

  Future<void> _queue = Future.value();

  Stream<BattleChanged> get changes => _changes.stream;

  Stream<void> get connectionRestored => _restored.stream;

  bool get isConnected =>
      !_disposed && _connection?.state == HubConnectionState.Connected;

  bool get isJoined =>
      isConnected && _matchId != null && _joinedMatchId == _matchId;

  bool get _current =>
      !_disposed && AuthStorage.instance.sessionGeneration == generation;

  void _ensureCurrent() {
    if (!_current) {
      throw StateError('AUTH_SESSION_CHANGED');
    }
  }

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final next = _queue.then((_) => operation());

    _queue = next.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );

    return next;
  }

  BattleSession _parseSession(Object? raw) {
    if (raw is! Map) {
      throw const FormatException('Invalid Battle Hub response');
    }

    return BattleSession.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> connect() => _serialize(_connectInternal);

  Future<void> _connectInternal() async {
    _ensureCurrent();

    if (_connection == null) {
      final connection = HubConnectionBuilder()
          .withUrl(
            '${ApiConstants.baseUrl}/hubs/battle',
            options: HttpConnectionOptions(
              accessTokenFactory: () =>
                  ApiClient.getSignalRAccessToken(generation),
            ),
          )
          .withAutomaticReconnect()
          .build();

      _connection = connection;

      connection.on('BattleChanged', (arguments) {
        if (!_current ||
            !identical(_connection, connection) ||
            arguments == null ||
            arguments.isEmpty) {
          return;
        }

        final raw = arguments.first;

        if (raw is Map) {
          try {
            _changes.add(
              BattleChanged.fromJson(Map<String, dynamic>.from(raw)),
            );
          } catch (_) {
            _restored.add(null);
          }
        }
      });

      connection.onreconnected(({connectionId}) {
        if (!_current || !identical(_connection, connection)) {
          return;
        }

        _joinedMatchId = null;
        _restored.add(null);
      });

      connection.onclose(({error}) {
        if (identical(_connection, connection)) {
          _joinedMatchId = null;
        }
      });
    }

    final connection = _connection!;

    if (connection.state == HubConnectionState.Disconnected) {
      await connection.start();
    }

    _ensureCurrent();

    if (!isConnected) {
      throw StateError('BATTLE_HUB_NOT_CONNECTED');
    }

    _heartbeat ??= Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_tick()),
    );
  }

  Future<BattleSession> joinMatch(String matchId) {
    return _serialize(() async {
      _ensureCurrent();

      _matchId = matchId;

      await _connectInternal();

      final raw = await _connection!.invoke(
        'JoinMatch',
        args: <Object>[matchId],
      );

      _ensureCurrent();

      final session = _parseSession(raw);

      if (session.matchId != matchId) {
        throw const FormatException('Battle match mismatch');
      }

      _joinedMatchId = matchId;

      return session;
    });
  }

  Future<BattleSession> ready() {
    return _serialize(() async {
      _ensureCurrent();

      if (!isJoined) {
        throw StateError('BATTLE_HUB_NOT_JOINED');
      }

      final raw = await _connection!.invoke('Ready');

      _ensureCurrent();

      return _parseSession(raw);
    });
  }

  Future<BattleSession> getState() {
    return _serialize(() async {
      _ensureCurrent();

      if (!isJoined) {
        throw StateError('BATTLE_HUB_NOT_JOINED');
      }

      final raw = await _connection!.invoke('GetState');

      _ensureCurrent();

      return _parseSession(raw);
    });
  }

  Future<void> _tick() async {
    if (!_current || _ticking) {
      return;
    }

    _ticking = true;

    try {
      await _serialize(() async {
        _ensureCurrent();

        final wasConnected = isConnected;

        await _connectInternal();

        final matchId = _matchId;

        if (matchId != null && _joinedMatchId != matchId) {
          final raw = await _connection!.invoke(
            'JoinMatch',
            args: <Object>[matchId],
          );

          _ensureCurrent();

          final session = _parseSession(raw);

          if (session.matchId != matchId) {
            throw const FormatException('Battle match mismatch');
          }

          _joinedMatchId = matchId;

          _restored.add(null);
        } else if (isJoined) {
          await _connection!.invoke('Heartbeat');
        } else if (!wasConnected) {
          _restored.add(null);
        }
      });
    } catch (_) {
      _joinedMatchId = null;
    } finally {
      _ticking = false;
    }
  }

  Future<void> disconnect() {
    _heartbeat?.cancel();
    _heartbeat = null;

    return _serialize(() async {
      final connection = _connection;

      _connection = null;
      _matchId = null;
      _joinedMatchId = null;

      await connection?.stop();
    });
  }

  Future<void> dispose() async {
    if (_disposed) {
      return;
    }

    _disposed = true;

    try {
      await disconnect();
    } finally {
      await _changes.close();
      await _restored.close();
    }
  }
}
