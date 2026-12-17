import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/services/social_signalr_service.dart';
import '../../friendship/models/social_notification.dart';
import '../../friendship/models/social_enums.dart';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/api_failure.dart';
import '../../../core/models/api_response.dart';
import '../../../core/storage/auth_storage.dart';

import '../../friendship/models/social_page.dart';
import '../../friendship/models/social_target_request.dart';

import '../models/messaging_models.dart';
import '../models/pending_message.dart';

import '../services/message_outbox_storage.dart';
import '../services/messaging_api_service.dart';

enum MessagingSection {
  conversations,
  incoming,
  outgoing,
  unread,
  conversation,
  history,
  sync,
  receipts,
  typing,
  typingUpdate,
  mutation,
  outbox,
}

class MessagingProvider extends ChangeNotifier {
  MessagingProvider({
    required this.ownerKey,
    MessagingApiService? api,
    MessageOutboxStorage? storage,
    String Function()? messageIdFactory,
  }) : _api = api ?? MessagingApiService(),
       _storage = storage ?? const MessageOutboxStorage(),
       _messageIdFactory = messageIdFactory ?? (() => const Uuid().v4()),
       _generation = AuthStorage.instance.sessionGeneration;

  final String ownerKey;
  final MessagingApiService _api;
  final MessageOutboxStorage _storage;
  final String Function() _messageIdFactory;
  final int _generation;

  StreamSubscription<SocialNotification>? _socialSubscription;
  StreamSubscription<void>? _restoredSubscription;
  StreamSubscription<MessagingEvent>? _messagingSubscription;

  Timer? _liveRefreshTimer;

  bool _liveRefreshRunning = false;
  bool _liveRefreshPending = false;

  bool _disposed = false;
  bool _initialized = false;
  bool _outboxReady = false;
  bool _mutating = false;

  bool _queueRunning = false;
  bool _enqueueRunning = false;

  final _queuedMessageIds = <String>{};

  bool isPendingMessageSending(String clientMessageId) =>
      _queuedMessageIds.contains(clientMessageId);

  int _conversationRevision = 0;

  final _requests = <MessagingSection, CancelToken>{};
  final _errors = <MessagingSection, ApiFailure>{};

  List<ConversationListItem> _conversations = [];
  List<MessageRequestItem> _incoming = [];
  List<MessageRequestItem> _outgoing = [];
  List<PendingMessage> _outbox = [];

  final _messages = <String, Message>{};

  Conversation? _conversation;
  ConversationReceipt? _receipts;
  UnreadMessages? _unread;
  TypingStatus? _typing;
  Timer? _remoteTypingTimer;

  bool get isRemoteTyping =>
      _typing?.isTyping == true &&
      _typing?.conversationId == _activeConversationId;

  String? _activeConversationId;

  int _conversationPage = 0;
  int _incomingPage = 0;
  int _outgoingPage = 0;

  bool _hasMoreConversations = true;
  bool _hasMoreIncoming = true;
  bool _hasMoreOutgoing = true;
  bool _hasMoreHistory = true;

  int? _nextBeforeSequence;
  int _syncCursor = 0;

  bool get _usable =>
      !_disposed &&
      AuthStorage.instance.sessionGeneration == _generation &&
      _api.isCurrentSession;

  int get sessionGeneration => _generation;

  bool get isInitialized => _initialized;
  bool get isMutating => _mutating;
  bool get outboxReady => _outboxReady;

  String? get activeConversationId => _activeConversationId;

  Conversation? get conversation => _conversation;
  ConversationReceipt? get receipts => _receipts;
  UnreadMessages? get unread => _unread;
  TypingStatus? get typing => _typing;

  bool get hasMoreConversations => _hasMoreConversations;
  bool get hasMoreIncoming => _hasMoreIncoming;
  bool get hasMoreOutgoing => _hasMoreOutgoing;
  bool get hasMoreHistory => _hasMoreHistory;

  int get unreadCount => _unread?.unreadMessages ?? 0;

  int get pendingRequestCount => _unread?.pendingMessageRequests ?? 0;

  bool get hasPendingMessages => _outbox.isNotEmpty;

  List<ConversationListItem> get conversations =>
      List.unmodifiable(_conversations);

  List<MessageRequestItem> get incomingRequests => List.unmodifiable(_incoming);

  List<MessageRequestItem> get outgoingRequests => List.unmodifiable(_outgoing);

  List<PendingMessage> get pendingMessages => List.unmodifiable(_outbox);

