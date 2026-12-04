import 'dart:async';

import 'package:daily_chess_puzzle/core/models/api_response.dart';
import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/profile/models/profile_history_response.dart';
import 'package:daily_chess_puzzle/features/profile/services/profile_api_service.dart';
import 'package:daily_chess_puzzle/providers/profile_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _History extends ProfileApiService {
  final replies = <Completer<ApiResponse<ProfileHistoryResponse>>>[];
  final tokens = <CancelToken?>[];
  final pages = <int>[];
  @override
  Future<ApiResponse<ProfileHistoryResponse>> getHistory({
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) {
    pages.add(page);
    tokens.add(cancelToken);
    final reply = Completer<ApiResponse<ProfileHistoryResponse>>();
    replies.add(reply);
    return reply.future;
  }
}

void main() {
  test(
    'Rebinding an account cancels history and drops a late response',
    () async {
      final api = _History();
      final provider = ProfileProvider(apiService: api);
      addTearDown(provider.dispose);
      final generation = AuthStorage.instance.sessionGeneration;
      provider.bindSession(userId: 1, sessionGeneration: generation);
      final old = provider.loadHistory();
      provider.bindSession(userId: 2, sessionGeneration: generation);
      expect(api.tokens.first!.isCancelled, isTrue);
      final current = provider.loadHistory();
      api.replies.first.complete(
        ApiResponse(
          success: true,
          data: ProfileHistoryResponse(
            page: 1,
            pageSize: 20,
            total: 40,
            items: [],
          ),
        ),
      );
      await old;
      expect(provider.historyLoaded, isFalse);
      expect(provider.historyLoading, isTrue);
      api.replies.last.complete(
        ApiResponse(
          success: true,
          data: ProfileHistoryResponse(
            page: 1,
            pageSize: 20,
            total: 0,
            items: [],
          ),
        ),
      );
      await current;
      expect(provider.historyLoaded, isTrue);
      expect(provider.historyTotal, 0);
      expect(provider.hasMoreHistory, isFalse);
    },
  );
  test('Initial history failure can retry the same page', () async {
    final api = _History();
    final provider = ProfileProvider(apiService: api);
    addTearDown(provider.dispose);
    provider.bindSession(
      userId: 1,
      sessionGeneration: AuthStorage.instance.sessionGeneration,
    );
    final failed = provider.loadHistory();
    api.replies.single.complete(const ApiResponse(success: false, status: 503));
    await failed;
    expect(provider.historyFailureKind, ProfileHistoryFailureKind.initial);
    final retried = provider.retryHistory();
    expect(api.pages, [1, 1]);
    api.replies.last.complete(
      ApiResponse(
        success: true,
        data: ProfileHistoryResponse(
          page: 1,
          pageSize: 20,
          total: 0,
          items: [],
        ),
      ),
    );
    await retried;
    expect(provider.historyError, isNull);
    expect(provider.historyLoaded, isTrue);
  });
}
