import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/models/api_response.dart';
import '../../../core/storage/auth_storage.dart';
import '../models/rush_move_request.dart';
import '../models/rush_session.dart';
import '../services/rush_api_service.dart';
import '../services/rush_session_storage.dart';

class RushProvider extends ChangeNotifier {
  RushProvider({
    required this._clientId,
    required this._ownerKey,
    RushSessionStorage? storage,
    RushApiService? api,
    DateTime Function()? clock,
  }) : _storage = storage ?? const RushSessionStorage(),
       _api = api ?? RushApiService(),
       _clock = clock ?? DateTime.now,
       _authGeneration = AuthStorage.instance.sessionGeneration;

  final String _clientId;
  final String _ownerKey;
  final RushSessionStorage _storage;

  bool _restoring = false;
  bool _recoveryBlocked = false;

  bool get isRestoring => _restoring;
  bool get recoveryBlocked => _recoveryBlocked;

  Future<void> restore() async {
    if (_disposed || _restoring || _busy || !_authIsCurrent) {
      return;
    }

    _restoring = true;
    _recoveryBlocked = false;
    _notify();

    try {
      final id = await _storage.read(_ownerKey);

      if (_disposed || !_authIsCurrent) return;

      if (id != null && id.isNotEmpty) {
        final pending = await _storage.readPending(_ownerKey, id);

        if (_disposed || !_authIsCurrent) return;

        _pendingMove = pending;

        final recovered = await recover(id);

        if (_disposed || !_authIsCurrent) return;

        _recoveryBlocked = !recovered && _error != null;

        if (recovered && hasPendingMove && isActive) {
          await retryPendingMove();
        }
      } else {
        await _storage.clearPending(_ownerKey);
      }
    } catch (error) {
      if (!_disposed && _authIsCurrent) {
        _error = error;
        _recoveryBlocked = true;
      }
    } finally {
      _restoring = false;
      _notify();
    }
  }

  Future<void> _persistSession(RushSession session) async {
    if (_disposed || !_authIsCurrent) return;

    if (session.status.isCompleted) {
      await _storage.clear(_ownerKey);
    } else {
      await _storage.save(_ownerKey, session.sessionId);
    }
  }

  final RushApiService _api;
  final DateTime Function() _clock;
  final int _authGeneration;

  RushSession? _session;
  RushMoveRequest? _pendingMove;
  Timer? _timer;
  CancelToken? _cancelToken;

  bool _busy = false;
  bool _disposed = false;
  Object? _error;
  String? _errorCode;

  RushSession? get session => _authIsCurrent ? _session : null;
  bool get isBusy => _busy;
  Object? get error => _error;
  String? get errorCode => _errorCode;
  bool get hasPendingMove => _pendingMove != null;

  bool get _authIsCurrent =>
      AuthStorage.instance.sessionGeneration == _authGeneration;

  bool get isActive => _authIsCurrent && (_session?.status.isActive ?? false);

  bool get isCompleted =>
      _authIsCurrent && (_session?.status.isCompleted ?? false);

  int get score => session?.score ?? 0;
  int get wrongMoves => session?.wrongMoves ?? 0;

  int get remainingSeconds {
    final current = session;

    if (current == null || current.status.isCompleted) {
      return 0;
    }

    final milliseconds = current.deadlineUtc
        .difference(_clock().toUtc())
        .inMilliseconds;

    return milliseconds <= 0 ? 0 : (milliseconds / 1000).ceil();
  }

  bool get canMove =>
      !_disposed &&
      _authIsCurrent &&
      !_busy &&
      !_restoring &&
      !_recoveryBlocked &&
      !hasPendingMove &&
      isActive &&
      remainingSeconds > 0 &&
      _session?.puzzle != null;

  Future<bool> start(int durationSeconds) async {
    if (_disposed || !_authIsCurrent || _busy) {
      return false;
    }

    if (durationSeconds != 180 && durationSeconds != 300) {
      _errorCode = 'INVALID_RUSH_DURATION';
      _error = StateError(_errorCode!);
      _notify();
      return false;
    }

    if (isActive || hasPendingMove || _restoring || _recoveryBlocked) {
      return false;
    }

    return _execute(
      (token) => _api.start(
        durationSeconds: durationSeconds,
        clientId: _clientId,
        cancelToken: token,
      ),
    );
  }

  Future<bool> recover(String sessionId) async {
    final current = _session;

    if (current != null &&
        current.sessionId != sessionId &&
        (isActive || hasPendingMove)) {
      return false;
    }

    return _execute(
      (token) => _api.getSession(
        sessionId: sessionId,
        clientId: _clientId,
        cancelToken: token,
      ),
      recovering: true,
      expectedSessionId: sessionId,
      onAccepted: () {
        final pending = _pendingMove;
        final incoming = _session;

        if (pending != null &&
            incoming != null &&
            (incoming.version > pending.version ||
                incoming.status.isCompleted)) {
          _pendingMove = null;
        }
      },
    );
  }