  List<PendingMessage> get activePendingMessages => List.unmodifiable(
    _outbox.where((item) => item.conversationId == _activeConversationId),
  );

  List<Message> get messages {
    final result = _messages.values.toList()
      ..sort((a, b) => a.sequence.compareTo(b.sequence));

    return List.unmodifiable(result);
  }

  bool isLoading(MessagingSection section) => _requests.containsKey(section);

  ApiFailure? errorFor(MessagingSection section) => _errors[section];

  bool get canSend =>
      canCompose &&
      !_enqueueRunning &&
      (!_mutating || _queueRunning) &&
      _outbox.length < 100 &&
      !activePendingMessages.any(
        (item) => !_queuedMessageIds.contains(item.clientMessageId),
      ) &&
      (_conversation?.requiresMessageRequest != true ||
          activePendingMessages.isEmpty);

  bool get canCompose {
    final current = _conversation;

    return _usable &&
        _outboxReady &&
        current != null &&
        current.conversationId == _activeConversationId &&
        (current.canSendDirectly || current.requiresMessageRequest);
  }

  void _notify() {
    if (_usable) notifyListeners();
  }

  T _unwrap<T>(ApiResponse<T> response) {
    final data = response.data;

    if (!response.success || data == null) {
      throw ApiFailure.fromResponse(response);
    }

    return data;
  }

  ApiFailure _failure(Object error) =>
      error is ApiFailure ? error : ApiFailure.fromException(error);

  Future<bool> _load(
    MessagingSection section,
    Future<void> Function(CancelToken token, bool Function() current) action,
  ) async {
    if (!_usable) return false;

    _requests.remove(section)?.cancel();

    final token = CancelToken();
    _requests[section] = token;
    _errors.remove(section);

    bool current() =>
        _usable && !token.isCancelled && identical(_requests[section], token);

    _notify();

    try {
      await action(token, current);
      return current();
    } catch (error) {
      if (current()) {
        _errors[section] = _failure(error);
      }

      return false;
    } finally {
      if (identical(_requests[section], token)) {
        _requests.remove(section);
        _notify();
      }
    }
  }

  Future<bool> _mutate(Future<void> Function(CancelToken token) action) async {
    if (!_usable || _mutating) return false;

    _mutating = true;
    _notify();

    try {
      return await _load(MessagingSection.mutation, (token, current) async {
        await action(token);
      });
    } finally {
      _mutating = false;
      _notify();
    }
  }

  List<T> _merge<T>(
    Iterable<T> oldItems,
    Iterable<T> newItems,
    String Function(T item) key,
  ) {
    final result = <String, T>{
      for (final item in oldItems) key(item): item,
      for (final item in newItems) key(item): item,
    };

    return result.values.toList();
  }

  void _mergeMessages(Iterable<Message> items) {
    for (final message in items) {
      if (message.conversationId != _activeConversationId) {
        continue;
      }

      final previous = _messages[message.messageId];

      if (previous == null || message.version >= previous.version) {
        _messages[message.messageId] = message;
      }
    }
  }

  Future<void> initialize() async {
    if (!_usable || _initialized) return;

    _initialized = true;

    _bindLiveUpdates();

    await Future.wait([
      restoreOutbox(),
      loadConversations(),
      loadIncoming(),
      loadOutgoing(),
      loadUnread(),
    ]);
  }

  Future<bool> restoreOutbox() async {
    if (_outboxReady) return true;

    return _load(MessagingSection.outbox, (token, current) async {
      final items = await _storage.read(ownerKey);

      if (!current()) return;

      _outbox = items.toList();
      _outboxReady = true;
    });
  }

  Future<void> _outboxWriteTail = Future<void>.value();

  Future<void> _updateOutbox(
    List<PendingMessage> Function(List<PendingMessage>) update,
  ) {
    final operation = _outboxWriteTail.then<void>((_) async {
      if (!_usable) {
        throw StateError('AUTH_SESSION_CHANGED');
      }

      await _saveOutbox(update(List<PendingMessage>.of(_outbox)));
    });

    _outboxWriteTail = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return operation;
  }

  Future<void> _saveOutbox(List<PendingMessage> items) async {
    if (!_usable) {
      throw StateError('AUTH_SESSION_CHANGED');
    }

    await _storage.save(ownerKey, items);

    if (!_usable) {
      throw StateError('AUTH_SESSION_CHANGED');
    }

    _outbox = items;
    _notify();
  }

  // ========================================
  // CONVERSATION LIST
  // ========================================

