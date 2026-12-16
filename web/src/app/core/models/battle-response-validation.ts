import type {
  BattleQueueStatus,
  BattlePlayerDto,
  BattlePuzzleDto,
  BattleSessionResponse,
  BattleQueueTicketDto,
  BattleQueueResponse,
  BattleInvitationDto,
  BattleProfileDto,
  BattleHistoryItemDto,
  BattleRatingQuotaDto,
} from './battle';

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
  isUciMove,
  isArrayOf,
  isNullable,
} from './feature-validation';

function isEnum(
  value: unknown,
  maximum: number,
): boolean {
  return isInteger(value) &&
    value >= 1 &&
    value <= maximum;
}

function isDuration(value: unknown): boolean {
  return value === 180 || value === 300;
}

function hasFields(
  value: Record<string, unknown>,
  fields: readonly string[],
  guard: (value: unknown) => boolean,
): boolean {
  return fields.every(field => guard(value[field]));
}

export function isBattlePlayer(
  value: unknown,
): value is BattlePlayerDto {
  return isRecord(value) &&
    isNonEmptyString(value['publicId']) &&
    hasFields(value, [
      'rating',
      'solvedCount',
      'skippedCount',
      'wrongMoves',
      'puzzlePosition',
      'actionVersion',
    ], isNonNegativeInteger) &&
    isFiniteNumber(value['score']) &&
    hasFields(value, [
      'isConnected',
      'isForfeited',
      'isPuzzleSequenceExhausted',
    ], isBoolean);
}

export function isBattlePuzzle(
  value: unknown,
): value is BattlePuzzleDto {
  return isRecord(value) &&
    isPositiveInteger(value['puzzleId']) &&
    isPositiveInteger(value['rating']) &&
    isNonEmptyString(value['fen']) &&
    isArrayOf(value['playedMoves'], isUciMove) &&
    hasFields(value, [
      'position',
      'currentMoveIndex',
      'wrongMoves',
    ], isNonNegativeInteger) &&
    isFiniteNumber(value['remainingScore']);
}

export function isBattleSessionResponse(
  value: unknown,
): value is BattleSessionResponse {
  return isRecord(value) &&
    isGuid(value['matchId']) &&
    isEnum(value['type'], 3) &&
    isEnum(value['status'], 4) &&
    isDuration(value['durationSeconds']) &&
    isNonNegativeInteger(value['version']) &&
    isDateTime(value['serverTimeUtc']) &&
    isDateTime(value['createdAtUtc']) &&
    hasFields(value, [
      'startedAtUtc',
      'deadlineUtc',
      'completedAtUtc',
      'reconnectDeadlineUtc',
    ], field => field === null || isDateTime(field)) &&
    isBattlePlayer(value['player']) &&
    isBattlePlayer(value['opponent']) &&
    isNullable(value['puzzle'], isBattlePuzzle) &&
    (value['outcome'] === null ||
      isEnum(value['outcome'], 4)) &&
    (value['completionReason'] === null ||
      isEnum(value['completionReason'], 6)) &&
    isNullable(value['isCorrect'], isBoolean) &&
    isBoolean(value['puzzleSolved']) &&
    isNullable(value['opponentMove'], isUciMove) &&
    isFiniteNumber(value['scoreChange']) &&
    (value['isRatingFinalized'] === undefined ||
      isBoolean(value['isRatingFinalized'])) &&
    (value['ratingBefore'] === undefined ||
      value['ratingBefore'] === null ||
      isNonNegativeInteger(value['ratingBefore'])) &&
    (value['ratingAfter'] === undefined ||
      value['ratingAfter'] === null ||
      isNonNegativeInteger(value['ratingAfter'])) &&
    (value['ratingChange'] === undefined ||
      value['ratingChange'] === null ||
      (typeof value['ratingChange'] === 'number' &&
        Number.isSafeInteger(value['ratingChange']))) &&
    (value['isRatingFinalized'] !== true ||
      (isNonNegativeInteger(value['ratingBefore']) &&
        isNonNegativeInteger(value['ratingAfter']) &&
        typeof value['ratingChange'] === 'number' &&
        Number.isSafeInteger(value['ratingChange']) &&
        value['ratingAfter'] - value['ratingBefore'] ===
          value['ratingChange']));
}

export function isNullableBattleSession(
  value: unknown,
): value is BattleSessionResponse | null {
  return value === null ||
    isBattleSessionResponse(value);
}

