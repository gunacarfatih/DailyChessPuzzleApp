import 'package:dio/dio.dart';

import '../../../core/models/api_response.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/auth_storage.dart';

import '../../friendship/models/social_completed.dart';
import '../../friendship/models/social_page.dart';
import '../../friendship/models/social_target_request.dart';

import '../models/messaging_json.dart';
import '../models/messaging_models.dart';

import 'messaging_endpoints.dart';

class MessagingApiService {
  MessagingApiService({Dio? dio})
    : _dio = dio ?? ApiClient.dio,
      _generation = AuthStorage.instance.sessionGeneration;

  final Dio _dio;
  final int _generation;

  int get sessionGeneration => _generation;

  bool get isCurrentSession =>
      AuthStorage.instance.sessionGeneration == _generation;

  void _ensureCurrentSession() {
    if (!isCurrentSession) {
      throw StateError('AUTH_SESSION_CHANGED');
    }
  }

  Future<ApiResponse<T>> _request<T>({
    required String method,
    required String path,
    required T Function(Map<String, dynamic>) parser,
    Map<String, dynamic>? query,
    Object? data,
    CancelToken? cancelToken,
  }) async {
    _ensureCurrentSession();

    final token = await AuthStorage.instance.getAccessToken();

    _ensureCurrentSession();

    if (token == null || token.isEmpty) {
      throw StateError('AUTH_SESSION_EXPIRED');
    }

    final response = await _dio.request<dynamic>(
      path,
      data: data,
      queryParameters: query,
      cancelToken: cancelToken,
      options: Options(
        method: method,
        headers: {'Authorization': 'Bearer $token'},
        extra: {ApiClient.sessionGenerationKey: _generation},
      ),
    );

    _ensureCurrentSession();

    final envelope = messagingMap(response.data);
    final status = response.statusCode ?? 0;

    final successful =
        status >= 200 && status < 300 && envelope['success'] == true;

    if (!successful) {
      envelope['success'] = false;
      envelope['data'] = null;
      envelope['status'] ??= status;
    } else if (envelope['data'] == null) {
      throw const FormatException('Missing messaging response data');
    }

    return ApiResponse<T>.fromJson(
      envelope,
      fromJsonT: (json) => parser(messagingMap(json)),
    );
  }

