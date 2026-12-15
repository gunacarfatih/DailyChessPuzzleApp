import type {
  SocialPage,
  SocialUser,
  SocialTargetRequest,
  SocialPaginationRequest,
} from './friendship';

// ==========================================
// ENUM TYPES
// ==========================================

export enum ConversationStatus {
  Pending = 1,
  Active = 2,
  Rejected = 3,
  Closed = 4,
}

export enum MessageRequestStatus {
  Pending = 1,
  Accepted = 2,
  Rejected = 3,
  Cancelled = 4,
}

export enum MessageType {
  Text = 1,
  BattleInvite = 2,
  BattleResult = 3,
}

export enum MessageDeliveryStatus {
  Sent = 1,
  Delivered = 2,
  Read = 3,
}

export enum MessageReportReason {
  Harassment = 1,
  Spam = 2,
  InappropriateContent = 3,
  Threat = 4,
  Other = 5,
}

export enum MessageReportStatus {
  Pending = 1,
  UnderReview = 2,
  Resolved = 3,
  Dismissed = 4,
}

export enum MessagingEventType {
  MessageCreated = 1,
  MessageEdited = 2,
  MessageDeleted = 3,
  ReceiptChanged = 4,
  MessageRequestChanged = 5,
  ConversationChanged = 6,
  TypingChanged = 7,
  UnreadCountChanged = 8,
}

// ==========================================
// CONVERSATION
// ==========================================

export interface ConversationResponse {
  conversationId: string;
  status: ConversationStatus;
  lastMessageSequence: number;
  createdAtUtc: string;
  updatedAtUtc: string;
  lastMessageAtUtc: string | null;
  canSendDirectly: boolean;
  requiresMessageRequest: boolean;
}

// ==========================================
// MESSAGE
// ==========================================

export interface MessageResponse {
  messageId: string;
  conversationId: string;
  clientMessageId: string;
  sequence: number;
  type: MessageType;
  content: string | null;
  systemPayloadJson: string | null;
  isMine: boolean;
  isSenderDeleted: boolean;
  createdAtUtc: string;
  editedAtUtc: string | null;
  deletedForEveryoneAtUtc: string | null;
  version: number;
}

// ==========================================
// SEND MESSAGE
// ==========================================

export interface SendMessageRequest {
  clientMessageId: string;
  content: string;
}

export interface SendMessageResponse {
  message: MessageResponse;
  conversationStatus: ConversationStatus;
  messageRequestId: string | null;
}

// ==========================================
// MESSAGE MUTATIONS
// ==========================================

export interface EditMessageRequest {
  content: string;
  version: number;
}

export interface DeleteMessageRequest {
  version: number;
}

export interface MessageDeletionResponse {
  messageId: string;
  deleted: boolean;
  deletedForEveryone: boolean;
  deletedAtUtc: string;
}

// ==========================================
// MESSAGE HISTORY
// ==========================================

export interface MessageHistoryRequest {
  beforeSequence?: number;
  pageSize?: number;
}

export interface MessageHistoryResponse {
  conversationId: string;
  messages: MessageResponse[];
  hasMore: boolean;
  nextBeforeSequence: number | null;
}

// ==========================================
// MESSAGE SYNCHRONIZATION
// ==========================================

export interface MessageSyncRequest {
  afterSequence?: number;
  pageSize?: number;
}

export interface MessageSyncResponse {
  conversationId: string;
  messages: MessageResponse[];
  nextAfterSequence: number;
  lastMessageSequence: number;
  hasMore: boolean;
}

// ==========================================
// MESSAGE REQUESTS
// ==========================================

export interface MessageRequestResponse {
  requestId: string;
  conversationId: string;
  status: MessageRequestStatus;
  createdAtUtc: string;
  respondedAtUtc: string | null;
}

// ==========================================
// CONVERSATION MUTE
// ==========================================

export interface UpdateConversationMuteRequest {
  isMuted: boolean;
  mutedUntilUtc?: string | null;
}