export function isBattleQueueTicket(
  value: unknown,
): value is BattleQueueTicketDto {
  return isRecord(value) &&
    isGuid(value['ticketId']) &&
    isNonNegativeInteger(value['rating']) &&
    isDuration(value['durationSeconds']) &&
    isDateTime(value['enqueuedAtUtc']);
}

export function isBattleQueueResponse(
  value: unknown,
): value is BattleQueueResponse {
  return isRecord(value) &&
    isEnum(value['status'], 7) &&
    isNullable(value['entry'], isBattleQueueTicket);
}

export function isNullableBattleQueueResponse(
  value: unknown,
): value is BattleQueueResponse | null {
  return value === null ||
    isBattleQueueResponse(value);
}

export function isBattleInvitation(
  value: unknown,
): value is BattleInvitationDto {
  return isRecord(value) &&
    isGuid(value['invitationId']) &&
    isNullable(value['senderPublicId'], isString) &&
    isNullable(value['recipientPublicId'], isString) &&
    isEnum(value['matchType'], 3) &&
    isEnum(value['status'], 5) &&
    isDuration(value['durationSeconds']) &&
    isDateTime(value['createdAtUtc']) &&
    isDateTime(value['expiresAtUtc']) &&
    isNullable(value['respondedAtUtc'], isDateTime) &&
    isNullable(value['matchId'], isGuid) &&
    isNullable(value['conversationId'], isGuid) &&
    isNullable(value['rematchOfId'], isGuid) &&
    isNonNegativeInteger(value['version']);
}

export function isBattleProfile(
  value: unknown,
): value is BattleProfileDto {
  return isRecord(value) &&
    hasFields(value, [
      'rating',
      'peakRating',
      'rankedWins',
      'rankedLosses',
      'rankedDraws',
      'rankedMatches',
      'rankedFriendlyWins',
      'rankedFriendlyLosses',
      'rankedFriendlyDraws',
      'rankedFriendlyMatches',
      'friendlyWins',
      'friendlyLosses',
      'friendlyDraws',
      'friendlyMatches',
      'currentWinStreak',
      'bestWinStreak',
      'totalSolvedPuzzles',
      'totalSkippedPuzzles',
      'totalWrongMoves',
      'totalCorrectMoves',
    ], isNonNegativeInteger) &&
    hasFields(value, [
      'rankedWinRate',
      'rankedFriendlyWinRate',
      'friendlyWinRate',
      'accuracy',
    ], isFiniteNumber);
}

export function isBattleHistoryItem(
  value: unknown,
): value is BattleHistoryItemDto {
  return isRecord(value) &&
    isGuid(value['matchId']) &&
    isEnum(value['type'], 3) &&
    isEnum(value['outcome'], 4) &&
    isEnum(value['completionReason'], 6) &&
    isDuration(value['durationSeconds']) &&
    isNullable(value['opponentPublicId'], isString) &&
    isNullable(value['opponentUsername'], isString) &&
    isFiniteNumber(value['score']) &&
    isFiniteNumber(value['opponentScore']) &&
    hasFields(value, [
      'solvedCount',
      'skippedCount',
      'wrongMoves',
      'ratingBefore',
      'ratingAfter',
    ], isNonNegativeInteger) &&
    isInteger(value['ratingChange']) &&
    isBoolean(value['isForfeit']) &&
    isDateTime(value['completedAtUtc']);
}

export function isBattleRatingQuota(
  value: unknown,
): value is BattleRatingQuotaDto {
  return isRecord(value) &&
    hasFields(value, [
      'dailyLimit',
      'completedMatches',
      'reservedMatches',
      'remainingMatches',
    ], isNonNegativeInteger) &&
    isString(value['ratingDay']) &&
    /^\d{4}-\d{2}-\d{2}$/.test(value['ratingDay']) &&
    isDateTime(value['resetsAtUtc']);
}


export function isNullableBattleQueueTicket(
  value: unknown,
): value is BattleQueueTicketDto | null {
  return value === null ||
    isBattleQueueTicket(value);
}

export function isBattleQueueStatus(
  value: unknown,
): value is BattleQueueStatus {
  return isEnum(value, 7);
}

export function isBattleInvitationList(
  value: unknown,
): value is BattleInvitationDto[] {
  return isArrayOf(value, isBattleInvitation);
}

export function isBattleHistoryList(
  value: unknown,
): value is BattleHistoryItemDto[] {
  return isArrayOf(value, isBattleHistoryItem);
}