  Future<bool> loadConversations({bool append = false}) async {
    if (append &&
        (!_hasMoreConversations || isLoading(MessagingSection.conversations))) {
      return false;
    }

    final page = append ? _conversationPage + 1 : 1;

    return _load(MessagingSection.conversations, (token, current) async {
      final result = _unwrap(
        await _api.getConversations(page: page, cancelToken: token),
      );

      if (!current()) return;

      _conversations = _merge(
        append ? _conversations : <ConversationListItem>[],
        result.items,
        (item) => item.conversationId,
      );

      _conversations.sort((a, b) => b.updatedAtUtc.compareTo(a.updatedAtUtc));

      _conversationPage = result.page;
      _hasMoreConversations = result.hasNextPage;
    });
  }

  Future<Conversation?> openConversation(SocialTargetRequest target) async {
    Conversation? result;

    final success = await _mutate((token) async {
      result = _unwrap(
        await _api.openConversation(target: target, cancelToken: token),
      );
    });

    if (!success || !_usable) return null;

    return result;
  }

  void closeConversation() {
    _remoteTypingTimer?.cancel();
    _remoteTypingTimer = null;
    _conversationRevision++;

    for (final section in [
      MessagingSection.conversation,
      MessagingSection.history,
      MessagingSection.sync,
      MessagingSection.receipts,
      MessagingSection.typing,
    ]) {
      _requests.remove(section)?.cancel();
      _errors.remove(section);
    }

    _activeConversationId = null;
    _conversation = null;
    _receipts = null;
    _typing = null;

    _messages.clear();
    _nextBeforeSequence = null;
    _syncCursor = 0;
    _hasMoreHistory = true;

    _notify();
  }

  Future<void> selectConversation(String conversationId) async {
    if (!_usable) return;

    closeConversation();

    _activeConversationId = conversationId;
    final revision = _conversationRevision;

    _notify();

    await Future.wait([
      loadConversation(),
      loadHistory(),
      loadReceipts(),
      loadTyping(),
    ]);

    if (!_usable || revision != _conversationRevision) {
      return;
    }

    await syncMessages();
  }

  Future<bool> loadConversation() async {
    final id = _activeConversationId;
    final revision = _conversationRevision;

    if (id == null) return false;

    return _load(MessagingSection.conversation, (token, current) async {
      final result = _unwrap(
        await _api.getConversation(conversationId: id, cancelToken: token),
      );

      if (!current() || revision != _conversationRevision) {
        return;
      }

      if (result.conversationId != id) {
        throw const FormatException('Conversation identifier mismatch');
      }

      _conversation = result;
    });
  }

  // ========================================
  // MESSAGE HISTORY
  // ========================================

  Future<bool> loadHistory({bool append = false}) async {
    final id = _activeConversationId;
    final revision = _conversationRevision;

    if (id == null) return false;

    if (append &&
        (!_hasMoreHistory ||
            _nextBeforeSequence == null ||
            isLoading(MessagingSection.history))) {
      return false;
    }

    _requests.remove(MessagingSection.sync)?.cancel();

    final before = append ? _nextBeforeSequence : null;

    return _load(MessagingSection.history, (token, current) async {
      final result = _unwrap(
        await _api.getHistory(
          conversationId: id,
          beforeSequence: before,
          cancelToken: token,
        ),
      );

      if (!current() || revision != _conversationRevision) {
        return;
      }

      if (result.conversationId != id) {
        throw const FormatException('History identifier mismatch');
      }

      if (!append) {
        _messages.clear();
        _syncCursor = 0;
      }

      _mergeMessages(result.messages);

      if (!append) {
        for (final message in result.messages) {
          if (message.sequence > _syncCursor) {
            _syncCursor = message.sequence;
          }
        }
      }

      _nextBeforeSequence = result.nextBeforeSequence;
      _hasMoreHistory = result.hasMore;
    });
  }

  Future<bool> syncMessages() async {
    final id = _activeConversationId;
    final revision = _conversationRevision;

    if (id == null ||
        isLoading(MessagingSection.history) ||
        isLoading(MessagingSection.sync)) {
      return false;
    }

    return _load(MessagingSection.sync, (token, current) async {
      var cursor = _syncCursor;

      // Bound each synchronization pass.
      for (var page = 0; page < 20; page++) {
        final result = _unwrap(
          await _api.syncMessages(
            conversationId: id,
            afterSequence: cursor,
            cancelToken: token,
          ),
        );

        if (!current() || revision != _conversationRevision) {
          return;
        }

        if (result.conversationId != id || result.nextAfterSequence < cursor) {
          throw const FormatException('Invalid message synchronization cursor');
        }

        _mergeMessages(result.messages);

        final next = result.nextAfterSequence;

        if (result.hasMore && next <= cursor) {
          throw const FormatException(
            'Message synchronization did not advance',
          );
        }

        cursor = next;
        _syncCursor = cursor;

        _notify();

        if (!result.hasMore) return;
      }
    });
  }

