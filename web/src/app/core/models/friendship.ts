// ==========================================
// ENUMS
// ==========================================

export enum FriendRequestStatus {
  Pending = 1,
  Accepted = 2,
  Rejected = 3,
  Cancelled = 4,
  Expired = 5,
}

export enum SocialAudience {
  Everyone = 1,
  FriendsOnly = 2,
  Nobody = 3,
}

export enum SocialNotificationType {
  FriendRequestsChanged = 1,
  FriendsChanged = 2,
  PrivacyChanged = 3,
  PresenceChanged = 4,
  MessagesChanged = 5,
  BattleInvitesChanged = 6,
  BlockListChanged = 7,
}

export enum SocialPresenceStatus {
  Offline = 0,
  Online = 1,
  InGame = 2,
  Hidden = 3,
}

export enum SocialRelationshipStatus {
  None = 0,
  Friends = 1,
  OutgoingRequest = 2,
  IncomingRequest = 3,
  Blocked = 4,
  Unavailable = 5,
}

export enum UserReportReason {
  Harassment = 1,
  Spam = 2,
  InappropriateContent = 3,
  Impersonation = 4,
  Cheating = 5,
  Other = 6,
}

export enum UserReportStatus {
  Pending = 1,
  UnderReview = 2,
  Resolved = 3,
  Dismissed = 4,
}

// ==========================================
// COMMON REQUESTS
// ==========================================

export interface SocialTargetRequest {
  username: string;
  publicId: string;
}

export interface SocialPaginationRequest {
  page?: number;
  pageSize?: number;
}

export interface SocialSearchRequest extends SocialPaginationRequest {
  query: string;
}

export interface SocialCompleted {
  completed: boolean;
}

// ==========================================
// USER
// ==========================================

export interface SocialUser {
  publicId: string;
  username: string;
  countryCode: string | null;
}

// ==========================================
// PAGINATION
// ==========================================

export interface SocialPage<T> {
  page: number;
  pageSize: number;
  hasNextPage: boolean;
  items: T[];
}

// ==========================================
// FRIENDS
// ==========================================

export interface FriendListItem {
  user: SocialUser;
  friendsSinceUtc: string;
}

export interface FriendRequestListItem {
  requestId: string;
  user: SocialUser;
  status: FriendRequestStatus;
  createdAtUtc: string;
  expiresAtUtc: string;
}

export interface FriendRequestResponse {
  requestId: string;
  status: FriendRequestStatus;
  createdAtUtc: string;
  expiresAtUtc: string;
  respondedAtUtc: string | null;
}

// ==========================================
// BLOCKS
// ==========================================

export interface BlockedUser {
  user: SocialUser;
  blockedAtUtc: string;
}

// ==========================================
// RELATIONSHIP
// ==========================================

export interface SocialRelationshipResponse {
  status: SocialRelationshipStatus;
  pendingRequestId: string | null;
  friendsSinceUtc: string | null;
  canSendFriendRequest: boolean;
  canSendMessageRequest: boolean;
  canSendBattleInvite: boolean;
}

// ==========================================
// PRESENCE
// ==========================================

export interface SocialPresence {
  status: SocialPresenceStatus;
  lastSeenAtUtc: string | null;
}

// ==========================================
// PRIVACY
// ==========================================

export interface SocialPrivacy {
  friendRequests: SocialAudience;
  messages: SocialAudience;
  battleInvites: SocialAudience;
  onlineStatus: SocialAudience;
  lastSeen: SocialAudience;
}

// ==========================================
// NOTIFICATIONS
// ==========================================

export interface SocialNotification {
  type: SocialNotificationType;
  timestampUtc: string;
}

// ==========================================
// USER REPORTS
// ==========================================

export interface UserReportRequest {
  target: SocialTargetRequest;
  reason: UserReportReason;
  description?: string | null;
}

export interface UserReportResponse {
  reportId: string;
  status: UserReportStatus;
  createdAtUtc: string;
}

// ==========================================
// FRIEND LEADERBOARD
// ==========================================

export interface FriendLeaderboardRequest {
  mode?: string;
  period?: string;
  durationSeconds?: number;
  limit?: number;
}

export interface FriendLeaderboardEntry {
  rank: number;
  user: SocialUser;
  score: number;
  solvedCount: number | null;
  isCurrentUser: boolean;
}

export interface FriendLeaderboardResponse {
  mode: string;
  period: string;
  durationSeconds: number | null;
  rankedUserCount: number;
  entries: FriendLeaderboardEntry[];
  currentUser: FriendLeaderboardEntry | null;
}

// ==========================================
// PAGINATED RESPONSES
// ==========================================

export type SocialUserSearchResponse = SocialPage<SocialUser>;

export type FriendListResponse = SocialPage<FriendListItem>;

export type FriendRequestListResponse =
  SocialPage<FriendRequestListItem>;

export type BlockedUserListResponse = SocialPage<BlockedUser>;
