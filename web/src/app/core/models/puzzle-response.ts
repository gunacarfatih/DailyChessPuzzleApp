import { ChessEngine } from '../chess/chess-engine';

export interface PuzzleTodayResponse {
  readonly id: number;
  readonly difficulty: string;
  readonly isSolved: boolean;
  readonly isScoreDepleted: boolean;
  readonly hasRecordedAttempt: boolean;
  readonly resettableSessionId: number | null;
  readonly previousScore: number | null;
}

export interface PuzzleSessionResponse {
  readonly sessionId: number | null;
  readonly puzzleId: number;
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
  readonly remainingScore: number | null;
  readonly isSolved: boolean;
  readonly isCompleted: boolean;
  readonly startedAtUtc: string;
  readonly hintSquare: string | null;
  readonly remainingSeconds: number | null;
  readonly score: number | null;
}

export interface DailyPuzzleSession
  extends PuzzleSessionResponse {
  readonly sessionId: number;
  readonly fen: string;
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

export function isPositiveInteger(
  value: unknown,
): value is number {
  return (
    typeof value === 'number' &&
    Number.isSafeInteger(value) &&
    value > 0
  );
}

export function isNonNegativeInteger(
  value: unknown,
): value is number {
  return (
    typeof value === 'number' &&
    Number.isSafeInteger(value) &&
    value >= 0
  );
}

export function isUciMove(
  value: unknown,
): value is string {
  return (
    typeof value === 'string' &&
    (value.length === 4 || value.length === 5) &&
    /^[a-h][1-8][a-h][1-8][qrbn]?$/.test(value)
  );
}

function isNullableScore(value: unknown): boolean {
  return (
    value === null ||
    (
      typeof value === 'number' &&
      Number.isFinite(value) &&
      value >= 0
    )
  );
}

function isNullableSquare(value: unknown): boolean {
  return (
    value === null ||
    (
      typeof value === 'string' &&
      value.length === 2 &&
      /^[a-h][1-8]$/.test(value)
    )
  );
}

export function isPuzzleTodayResponse(
  value: unknown,
): value is PuzzleTodayResponse {
  if (!isRecord(value)) {
    return false;
  }

  return (
    isPositiveInteger(value['id']) &&
    typeof value['difficulty'] === 'string' &&
    value['difficulty'].trim().length > 0 &&
    typeof value['isSolved'] === 'boolean' &&
    typeof value['isScoreDepleted'] === 'boolean' &&
    typeof value['hasRecordedAttempt'] === 'boolean' &&
    (
      value['resettableSessionId'] === null ||
      isPositiveInteger(value['resettableSessionId'])
    ) &&
    isNullableScore(value['previousScore'])
  );
}

export function isDailyPuzzleSession(
  value: unknown,
): value is DailyPuzzleSession {
  if (!isRecord(value)) {
    return false;
  }

  const fen = value['fen'];
  const moves = value['playedMoves'];

  return (
    isPositiveInteger(value['sessionId']) &&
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
    (
      value['remainingSeconds'] === null ||
      isNonNegativeInteger(value['remainingSeconds'])
    ) &&
    typeof value['startedAtUtc'] === 'string' &&
    Number.isFinite(Date.parse(value['startedAtUtc']))
  );
}

export function restorePuzzlePosition(
  session: DailyPuzzleSession,
): string | null {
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