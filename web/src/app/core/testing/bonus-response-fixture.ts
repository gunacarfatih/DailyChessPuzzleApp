import {
  BonusPuzzleResponse,
  BonusOperationResponse,
  BonusPuzzleSubmitResponse,
} from '../models/bonus-response';

import {
  createPuzzleSession,
  TEST_PUZZLE_FEN,
} from './puzzle-response-fixture';

export function createBonusStatus(
  overrides: Partial<BonusPuzzleResponse> = {},
): BonusPuzzleResponse {
  return {
    isEligible: true,
    isCompleted: false,
    isExpired: false,
    puzzleId: 100,
    fen: null,
    playedMoves: [],
    currentMoveIndex: 0,
    wrongMoves: 0,
    usedHint: false,
    hintCount: 0,
    isScoreDepleted: false,
    canUseHint: false,
    hintFromSquare: null,
    hintToSquare: null,
    hintSquare: null,
    remainingScore: null,
    startedAtUtc: null,
    completedAtUtc: null,
    remainingSeconds: 300,
    score: null,
    ...overrides,
  };
}

export function createLockedBonus(): BonusPuzzleResponse {
  return createBonusStatus({
    isEligible: false,
    puzzleId: null,
    remainingSeconds: null,
  });
}

export function createActiveBonus(
  overrides: Partial<BonusPuzzleResponse> = {},
): BonusPuzzleResponse {
  return createBonusStatus({
    fen: TEST_PUZZLE_FEN,
    playedMoves: ['e2e4'],
    currentMoveIndex: 1,
    canUseHint: true,
    startedAtUtc: new Date().toISOString(),
    remainingSeconds: 300,
    remainingScore: 1000,
    ...overrides,
  });
}

export function createBonusOperation(
  overrides: Partial<BonusOperationResponse> = {},
): BonusOperationResponse {
  return {
    ...createPuzzleSession(),
    sessionId: null,
    remainingSeconds: 299,
    ...overrides,
  };
}

export function createBonusResult(
  overrides: Partial<BonusPuzzleSubmitResponse> = {},
): BonusPuzzleSubmitResponse {
  return {
    score: 900,
    seconds: 20,
    isCompleted: true,
    isScoreDepleted: false,
    message: 'Completed',
    ...overrides,
  };
}