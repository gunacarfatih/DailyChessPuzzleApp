import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/models/api_failure.dart';
import '../../../core/models/api_response.dart';
import '../../../core/storage/auth_storage.dart';

import '../models/battle.dart';
import '../models/battle_recovery_record.dart';
import '../services/battle_action_factory.dart';
import '../services/battle_api_service.dart';
import '../services/battle_recovery_storage.dart';
import '../services/battle_signalr_service.dart';

class BattleProvider extends ChangeNotifier {
  BattleProvider({
    required this.ownerKey,
    BattleApiService? api,
    BattleRecoveryStorage? storage,
    BattleActionFactory? actionFactory,
    BattleSignalRService? signalR,
  }) : _api = api ?? BattleApiService(),
       _storage = storage ?? const BattleRecoveryStorage(),
       _actions = actionFactory ?? BattleActionFactory(),
       _generation = AuthStorage.instance.sessionGeneration,
       _hub =
           signalR ??
           BattleSignalRService(
             generation: AuthStorage.instance.sessionGeneration,
           );

  final String ownerKey;
  final int _generation;

  final BattleApiService _api;
  final BattleRecoveryStorage _storage;
  final BattleActionFactory _actions;
  final BattleSignalRService _hub;

  BattleSession? _session;
  BattleQueueTicket? _ticket;
  BattleRecoveryRecord? _record;
  ApiFailure? _error;

  bool _disposed = false;
  bool _busy = false;
  bool _initialized = false;
  bool _foreground = true;
  bool _recoveryBlocked = false;

  bool _refreshPending = false;

  Timer? _pollTimer;

  String? _ratingPollMatchId;
  final Stopwatch _ratingPollWatch = Stopwatch();

  static const _ratingPollTimeout = Duration(seconds: 60);

  bool get _awaitingFinalRating {
    final current = _session;

    return current != null &&
        current.isCompleted &&
        current.type.name != 'friendly' &&
        current.outcome?.name != 'cancelled' &&
        !current.hasFinalRating;
  }

  void _resetRatingPoll() {
    _ratingPollMatchId = null;
    _ratingPollWatch
      ..stop()
      ..reset();
  }

  bool _shouldPollFinalRating() {
    final current = _session;

    if (!_usable || !_awaitingFinalRating || current == null) {
      _resetRatingPoll();
      return false;
    }

    if (_ratingPollMatchId != current.matchId) {
      _ratingPollMatchId = current.matchId;
      _ratingPollWatch
        ..reset()
        ..start();
    }

    return _ratingPollWatch.elapsed < _ratingPollTimeout;
  }

  Timer? _clockTimer;

  StreamSubscription<BattleChanged>? _changes;
  StreamSubscription<void>? _restored;

  CancelToken? _cancelToken;

  Duration _serverOffset = Duration.zero;

  bool get _usable =>
      !_disposed &&
      _api.isCurrentSession &&
      AuthStorage.instance.sessionGeneration == _generation;

  BattleSession? get session => _session;

  BattleSession? _localMove;
  BattleSession? get localMove {
    final move = _localMove;
    final current = session;
    if (move == null ||
        current == null ||
        move.matchId != current.matchId ||
        move.player.actionVersion != current.player.actionVersion ||
        move.puzzle?.position != current.puzzle?.position) {
      return null;
    }
    return move;
  }

  BattleQueueTicket? get ticket => _ticket;

  ApiFailure? get error => _error;

  String? get errorCode => _error?.errorCode;

  bool get isBusy => _busy;

  bool get isInitialized => _initialized;

  bool get isConnected => _hub.isJoined;

  bool get recoveryBlocked => _recoveryBlocked;

  bool get hasPendingAction => _record?.pendingAction != null;

  bool get isQueued => _ticket != null;

  bool get isWaiting => _session?.isWaiting == true;

  bool get isActive => _session?.isActive == true;

  bool get isCompleted => _session?.isCompleted == true;

  bool get canEnqueue =>
      _usable &&
      _initialized &&
      !_busy &&
      !_recoveryBlocked &&
      !hasPendingAction &&
      !isQueued &&
      !isWaiting &&
      !isActive;

