import {
  isRecord,
  isString,
  isNonEmptyString,
  isBoolean,
  isInteger,
  isPositiveInteger,
  isNonNegativeInteger,
  isFiniteNumber,
  isGuid,
  isDateTime,
  isArrayOf,
  isNullable,
} from './feature-validation';

import type {
  SocialUser,
  SocialPage,
  SocialCompleted,
  FriendListItem,
  FriendRequestListItem,
  FriendRequestResponse,
  BlockedUser,
  SocialRelationshipResponse,
  SocialPresence,
  SocialPrivacy,
  SocialNotification,
  UserReportResponse,
  FriendLeaderboardEntry,
  FriendLeaderboardResponse,
} from './friendship';

function isEnum(
  value: unknown,
  minimum: number,
  maximum: number,
): value is number {
  return isInteger(value) &&
    value >= minimum &&
    value <= maximum;
}

export function isSocialUser(
  value: unknown,
): value is SocialUser {
  return isRecord(value) &&
    isNonEmptyString(value['publicId']) &&
    isNonEmptyString(value['username']) &&
    isNullable(value['countryCode'], isString);
}

export function isSocialPage<T>(
  value: unknown,
  validate: (item: unknown) => item is T,
): value is SocialPage<T> {
  return isRecord(value) &&
    isPositiveInteger(value['page']) &&
    isPositiveInteger(value['pageSize']) &&
    isBoolean(value['hasNextPage']) &&
    isArrayOf(value['items'], validate);
}

export function isSocialCompleted(
  value: unknown,
): value is SocialCompleted {
  return isRecord(value) &&
    value['completed'] === true;
}

export function isFriendListItem(
  value: unknown,
): value is FriendListItem {
  return isRecord(value) &&
    isSocialUser(value['user']) &&
    isDateTime(value['friendsSinceUtc']);
}

export function isFriendRequestListItem(
  value: unknown,
): value is FriendRequestListItem {
  return isRecord(value) &&
    isGuid(value['requestId']) &&
    isSocialUser(value['user']) &&
    isEnum(value['status'], 1, 5) &&
    isDateTime(value['createdAtUtc']) &&
    isDateTime(value['expiresAtUtc']);
}

export function isFriendRequestResponse(
  value: unknown,
): value is FriendRequestResponse {
  return isRecord(value) &&
    isGuid(value['requestId']) &&
    isEnum(value['status'], 1, 5) &&
    isDateTime(value['createdAtUtc']) &&
    isDateTime(value['expiresAtUtc']) &&
    isNullable(value['respondedAtUtc'], isDateTime);
}

export function isBlockedUser(
  value: unknown,
): value is BlockedUser {
  return isRecord(value) &&
    isSocialUser(value['user']) &&
    isDateTime(value['blockedAtUtc']);
}

export function isSocialRelationshipResponse(
  value: unknown,
): value is SocialRelationshipResponse {
  return isRecord(value) &&
    isEnum(value['status'], 0, 5) &&
    isNullable(value['pendingRequestId'], isGuid) &&
    isNullable(value['friendsSinceUtc'], isDateTime) &&
    isBoolean(value['canSendFriendRequest']) &&
    isBoolean(value['canSendMessageRequest']) &&
    isBoolean(value['canSendBattleInvite']);
}

export function isSocialPresence(
  value: unknown,
): value is SocialPresence {
  return isRecord(value) &&
    isEnum(value['status'], 0, 3) &&
    isNullable(value['lastSeenAtUtc'], isDateTime);
}

export function isSocialPrivacy(
  value: unknown,
): value is SocialPrivacy {
  return isRecord(value) &&
    isEnum(value['friendRequests'], 1, 3) &&
    isEnum(value['messages'], 1, 3) &&
    isEnum(value['battleInvites'], 1, 3) &&
    isEnum(value['onlineStatus'], 1, 3) &&
    isEnum(value['lastSeen'], 1, 3);
}

export function isSocialNotification(
  value: unknown,
): value is SocialNotification {
  return isRecord(value) &&
    isEnum(value['type'], 1, 7) &&
    isDateTime(value['timestampUtc']);
}

export function isUserReportResponse(
  value: unknown,
): value is UserReportResponse {
  return isRecord(value) &&
    isGuid(value['reportId']) &&
    isEnum(value['status'], 1, 4) &&
    isDateTime(value['createdAtUtc']);
}

export function isFriendLeaderboardEntry(
  value: unknown,
): value is FriendLeaderboardEntry {
  return isRecord(value) &&
    isPositiveInteger(value['rank']) &&
    isSocialUser(value['user']) &&
    isFiniteNumber(value['score']) &&
    isNullable(
      value['solvedCount'],
      isNonNegativeInteger,
    ) &&
    isBoolean(value['isCurrentUser']);
}

export function isFriendLeaderboardResponse(
  value: unknown,
): value is FriendLeaderboardResponse {
  return isRecord(value) &&
    isNonEmptyString(value['mode']) &&
    isNonEmptyString(value['period']) &&
    isNullable(
      value['durationSeconds'],
      isPositiveInteger,
    ) &&
    isNonNegativeInteger(value['rankedUserCount']) &&
    isArrayOf(
      value['entries'],
      isFriendLeaderboardEntry,
    ) &&
    isNullable(
      value['currentUser'],
      isFriendLeaderboardEntry,
    );
}

export function isFriendListResponse(
  value: unknown,
): value is SocialPage<FriendListItem> {
  return isSocialPage(value, isFriendListItem);
}

export function isFriendRequestListResponse(
  value: unknown,
): value is SocialPage<FriendRequestListItem> {
  return isSocialPage(value, isFriendRequestListItem);
}

export function isBlockedUserListResponse(
  value: unknown,
): value is SocialPage<BlockedUser> {
  return isSocialPage(value, isBlockedUser);
}

export function isSocialUserSearchResponse(
  value: unknown,
): value is SocialPage<SocialUser> {
  return isSocialPage(value, isSocialUser);
}
