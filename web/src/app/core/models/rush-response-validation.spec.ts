import {
  isRushLeaderboardEntry,
  isRushLeaderboardResponse,
  isRushStatsResponse,
} from './rush-response-validation';

describe('Rush response validation', () => {
  const entry = {
    rank: 1,
    publicId: 'player-1',
    username: 'Player',
    countryCode: 'TR',
    score: 12,
  };

  const stats = {
    durationSeconds: 180,
    totalGames: 5,
    bestScore: 12,
    totalSolved: 40,
    totalWrongMoves: 3,
    averageScore: 8,
  };

  const leaderboard = {
    durationSeconds: 180,
    period: 'alltime',
    countryCode: null,
    entries: [entry],
    currentUser: entry,
  };

  it('accepts valid leaderboard entries', () => {
    expect(isRushLeaderboardEntry(entry)).toBe(true);
  });

  it('rejects zero rank', () => {
    expect(isRushLeaderboardEntry({
      ...entry, rank: 0,
    })).toBe(false);
  });

  it('rejects negative score', () => {
    expect(isRushLeaderboardEntry({
      ...entry, score: -1,
    })).toBe(false);
  });

  it('rejects fractional score', () => {
    expect(isRushLeaderboardEntry({
      ...entry, score: 1.5,
    })).toBe(false);
  });

  it('rejects empty username', () => {
    expect(isRushLeaderboardEntry({
      ...entry, username: '',
    })).toBe(false);
  });

  it('accepts valid statistics', () => {
    expect(isRushStatsResponse(stats)).toBe(true);
  });

  it('accepts five minute statistics', () => {
    expect(isRushStatsResponse({
      ...stats, durationSeconds: 300,
    })).toBe(true);
  });

  it('rejects unsupported duration', () => {
    expect(isRushStatsResponse({
      ...stats, durationSeconds: 60,
    })).toBe(false);
  });

  it('rejects negative game count', () => {
    expect(isRushStatsResponse({
      ...stats, totalGames: -1,
    })).toBe(false);
  });

  it('rejects non-finite average', () => {
    expect(isRushStatsResponse({
      ...stats, averageScore: Infinity,
    })).toBe(false);
  });

  it('accepts valid leaderboard', () => {
    expect(isRushLeaderboardResponse(leaderboard)).toBe(true);
  });

  it('accepts leaderboard without current user', () => {
    expect(isRushLeaderboardResponse({
      ...leaderboard, currentUser: null,
    })).toBe(true);
  });

  it('rejects invalid nested leaderboard entry', () => {
    expect(isRushLeaderboardResponse({
      ...leaderboard,
      entries: [{ ...entry, score: -1 }],
    })).toBe(false);
  });

  it('rejects null and incomplete responses', () => {
    expect(isRushStatsResponse(null)).toBe(false);
    expect(isRushStatsResponse({})).toBe(false);
    expect(isRushLeaderboardResponse(undefined)).toBe(false);
  });
});