  bool get canReady =>
      _usable &&
      !_busy &&
      _foreground &&
      isWaiting &&
      isConnected &&
      !_recoveryBlocked;

  bool get canMove =>
      _usable &&
      !_busy &&
      _foreground &&
      isConnected &&
      !_recoveryBlocked &&
      !hasPendingAction &&
      remainingSeconds > 0 &&
      _session?.canPlay == true;

  bool get canSkip => canMove;

  bool get canForfeit =>
      _usable &&
      !_busy &&
      _foreground &&
      isConnected &&
      isActive &&
      !hasPendingAction &&
      !_recoveryBlocked &&
      _session?.player.isConnected == true;

  DateTime get serverNow => DateTime.now().toUtc().add(_serverOffset);

  int get remainingSeconds {
    final deadline = _session?.deadlineUtc;

    if (deadline == null) {
      return _session?.durationSeconds ?? 0;
    }

    final milliseconds = deadline.difference(serverNow).inMilliseconds;

    return milliseconds <= 0 ? 0 : (milliseconds / 1000).ceil();
  }

  int get reconnectRemainingSeconds {
    final deadline = _session?.reconnectDeadlineUtc;

    if (deadline == null) {
      return 0;
    }

    final milliseconds = deadline.difference(serverNow).inMilliseconds;

    return milliseconds <= 0 ? 0 : (milliseconds / 1000).ceil();
  }

  void _ensureCurrent() {
    if (!_usable) {
      throw StateError('AUTH_SESSION_CHANGED');
    }
  }

  void _notify() {
    if (_usable) {
      notifyListeners();
    }
  }

  T? _read<T>(ApiResponse<T> response, {bool allowNull = false}) {
    _ensureCurrent();

    if (!response.success) {
      throw ApiFailure.fromResponse(response);
    }

    final data = response.data;

    if (!allowNull && data == null) {
      throw const FormatException('Missing Battle data');
    }

    return data;
  }

  Future<bool> _run(Future<void> Function(CancelToken) operation) async {
    if (!_usable || _busy) {
      return false;
    }

    _busy = true;
    _error = null;

    final token = CancelToken();

    _cancelToken = token;

    _notify();

    try {
      await operation(token);

      _ensureCurrent();

      return true;
    } catch (error) {
      if (_usable) {
        final failure = ApiFailure.fromException(error);

        if (!failure.shouldSuppressNotification) {
          _error = failure;
        }
      }

      return false;
    } finally {
      if (identical(_cancelToken, token)) {
        _cancelToken = null;
      }

      _busy = false;

      _notify();

      if (_usable && _foreground && _refreshPending) {
        _refreshPending = false;
        unawaited(refresh());
      }
    }
  }

  Future<void> _saveRecord(BattleRecoveryRecord? record) async {
    _ensureCurrent();

    if (record == null) {
      await _storage.clear(ownerKey);
    } else {
      await _storage.save(ownerKey, record);
    }

    _ensureCurrent();

    _record = record;
  }

  Future<void> _accept(
    BattleSession next, {
    bool preservePending = true,
  }) async {
    _ensureCurrent();

    final current = _session;

    if (current != null &&
        current.matchId == next.matchId &&
        next.version < current.version) {
      return;
    }

    if (current != null &&
        current.matchId == next.matchId &&
        current.hasFinalRating &&
        !next.hasFinalRating) {
      return;
    }

    if (current != null &&
        current.matchId == next.matchId &&
        current.isCompleted &&
        next.isCompleted &&
        current.version == next.version &&
        current.isRatingFinalized == next.isRatingFinalized &&
        current.ratingBefore == next.ratingBefore &&
        current.ratingAfter == next.ratingAfter &&
        current.ratingChange == next.ratingChange &&
        !hasPendingAction) {
      return;
    }

    // W16_D3: Avoid redundant processing of unchanged match snapshots.
    if (current != null &&
        current.matchId == next.matchId &&
        current.version == next.version &&
        current.isActive &&
        next.isActive &&
        preservePending &&
        !hasPendingAction &&
        !_recoveryBlocked &&
        _record?.matchId == next.matchId &&
        current.player.isConnected == next.player.isConnected &&
        current.opponent.isConnected == next.opponent.isConnected &&
        current.deadlineUtc == next.deadlineUtc &&
        current.reconnectDeadlineUtc == next.reconnectDeadlineUtc) {
      _serverOffset = next.serverTimeUtc.difference(DateTime.now().toUtc());
      return;
    }

    final pending = preservePending && _record?.matchId == next.matchId
        ? _record?.pendingAction
        : null;

    if (next.isCompleted && pending == null) {
      await _saveRecord(null);
    } else {
      await _saveRecord(
        BattleRecoveryRecord(matchId: next.matchId, pendingAction: pending),
      );
    }

    _serverOffset = next.serverTimeUtc.difference(DateTime.now().toUtc());

    _session = next;
    _ticket = null;

    if (_awaitingFinalRating) {
      _shouldPollFinalRating();
    } else {
      _resetRatingPoll();
    }

    _notify();
  }

