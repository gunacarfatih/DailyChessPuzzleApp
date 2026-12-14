import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/api_failure.dart';
import '../../../core/models/api_response.dart';
import '../../../core/storage/auth_storage.dart';

import '../models/practice_action_request.dart';
import '../models/practice_enums.dart';
import '../models/practice_session.dart';
import '../models/practice_start_request.dart';

import '../services/practice_api_service.dart';
import '../services/practice_session_storage.dart';

class PracticeProvider extends ChangeNotifier {
  PracticeProvider({
    required this._clientId,
    required this._ownerKey,
    PracticeApiService? api,
    PracticeSessionStorage? storage,
    String Function()? operationIdFactory,
  })  : _api = api ?? PracticeApiService(),
        _storage = storage ?? const PracticeSessionStorage(),
        _operationIdFactory =
            operationIdFactory ?? (() => const Uuid().v4()),
        _authGeneration =
            AuthStorage.instance.sessionGeneration;

  final String _clientId;
  final String _ownerKey;
  final PracticeApiService _api;
  final PracticeSessionStorage _storage;
  final String Function() _operationIdFactory;
  final int _authGeneration;

  PracticeSession? _session;
  PracticeRecoveryRecord? _record;
  ApiFailure? _error;

  CancelToken? _cancelToken;

  bool _busy = false;
  bool _restoring = false;
  bool _restored = false;
  bool _recoveryBlocked = false;
  bool _disposed = false;

  bool get _authIsCurrent =>
      AuthStorage.instance.sessionGeneration ==
      _authGeneration;

  bool get _usable => !_disposed && _authIsCurrent;

  PracticeSession? get session =>
      _usable ? _session : null;

  ApiFailure? get error => _usable ? _error : null;

  String? get errorCode => error?.errorCode;

  bool get isBusy => _busy;
  bool get isRestoring => _restoring;
  bool get recoveryBlocked => _recoveryBlocked;

  bool get hasPendingAction =>
      _usable && _record?.pendingAction != null;

  bool get hasPendingStart =>
      _usable &&
      _record?.sessionId == null &&
      _record?.startRequest != null;

  bool get isActive => session?.isActive ?? false;

  bool get isCompleted => session?.isCompleted ?? false;

  bool get _ready =>
      _usable &&
      _restored &&
      !_busy &&
      !_restoring &&
      !_recoveryBlocked &&
      !hasPendingAction &&
      !hasPendingStart;

  bool get canStart => _ready && !isActive;

  bool get canMove =>
      _ready &&
      isActive &&
      session?.puzzle != null &&
      session?.puzzle?.outcome == null;

  bool get canHint => canMove;
  bool get canSkip => canMove;
  bool get canRevealSolution => canMove;

  bool get canNextPuzzle =>
      _ready &&
      isActive &&
      session?.puzzle?.outcome != null;

  bool get canFinish =>
      _ready &&
      isActive &&
      session?.puzzle != null;

