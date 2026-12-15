import type {
  RushLeaderboardEntry,
  RushLeaderboardResponse,
  RushStatsResponse,
  RushHistoryEntry,
  RushHistoryResponse,
} from './rush';

import {
  isRecord,
  isNonEmptyString,
  isString,
  isInteger,
  isPositiveInteger,
  isNonNegativeInteger,
  isFiniteNumber,
  isGuid,
  isDateTime,
  isArrayOf,
  isNullable,
} from './feature-validation';

function isRushDuration(
  value: unknown,
): value is 180 | 300 {
  return value === 180 || value === 300;
}

function isNonNegativeNumber(
  value: unknown,
): value is number {
  return isFiniteNumber(value) && value >= 0;
}

export function isRushLeaderboardEntry(
  value: unknown,
): value is RushLeaderboardEntry {
  return isRecord(value) &&
    isPositiveInteger(value['rank']) &&
    isNonEmptyString(value['publicId']) &&
    isNonEmptyString(value['username']) &&
    isNullable(value['countryCode'], isString) &&
    isNonNegativeInteger(value['score']);
}

export function isRushLeaderboardResponse(
  value: unknown,
): value is RushLeaderboardResponse {
  return isRecord(value) &&
    isRushDuration(value['durationSeconds']) &&
    isNonEmptyString(value['period']) &&
    isNullable(value['countryCode'], isString) &&
    isArrayOf(value['entries'], isRushLeaderboardEntry) &&
    isNullable(
      value['currentUser'],
      isRushLeaderboardEntry,
    );
}

export function isRushStatsResponse(
  value: unknown,
): value is RushStatsResponse {
  return isRecord(value) &&
    isRushDuration(value['durationSeconds']) &&
    isNonNegativeInteger(value['totalGames']) &&
    isNonNegativeInteger(value['bestScore']) &&
    isNonNegativeInteger(value['totalSolved']) &&
    isNonNegativeInteger(value['totalWrongMoves']) &&
    isNonNegativeNumber(value['averageScore']);
}

export function isRushHistoryEntry(
  value: unknown,
): value is RushHistoryEntry {
  return isRecord(value) &&
    isGuid(value['sessionId']) &&
    isRushDuration(value['durationSeconds']) &&
    isNonNegativeInteger(value['score']) &&
    isNonNegativeInteger(value['wrongMoves']) &&
    (
      isInteger(value['completionReason']) &&
      value['completionReason'] >= 1 &&
      value['completionReason'] <= 5
    ) &&
    isDateTime(value['startedAtUtc']) &&
    isDateTime(value['completedAtUtc']);
}

export function isRushHistoryResponse(
  value: unknown,
): value is RushHistoryResponse {
  return isRecord(value) &&
    isPositiveInteger(value['page']) &&
    isPositiveInteger(value['pageSize']) &&
    isNonNegativeInteger(value['totalCount']) &&
    isArrayOf(value['entries'], isRushHistoryEntry);
}