  Future<void> _joinCurrent() async {
    final current = _session;

    if (current == null || current.isCompleted || !_foreground) {
      return;
    }

    final joined = await _hub.joinMatch(current.matchId);

    _ensureCurrent();

    await _accept(joined);
  }

  void _bindLiveUpdates() {
    _changes ??= _hub.changes.listen((event) {
      if (!_usable || !_foreground) {
        return;
      }

      final current = _session;

      if (current == null ||
          current.matchId != event.matchId ||
          event.version > current.version) {
        _scheduleRefresh();
      }
    });

    _restored ??= _hub.connectionRestored.listen((_) {
      _scheduleRefresh();
    });

    _pollTimer ??= Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_usable || !_foreground) {
        return;
      }

      final awaitingRating = _shouldPollFinalRating();

      if (isQueued || isWaiting || isActive || awaitingRating) {
        _scheduleRefresh();
      }
    });

    _clockTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (_foreground && (isWaiting || isActive)) {
        _notify();
      }
    });
  }

  void _scheduleRefresh() {
    if (!_usable || !_foreground) {
      return;
    }

    if (_busy) {
      _refreshPending = true;
      return;
    }

    unawaited(refresh());
  }

  Future<bool> initialize() {
    if (_initialized) {
      return Future.value(true);
    }

    return _run((token) async {
      _record = await _storage.read(ownerKey);

      _ensureCurrent();

      _bindLiveUpdates();

      _recoveryBlocked = hasPendingAction;

      await _recover(token);

      await _hub.connect();

      await _joinCurrent();

      _initialized = true;
      _recoveryBlocked = false;
    });
  }

  Future<void> _recover(CancelToken token) async {
    final saved = _record;

    if (saved != null) {
      try {
        final recovered = _read(
          await _api.getMatch(matchId: saved.matchId, cancelToken: token),
        )!;

        await _accept(recovered);

        if (saved.pendingAction != null) {
          if (!recovered.isCompleted) {
            await _joinCurrent();
          }

          await _retrySavedAction(token);
        }
      } on ApiFailure catch (failure) {
        if (failure.errorCode != 'BATTLE_MATCH_NOT_FOUND') {
          rethrow;
        }

        await _saveRecord(null);
        _session = null;
      }
    }

    await _refreshServer(token);

    _recoveryBlocked = hasPendingAction;
  }

  Future<void> _refreshServer(CancelToken token) async {
    final current = _session;

    if (current != null && (!current.isCompleted || _awaitingFinalRating)) {
      final next = _read(
        await _api.getMatch(matchId: current.matchId, cancelToken: token),
      )!;

      await _accept(next);

      if (next.isCompleted) {
        await _hub.disconnect();
      }

      return;
    }

    final active = _read(
      await _api.getActive(cancelToken: token),
      allowNull: true,
    );

    if (active != null) {
      await _accept(active);

      if (!_hub.isJoined) {
        await _joinCurrent();
      }

      return;
    }

    _ticket = _read(await _api.getQueue(cancelToken: token), allowNull: true);
  }

  Future<bool> refresh() => _run((token) async {
    await _refreshServer(token);

    if (_session != null && !_session!.isCompleted && !_hub.isJoined) {
      await _joinCurrent();
    }
  });

  Future<bool> enqueue(int durationSeconds) {
    if (!canEnqueue) {
      return Future.value(false);
    }

    return _run((token) async {
      await _hub.connect();

      final result = _read(
        await _api.enqueue(
          durationSeconds: durationSeconds,
          cancelToken: token,
        ),
      )!;

      if (result.isQueued) {
        _session = null;
        _ticket = result.entry;
      }

      await _refreshServer(token);
    });
  }

  Future<bool> cancelQueue() {
    final ticket = _ticket;

    if (ticket == null) {
      return Future.value(false);
    }

    return _run((token) async {
      _read(
        await _api.cancelQueue(ticketId: ticket.ticketId, cancelToken: token),
      );

      await _refreshServer(token);
    });
  }

  Future<bool> ready() {
    if (!canReady) {
      return Future.value(false);
    }

    return _run((_) async {
      final next = await _hub.ready();

      await _accept(next);
    });
  }

  Future<bool> submitMove(String move) {
    if (!canMove) {
      return Future.value(false);
    }

    return _submit(() => _actions.move(_session!, move));
  }

  Future<bool> skip() {
    if (!canSkip) {
      return Future.value(false);
    }

    return _submit(() => _actions.skip(_session!));
  }

  Future<bool> forfeit() {
    if (!canForfeit) {
      return Future.value(false);
    }

    return _submit(() => _actions.forfeit(_session!));
  }

  Future<bool> _submit(BattleActionRequest Function() create) {
    return _run((token) async {
      final current = _session!;

      final request = create();

      await _saveRecord(
        BattleRecoveryRecord(matchId: current.matchId, pendingAction: request),
      );

      _recoveryBlocked = true;

      await _retrySavedAction(token);
    });
  }

  Future<void> _retrySavedAction(CancelToken token) async {
    final saved = _record;
    final request = saved?.pendingAction;

    if (saved == null || request == null) {
      _recoveryBlocked = false;
      return;
    }

    try {
      final next = _read(
        await _api.applyAction(
          matchId: saved.matchId,
          request: request,
          cancelToken: token,
        ),
      )!;

      if (next.matchId != saved.matchId) {
        throw const FormatException('Battle action match mismatch');
      }

      if (request.action == BattleActionType.move) _localMove = next;
      final current = _session;

      if (current != null &&
          current.matchId == next.matchId &&
          current.version > next.version) {
        await _accept(current, preservePending: false);
      } else {
        await _accept(next, preservePending: false);
      }

      _recoveryBlocked = false;

      if (_session?.isCompleted == true) {
        await _hub.disconnect();
      }
    } on ApiFailure catch (failure) {
      if (failure.errorCode == 'BATTLE_PLAYER_STATE_CONFLICT' ||
          failure.errorCode == 'BATTLE_INVALID_STATUS') {
        final latest = _read(
          await _api.getMatch(matchId: saved.matchId, cancelToken: token),
        )!;

        await _accept(latest, preservePending: false);

        _recoveryBlocked = false;
      }

      rethrow;
    }
  }

  Future<bool> retryPendingAction() {
    if (!hasPendingAction) {
      return Future.value(false);
    }

    return _run((token) async {
      await _joinCurrent();

      await _retrySavedAction(token);

      await _refreshServer(token);
    });
  }

  Future<void> setForeground(bool foreground) async {
    if (!_usable) {
      return;
    }

    _foreground = foreground;

    if (!foreground) {
      _cancelToken?.cancel('Battle backgrounded');

      await _hub.disconnect();

      _notify();

      return;
    }

    if (_busy) {
      _refreshPending = true;
      return;
    }

    await _run((token) async {
      await _hub.connect();

      await _refreshServer(token);

      await _joinCurrent();

      if (hasPendingAction) {
        await _retrySavedAction(token);
      }
    });
  }

  void dismissResult() {
    if (_busy || !isCompleted || hasPendingAction) {
      return;
    }

    _session = null;
    _error = null;
    _resetRatingPoll();

    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _resetRatingPoll();

    _cancelToken?.cancel('Battle provider disposed');

    _pollTimer?.cancel();
    _clockTimer?.cancel();

    unawaited(_changes?.cancel());
    unawaited(_restored?.cancel());
    unawaited(_hub.dispose());

    super.dispose();
  }
}
