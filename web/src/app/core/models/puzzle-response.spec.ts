import {
  isPuzzleTodayResponse,
  isDailyPuzzleSession,
  isUciMove,
  restorePuzzlePosition,
} from './puzzle-response';

import {
  createPuzzleToday,
  createPuzzleSession,
  TEST_PUZZLE_FEN,
} from '../testing/puzzle-response-fixture';

import { ChessEngine } from '../chess/chess-engine';

describe('Puzzle response models', () => {
  it('should accept a valid today response', () => {
    expect(
      isPuzzleTodayResponse(createPuzzleToday()),
    ).toBe(true);
  });

  it.each([
    null,
    [],
    {},
    { id: 100 },
  ])('should reject incomplete today response %j', value => {
    expect(isPuzzleTodayResponse(value)).toBe(false);
  });

  it.each([
    { id: 0 },
    { id: -1 },
    { id: 1.5 },
    { difficulty: '' },
    { isSolved: 'true' },
    { hasRecordedAttempt: null },
    { resettableSessionId: 0 },
    { previousScore: -1 },
    { previousScore: Infinity },
  ])('should reject invalid today fields %j', overrides => {
    expect(
      isPuzzleTodayResponse({
        ...createPuzzleToday(),
        ...overrides,
      }),
    ).toBe(false);
  });

  it('should accept a recorded attempt', () => {
    expect(
      isPuzzleTodayResponse(createPuzzleToday({
        isSolved: true,
        hasRecordedAttempt: true,
        previousScore: 875.25,
        resettableSessionId: 10,
      })),
    ).toBe(true);
  });

  it('should accept a valid daily session', () => {
    expect(
      isDailyPuzzleSession(createPuzzleSession()),
    ).toBe(true);
  });

  it.each([
    { sessionId: null },
    { sessionId: 0 },
    { puzzleId: -1 },
    { fen: null },
    { fen: 'invalid fen' },
    { playedMoves: null },
    { playedMoves: ['invalid'] },
    { currentMoveIndex: 2 },
    { currentMoveIndex: -1 },
    { wrongMoves: -1 },
    { hintCount: 1.5 },
    { usedHint: 'false' },
    { canUseHint: null },
    { hintFromSquare: 'i9' },
    { hintToSquare: 'e4\n' },
    { hintSquare: '' },
    { remainingScore: -1 },
    { score: '1000' },
    { remainingSeconds: -1 },
    { startedAtUtc: 'invalid' },
    { isCompleted: null },
    { isSolved: 1 },
    { isScoreDepleted: 'false' },
  ])('should reject invalid session fields %j', overrides => {
    expect(
      isDailyPuzzleSession({
        ...createPuzzleSession(),
        ...overrides,
      }),
    ).toBe(false);
  });

  it('should accept nullable score and hint fields', () => {
    expect(
      isDailyPuzzleSession(createPuzzleSession({
        remainingScore: null,
        score: null,
      })),
    ).toBe(true);
  });

  it('should restore the opening opponent move', () => {
    const engine = new ChessEngine(TEST_PUZZLE_FEN);
    engine.play('e2e4');

    expect(
      restorePuzzlePosition(createPuzzleSession()),
    ).toBe(engine.fen);
  });

  it('should restore all accepted moves', () => {
    const moves = ['e2e4', 'e7e5', 'g1f3'];
    const engine = new ChessEngine(TEST_PUZZLE_FEN);

    for (const move of moves) {
      engine.play(move);
    }

    expect(
      restorePuzzlePosition(createPuzzleSession({
        playedMoves: moves,
        currentMoveIndex: moves.length,
      })),
    ).toBe(engine.fen);
  });

  it('should reject illegal move history', () => {
    expect(
      restorePuzzlePosition(createPuzzleSession({
        playedMoves: ['e2e5'],
      })),
    ).toBeNull();
  });

  it('should preserve the initial position without moves', () => {
    expect(
      restorePuzzlePosition(createPuzzleSession({
        playedMoves: [],
        currentMoveIndex: 0,
      })),
    ).toBe(TEST_PUZZLE_FEN);
  });

  it.each([
    'e2e4',
    'e7e8q',
    'e7e8r',
    'e7e8b',
    'e7e8n',
  ])('should accept UCI %s', move => {
    expect(isUciMove(move)).toBe(true);
  });

  it.each([
    '',
    'e2e4\n',
    'E2E4',
    'e2e9',
    'e7e8k',
    'e2-e4',
    null,
  ])('should reject invalid UCI %s', move => {
    expect(isUciMove(move)).toBe(false);
  });
});