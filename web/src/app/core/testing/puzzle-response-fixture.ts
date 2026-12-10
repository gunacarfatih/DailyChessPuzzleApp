import {
  DailyPuzzleSession,
  PuzzleTodayResponse,
} from '../models/puzzle-response';

export const TEST_PUZZLE_FEN =
  'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

export const TEST_OPERATION_ID =
  '12345678-1234-4234-8234-123456789abc';

export const TEST_CLIENT_ID =
  '87654321-4321-4321-8321-cba987654321';

export function createPuzzleToday(
  overrides: Partial<PuzzleTodayResponse> = {},
): PuzzleTodayResponse {
  return {
    id: 100,
    difficulty: 'Medium',
    isSolved: false,
    isScoreDepleted: false,
    hasRecordedAttempt: false,
    resettableSessionId: null,
    previousScore: null,
    ...overrides,
  };
}

export function createPuzzleSession(
  overrides: Partial<DailyPuzzleSession> = {},
): DailyPuzzleSession {
  return {
    sessionId: 10,
    puzzleId: 100,
    fen: TEST_PUZZLE_FEN,
    playedMoves: ['e2e4'],
    currentMoveIndex: 1,
    wrongMoves: 0,
    usedHint: false,
    hintCount: 0,
    isScoreDepleted: false,
    canUseHint: true,
    hintFromSquare: null,
    hintToSquare: null,
    remainingScore: 1000,
    isSolved: false,
    isCompleted: false,
    startedAtUtc: '2026-12-09T08:00:00Z',
    hintSquare: null,
    remainingSeconds: null,
    score: null,
    ...overrides,
  };
}