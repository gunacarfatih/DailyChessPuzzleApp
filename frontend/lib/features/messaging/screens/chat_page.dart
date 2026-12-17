import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';

import '../models/messaging_models.dart';
import '../providers/messaging_provider.dart';
import '../widgets/message_actions.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_composer.dart';
import '../widgets/pending_message_tile.dart';

enum _ChatAction { refresh, mute, unmute, clear }

class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.conversationId,
    required this.username,
  });

  final String conversationId;
  final String username;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> with WidgetsBindingObserver {
  final _history = ScrollController();
  bool _foreground = true;

  Timer? _receiptTimer;
  bool _receiptRunning = false;

  Timer? _typingStopTimer;
  DateTime? _lastTypingSentAt;
  late final MessagingProvider _provider;
  late final int _generation;

  bool get _current =>
      mounted &&
      context.read<AuthProvider>().isLoggedIn &&
      context.read<AuthProvider>().sessionGeneration == _generation &&
      _provider.activeConversationId == widget.conversationId;

  @override
  void initState() {
    super.initState();

    _provider = context.read<MessagingProvider>();
    _generation = _provider.sessionGeneration;

    WidgetsBinding.instance.addObserver(this);
    _provider.addListener(_scheduleReceipts);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      if (context.read<AuthProvider>().sessionGeneration != _generation) {
        return;
      }

      await _provider.selectConversation(widget.conversationId);
    });
  }

  // ========================================
  // DELIVERY AND READ RECEIPTS
  // ========================================

  bool get _visible =>
      _current && _foreground && ModalRoute.of(context)?.isCurrent == true;

  void _scheduleReceipts() {
    if (!mounted || _receiptRunning || _receiptTimer != null) {
      return;
    }

    _receiptTimer = Timer(Duration(milliseconds: 350), () {
      _receiptTimer = null;
      unawaited(_flushReceipts());
    });
  }

  Future<void> _flushReceipts() async {
    if (!_visible || _receiptRunning) return;

    if (_provider.isLoading(MessagingSection.receipts)) {
      _scheduleReceipts();
      return;
    }

    final sequence = _provider.highestLoadedSequence;

    if (sequence <= 0) return;

    final receipts = _provider.receipts;

    if (receipts != null &&
        receipts.lastReadSequence >= sequence &&
        receipts.lastDeliveredSequence >= sequence) {
      return;
    }

    _receiptRunning = true;

    try {
      final delivered = await _provider.markDelivered(sequence);

      if (delivered && _visible) {
        await _provider.markRead(sequence);
      }
    } finally {
      _receiptRunning = false;

      if (_visible && _provider.highestLoadedSequence > sequence) {
        _scheduleReceipts();
      }
    }
  }

  // ========================================
  // TYPING INDICATOR
  // ========================================

  void _handleTyping(bool isTyping) {
    if (!_visible) return;

    _typingStopTimer?.cancel();

    if (!isTyping) {
      if (_lastTypingSentAt == null) return;

      _lastTypingSentAt = null;
      unawaited(_provider.updateTyping(false));
      return;
    }

    final now = DateTime.now();
    final last = _lastTypingSentAt;

    if (last == null || now.difference(last) >= Duration(seconds: 3)) {
      _lastTypingSentAt = now;
      unawaited(_provider.updateTyping(true));
    }

    _typingStopTimer = Timer(Duration(seconds: 4), () {
      if (!_current) return;

      _lastTypingSentAt = null;
      unawaited(_provider.updateTyping(false));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;

    if (!_foreground) {
      _receiptTimer?.cancel();
      _receiptTimer = null;

      _typingStopTimer?.cancel();
      _lastTypingSentAt = null;

      if (_current) {
        unawaited(_provider.updateTyping(false));
      }

      return;
    }

    if (_current) {
      unawaited(_provider.refreshActiveConversation());
      _scheduleReceipts();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _receiptTimer?.cancel();
    _typingStopTimer?.cancel();

    _provider.removeListener(_scheduleReceipts);

    final provider = _provider;
    final conversationId = widget.conversationId;

    // Avoid notifying other widgets during route disposal.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (provider.activeConversationId == conversationId) {
        provider.closeConversation();
      }
    });

    _history.dispose();
    super.dispose();
  }

  void _feedback(bool success) {
    if (!_current || success) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).messagingOperationFailedRetry,
        ),
      ),
    );
  }

  Future<bool> _confirm(String title, String description) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context).messagingCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLocalizations.of(context).messagingConfirm),
          ),
        ],
      ),
    );

    return result == true && _current;
  }

  Future<String?> _editDialog(Message message) async {
    var text = message.content ?? '';

    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context).messagingEditMessage),
        content: TextFormField(
          initialValue: text,
          autofocus: true,
          minLines: 1,
          maxLines: 5,
          maxLength: 1000,
          onChanged: (value) => text = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLocalizations.of(context).messagingCancel),
          ),
          FilledButton(
            onPressed: () {
              final value = text.trim();

              if (value.isNotEmpty && value.length <= 1000) {
                Navigator.pop(dialogContext, value);
              }
            },
            child: Text(AppLocalizations.of(context).messagingSave),
          ),
        ],
      ),
    );
  }

  Future<ReportMessageRequest?> _reportDialog() {
    var reason = MessageReportReason.harassment;
    var description = '';

    return showDialog<ReportMessageRequest>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(AppLocalizations.of(context).messagingReportMessage),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<MessageReportReason>(
                  initialValue: reason,
                  isExpanded: true,
                  items: MessageReportReason.values.map((value) {
                    return DropdownMenuItem(
                      value: value,
                      child: Text(switch (value) {
                        MessageReportReason.harassment => AppLocalizations.of(
                          context,
                        ).messagingHarassment,
                        MessageReportReason.spam => AppLocalizations.of(
                          context,
                        ).messagingSpam,
                        MessageReportReason.inappropriateContent =>
                          AppLocalizations.of(context)
                              .messagingInappropriateContent,
                        MessageReportReason.threat => AppLocalizations.of(
                          context,
                        ).messagingThreat,
                        MessageReportReason.other => AppLocalizations.of(
                          context,
                        ).messagingOther,
                      }),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => reason = value);
                    }
                  },
                ),
                TextField(
                  maxLength: 1000,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)
                        .messagingDescription,
                  ),
                  onChanged: (value) {
                    setDialogState(() => description = value);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(AppLocalizations.of(context).messagingCancel),
            ),
            FilledButton(
              onPressed:
                  reason == MessageReportReason.other &&
                      description.trim().isEmpty
                  ? null
                  : () => Navigator.pop(
                      dialogContext,
                      ReportMessageRequest(
                        reason: reason,
                        description: description.trim(),
                      ),
                    ),
              child: Text(AppLocalizations.of(context).messagingReport),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _messageAction(Message message) async {
    if (!_current || _provider.isMutating) return;

    final action = await showMessageActions(context, _provider, message);

    if (!mounted || !_current || action == null) return;

    switch (action) {
      case MessageAction.edit:
        final text = await _editDialog(message);

        if (_current && text != null) {
          _feedback(await _provider.editMessage(message, text));
        }

      case MessageAction.deleteForEveryone:
        if (await _confirm(
          AppLocalizations.of(context).messagingDeleteEveryoneQuestion,
          AppLocalizations.of(context).messagingDeleteEveryoneDescription,
        )) {
          if (!mounted || !_current) return;
          _feedback(await _provider.deleteForEveryone(message));
        }

      case MessageAction.deleteForSelf:
        if (await _confirm(
          AppLocalizations.of(context).messagingDeleteSelfQuestion,
          AppLocalizations.of(context).messagingDeleteSelfDescription,
        )) {
          if (!mounted || !_current) return;
          _feedback(await _provider.deleteForSelf(message));
        }

      case MessageAction.report:
        final request = await _reportDialog();

        if (_current && request != null) {
          final success = await _provider.reportMessage(message, request);

          if (!mounted || !_current) return;

          if (success) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context).messagingReportSubmitted,
                ),
              ),
            );
          } else {
            _feedback(false);
          }
        }
    }
  }

  Future<void> _chatAction(_ChatAction action) async {
    if (!_current) return;

    switch (action) {
      case _ChatAction.refresh:
        await _provider.refreshActiveConversation();

      case _ChatAction.mute:
      case _ChatAction.unmute:
        _feedback(
          await _provider.updateMute(
            conversationId: widget.conversationId,
            isMuted: action == _ChatAction.mute,
          ),
        );

      case _ChatAction.clear:
        if (await _confirm(
          AppLocalizations.of(context).messagingClearQuestion,
          AppLocalizations.of(context).messagingClearDescription,
        )) {
          if (!mounted || !_current) return;
          _feedback(await _provider.clearConversation(widget.conversationId));
        }
    }
  }

  IconData? _deliveryIcon(MessagingProvider provider, Message message) {
    return switch (provider.receipts?.statusFor(message)) {
      MessageDeliveryStatus.sent => Icons.check,
      MessageDeliveryStatus.delivered => Icons.done_all,
      MessageDeliveryStatus.read => Icons.done_all,
      null => null,
    };
  }

  Future<bool> _send(String content) async {
    if (!_current) return false;

    final success = await _provider.sendMessage(content);

    if (!_current) return false;

    if (!success) {
      _feedback(false);
    } else if (_history.hasClients && _history.offset <= 80) {
      _history.jumpTo(0);
    }
    return success;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MessagingProvider>();
    final messages = provider.messages.reversed.toList();
    final confirmedClientIds = messages
        .where((message) => message.isMine)
        .map((message) => message.clientMessageId)
        .toSet();

    final pending = provider.activePendingMessages
        .where((item) => !confirmedClientIds.contains(item.clientMessageId))
        .toList()
        .reversed
        .toList();

    final loading = provider.isLoading(MessagingSection.history);
    final failed = provider.errorFor(MessagingSection.history) != null;

    final muted = provider.conversations.any(
      (item) => item.conversationId == widget.conversationId && item.isMuted,
    );

    final selected = provider.activeConversationId == widget.conversationId;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.username,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          PopupMenuButton<_ChatAction>(
            enabled: selected && !provider.isMutating,
            onSelected: _chatAction,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _ChatAction.refresh,
                child: Text(AppLocalizations.of(context).messagingRefresh),
              ),
              PopupMenuItem(
                value: muted ? _ChatAction.unmute : _ChatAction.mute,
                child: Text(
                  muted
                      ? AppLocalizations.of(context).messagingUnmute
                      : AppLocalizations.of(context).messagingMute,
                ),
              ),
              PopupMenuItem(
                value: _ChatAction.clear,
                child: Text(
                  AppLocalizations.of(context).messagingClearConversation,
                ),
              ),
            ],
          ),
        ],
      ),
      body: !selected
          ? Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (provider.conversation == null &&
                    provider.isLoading(MessagingSection.conversation))
                  LinearProgressIndicator(),
                if (provider.conversation == null &&
                    provider.errorFor(MessagingSection.conversation) != null)
                  TextButton(
                    onPressed: provider.loadConversation,
                    child: Text(
                      AppLocalizations.of(context)
                          .messagingConversationLoadFailed,
                    ),
                  ),
                if (provider.conversation?.requiresMessageRequest == true)
                  Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      AppLocalizations.of(context).messagingApprovalRequired,
                      textAlign: TextAlign.center,
                    ),
                  ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: provider.refreshActiveConversation,
                    child: ListView(
                      controller: _history,
                      reverse: true,
                      physics: AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: [
                        for (final item in pending)
                          PendingMessageTile(
                            key: ValueKey(item.clientMessageId),
                            message: item,
                            busy: provider.isPendingMessageSending(
                              item.clientMessageId,
                            ),
                            onRetry: () async {
                              _feedback(
                                await provider.retryPendingMessage(
                                  item.clientMessageId,
                                ),
                              );
                            },
                            onDiscard: () async {
                              if (await _confirm(
                                AppLocalizations.of(context)
                                    .messagingDiscardQuestion,
                                AppLocalizations.of(context)
                                    .messagingDiscardDescription,
                              )) {
                                _feedback(
                                  await provider.discardPendingMessage(
                                    item.clientMessageId,
                                  ),
                                );
                              }
                            },
                          ),
                        for (final message in messages)
                          MessageBubble(
                            key: ValueKey(message.messageId),
                            message: message,
                            deliveryIcon: _deliveryIcon(provider, message),
                            isRead:
                                provider.receipts?.statusFor(message) ==
                                MessageDeliveryStatus.read,
                            onLongPress: provider.isMutating
                                ? null
                                : () => _messageAction(message),
                          ),
                        if (loading)
                          Center(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        else if (failed)
                          TextButton(
                            onPressed: () => provider.loadHistory(
                              append: messages.isNotEmpty,
                            ),
                            child: Text(
                              AppLocalizations.of(context)
                                  .messagingMessagesLoadFailed,
                            ),
                          )
                        else if (messages.isNotEmpty && provider.hasMoreHistory)
                          TextButton(
                            onPressed: () => provider.loadHistory(append: true),
                            child: Text(
                              AppLocalizations.of(context).messagingLoadOlder,
                            ),
                          )
                        else if (messages.isEmpty && pending.isEmpty)
                          Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                AppLocalizations.of(context)
                                    .messagingNoMessagesYet,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (!provider.outboxReady &&
                    provider.errorFor(MessagingSection.outbox) != null)
                  TextButton(
                    onPressed: provider.restoreOutbox,
                    child: Text(
                      AppLocalizations.of(context).messagingRestorePending,
                    ),
                  ),
                if (provider.isRemoteTyping)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.more_horiz, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          AppLocalizations.of(context).messagingTyping,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                MessageComposer(
                  key: ValueKey(widget.conversationId),
                  enabled: provider.canCompose,
                  sendEnabled: provider.canSend,
                  onTypingChanged: _handleTyping,
                  onSend: _send,
                ),
              ],
            ),
    );
  }
}
