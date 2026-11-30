import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/models/api_response.dart';
import '../core/storage/auth_storage.dart';

import '../features/profile/models/profile_summary.dart';
import '../features/profile/models/profile_history_item.dart';
import '../features/profile/models/profile_watch_data.dart';
import '../features/profile/services/profile_api_service.dart';

enum ProfileHistoryFailureKind { initial, refresh, pagination }

class ProfileProvider extends ChangeNotifier {
  ProfileProvider({ProfileApiService? apiService})
    : _apiService = apiService ?? ProfileApiService();

  final ProfileApiService _apiService;
  final AuthStorage _authStorage = AuthStorage.instance;

  static const int _historyPageSize = 20;

  bool _disposed = false;
  int _requestGeneration = 0;

  int? _sessionGeneration;
  int? _userId;

  // ---------------------------------------------------------
  // PROFILE SUMMARY STATE
  // ---------------------------------------------------------

  ProfileSummary? _summary;
  bool _summaryLoading = false;
  String? _summaryError;

  Future<void>? _summaryRequest;
  CancelToken? _summaryCancelToken;

  bool _pendingSummaryRefresh = false;

  // ---------------------------------------------------------
  // HISTORY STATE
  // ---------------------------------------------------------

  List<ProfileHistoryItem> _history = const [];

  bool _historyLoading = false;
  bool _historyLoadingMore = false;

  String? _historyError;
  ProfileHistoryFailureKind? _historyFailureKind;
  int? _failedHistoryPage;

  int _historyPage = 0;
  int _historyTotal = 0;

  bool _historyLoaded = false;
  bool _hasMoreHistory = false;

  Future<void>? _historyRequest;
  CancelToken? _historyCancelToken;
  bool _pendingHistoryRefresh = false;

  // ---------------------------------------------------------
  // WATCH STATE
  // ---------------------------------------------------------

  final Set<CancelToken> _watchCancelTokens = {};

  // ---------------------------------------------------------
  // PUBLIC GETTERS
  // ---------------------------------------------------------

  bool get _hasCurrentSession {
    final generation = _sessionGeneration;

    return !_disposed &&
        _userId != null &&
        generation != null &&
        _authStorage.isCurrentGeneration(generation);
  }

  ProfileSummary? get summary => _hasCurrentSession ? _summary : null;

  bool get summaryLoading => _hasCurrentSession && _summaryLoading;

  String? get summaryError => _hasCurrentSession ? _summaryError : null;

  bool get hasSummary => summary != null;

  List<ProfileHistoryItem> get history =>
      _hasCurrentSession ? _history : const [];

  bool get historyLoading => _hasCurrentSession && _historyLoading;

  bool get historyLoadingMore => _hasCurrentSession && _historyLoadingMore;

  String? get historyError => _hasCurrentSession ? _historyError : null;

  ProfileHistoryFailureKind? get historyFailureKind =>
      _hasCurrentSession ? _historyFailureKind : null;

  int? get failedHistoryPage => _hasCurrentSession ? _failedHistoryPage : null;

  int get historyPage => _hasCurrentSession ? _historyPage : 0;

  int get historyTotal => _hasCurrentSession ? _historyTotal : 0;

  bool get historyLoaded => _hasCurrentSession && _historyLoaded;

  bool get hasMoreHistory => _hasCurrentSession && _hasMoreHistory;

  // ---------------------------------------------------------
  // SESSION MANAGEMENT
  // ---------------------------------------------------------

  void bindSession({required int? userId, required int sessionGeneration}) {
    if (_disposed) return;

    final validUserId = userId != null && userId > 0 ? userId : null;

    if (_userId == validUserId && _sessionGeneration == sessionGeneration) {
      return;
    }

    _resetState();

    _userId = validUserId;
    _sessionGeneration = sessionGeneration;

    _notifySafely();
  }

