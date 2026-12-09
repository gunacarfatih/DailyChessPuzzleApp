import {
  isBonusPuzzleResponse,
  isBonusOperationResponse,
  isBonusPuzzleSubmitResponse,
  restoreBonusPosition,
} from './bonus-response';

import {
  createBonusStatus,
  createLockedBonus,
  createActiveBonus,
  createBonusOperation,
  createBonusResult,
} from '../testing/bonus-response-fixture';

describe('Bonus response models', () => {
  it('accepts a locked bonus', () => {
    expect(isBonusPuzzleResponse(createLockedBonus())).toBe(true);
  });

  it('accepts an available bonus', () => {
    expect(isBonusPuzzleResponse(createBonusStatus())).toBe(true);
  });

  it('accepts an active bonus', () => {
    expect(isBonusPuzzleResponse(createActiveBonus())).toBe(true);
  });

  it('rejects null', () => {
    expect(isBonusPuzzleResponse(null)).toBe(false);
  });

  it('rejects an empty object', () => {
    expect(isBonusPuzzleResponse({})).toBe(false);
  });

  it('rejects an invalid FEN', () => {
    expect(isBonusPuzzleResponse(
      createActiveBonus({ fen: 'invalid' }),
    )).toBe(false);
  });

  it('rejects an invalid move', () => {
    expect(isBonusPuzzleResponse(
      createActiveBonus({ playedMoves: ['invalid'] }),
    )).toBe(false);
  });

  it('rejects a mismatched move index', () => {
    expect(isBonusPuzzleResponse(
      createActiveBonus({ currentMoveIndex: 9 }),
    )).toBe(false);
  });

  it('rejects negative remaining seconds', () => {
    expect(isBonusPuzzleResponse(
      createActiveBonus({ remainingSeconds: -1 }),
    )).toBe(false);
  });

  it('rejects remaining seconds above 300', () => {
    expect(isBonusPuzzleResponse(
      createActiveBonus({ remainingSeconds: 301 }),
    )).toBe(false);
  });

  it('rejects negative wrong moves', () => {
    expect(isBonusPuzzleResponse(
      createActiveBonus({ wrongMoves: -1 }),
    )).toBe(false);
  });

  it('rejects negative score', () => {
    expect(isBonusPuzzleResponse(
      createActiveBonus({ remainingScore: -1 }),
    )).toBe(false);
  });

  it('rejects an invalid date', () => {
    expect(isBonusPuzzleResponse(
      createActiveBonus({ startedAtUtc: 'invalid' }),
    )).toBe(false);
  });

  it('rejects an eligible bonus without a puzzle ID', () => {
    expect(isBonusPuzzleResponse(
      createBonusStatus({ puzzleId: null }),
    )).toBe(false);
  });

  it('accepts a null bonus session ID', () => {
    expect(isBonusOperationResponse(
      createBonusOperation({ sessionId: null }),
    )).toBe(true);
  });

  it('rejects a negative session ID', () => {
    expect(isBonusOperationResponse(
      createBonusOperation({ sessionId: -1 }),
    )).toBe(false);
  });

  it('accepts a completed result', () => {
    expect(isBonusPuzzleSubmitResponse(
      createBonusResult(),
    )).toBe(true);
  });

  it('rejects a negative result score', () => {
    expect(isBonusPuzzleSubmitResponse(
      createBonusResult({ score: -1 }),
    )).toBe(false);
  });

  it('restores an active position', () => {
    expect(restoreBonusPosition(
      createActiveBonus(),
    )).not.toBeNull();
  });

  it('rejects an illegal move history', () => {
    expect(restoreBonusPosition(
      createActiveBonus({ playedMoves: ['e2e5'] }),
    )).toBeNull();
  });

  it('returns null before starting', () => {
    expect(restoreBonusPosition(
      createBonusStatus(),
    )).toBeNull();
  });
});