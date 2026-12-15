import type { RushSessionResponse } from './rush';
import type { PracticeSessionResponse } from './practice';

import {
  isRecord,
  isGuid,
  isInteger,
  isPositiveInteger,
  isNonNegativeInteger,
  isNonEmptyString,
  isString,
  isDateTime,
  isBoolean,
  isArrayOf,
  isUciMove,
  isNullable,
} from './feature-validation';

function isEnumValue(
  value: unknown,
  minimum: number,
  maximum: number,
): boolean {
  return isInteger(value) &&
    value >= minimum &&
    value <= maximum;
}

function isPuzzle(value: unknown): boolean {
  return isRecord(value) &&
    isPositiveInteger(value['puzzleId']) &&
    isNonEmptyString(value['fen']) &&
    isPositiveInteger(value['rating']) &&
    isArrayOf(value['playedMoves'], isUciMove) &&
    isNonNegativeInteger(value['currentMoveIndex']);
}

export function isRushSessionResponse(
  value: unknown,
): value is RushSessionResponse {
  if (!isRecord(value)) {
    return false;
  }

  const puzzle = value['puzzle'];

  return isGuid(value['sessionId']) &&
    (
      value['durationSeconds'] === 180 ||
      value['durationSeconds'] === 300
    ) &&
    isNonNegativeInteger(value['score']) &&
    isNonNegativeInteger(value['wrongMoves']) &&
    isDateTime(value['startedAtUtc']) &&
    isDateTime(value['deadlineUtc']) &&
    isEnumValue(value['status'], 1, 5) &&
    isNonNegativeInteger(value['version']) &&
    (puzzle === null || isPuzzle(puzzle)) &&
    (value['isCorrect'] === undefined || isNullable(value['isCorrect'], isBoolean)) &&
    isBoolean(value['puzzleSolved']) &&
    (value['opponentMove'] === undefined || isNullable(value['opponentMove'], isUciMove)) &&
    (value['maximumWrongMoves'] === undefined || isNullable(value['maximumWrongMoves'], isPositiveInteger));
}

function isPracticePuzzle(value: unknown): boolean {
  return isRecord(value) &&
    isPuzzle(value) &&
    isNonNegativeInteger(value['wrongMoves']) &&
    isNonNegativeInteger(value['hintCount']) &&
    (
      value['outcome'] === null ||
      isEnumValue(value['outcome'], 1, 3)
    );
}

export function isPracticeSessionResponse(
  value: unknown,
): value is PracticeSessionResponse {
  if (!isRecord(value)) {
    return false;
  }

  const puzzle = value['puzzle'];

  return isGuid(value['sessionId']) &&
    isNonNegativeInteger(value['version']) &&
    (isInteger(value['status']) && [1, 2, 3, 4].includes(value['status'])) &&
    (
      value['difficulty'] === null ||
      (isInteger(value['difficulty']) && [1, 2, 3, 4, 5, 6].includes(value['difficulty']))
    ) &&
    isArrayOf(value['themes'], isString) &&
    isNonNegativeInteger(value['solvedCount']) &&
    isNonNegativeInteger(value['perfectCount']) &&
    isNonNegativeInteger(value['skippedCount']) &&
    isNonNegativeInteger(value['revealedCount']) &&
    isNonNegativeInteger(value['totalWrongMoves']) &&
    isNonNegativeInteger(value['totalCorrectMoves']) &&
    isNonNegativeInteger(value['totalHints']) &&
    (puzzle === null || isPracticePuzzle(puzzle)) &&
    (value['isCorrect'] === undefined || isNullable(value['isCorrect'], isBoolean)) &&
    (value['opponentMove'] === undefined || isNullable(value['opponentMove'], isUciMove)) &&
    (value['hintMove'] === undefined || isNullable(value['hintMove'], isUciMove)) &&
    (
      value['solution'] === undefined || value['solution'] === null ||
      isArrayOf(value['solution'], isUciMove)
    );
}