  bool _isCurrentRequest(int generation) {
    return _hasCurrentSession && generation == _requestGeneration;
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _cancelRequests() {
    _summaryCancelToken?.cancel('Profile state cleared');
    _historyCancelToken?.cancel('Profile state cleared');

    for (final token in _watchCancelTokens) {
      token.cancel('Profile state cleared');
    }

    _watchCancelTokens.clear();

    _summaryCancelToken = null;
    _historyCancelToken = null;
  }

  void _resetState() {
    _requestGeneration++;

    _cancelRequests();

    _summary = null;
    _summaryLoading = false;
    _summaryError = null;
    _summaryRequest = null;
    _pendingSummaryRefresh = false;

    _history = const [];
    _historyLoading = false;
    _historyLoadingMore = false;
    _clearHistoryFailure();
    _historyPage = 0;
    _historyTotal = 0;
    _historyLoaded = false;
    _hasMoreHistory = false;
    _historyRequest = null;
    _pendingHistoryRefresh = false;
  }

  void clear() {
    if (_disposed) return;

    _resetState();

    _userId = null;
    _sessionGeneration = null;

    _notifySafely();
  }

  // ---------------------------------------------------------
  // PROFILE SUMMARY
  // ---------------------------------------------------------

  Future<void> refresh({bool forceRefresh = false}) {
    if (!_hasCurrentSession) {
      return Future<void>.value();
    }

    final existing = _summaryRequest;

    if (existing != null) {
      if (forceRefresh) {
        _pendingSummaryRefresh = true;
      }

      return existing;
    }

    final generation = _requestGeneration;
    final completer = Completer<void>();

    _summaryRequest = completer.future;

    unawaited(_runSummaryRequest(generation, completer));

    return completer.future;
  }

  Future<void> loadSummary() {
    if (hasSummary) {
      return Future<void>.value();
    }

    return refresh();
  }

  Future<void> _runSummaryRequest(
    int generation,
    Completer<void> completer,
  ) async {
    try {
      if (!_isCurrentRequest(generation)) return;

      _summaryLoading = true;
      _summaryError = null;

      _notifySafely();

      do {
        if (!_isCurrentRequest(generation)) return;

        _pendingSummaryRefresh = false;

        final cancelToken = CancelToken();
        _summaryCancelToken = cancelToken;

        try {
          final result = await _apiService.getProfile(cancelToken: cancelToken);

          if (!_isCurrentRequest(generation)) return;

          if (result.success && result.data != null) {
            _summary = result.data;
            _summaryError = null;
          } else {
            _summaryError = result.message ?? 'Profil yüklenemedi.';
          }
        } catch (error, stackTrace) {
          if (!_isCurrentRequest(generation)) return;

          if (!_isCancelled(error)) {
            _summaryError = _resolveError(error, 'Profil yüklenemedi.');

            _logError(error, stackTrace);
          }
        }
      } while (_isCurrentRequest(generation) && _pendingSummaryRefresh);
    } finally {
      if (_isCurrentRequest(generation)) {
        _summaryLoading = false;
        _summaryRequest = null;
        _summaryCancelToken = null;
        _pendingSummaryRefresh = false;

        _notifySafely();
      }

      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  // ---------------------------------------------------------
  // HISTORY
  // ---------------------------------------------------------

  Future<void> loadHistory({bool forceRefresh = false}) {
    if (!_hasCurrentSession) {
      return Future<void>.value();
    }

    final existing = _historyRequest;

    if (existing != null) {
      if (forceRefresh) {
        _pendingHistoryRefresh = true;
      }

      return existing;
    }

    if (_historyLoaded && !forceRefresh) {
      return Future<void>.value();
    }

    return _requestHistory(page: 1, append: false);
  }

  Future<void> refreshHistory() {
    return loadHistory(forceRefresh: true);
  }

  Future<void> refreshAfterPuzzleCompletion() async {
    if (!_hasCurrentSession) return;

    await Future.wait<void>([refresh(forceRefresh: true), refreshHistory()]);
  }

  Future<void> loadMoreHistory() {
    if (!_hasCurrentSession) {
      return Future<void>.value();
    }

    final existing = _historyRequest;

    if (existing != null) {
      return existing;
    }

    if (!_historyLoaded ||
        !_hasMoreHistory ||
        _historyFailureKind == ProfileHistoryFailureKind.refresh) {
      return Future<void>.value();
    }

    return _requestHistory(page: _historyPage + 1, append: true);
  }

  Future<void> retryHistory() {
    if (!_hasCurrentSession) {
      return Future<void>.value();
    }
    final existing = _historyRequest;
    if (existing != null) {
      return existing;
    }
    final page = _failedHistoryPage;
    final kind = _historyFailureKind;
    if (page == null || kind == null) {
      return Future<void>.value();
    }
    return _requestHistory(
      page: page,
      append: kind == ProfileHistoryFailureKind.pagination,
    );
  }

  void _clearHistoryFailure() {
    _historyError = null;
    _historyFailureKind = null;
    _failedHistoryPage = null;
  }

  void _setHistoryFailure(String message, int page, bool append) {
    _historyError = message;
    _failedHistoryPage = page;
    _historyFailureKind = append
        ? ProfileHistoryFailureKind.pagination
        : _historyLoaded
        ? ProfileHistoryFailureKind.refresh
        : ProfileHistoryFailureKind.initial;
  }

  Future<void> _requestHistory({required int page, required bool append}) {
    final generation = _requestGeneration;
    final completer = Completer<void>();

    _historyRequest = completer.future;

    unawaited(
      _runHistoryRequest(
        generation: generation,
        page: page,
        append: append,
        completer: completer,
      ),
    );

    return completer.future;
  }

  Future<void> _runHistoryRequest({
    required int generation,
    required int page,
    required bool append,
    required Completer<void> completer,
  }) async {
    var requestedPage = page;
    var shouldAppend = append;

    try {
      do {
        if (!_isCurrentRequest(generation)) return;

        _pendingHistoryRefresh = false;

        _historyLoading = !shouldAppend;
        _historyLoadingMore = shouldAppend;
        _clearHistoryFailure();

        final cancelToken = CancelToken();
        _historyCancelToken = cancelToken;

        _notifySafely();

        if (!_isCurrentRequest(generation)) return;

        try {
          final result = await _apiService.getHistory(
            page: requestedPage,
            pageSize: _historyPageSize,
            cancelToken: cancelToken,
          );

          if (!_isCurrentRequest(generation)) return;

          final data = result.data;

          if (!result.success || data == null) {
            _setHistoryFailure(
              result.message ?? 'Çözüm geçmişi yüklenemedi.',
              requestedPage,
              shouldAppend,
            );
          } else {
            final merged = <int, ProfileHistoryItem>{
              if (shouldAppend)
                for (final item in _history) item.id: item,

              for (final item in data.items) item.id: item,
            };

            _history = List.unmodifiable(merged.values);

            _historyPage = data.page;
            _historyTotal = data.total;
            _hasMoreHistory = data.hasNextPage;
            _historyLoaded = true;
            _clearHistoryFailure();
          }
        } catch (error, stackTrace) {
          if (!_isCurrentRequest(generation)) return;

          if (!_isCancelled(error)) {
            _setHistoryFailure(
              _resolveError(error, 'Çözüm geçmişi yüklenemedi.'),
              requestedPage,
              shouldAppend,
            );

            _logError(error, stackTrace);
          }
        }

        if (_pendingHistoryRefresh) {
          requestedPage = 1;
          shouldAppend = false;
        }
      } while (_isCurrentRequest(generation) && _pendingHistoryRefresh);
    } finally {
      if (_isCurrentRequest(generation)) {
        _historyLoading = false;
        _historyLoadingMore = false;
        _historyRequest = null;
        _historyCancelToken = null;
        _pendingHistoryRefresh = false;

        _notifySafely();
      }

      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  // ---------------------------------------------------------
  // WATCH PUZZLE SOLUTION
  // ---------------------------------------------------------

  Future<ProfileWatchData> watch(
    int attemptId, {
    CancelToken? cancelToken,
  }) async {
    if (!_hasCurrentSession) {
      throw StateError('AUTH_SESSION_CHANGED');
    }

    final generation = _requestGeneration;
    final token = cancelToken ?? CancelToken();

    _watchCancelTokens.add(token);

    try {
      final result = await _apiService.getWatchData(
        attemptId,
        cancelToken: token,
      );

      if (!_isCurrentRequest(generation) || token.isCancelled) {
        throw StateError('AUTH_SESSION_CHANGED');
      }

      final data = result.data;

      if (!result.success || data == null) {
        throw ProfileRequestException(
          message: result.message ?? 'Bulmaca çözümü yüklenemedi.',
          errorCode: result.errorCode,
          status: result.status,
        );
      }

      return data;
    } on DioException catch (error) {
      if (!_isCurrentRequest(generation) || _isCancelled(error)) {
        rethrow;
      }

      throw ProfileRequestException(
        message: _resolveError(error, 'Bulmaca çözümü yüklenemedi.'),
        status: error.response?.statusCode,
      );
    } finally {
      _watchCancelTokens.remove(token);
    }
  }

  // ---------------------------------------------------------
  // ERROR MANAGEMENT
  // ---------------------------------------------------------

  bool _isCancelled(Object error) {
    return error is DioException && error.type == DioExceptionType.cancel;
  }

  String _resolveError(Object error, String fallback) {
    if (error is ProfileRequestException) {
      return error.message;
    }

    if (error is DioException) {
      final raw = error.response?.data;

      if (raw is Map) {
        try {
          final response = ApiResponse<dynamic>.fromJson(
            Map<String, dynamic>.from(raw),
          );

          final message = response.message;

          if (message != null && message.trim().isNotEmpty) {
            return message;
          }
        } catch (_) {
          // Use fallback error handling.
        }
      }

      if (error.error == 'AUTH_REFRESH_TEMPORARILY_UNAVAILABLE') {
        return 'Oturum geçici olarak doğrulanamadı. '
            'Lütfen tekrar deneyin.';
      }

      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Bağlantı zaman aşımına uğradı. '
              'Lütfen tekrar deneyin.';

        case DioExceptionType.connectionError:
          return 'Sunucuya bağlanılamadı. '
              'İnternet bağlantınızı kontrol edin.';

        default:
          return fallback;
      }
    }

    if (error is FormatException || error is TypeError) {
      return 'Sunucudan geçersiz veri alındı.';
    }

    return fallback;
  }

  void _logError(Object error, StackTrace stackTrace) {
    if (kDebugMode) {
      debugPrint('Profile request failed: ${error.runtimeType}');

      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // ---------------------------------------------------------
  // DISPOSE
  // ---------------------------------------------------------

  @override
  void dispose() {
    _disposed = true;
    _resetState();

    _userId = null;
    _sessionGeneration = null;

    super.dispose();
  }
}

class ProfileRequestException implements Exception {
  final String message;
  final String? errorCode;
  final int? status;

  const ProfileRequestException({
    required this.message,
    this.errorCode,
    this.status,
  });

  @override
  String toString() => message;
}