  Future<bool> abandon() async {
    final current = session;
    if (current == null || !isActive || _restoring) return false;
    return _execute(
      (token) => _api.abandon(
        sessionId: current.sessionId,
        clientId: _clientId,
        cancelToken: token,
      ),
      expectedSessionId: current.sessionId,
      requireTerminal: true,
      onAccepted: () => _pendingMove = null,
    );
  }

  Future<bool> refresh() async {
    final current = _session;

    if (current == null) {
      return false;
    }

    return recover(current.sessionId);
  }

  Future<bool> submitMove(String move) async {
    if (!canMove) {
      return false;
    }

    if (!RegExp(r'^[a-h][1-8][a-h][1-8][qrbn]?$').hasMatch(move)) {
      return false;
    }

    final current = _session!;
    final puzzle = current.puzzle!;

    _pendingMove = RushMoveRequest(
      operationId: _newOperationId(),
      puzzleId: puzzle.puzzleId,
      version: current.version,
      move: move,
    );

    return retryPendingMove();
  }

  Future<bool> retryPendingMove() async {
    final current = _session;
    final request = _pendingMove;

    if (current == null ||
        request == null ||
        _busy ||
        _disposed ||
        !_authIsCurrent) {
      return false;
    }

    final accepted = await _execute(
      (token) async {
        await _storage.savePending(_ownerKey, current.sessionId, request);

        if (_disposed || !_authIsCurrent) {
          throw StateError('AUTH_SESSION_CHANGED');
        }

        return _api.submitMove(
          sessionId: current.sessionId,
          clientId: _clientId,
          request: request,
          cancelToken: token,
        );
      },
      expectedSessionId: current.sessionId,
      onAccepted: () => _pendingMove = null,
    );

    if (!accepted &&
        !_disposed &&
        _authIsCurrent &&
        (_errorCode == 'RUSH_SESSION_COMPLETED' ||
            _errorCode == 'RUSH_TIME_EXPIRED')) {
      await refresh();
    }

    return accepted;
  }

  Future<bool> _execute(
    Future<ApiResponse<RushSession>> Function(CancelToken) operation, {
    String? expectedSessionId,
    bool requireTerminal = false,
    bool recovering = false,
    VoidCallback? onAccepted,
  }) async {
    if (_disposed || _busy || !_authIsCurrent) {
      return false;
    }

    _busy = true;
    _error = null;
    _errorCode = null;

    final token = CancelToken();
    _cancelToken = token;

    _notify();

    try {
      final response = await operation(token);

      if (_disposed || !_authIsCurrent) {
        return false;
      }

      final incoming = response.data;

      if (!response.success || incoming == null) {
        if (recovering &&
            response.status == 404 &&
            response.errorCode == 'RUSH_SESSION_NOT_FOUND') {
          if (await _storage.read(_ownerKey) == expectedSessionId &&
              !_disposed &&
              _authIsCurrent) {
            await _storage.clear(_ownerKey);
          }
          _timer?.cancel();
          _session = null;
          _pendingMove = null;
          _recoveryBlocked = false;
          return false;
        }
        _errorCode = response.errorCode;
        _error = response;
        return false;
      }

      if (expectedSessionId != null &&
          incoming.sessionId != expectedSessionId) {
        throw const FormatException('Unexpected Rush session identifier.');
      }

      if (requireTerminal && incoming.status.isActive) {
        throw const FormatException('Expected a terminal Rush session.');
      }
      final previous = _session;

      if (previous != null &&
          previous.sessionId == incoming.sessionId &&
          incoming.version < previous.version) {
        throw const FormatException('Stale Rush session response.');
      }

      _session = incoming;
      onAccepted?.call();
      _syncTimer();

      try {
        await _persistSession(incoming);

        if (_pendingMove == null) {
          await _storage.clearPending(_ownerKey);
        }
      } catch (error) {
        if (!_disposed && _authIsCurrent) {
          _error = error;
        }
      }

      return !_disposed && _authIsCurrent;
    } catch (error) {
      if (!_disposed && _authIsCurrent) {
        _error = error;
      }

      return false;
    } finally {
      _cancelToken = null;
      _busy = false;

      if (!_authIsCurrent) {
        _timer?.cancel();
        _timer = null;
        _session = null;
        _pendingMove = null;
        _error = null;
        _errorCode = 'AUTH_SESSION_CHANGED';
      }

      _notify();
    }
  }

  void _syncTimer() {
    _timer?.cancel();
    _timer = null;

    if (!isActive || remainingSeconds == 0) {
      return;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed || !_authIsCurrent) {
        timer.cancel();
        return;
      }

      if (!isActive || remainingSeconds == 0) {
        timer.cancel();
        _timer = null;
      }

      _notify();
    });
  }

  String _newOperationId() {
    final random = Random.secure();

    final bytes = List<int>.generate(16, (_) => random.nextInt(256));

    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();

    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _cancelToken?.cancel('Rush provider disposed');
    super.dispose();
  }
}
