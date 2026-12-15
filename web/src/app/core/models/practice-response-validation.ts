import {
  isRecord,
  isArrayOf,
  isString,
  isBoolean,
  isFiniteNumber,
  isInteger,
  isPositiveInteger,
  isNonNegativeInteger,
  isDateTime,
  isGuid,
} from './feature-validation';

import type {
  PracticeHistoryItem,
  PracticeHistoryResponse,
  PracticeStatsResponse,
  PracticeThemeInsightsResponse,
  PracticeThemeStatsResponse,
} from './practice';

export function isPracticeStatsResponse(
  value: unknown,
): value is PracticeStatsResponse {
  return isRecord(value) &&
    isNonNegativeInteger(value['totalAttempts']) &&
    isNonNegativeInteger(value['solvedCount']) &&
    isNonNegativeInteger(value['perfectCount']) &&
    isNonNegativeInteger(value['skippedCount']) &&
    isNonNegativeInteger(value['revealedCount']) &&
    isNonNegativeInteger(value['correctMoves']) &&
    isNonNegativeInteger(value['wrongMoves']) &&
    isNonNegativeInteger(value['hintCount']) &&
    (isFiniteNumber(value['accuracy']) && value['accuracy'] >= 0) &&
    (isFiniteNumber(value['solveRate']) && value['solveRate'] >= 0) &&
    (isFiniteNumber(value['averageSolveSeconds']) && value['averageSolveSeconds'] >= 0) &&
    (isFiniteNumber(value['totalPracticeSeconds']) && value['totalPracticeSeconds'] >= 0);
}

export function isPracticeThemeStatsResponse(
  value: unknown,
): value is PracticeThemeStatsResponse {
  return isRecord(value) &&
    isString(value['theme']) &&
    isNonNegativeInteger(value['attempts']) &&
    isNonNegativeInteger(value['solved']) &&
    isNonNegativeInteger(value['perfect']) &&
    (isFiniteNumber(value['solveRate']) && value['solveRate'] >= 0) &&
    (isFiniteNumber(value['accuracy']) && value['accuracy'] >= 0);
}

export function isPracticeThemeInsightsResponse(
  value: unknown,
): value is PracticeThemeInsightsResponse {
  return isRecord(value) &&
    isNonNegativeInteger(value['minimumAttempts']) &&
    isNonNegativeInteger(value['eligibleThemeCount']) &&
    isBoolean(value['hasSufficientData']) &&
    isArrayOf(
      value['strongestThemes'],
      isPracticeThemeStatsResponse,
    ) &&
    isArrayOf(
      value['weakestThemes'],
      isPracticeThemeStatsResponse,
    );
}

export function isPracticeHistoryItem(
  value: unknown,
): value is PracticeHistoryItem {
  return isRecord(value) &&
    isGuid(value['attemptId']) &&
    isGuid(value['sessionId']) &&
    isPositiveInteger(value['puzzleId']) &&
    isPositiveInteger(value['rating']) &&
    isString(value['themes']) &&
    (isInteger(value['outcome']) && value['outcome'] >= 1 && value['outcome'] <= 3) &&
    isNonNegativeInteger(value['wrongMoves']) &&
    isNonNegativeInteger(value['correctMoves']) &&
    isNonNegativeInteger(value['hintCount']) &&
    isNonNegativeInteger(value['durationMilliseconds']) &&
    isDateTime(value['startedAtUtc']) &&
    isDateTime(value['completedAtUtc']);
}

export function isPracticeHistoryResponse(
  value: unknown,
): value is PracticeHistoryResponse {
  return isRecord(value) &&
    isPositiveInteger(value['page']) &&
    isPositiveInteger(value['pageSize']) &&
    isNonNegativeInteger(value['totalCount']) &&
    isBoolean(value['hasNextPage']) &&
    isArrayOf(value['items'], isPracticeHistoryItem);
}

export function isThemes(
  value: unknown,
): value is string[] {
  return isArrayOf(value, isString);
}

export function isThemeStats(
  value: unknown,
): value is PracticeThemeStatsResponse[] {
  return isArrayOf(value, isPracticeThemeStatsResponse);
}