export interface ConversationMuteResponse {
  conversationId: string;
  isMuted: boolean;
  mutedUntilUtc: string | null;
}

// ==========================================
// DELIVERY AND READ RECEIPTS
// ==========================================

export interface UpdateMessageReceiptRequest {
  sequence: number;
}

export interface ConversationReceiptResponse {
  conversationId: string;
  lastDeliveredSequence: number;
  lastReadSequence: number;
  otherLastDeliveredSequence: number;
  otherLastReadSequence: number;
  lastMessageSequence: number;
}

// ==========================================
// TYPING
// ==========================================

export interface UpdateTypingRequest {
  isTyping: boolean;
}

export interface TypingStatusResponse {
  conversationId: string;
  isTyping: boolean;
  expiresInSeconds: number;
}

// ==========================================
// UNREAD MESSAGES
// ==========================================

export interface UnreadMessagesResponse {
  unreadMessages: number;
  unreadConversations: number;
  pendingMessageRequests: number;
}

// ==========================================
// MESSAGE REPORTS
// ==========================================

export interface ReportMessageRequest {
  reason: MessageReportReason;
  description?: string | null;
}

export interface MessageReportResponse {
  reportId: string;
  status: MessageReportStatus;
  createdAtUtc: string;
}

// ==========================================
// REAL-TIME EVENTS
// ==========================================

export interface MessagingEvent {
  type: MessagingEventType;
  conversationId: string;
  timestampUtc: string;
}

// ==========================================
// MESSAGE REQUEST LIST
// ==========================================

export interface MessageRequestItem {
  requestId: string;
  conversationId: string;
  status: MessageRequestStatus;
  createdAtUtc: string;
  user: SocialUser;
}

export type MessageRequestListResponse =
  SocialPage<MessageRequestItem>;

// ==========================================
// COMMON REQUESTS
// ==========================================

export type OpenConversationRequest = SocialTargetRequest;

export type ConversationListRequest = SocialPaginationRequest;

export type MessageRequestListRequest = SocialPaginationRequest;

// ==========================================
// PENDING MESSAGE
// ==========================================

export interface PendingMessage {
  conversationId: string;
  clientMessageId: string;
  content: string;
  createdAtUtc: string;
}

// ==========================================
// MESSAGE LIMITS
// ==========================================

export const MESSAGING_LIMITS = {
  maxContentLength: 1000,
  maxReportDescriptionLength: 1000,
  defaultHistoryPageSize: 50,
  defaultSyncPageSize: 50,
  defaultListPageSize: 20,
} as const;

// ==========================================
// ENUM NORMALIZATION
// ==========================================

export function normalizeMessagingEnum<T extends number>(
  enumType: Record<string, string | number>,
  value: unknown,
): T {
  if (typeof value === 'number' && Number.isInteger(value)) {
    if (typeof enumType[String(value)] === 'string') {
      return value as T;
    }
  }

  if (typeof value === 'string') {
    const normalized = value.trim().toLowerCase();

    for (const [key, enumValue] of Object.entries(enumType)) {
      if (typeof enumValue !== 'number') {
        continue;
      }

      if (
        key.toLowerCase() === normalized ||
        String(enumValue) === normalized
      ) {
        return enumValue as T;
      }
    }
  }

  throw new TypeError(`Invalid messaging enum: ${String(value)}`);
}


export interface ConversationListItem {
  conversationId: string;
  otherUser: SocialUser | null;
  status: ConversationStatus;
  lastMessage: MessageResponse | null;
  unreadCount: number;
  isMuted: boolean;
  mutedUntilUtc: string | null;
  updatedAtUtc: string;
}


export type ConversationListResponse =
  SocialPage<ConversationListItem>;


export interface ClearConversationResponse {
  conversationId: string;
  hiddenThroughSequence: number;
  clearedAtUtc: string;
}


export interface MessageRequestListItem {
  requestId: string;
  conversationId: string;
  status: MessageRequestStatus;
  createdAtUtc: string;
  user: SocialUser;
}