  // ========================================
  // MESSAGE OUTBOX
  // ========================================

  Future<bool> sendMessage(String content) async {
    final id = _activeConversationId;
    final text = content.trim();

    if (!canSend || id == null || text.isEmpty || text.length > 1000) {
      return false;
    }

    final pending = PendingMessage(
      conversationId: id,
      request: SendMessageRequest(
        clientMessageId: _messageIdFactory(),
        content: text,
      ),
      createdAtUtc: DateTime.now().toUtc(),
    );

    _enqueueRunning = true;
    _queuedMessageIds.add(pending.clientMessageId);
    _notify();

    try {
      await _updateOutbox((items) => [...items, pending]);

      if (!_usable) return false;

      unawaited(_drainMessageQueue());
      return true;
    } catch (error) {
      _queuedMessageIds.remove(pending.clientMessageId);

      if (_usable) {
        _errors[MessagingSection.outbox] = _failure(error);
      }

      return false;
    } finally {
      _enqueueRunning = false;
      _notify();
    }
  }

  Future<void> _drainMessageQueue() async {
    if (!_usable || _queueRunning || _mutating) return;

    _queueRunning = true;
    _notify();

    try {
      while (_usable) {
        PendingMessage? next;

        final visitedConversations = <String>{};

        for (final item in _outbox) {
          if (!visitedConversations.add(item.conversationId)) {
            continue;
          }

          if (_queuedMessageIds.contains(item.clientMessageId)) {
            next = item;
            break;
          }
        }

        final pending = next;
        if (pending == null) break;

        final success = await _mutate((token) => _sendPending(pending, token));

        _queuedMessageIds.remove(pending.clientMessageId);

        if (!_usable) break;

        if (!success) {
          // Preserve failed and unsent messages in persistent storage.
          // Stop the queue to avoid repeated failing requests.
          _queuedMessageIds.clear();
          _notify();
          break;
        }

        await _refreshAfterMutation(pending.conversationId);
        _notify();
      }
    } finally {
      _queueRunning = false;
      _notify();
    }
  }

  Future<void> _sendPending(PendingMessage pending, CancelToken token) async {
    final result = _unwrap(
      await _api.sendMessage(
        conversationId: pending.conversationId,
        request: pending.request,
        cancelToken: token,
      ),
    );

    if (!_usable) return;

    if (result.message.conversationId != pending.conversationId ||
        result.message.clientMessageId != pending.clientMessageId) {
      throw const FormatException('Message acknowledgement mismatch');
    }

    _mergeMessages([result.message]);

    await _updateOutbox(
      (items) => items
          .where((item) => item.clientMessageId != pending.clientMessageId)
          .toList(),
    );
  }

  Future<bool> retryPendingMessage(String clientMessageId) async {
    if (!_usable || !_outboxReady) return false;

    PendingMessage? pending;

    for (final item in _outbox) {
      if (item.clientMessageId == clientMessageId) {
        pending = item;
        break;
      }
    }

    final selected = pending;

    if (selected == null) return false;

    if (_queueRunning || _mutating || _enqueueRunning) return false;

    final conversationPending = _outbox
        .where((item) => item.conversationId == selected.conversationId)
        .toList();

    if (conversationPending.isEmpty ||
        conversationPending.first.clientMessageId != clientMessageId) {
      return false;
    }

    _queuedMessageIds.addAll(
      conversationPending.map((item) => item.clientMessageId),
    );
    _notify();

    await _drainMessageQueue();

    return _usable &&
        !_outbox.any(
          (item) => item.clientMessageId == selected.clientMessageId,
        );
  }

  Future<bool> discardPendingMessage(String clientMessageId) async {
    if (!_outboxReady || _queueRunning || _enqueueRunning) return false;

    return _mutate((token) async {
      await _updateOutbox(
        (items) => items
            .where((item) => item.clientMessageId != clientMessageId)
            .toList(),
      );

      _queuedMessageIds.remove(clientMessageId);
    });
  }

  Future<void> _refreshAfterMutation(String id) async {
    if (!_usable) return;

    _scheduleLiveRefresh();
  }

