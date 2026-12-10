import {
  LeaderboardEntry,
  LeaderboardPeriodResponse,
  LeaderboardResponse,
} from '../models/leaderboard-response';

export function createLeaderboardEntry(
  overrides: Partial<LeaderboardEntry> = {},
): LeaderboardEntry {
  return {
    rank: 1,
    publicId: 'test-player-1',
    username: 'TestPlayer',
    totalScore: 950,
    solvedCount: 1,
    ...overrides,
  };
}

export function createLeaderboardPeriod(
  overrides: Partial<LeaderboardPeriodResponse> = {},
): LeaderboardPeriodResponse {
  return {
    period: 'daily',
    startDate: '2026-12-09',
    endDate: '2026-12-09',
    rankings: [createLeaderboardEntry()],
    currentUser: null,
    ...overrides,
  };
}

export function createLeaderboardResponse(
  overrides: Partial<LeaderboardResponse> = {},
): LeaderboardResponse {
  return {
    daily: createLeaderboardPeriod(),

    weekly: createLeaderboardPeriod({
      period: 'weekly',
      startDate: '2026-12-07',
      endDate: '2026-12-13',
    }),

    monthly: createLeaderboardPeriod({
      period: 'monthly',
      startDate: '2026-12-01',
      endDate: '2026-12-31',
    }),

    allTime: createLeaderboardPeriod({
      period: 'alltime',
      startDate: null,
      endDate: null,
    }),

    customRange: null,
    ...overrides,
  };
}