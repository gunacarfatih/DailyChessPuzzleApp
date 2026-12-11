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

  it('accepts a bonus wrong move response', () => {
    const response = createBonusOperation({
      sessionId: null,
      wrongMoves: 1,
      remainingScore: 950,
      remainingSeconds: 280,
    });

    expect(isBonusOperationResponse(response)).toBe(true);
    expect(restoreBonusPosition(response)).not.toBeNull();
  });

  it('accepts a bonus hint response', () => {
    const response = createBonusOperation({
      sessionId: null,
      usedHint: true,
      hintCount: 1,
      canUseHint: false,
      hintFromSquare: 'e7',
      hintToSquare: 'e5',
      hintSquare: 'e7',
      remainingScore: 925,
      remainingSeconds: 270,
    });

    expect(isBonusOperationResponse(response)).toBe(true);
  });

  it('rejects a bonus operation without FEN', () => {
    const response = {
      ...createBonusOperation(),
      fen: undefined,
    };

    expect(isBonusOperationResponse(response)).toBe(false);
  });

  it('rejects an empty bonus operation FEN', () => {
    expect(isBonusOperationResponse(
      createBonusOperation({ fen: '' }),
    )).toBe(false);
  });

  it('rejects an invalid bonus operation FEN', () => {
    expect(isBonusOperationResponse(
      createBonusOperation({ fen: 'invalid' }),
    )).toBe(false);
  });

  it('rejects a mismatched bonus operation move index', () => {
    expect(isBonusOperationResponse(
      createBonusOperation({ currentMoveIndex: 999 }),
    )).toBe(false);
  });

  it('rejects a bonus operation exceeding the time limit', () => {
    expect(isBonusOperationResponse(
      createBonusOperation({ remainingSeconds: 301 }),
    )).toBe(false);
  });

  it('rejects a bonus operation with a negative score', () => {
    expect(isBonusOperationResponse(
      createBonusOperation({ remainingScore: -1 }),
    )).toBe(false);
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