  // ========================================
  // MESSAGE REQUESTS
  // ========================================

  Future<bool> loadIncoming({bool append = false}) =>
      _loadMessageRequests(incoming: true, append: append);

  Future<bool> loadOutgoing({bool append = false}) =>
      _loadMessageRequests(incoming: false, append: append);

  Future<bool> _loadMessageRequests({
    required bool incoming,
    required bool append,
  }) async {
    final section = incoming
        ? MessagingSection.incoming
        : MessagingSection.outgoing;

    final hasMore = incoming ? _hasMoreIncoming : _hasMoreOutgoing;

    if (append && (!hasMore || isLoading(section))) {
      return false;
    }

    final page = append ? (incoming ? _incomingPage : _outgoingPage) + 1 : 1;

    return _load(section, (token, current) async {
      final ApiResponse<SocialPage<MessageRequestItem>> response;

      if (incoming) {
        response = await _api.getIncomingRequests(
          page: page,
          cancelToken: token,
        );
      } else {
        response = await _api.getOutgoingRequests(
          page: page,
          cancelToken: token,
        );
      }

      final result = _unwrap(response);

      if (!current()) return;

      final items = _merge(
        append ? (incoming ? _incoming : _outgoing) : <MessageRequestItem>[],
        result.items,
        (item) => item.requestId,
      );

      if (incoming) {
        _incoming = items;
        _incomingPage = result.page;
        _hasMoreIncoming = result.hasNextPage;
      } else {
        _outgoing = items;
        _outgoingPage = result.page;
        _hasMoreOutgoing = result.hasNextPage;
      }
    });
  }

  Future<bool> acceptRequest(String id) => _changeRequest(
    (token) => _api.acceptRequest(requestId: id, cancelToken: token),
  );

  Future<bool> rejectRequest(String id) => _changeRequest(
    (token) => _api.rejectRequest(requestId: id, cancelToken: token),
  );

  Future<bool> cancelRequest(String id) => _changeRequest(
    (token) => _api.cancelRequest(requestId: id, cancelToken: token),
  );

  Future<bool> _changeRequest(
    Future<ApiResponse<MessageRequestResponse>> Function(CancelToken token)
    action,
  ) async {
    final success = await _mutate((token) async {
      _unwrap(await action(token));
    });

    if (success && _usable) {
      await Future.wait([
        loadIncoming(),
        loadOutgoing(),
        loadConversations(),
        loadUnread(),
        loadConversation(),
      ]);
    }

    return success;
  }

  // ========================================
  // UNREAD / RECEIPTS / TYPING
  // ========================================

  Future<bool> loadUnread() =>
      _load(MessagingSection.unread, (token, current) async {
        final result = _unwrap(await _api.getUnread(cancelToken: token));

        if (current()) _unread = result;
      });

  Future<bool> loadReceipts() async {
    final id = _activeConversationId;
    final revision = _conversationRevision;

    if (id == null) return false;

    return _load(MessagingSection.receipts, (token, current) async {
      final result = _unwrap(
        await _api.getReceipts(conversationId: id, cancelToken: token),
      );

      if (current() &&
          revision == _conversationRevision &&
          result.conversationId == id) {
        _receipts = result;
      }
    });
  }

  Future<bool> loadTyping() async {
    final id = _activeConversationId;
    final revision = _conversationRevision;

    if (id == null) return false;

    return _load(MessagingSection.typing, (token, current) async {
      final result = _unwrap(
        await _api.getTyping(conversationId: id, cancelToken: token),
      );

      if (current() &&
          revision == _conversationRevision &&
          result.conversationId == id) {
        _remoteTypingTimer?.cancel();
        _remoteTypingTimer = null;
        _typing = result;

        if (result.isTyping) {
          final seconds = result.expiresInSeconds.clamp(1, 5).toInt();

          _remoteTypingTimer = Timer(Duration(seconds: seconds), () {
            if (!_usable ||
                revision != _conversationRevision ||
                id != _activeConversationId) {
              return;
            }

            _typing = null;
            _remoteTypingTimer = null;
            _notify();
          });
        }
      }
    });
  }

  // ========================================
  // DISPOSAL
  // ========================================

  // ========================================
  // MESSAGE MANAGEMENT
  // ========================================

  bool _ownsMessage(Message message) =>
      _usable &&
      message.conversationId == _activeConversationId &&
      _messages.containsKey(message.messageId);

