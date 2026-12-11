import { ChessEngine } from '../chess/chess-engine';

import {
  PuzzleSessionResponse,
  isPositiveInteger,
  isNonNegativeInteger,
  isUciMove,
} from './puzzle-response';

export const BONUS_DURATION_SECONDS = 300;

export interface BonusPuzzleResponse {
  readonly isEligible: boolean;
  readonly isCompleted: boolean;
  readonly isExpired: boolean;

  readonly puzzleId: number | null;
  readonly fen: string | null;

  readonly playedMoves: readonly string[];
  readonly currentMoveIndex: number;
  readonly wrongMoves: number;

  readonly usedHint: boolean;
  readonly hintCount: number;
  readonly isScoreDepleted: boolean;
  readonly canUseHint: boolean;

  readonly hintFromSquare: string | null;
  readonly hintToSquare: string | null;
  readonly hintSquare: string | null;

  readonly remainingScore: number | null;
  readonly startedAtUtc: string | null;
  readonly completedAtUtc: string | null;
  readonly remainingSeconds: number | null;
  readonly score: number | null;
}

export interface BonusOperationResponse
  extends PuzzleSessionResponse {
  readonly fen: string;

}

export interface BonusPuzzleSubmitResponse {
  readonly score: number;
  readonly seconds: number;
  readonly isCompleted: boolean;
  readonly isScoreDepleted: boolean;
  readonly message: string;
}

function isRecord(
  value: unknown,
): value is Record<string, unknown> {
  return (
    typeof value === 'object' &&
    value !== null &&
    !Array.isArray(value)
  );
}

function isScore(value: unknown): value is number {
  return (
    typeof value === 'number' &&
    Number.isFinite(value) &&
    value >= 0
  );
}

function isNullableScore(value: unknown): boolean {
  return value === null || isScore(value);
}

function isNullableSquare(value: unknown): boolean {
  return (
    value === null ||
    (
      typeof value === 'string' &&
      /^[a-h][1-8]$/.test(value)
    )
  );
}

function isNullableDate(value: unknown): boolean {
  return (
    value === null ||
    (
      typeof value === 'string' &&
      Number.isFinite(Date.parse(value))
    )
  );
}

function isRemainingSeconds(value: unknown): boolean {
  return (
    value === null ||
    (
      isNonNegativeInteger(value) &&
      value <= BONUS_DURATION_SECONDS
    )
  );
}

export function isBonusPuzzleResponse(
  value: unknown,
): value is BonusPuzzleResponse {
  if (!isRecord(value)) {
    return false;
  }

  const fen = value['fen'];
  const moves = value['playedMoves'];

  const valid =
    typeof value['isEligible'] === 'boolean' &&
    typeof value['isCompleted'] === 'boolean' &&
    typeof value['isExpired'] === 'boolean' &&
    (
      value['puzzleId'] === null ||
      isPositiveInteger(value['puzzleId'])
    ) &&
    (
      fen === null ||
      (
        typeof fen === 'string' &&
        ChessEngine.isValidFen(fen)
      )
    ) &&
    Array.isArray(moves) &&
    moves.every(isUciMove) &&
    isNonNegativeInteger(value['currentMoveIndex']) &&
    moves.length === value['currentMoveIndex'] &&
    isNonNegativeInteger(value['wrongMoves']) &&
    typeof value['usedHint'] === 'boolean' &&
    isNonNegativeInteger(value['hintCount']) &&
    typeof value['isScoreDepleted'] === 'boolean' &&
    typeof value['canUseHint'] === 'boolean' &&
    isNullableSquare(value['hintFromSquare']) &&
    isNullableSquare(value['hintToSquare']) &&
    isNullableSquare(value['hintSquare']) &&
    isNullableScore(value['remainingScore']) &&
    isNullableScore(value['score']) &&
    isNullableDate(value['startedAtUtc']) &&
    isNullableDate(value['completedAtUtc']) &&
    isRemainingSeconds(value['remainingSeconds']);

  if (!valid) {
    return false;
  }

  if (
    value['isEligible'] === true &&
    !isPositiveInteger(value['puzzleId'])
  ) {
    return false;
  }

  if (
    value['startedAtUtc'] !== null &&
    fen === null
  ) {
    return false;
  }

  if (
    value['startedAtUtc'] === null &&
    fen !== null
  ) {
    return false;
  }

  return true;
}

export function isBonusOperationResponse(
  value: unknown,
): value is BonusOperationResponse {
  if (!isRecord(value)) {
    return false;
  }

  const sessionId = value['sessionId'];

  if (
    sessionId !== null &&
    !isPositiveInteger(sessionId)
  ) {
    return false;
  }

  const fen = value['fen'];
  const moves = value['playedMoves'];

  return (
    isPositiveInteger(value['puzzleId']) &&
    typeof fen === 'string' &&
    ChessEngine.isValidFen(fen) &&
    Array.isArray(moves) &&
    moves.every(isUciMove) &&
    isNonNegativeInteger(value['currentMoveIndex']) &&
    moves.length === value['currentMoveIndex'] &&
    isNonNegativeInteger(value['wrongMoves']) &&
    isNonNegativeInteger(value['hintCount']) &&
    typeof value['usedHint'] === 'boolean' &&
    typeof value['isScoreDepleted'] === 'boolean' &&
    typeof value['canUseHint'] === 'boolean' &&
    typeof value['isSolved'] === 'boolean' &&
    typeof value['isCompleted'] === 'boolean' &&
    isNullableSquare(value['hintFromSquare']) &&
    isNullableSquare(value['hintToSquare']) &&
    isNullableSquare(value['hintSquare']) &&
    isNullableScore(value['remainingScore']) &&
    isNullableScore(value['score']) &&
    isRemainingSeconds(value['remainingSeconds']) &&
    typeof value['startedAtUtc'] === 'string' &&
    Number.isFinite(Date.parse(value['startedAtUtc']))
  );
}

export function isBonusPuzzleSubmitResponse(
  value: unknown,
): value is BonusPuzzleSubmitResponse {
  if (!isRecord(value)) {
    return false;
  }

  return (
    isScore(value['score']) &&
    isNonNegativeInteger(value['seconds']) &&
    typeof value['isCompleted'] === 'boolean' &&
    typeof value['isScoreDepleted'] === 'boolean' &&
    typeof value['message'] === 'string'
  );
}

export function restoreBonusPosition(
  session: {
    readonly fen: string | null;
    readonly playedMoves: readonly string[];
  },
): string | null {
  if (!session.fen) {
    return null;
  }

  try {
    const engine = new ChessEngine(session.fen);

    for (const move of session.playedMoves) {
      if (!engine.play(move)) {
        return null;
      }
    }

    return engine.fen;
  } catch {
    return null;
  }
}