  SocialPage<T> _parsePage<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) parser,
  ) {
    return SocialPage<T>(
      page: json['page'] as int,
      pageSize: json['pageSize'] as int,
      hasNextPage: json['hasNextPage'] as bool,
      items: messagingList(json['items'], parser),
    );
  }

  // ========================================
  // CONVERSATIONS
  // ========================================

  Future<ApiResponse<Conversation>> openConversation({
    required SocialTargetRequest target,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: MessagingEndpoints.openConversation,
    data: target.toJson(),
    parser: Conversation.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<SocialPage<ConversationListItem>>> getConversations({
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: MessagingEndpoints.conversations,
    query: {'page': page, 'pageSize': pageSize},
    parser: (json) => _parsePage(json, ConversationListItem.fromJson),
    cancelToken: cancelToken,
  );

  Future<ApiResponse<Conversation>> getConversation({
    required String conversationId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: MessagingEndpoints.conversation(conversationId),
    parser: Conversation.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<ConversationMuteResponse>> updateMute({
    required String conversationId,
    required UpdateConversationMuteRequest request,
    CancelToken? cancelToken,
  }) => _request(
    method: 'PUT',
    path: MessagingEndpoints.mute(conversationId),
    data: request.toJson(),
    parser: ConversationMuteResponse.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<ClearConversationResponse>> clearConversation({
    required String conversationId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: MessagingEndpoints.clear(conversationId),
    parser: ClearConversationResponse.fromJson,
    cancelToken: cancelToken,
  );

  // ========================================
  // MESSAGES
  // ========================================

  Future<ApiResponse<SendMessageResponse>> sendMessage({
    required String conversationId,
    required SendMessageRequest request,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: MessagingEndpoints.messages(conversationId),
    data: request.toJson(),
    parser: SendMessageResponse.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<MessageHistory>> getHistory({
    required String conversationId,
    int? beforeSequence,
    int pageSize = 50,
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: MessagingEndpoints.messages(conversationId),
    query: {
      'beforeSequence': ?beforeSequence,
      'pageSize': pageSize,
    },
    parser: MessageHistory.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<MessageSync>> syncMessages({
    required String conversationId,
    int afterSequence = 0,
    int pageSize = 50,
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: MessagingEndpoints.sync(conversationId),
    query: {'afterSequence': afterSequence, 'pageSize': pageSize},
    parser: MessageSync.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<Message>> editMessage({
    required String conversationId,
    required String messageId,
    required EditMessageRequest request,
    CancelToken? cancelToken,
  }) => _request(
    method: 'PUT',
    path: MessagingEndpoints.message(conversationId, messageId),
    data: request.toJson(),
    parser: Message.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<MessageDeletionResponse>> deleteForEveryone({
    required String conversationId,
    required String messageId,
    required DeleteMessageRequest request,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: MessagingEndpoints.deleteForEveryone(conversationId, messageId),
    data: request.toJson(),
    parser: MessageDeletionResponse.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<MessageDeletionResponse>> deleteForSelf({
    required String conversationId,
    required String messageId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'DELETE',
    path: MessagingEndpoints.deleteForSelf(conversationId, messageId),
    parser: MessageDeletionResponse.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<MessageReportResponse>> reportMessage({
    required String conversationId,
    required String messageId,
    required ReportMessageRequest request,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: MessagingEndpoints.report(conversationId, messageId),
    data: request.toJson(),
    parser: MessageReportResponse.fromJson,
    cancelToken: cancelToken,
  );

  // ========================================
  // MESSAGE REQUESTS
  // ========================================

  Future<ApiResponse<SocialPage<MessageRequestItem>>> getIncomingRequests({
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: MessagingEndpoints.incomingRequests,
    query: {'page': page, 'pageSize': pageSize},
    parser: (json) => _parsePage(json, MessageRequestItem.fromJson),
    cancelToken: cancelToken,
  );

  Future<ApiResponse<SocialPage<MessageRequestItem>>> getOutgoingRequests({
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: MessagingEndpoints.outgoingRequests,
    query: {'page': page, 'pageSize': pageSize},
    parser: (json) => _parsePage(json, MessageRequestItem.fromJson),
    cancelToken: cancelToken,
  );

  Future<ApiResponse<MessageRequestResponse>> acceptRequest({
    required String requestId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: MessagingEndpoints.acceptRequest(requestId),
    parser: MessageRequestResponse.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<MessageRequestResponse>> rejectRequest({
    required String requestId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: MessagingEndpoints.rejectRequest(requestId),
    parser: MessageRequestResponse.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<MessageRequestResponse>> cancelRequest({
    required String requestId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: MessagingEndpoints.cancelRequest(requestId),
    parser: MessageRequestResponse.fromJson,
    cancelToken: cancelToken,
  );

  // ========================================
  // RECEIPTS
  // ========================================

  Future<ApiResponse<ConversationReceipt>> getReceipts({
    required String conversationId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: MessagingEndpoints.receipts(conversationId),
    parser: ConversationReceipt.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<ConversationReceipt>> markDelivered({
    required String conversationId,
    required int sequence,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: MessagingEndpoints.delivered(conversationId),
    data: {'sequence': sequence},
    parser: ConversationReceipt.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<ConversationReceipt>> markRead({
    required String conversationId,
    required int sequence,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: MessagingEndpoints.read(conversationId),
    data: {'sequence': sequence},
    parser: ConversationReceipt.fromJson,
    cancelToken: cancelToken,
  );

  // ========================================
  // TYPING
  // ========================================

  Future<ApiResponse<TypingStatus>> getTyping({
    required String conversationId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: MessagingEndpoints.typing(conversationId),
    parser: TypingStatus.fromJson,
    cancelToken: cancelToken,
  );

  Future<ApiResponse<SocialCompleted>> updateTyping({
    required String conversationId,
    required bool isTyping,
    CancelToken? cancelToken,
  }) => _request(
    method: 'PUT',
    path: MessagingEndpoints.typing(conversationId),
    data: {'isTyping': isTyping},
    parser: SocialCompleted.fromJson,
    cancelToken: cancelToken,
  );

  // ========================================
  // UNREAD
  // ========================================

  Future<ApiResponse<UnreadMessages>> getUnread({CancelToken? cancelToken}) =>
      _request(
        method: 'GET',
        path: MessagingEndpoints.unread,
        parser: UnreadMessages.fromJson,
        cancelToken: cancelToken,
      );
}