  bool _withinMutationWindow(Message message) {
    final age = DateTime.now().toUtc().difference(message.createdAtUtc);

    return !age.isNegative && age < const Duration(minutes: 15);
  }

  bool canEditMessage(Message message) =>
      _ownsMessage(message) &&
      message.isMine &&
      !message.isDeleted &&
      !message.isSenderDeleted &&
      !message.isSystemMessage &&
      _withinMutationWindow(message);

  bool canDeleteForEveryone(Message message) => canEditMessage(message);

  bool canDeleteForSelf(Message message) => _ownsMessage(message);

  bool canReportMessage(Message message) =>
      _ownsMessage(message) &&
      !message.isMine &&
      !message.isDeleted &&
      !message.isSystemMessage;

  Future<bool> editMessage(Message message, String content) async {
    final text = content.trim();

    if (!canEditMessage(message) || text.isEmpty || text.length > 1000) {
      return false;
    }

    final id = message.conversationId;
    final revision = _conversationRevision;

    final success = await _mutate((token) async {
      final updated = _unwrap(
        await _api.editMessage(
          conversationId: id,
          messageId: message.messageId,
          request: EditMessageRequest(content: text, version: message.version),
          cancelToken: token,
        ),
      );

      if (!_usable || revision != _conversationRevision) {
        return;
      }

      if (updated.messageId != message.messageId ||
          updated.conversationId != id) {
        throw const FormatException('Edited message identifier mismatch');
      }

      _mergeMessages([updated]);
    });

    if (success && _usable) {
      await loadConversations();
    }

    return success;
  }

  Future<bool> deleteForEveryone(Message message) async {
    if (!canDeleteForEveryone(message)) return false;

    final id = message.conversationId;
    final revision = _conversationRevision;

    final success = await _mutate((token) async {
      final result = _unwrap(
        await _api.deleteForEveryone(
          conversationId: id,
          messageId: message.messageId,
          request: DeleteMessageRequest(version: message.version),
          cancelToken: token,
        ),
      );

      if (result.messageId != message.messageId || !result.deletedForEveryone) {
        throw const FormatException('Invalid message deletion acknowledgement');
      }

      if (!_usable || revision != _conversationRevision) {
        return;
      }

      _requests.remove(MessagingSection.history)?.cancel();
      _requests.remove(MessagingSection.sync)?.cancel();

      final previous = _messages[message.messageId];

      if (previous != null) {
        _messages[message.messageId] = Message(
          messageId: previous.messageId,
          conversationId: previous.conversationId,
          clientMessageId: previous.clientMessageId,
          sequence: previous.sequence,
          type: previous.type,
          content: null,
          systemPayloadJson: null,
          isMine: previous.isMine,
          isSenderDeleted: previous.isSenderDeleted,
          createdAtUtc: previous.createdAtUtc,
          editedAtUtc: previous.editedAtUtc,
          deletedForEveryoneAtUtc: result.deletedAtUtc,
          version: previous.version,
        );
      }
    });

    if (success && _usable) {
      await Future.wait([loadConversations(), loadUnread()]);
    }

    return success;
  }

  Future<bool> deleteForSelf(Message message) async {
    if (!canDeleteForSelf(message)) return false;

    final revision = _conversationRevision;

    final success = await _mutate((token) async {
      final result = _unwrap(
        await _api.deleteForSelf(
          conversationId: message.conversationId,
          messageId: message.messageId,
          cancelToken: token,
        ),
      );

      if (result.messageId != message.messageId || !result.deleted) {
        throw const FormatException('Invalid message deletion acknowledgement');
      }

      if (!_usable || revision != _conversationRevision) {
        return;
      }

      _requests.remove(MessagingSection.history)?.cancel();
      _requests.remove(MessagingSection.sync)?.cancel();

      _messages.remove(message.messageId);
    });

    if (success && _usable) {
      await Future.wait([loadConversations(), loadUnread()]);
    }

    return success;
  }

  Future<bool> reportMessage(
    Message message,
    ReportMessageRequest request,
  ) async {
    if (!canReportMessage(message)) return false;

    final description = request.description?.trim();

    if ((description?.length ?? 0) > 1000) {
      return false;
    }

    return _mutate((token) async {
      _unwrap(
        await _api.reportMessage(
          conversationId: message.conversationId,
          messageId: message.messageId,
          request: ReportMessageRequest(
            reason: request.reason,
            description: description,
          ),
          cancelToken: token,
        ),
      );
    });
  }

  // ========================================
  // CONVERSATION MANAGEMENT
  // ========================================

