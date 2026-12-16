import {
  isBattlePlayer,
  isBattlePuzzle,
  isBattleSessionResponse,
} from './battle-response-validation';

describe('Battle response validation', () => {
  const player = {
    publicId: 'player-1',
    rating: 1500,
    solvedCount: 2,
    skippedCount: 0,
    wrongMoves: 1,
    puzzlePosition: 2,
    actionVersion: 3,
    score: 100,
    isConnected: true,
    isForfeited: false,
    isPuzzleSequenceExhausted: false,
  };

  const puzzle = {
    puzzleId: 1,
    rating: 1200,
    fen: '8/8/8/8/8/8/4K3/6k1 w - - 0 1',
    playedMoves: ['e2e3'],
    position: 0,
    currentMoveIndex: 1,
    wrongMoves: 0,
    remainingScore: 100,
  };

  const session = {
    matchId: '12345678-1234-4234-8234-123456789abc',
    type: 1,
    status: 1,
    durationSeconds: 180,
    version: 1,
    serverTimeUtc: '2026-12-16T09:00:00Z',
    createdAtUtc: '2026-12-16T09:00:00Z',
    startedAtUtc: null,
    deadlineUtc: null,
    completedAtUtc: null,
    reconnectDeadlineUtc: null,
    player,
    opponent: { ...player, publicId: 'player-2' },
    puzzle,
    outcome: null,
    completionReason: null,
    isCorrect: null,
    puzzleSolved: false,
    opponentMove: null,
    scoreChange: 0,
  };

  it('accepts valid player', () => {
    expect(isBattlePlayer(player)).toBe(true);
  });

  it('rejects negative rating', () => {
    expect(isBattlePlayer({
      ...player, rating: -1,
    })).toBe(false);
  });

  it('rejects negative action version', () => {
    expect(isBattlePlayer({
      ...player, actionVersion: -1,
    })).toBe(false);
  });

  it('rejects invalid connection flag', () => {
    expect(isBattlePlayer({
      ...player, isConnected: 'true',
    })).toBe(false);
  });

  it('accepts valid puzzle', () => {
    expect(isBattlePuzzle(puzzle)).toBe(true);
  });

  it('rejects invalid played move', () => {
    expect(isBattlePuzzle({
      ...puzzle, playedMoves: ['invalid'],
    })).toBe(false);
  });

  it('rejects invalid puzzle identifier', () => {
    expect(isBattlePuzzle({
      ...puzzle, puzzleId: 0,
    })).toBe(false);
  });

  it('accepts valid session', () => {
    expect(isBattleSessionResponse(session)).toBe(true);
  });

  it('rejects invalid match identifier', () => {
    expect(isBattleSessionResponse({
      ...session, matchId: 'invalid',
    })).toBe(false);
  });

  it('rejects unsupported match duration', () => {
    expect(isBattleSessionResponse({
      ...session, durationSeconds: 60,
    })).toBe(false);
  });

  it('rejects unknown status', () => {
    expect(isBattleSessionResponse({
      ...session, status: 99,
    })).toBe(false);
  });

  it('rejects invalid nested player', () => {
    expect(isBattleSessionResponse({
      ...session,
      player: { ...player, wrongMoves: -1 },
    })).toBe(false);
  });
});