  void _ensureCurrent() {
    if (!_usable) {
      throw StateError('AUTH_SESSION_CHANGED');
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  // Oturum ve bekleyen istek tek kayitta saklanir.

  Future<void> _saveRecord(
    PracticeRecoveryRecord record,
  ) async {
    _ensureCurrent();

    await _storage.save(_ownerKey, record);

    _ensureCurrent();

    _record = record;
  }

  Future<void> _clearRecord() async {
    _ensureCurrent();

    await _storage.clear(_ownerKey);

    _ensureCurrent();

    _record = null;
  }

  // Butun ag islemleri tek istek kilidinden gecer.

  Future<bool> _run(
    Future<void> Function(CancelToken token) operation, {
    bool recovery = false,
  }) async {
    if (!_usable ||
        _busy ||
        (_restoring && !recovery)) {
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
        _error = ApiFailure.fromException(error);
      }

      return false;
    } finally {
      _cancelToken = null;
      _busy = false;

      if (!_authIsCurrent) {
        _session = null;
        _record = null;
        _error = null;
      }

      _notify();
    }
  }

  PracticeSession _unwrap(
    ApiResponse<PracticeSession> response,
  ) {
    _ensureCurrent();

    if (!response.success) {
      throw ApiFailure.fromResponse(response);
    }

    final incoming = response.data;

    if (incoming == null) {
      throw const FormatException(
        'Missing Practice session.',
      );
    }

    return incoming;
  }

  void _validateSession(
    PracticeSession incoming, {
    String? expectedSessionId,
    int? minimumVersion,
  }) {
    if (incoming.sessionId.isEmpty ||
        incoming.version < 0) {
      throw const FormatException(
        'Invalid Practice session.',
      );
    }

    if (expectedSessionId != null &&
        incoming.sessionId != expectedSessionId) {
      throw const FormatException(
        'Unexpected Practice session identifier.',
      );
    }

    if (minimumVersion != null &&
        incoming.version < minimumVersion) {
      throw const FormatException(
        'Unexpected Practice session version.',
      );
    }

    final previous = _session;

    if (previous != null &&
        previous.sessionId == incoming.sessionId &&
        incoming.version < previous.version) {
      throw const FormatException(
        'Stale Practice session response.',
      );
    }

    if (incoming.isActive && incoming.puzzle == null) {
      throw const FormatException(
        'Active Practice session without puzzle.',
      );
    }
  }

  Future<void> _accept(
    PracticeSession incoming, {
    String? expectedSessionId,
    int? minimumVersion,
  }) async {
    _ensureCurrent();

    _validateSession(
      incoming,
      expectedSessionId: expectedSessionId,
      minimumVersion: minimumVersion,
    );

    // Depolama tamamlanmadan bekleyen istek silinmez.

    if (incoming.isCompleted) {
      await _clearRecord();
    } else {
      await _saveRecord(
        PracticeRecoveryRecord(
          sessionId: incoming.sessionId,
        ),
      );
    }

    _ensureCurrent();

    _session = incoming;
    _recoveryBlocked = false;
  }

  // Baslangic cevabi kaybolursa ayni tercihlerle
  // tekrar baslatma istegi gonderilir.

  Future<void> _sendStart(
    PracticeStartRequest request,
    CancelToken token,
  ) async {
    final response = await _api.start(
      clientId: _clientId,
      request: request,
      cancelToken: token,
    );

    await _accept(_unwrap(response));
  }

  Future<bool> start(
    PracticeStartRequest request,
  ) async {
    if (!canStart) return false;

    final themes = request.themes.toSet().toList()
      ..sort();

    final normalized = PracticeStartRequest(
      difficulty: request.difficulty,
      themes: themes,
    );

    final accepted = await _run((token) async {
      await _saveRecord(
        PracticeRecoveryRecord(
          startRequest: normalized,
        ),
      );

      await _sendStart(normalized, token);
    });

    if (!accepted && _usable) {
      _recoveryBlocked = true;
      _notify();
    }

    return accepted;
  }

  // Sunucudan guncel oturumu sorgula.

  Future<PracticeSession> _fetchSession(
    String sessionId,
    CancelToken token,
  ) async {
    final response = await _api.getSession(
      sessionId: sessionId,
      clientId: _clientId,
      cancelToken: token,
    );

    final incoming = _unwrap(response);

    _validateSession(
      incoming,
      expectedSessionId: sessionId,
    );

    return incoming;
  }

  // Bekleyen OperationId degistirilmeden tekrar kullanilir.

  Future<void> _sendPending(
    String sessionId,
    PracticeActionRequest request,
    CancelToken token,
  ) async {
    final response = await _api.applyAction(
      sessionId: sessionId,
      clientId: _clientId,
      request: request,
      cancelToken: token,
    );

    final incoming = _unwrap(response);

    _validateSession(
      incoming,
      expectedSessionId: sessionId,
      minimumVersion: request.version + 1,
    );

    // Eski operation cevabi replay edilmis olabilir.
    // Kurtarma sirasinda guncel durum ayrica sorgulanir.

    await _accept(
      incoming,
      expectedSessionId: sessionId,
      minimumVersion: request.version + 1,
    );
  }

  // Kesin oturum yoklugu ile gecici hatalar ayrilir.

  Future<void> _handleRecoveryFailure(
    String? sessionId,
  ) async {
    if (!_usable) return;

    if (sessionId != null &&
        errorCode == 'PRACTICE_SESSION_NOT_FOUND') {
      final cleared = await _run((token) async {
        await _clearRecord();
        _session = null;
      }, recovery: true);

      _recoveryBlocked = !cleared;
    } else {
      _recoveryBlocked = true;
    }
  }

  // Uygulama acilisinda kalici kaydi kurtar.

  Future<void> restore() async {
    if (!_usable || _busy || _restoring) return;

    _restoring = true;
    _recoveryBlocked = false;
    _notify();

    try {
      final loaded = await _run((token) async {
        final record = await _storage.read(_ownerKey);

        _ensureCurrent();

        _record = record;
      }, recovery: true);

      if (!loaded) {
        _recoveryBlocked = true;
        return;
      }

      final record = _record;

      if (record == null) {
        _restored = true;
        return;
      }

      final id = record.sessionId;
      final pending = record.pendingAction;
      final startRequest = record.startRequest;

      if (id == null && startRequest != null) {
        final resumed = await _run(
          (token) => _sendStart(startRequest, token),
          recovery: true,
        );

        _recoveryBlocked = !resumed;
        _restored = true;
        return;
      }

      if (id == null) {
        throw const FormatException(
          'Invalid Practice recovery record.',
        );
      }

      if (pending != null) {
        // Version artmis olsa bile once ayni OperationId
        // ile replay denenir.

        final replayed = await _run(
          (token) => _sendPending(id, pending, token),
          recovery: true,
        );

        if (!replayed) {
          if (errorCode == 'PRACTICE_SESSION_CONFLICT' ||
              errorCode == 'PRACTICE_OPERATION_CONFLICT' ||
              errorCode == 'PRACTICE_PUZZLE_COMPLETED' ||
              errorCode == 'PRACTICE_PUZZLE_NOT_COMPLETED') {
            final synchronized = await _run((token) async {
              final latest = await _fetchSession(id, token);

              await _accept(
                latest,
                expectedSessionId: id,
              );
            }, recovery: true);

            if (!synchronized) {
              await _handleRecoveryFailure(id);
            }
          } else {
            await _handleRecoveryFailure(id);
          }

          _restored = true;
          return;
        }
      }

      final recovered = await _run((token) async {
        final latest = await _fetchSession(id, token);

        await _accept(
          latest,
          expectedSessionId: id,
        );
      }, recovery: true);

      if (!recovered) {
        await _handleRecoveryFailure(id);
      }

      _restored = true;
    } catch (error) {
      if (_usable) {
        _error = ApiFailure.fromException(error);
        _recoveryBlocked = true;
      }
    } finally {
      _restoring = false;
      _notify();
    }
  }

  Future<bool> refresh() async {
    if (!_usable || _busy || _restoring) return false;

    if (hasPendingAction ||
        hasPendingStart ||
        _recoveryBlocked) {
      await restore();
      return !_recoveryBlocked && _usable;
    }

    final id = session?.sessionId;

    if (id == null) return false;

    final refreshed = await _run((token) async {
      final latest = await _fetchSession(id, token);

      await _accept(
        latest,
        expectedSessionId: id,
      );
    });

    if (!refreshed && _usable) {
      await _handleRecoveryFailure(id);
      _notify();
    }

    return refreshed;
  }

  // Oyun islemleri.

  Future<bool> submitMove(String move) async {
    if (!canMove ||
        !RegExp(r'^[a-h][1-8][a-h][1-8][qrbn]?$')
            .hasMatch(move)) {
      return false;
    }

    return _apply(
      PracticeActionType.move,
      move: move,
    );
  }

  Future<bool> useHint() async =>
      canHint
          ? _apply(PracticeActionType.hint)
          : false;

  Future<bool> skip() async =>
      canSkip
          ? _apply(PracticeActionType.skip)
          : false;

  Future<bool> revealSolution() async =>
      canRevealSolution
          ? _apply(PracticeActionType.revealSolution)
          : false;

  Future<bool> nextPuzzle() async =>
      canNextPuzzle
          ? _apply(PracticeActionType.nextPuzzle)
          : false;

  Future<bool> finish() async =>
      canFinish
          ? _apply(PracticeActionType.finish)
          : false;

  Future<bool> _apply(
    PracticeActionType action, {
    String? move,
  }) async {
    final current = session;
    final puzzle = current?.puzzle;

    if (!_ready ||
        current == null ||
        puzzle == null) {
      return false;
    }

    final request = PracticeActionRequest(
      operationId: _operationIdFactory(),
      version: current.version,
      puzzleId: puzzle.puzzleId,
      action: action,
      move: move,
    );

    final accepted = await _run((token) async {
      // Ag isteginden once islem kalici olarak saklanir.

      await _saveRecord(
        PracticeRecoveryRecord(
          sessionId: current.sessionId,
          pendingAction: request,
        ),
      );

      await _sendPending(
        current.sessionId,
        request,
        token,
      );
    });

    if (!accepted && _usable) {
      _recoveryBlocked = true;
      _notify();
    }

    return accepted;
  }

  Future<bool> retryPendingAction() async {
    if (!_usable || _busy || _restoring) return false;

    await restore();

    return _usable &&
        !_recoveryBlocked &&
        !hasPendingAction &&
        !hasPendingStart;
  }

  // Kesin olarak reddedilen baslangic tercihleri
  // kullanicinin yeni secim yapmasina izin verir.

  Future<bool> discardRejectedStart() async {
    if (!_usable ||
        _busy ||
        _restoring ||
        !hasPendingStart) {
      return false;
    }

    const rejectedCodes = {
      'PRACTICE_INVALID_DIFFICULTY',
      'PRACTICE_INVALID_THEMES',
      'PRACTICE_POOL_EXHAUSTED',
    };

    if (!rejectedCodes.contains(errorCode)) {
      return false;
    }

    final cleared = await _run((token) async {
      await _clearRecord();
    });

    if (cleared) {
      _recoveryBlocked = false;
      _restored = true;
      _notify();
    }

    return cleared;
  }

  @override
  void dispose() {
    _disposed = true;

    _cancelToken?.cancel(
      'Practice provider disposed',
    );

    super.dispose();
  }
}