  Future<bool> updateMute({
    required String conversationId,
    required bool isMuted,
    DateTime? mutedUntilUtc,
  }) async {
    if (isMuted &&
        mutedUntilUtc != null &&
        !mutedUntilUtc.isAfter(DateTime.now().toUtc())) {
      return false;
    }

    final success = await _mutate((token) async {
      final result = _unwrap(
        await _api.updateMute(
          conversationId: conversationId,
          request: UpdateConversationMuteRequest(
            isMuted: isMuted,
            mutedUntilUtc: mutedUntilUtc,
          ),
          cancelToken: token,
        ),
      );

      if (result.conversationId != conversationId) {
        throw const FormatException('Mute identifier mismatch');
      }
    });

    if (success && _usable) {
      await loadConversations();
    }

    return success;
  }

  Future<bool> clearConversation(String conversationId) async {
    final revision = _conversationRevision;

    final success = await _mutate((token) async {
      final result = _unwrap(
        await _api.clearConversation(
          conversationId: conversationId,
          cancelToken: token,
        ),
      );

      if (result.conversationId != conversationId) {
        throw const FormatException('Clear conversation identifier mismatch');
      }

      if (!_usable ||
          revision != _conversationRevision ||
          _activeConversationId != conversationId) {
        return;
      }

      _requests.remove(MessagingSection.history)?.cancel();
      _requests.remove(MessagingSection.sync)?.cancel();

      _messages.removeWhere(
        (key, message) => message.sequence <= result.hiddenThroughSequence,
      );

      if (_syncCursor < result.hiddenThroughSequence) {
        _syncCursor = result.hiddenThroughSequence;
      }

      _nextBeforeSequence = null;
      _hasMoreHistory = false;
    });

    if (success && _usable) {
      await Future.wait([
        loadConversations(),
        loadUnread(),
        if (_activeConversationId == conversationId) loadConversation(),
        if (_activeConversationId == conversationId) syncMessages(),
      ]);
    }

    return success;
  }

  // ========================================
  // MESSAGE RECEIPTS
  // ========================================

  int get highestLoadedSequence {
    var highest = 0;

    for (final message in _messages.values) {
      if (message.sequence > highest) {
        highest = message.sequence;
      }
    }

    return highest;
  }

  Future<bool> markDelivered(int sequence) =>
      _updateReceipt(sequence, read: false);

  Future<bool> markRead(int sequence) => _updateReceipt(sequence, read: true);

  Future<bool> _updateReceipt(int sequence, {required bool read}) async {
    final id = _activeConversationId;
    final revision = _conversationRevision;

    if (!_usable ||
        id == null ||
        sequence <= 0 ||
        sequence > highestLoadedSequence) {
      return false;
    }

    final currentReceipt = _receipts;

    if (currentReceipt != null) {
      final previous = read
          ? currentReceipt.lastReadSequence
          : currentReceipt.lastDeliveredSequence;

      if (sequence <= previous) return true;
    }

    final success = await _load(MessagingSection.receipts, (
      token,
      current,
    ) async {
      final response = read
          ? await _api.markRead(
              conversationId: id,
              sequence: sequence,
              cancelToken: token,
            )
          : await _api.markDelivered(
              conversationId: id,
              sequence: sequence,
              cancelToken: token,
            );

      final result = _unwrap(response);

      if (!current() || revision != _conversationRevision) {
        return;
      }

      if (result.conversationId != id) {
        throw const FormatException('Receipt identifier mismatch');
      }

      _receipts = result;
    });

    if (success && read && _usable) {
      await loadUnread();
    }

    return success;
  }

  // ========================================
  // TYPING INDICATOR
  // ========================================

  Future<void> _typingUpdateTail = Future<void>.value();
  int _typingUpdateVersion = 0;

  Future<bool> updateTyping(bool isTyping) {
    final id = _activeConversationId;
    final revision = _conversationRevision;
    final version = ++_typingUpdateVersion;

    if (!_usable || id == null) {
      return Future<bool>.value(false);
    }

    final operation = _typingUpdateTail.then<bool>((_) async {
      if (!_usable ||
          revision != _conversationRevision ||
          id != _activeConversationId ||
          version != _typingUpdateVersion) {
        return false;
      }

      return _load(MessagingSection.typingUpdate, (token, current) async {
        _unwrap(
          await _api.updateTyping(
            conversationId: id,
            isTyping: isTyping,
            cancelToken: token,
          ),
        );
      });
    });

    _typingUpdateTail = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return operation;
  }

