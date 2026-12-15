import {
  isClearConversationResponse,
  isConversationListResponse,
  isConversationMuteResponse,
  isConversationReceiptResponse,
  isConversationResponse,
  isMessageDeletionResponse,
  isMessageHistoryResponse,
  isMessageReportResponse,
  isMessageRequestListResponse,
  isMessageRequestResponse,
  isMessageResponse,
  isMessageSyncResponse,
  isSendMessageResponse,
  isTypingStatusResponse,
  isUnreadMessagesResponse,
} from '../models/messaging-response-validation';

import {
  isSocialCompleted,
} from '../models/friendship-response-validation';
import type { UpdateConversationMuteRequest } from '../models/messaging';
import type { SendMessageRequest } from '../models/messaging';
import type { EditMessageRequest } from '../models/messaging';
import type { DeleteMessageRequest } from '../models/messaging';
import type { ReportMessageRequest } from '../models/messaging';
import type { SocialTargetRequest } from '../models/friendship';

import { Injectable, inject } from '@angular/core';

import { FeatureApi, FeatureQuery } from './feature-api';
import { ApiEndpoints } from '../constants/api-endpoints';


@Injectable({ providedIn: 'root' })
export class MessagingApi {
  private readonly api = inject(FeatureApi);
  private readonly endpoints = ApiEndpoints.messaging;

  getConversations(query: FeatureQuery = {}) {
    return this.api.get(
      this.endpoints.conversations,
      isConversationListResponse,
      query,
    );
  }

  openConversation(request: SocialTargetRequest) {
    return this.api.post(
      this.endpoints.openConversation,
      request,
      isConversationResponse,
    );
  }

  getConversation(conversationId: string) {
    return this.api.get(
      this.endpoints.conversation(conversationId),
      isConversationResponse,
    );
  }

  updateMute(conversationId: string, request: UpdateConversationMuteRequest) {
    return this.api.put(
      this.endpoints.mute(conversationId),
      request,
      isConversationMuteResponse,
    );
  }

  clearConversation(conversationId: string) {
    return this.api.post(
      this.endpoints.clear(conversationId),
      null,
      isClearConversationResponse,
    );
  }

  getMessages(
    conversationId: string,
    query: FeatureQuery = {},
  ) {
    return this.api.get(
      this.endpoints.messages(conversationId),
      isMessageHistoryResponse,
      query,
    );
  }

  syncMessages(
    conversationId: string,
    query: FeatureQuery = {},
  ) {
    return this.api.get(
      this.endpoints.sync(conversationId),
      isMessageSyncResponse,
      query,
    );
  }

  sendMessage(conversationId: string, request: SendMessageRequest) {
    return this.api.post(
      this.endpoints.messages(conversationId),
      request,
      isSendMessageResponse,
    );
  }

  editMessage(
    conversationId: string,
    messageId: string,
    request: EditMessageRequest,
  ) {
    return this.api.put(
      this.endpoints.message(conversationId, messageId),
      request,
      isMessageResponse,
    );
  }

  deleteForEveryone(
    conversationId: string,
    messageId: string, request: DeleteMessageRequest,
  ) {
    return this.api.post(
      this.endpoints.deleteForEveryone(
        conversationId,
        messageId,
      ),
      request,
      isMessageDeletionResponse,
    );
  }

  deleteForSelf(
    conversationId: string,
    messageId: string,
  ) {
    return this.api.delete(
      this.endpoints.deleteForSelf(
        conversationId,
        messageId,
      ),
      null,
      isMessageDeletionResponse,
    );
  }

  reportMessage(
    conversationId: string,
    messageId: string,
    request: ReportMessageRequest,
  ) {
    return this.api.post(
      this.endpoints.report(conversationId, messageId),
      request,
      isMessageReportResponse,
    );
  }

  getIncomingRequests(page = 1, pageSize = 20) {
    return this.api.get(
      this.endpoints.incomingRequests,
      isMessageRequestListResponse,
      { page, pageSize },
    );
  }

  getOutgoingRequests(page = 1, pageSize = 20) {
    return this.api.get(
      this.endpoints.outgoingRequests,
      isMessageRequestListResponse,
      { page, pageSize },
    );
  }

  acceptRequest(requestId: string) {
    return this.api.post(
      this.endpoints.acceptRequest(requestId),
      null,
      isMessageRequestResponse,
    );
  }

  rejectRequest(requestId: string) {
    return this.api.post(
      this.endpoints.rejectRequest(requestId),
      null,
      isMessageRequestResponse,
    );
  }

  cancelRequest(requestId: string) {
    return this.api.post(
      this.endpoints.cancelRequest(requestId),
      null,
      isMessageRequestResponse,
    );
  }

  getReceipts(conversationId: string) {
    return this.api.get(
      this.endpoints.receipts(conversationId),
      isConversationReceiptResponse,
    );
  }

  markDelivered(conversationId: string, sequence: number) {
    return this.api.post(
      this.endpoints.delivered(conversationId),
      { sequence },
      isConversationReceiptResponse,
    );
  }

  markRead(conversationId: string, sequence: number) {
    return this.api.post(
      this.endpoints.read(conversationId),
      { sequence },
      isConversationReceiptResponse,
    );
  }

  getTyping(conversationId: string) {
    return this.api.get(
      this.endpoints.typing(conversationId),
      isTypingStatusResponse,
    );
  }

  updateTyping(conversationId: string, isTyping: boolean) {
    return this.api.put(
      this.endpoints.typing(conversationId),
      { isTyping },
      isSocialCompleted,
    );
  }

  getUnread() {
    return this.api.get(
      this.endpoints.unread,
      isUnreadMessagesResponse,
    );
  }
}