  // ========================================
  // REFRESH AND RECOVERY
  // ========================================

  // ========================================
  // LIVE UPDATES AND CONNECTION RECOVERY
  // ========================================

  void _bindLiveUpdates() {
    if (!_usable || _socialSubscription != null) return;

    final service = SocialSignalRService.instance;

    _socialSubscription = service.notifications.listen((event) {
      if (!_usable) return;

      switch (event.type) {
        case SocialNotificationType.messagesChanged:
        case SocialNotificationType.friendsChanged:
        case SocialNotificationType.blockListChanged:
        case SocialNotificationType.privacyChanged:
          _scheduleLiveRefresh();

        default:
          break;
      }
    });

    _messagingSubscription = service.messagingEvents.listen((event) {
      if (!_usable) return;

      final isActiveConversation =
          event.conversationId == _activeConversationId;

      switch (event.type) {
        case MessagingEventType.typingChanged:
          if (isActiveConversation) {
            unawaited(loadTyping());
          }
          break;

        case MessagingEventType.messageCreated:
        case MessagingEventType.messageEdited:
        case MessagingEventType.messageDeleted:
        case MessagingEventType.receiptChanged:
        case MessagingEventType.messageRequestChanged:
        case MessagingEventType.conversationChanged:
        case MessagingEventType.unreadCountChanged:
          _scheduleLiveRefresh();
          break;
      }
    });

    _restoredSubscription = service.connectionRestored.listen((_) {
      if (!_usable) return;

      _scheduleLiveRefresh();
    });
  }

  void _scheduleLiveRefresh() {
    if (!_usable) return;

    _liveRefreshPending = true;

    if (_liveRefreshRunning || _liveRefreshTimer != null) {
      return;
    }

    _liveRefreshTimer = Timer(const Duration(milliseconds: 400), () {
      _liveRefreshTimer = null;
      unawaited(_performLiveRefresh());
    });
  }

  Future<void> _performLiveRefresh() async {
    if (!_usable || _liveRefreshRunning || !_liveRefreshPending) {
      return;
    }

    if (_mutating || _requests.isNotEmpty) {
      _scheduleLiveRefresh();
      return;
    }

    _liveRefreshRunning = true;
    _liveRefreshPending = false;

    final id = _activeConversationId;
    final revision = _conversationRevision;

    try {
      await refreshInbox();

      if (!_usable ||
          id == null ||
          revision != _conversationRevision ||
          id != _activeConversationId) {
        return;
      }

      await Future.wait([loadConversation(), loadReceipts(), loadTyping()]);

      if (!_usable ||
          revision != _conversationRevision ||
          id != _activeConversationId) {
        return;
      }

      await syncMessages();
    } finally {
      _liveRefreshRunning = false;

      if (_usable && _liveRefreshPending) {
        _scheduleLiveRefresh();
      }
    }
  }

  Future<void> refreshInbox() async {
    if (!_usable) return;

    await Future.wait([
      loadConversations(),
      loadIncoming(),
      loadOutgoing(),
      loadUnread(),
    ]);
  }

  Future<void> refreshActiveConversation() async {
    final id = _activeConversationId;
    final revision = _conversationRevision;

    if (!_usable || id == null) return;

    await Future.wait([
      loadConversation(),
      loadHistory(),
      loadReceipts(),
      loadTyping(),
    ]);

    if (!_usable || revision != _conversationRevision) {
      return;
    }

    await syncMessages();
  }

  @override
  void dispose() {
    _remoteTypingTimer?.cancel();
    _remoteTypingTimer = null;
    _disposed = true;

    _liveRefreshTimer?.cancel();
    _liveRefreshTimer = null;

    final socialSubscription = _socialSubscription;
    final restoredSubscription = _restoredSubscription;
    final messagingSubscription = _messagingSubscription;

    _messagingSubscription = null;

    if (messagingSubscription != null) {
      unawaited(messagingSubscription.cancel());
    }

    _socialSubscription = null;
    _restoredSubscription = null;

    if (socialSubscription != null) {
      unawaited(socialSubscription.cancel());
    }

    if (restoredSubscription != null) {
      unawaited(restoredSubscription.cancel());
    }
    _conversationRevision++;

    for (final token in _requests.values) {
      token.cancel();
    }

    _requests.clear();
    _errors.clear();
    _messages.clear();
    _queuedMessageIds.clear();
    _outbox.clear();
    _conversations.clear();
    _incoming.clear();
    _outgoing.clear();

    super.dispose();
  }
}
