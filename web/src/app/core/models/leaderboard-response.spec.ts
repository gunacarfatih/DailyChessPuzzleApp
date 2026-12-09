import {
  isLeaderboardEntry,
  isLeaderboardPeriod,
  isLeaderboardPeriodResponse,
  isLeaderboardResponse,
  selectLeaderboardPeriod,
} from './leaderboard-response';

import {
  createLeaderboardEntry,
  createLeaderboardPeriod,
  createLeaderboardResponse,
} from '../testing/leaderboard-fixture';

describe('Leaderboard response', () => {
  it('accepts a complete response', () => {
    expect(
      isLeaderboardResponse(createLeaderboardResponse()),
    ).toBe(true);
  });

  it.each(['daily', 'weekly', 'monthly', 'alltime'])(
    'accepts period %s',
    period => {
      expect(isLeaderboardPeriod(period)).toBe(true);
    },
  );

  it.each(['yearly', 'DAILY', '', null, undefined])(
    'rejects invalid period %s',
    period => {
      expect(isLeaderboardPeriod(period)).toBe(false);
    },
  );

  it.each([null, undefined, [], {}, 'invalid'])(
    'rejects malformed response %s',
    value => {
      expect(isLeaderboardResponse(value)).toBe(false);
    },
  );

  it('accepts an empty ranking', () => {
    expect(isLeaderboardPeriodResponse(
      createLeaderboardPeriod({ rankings: [] }),
    )).toBe(true);
  });

  it('accepts current user outside top rankings', () => {
    expect(isLeaderboardPeriodResponse(
      createLeaderboardPeriod({
        currentUser: createLeaderboardEntry({
          rank: 25,
          publicId: 'outside-player',
        }),
      }),
    )).toBe(true);
  });

  it.each([0, -1, 1.5, NaN, Infinity])(
    'rejects invalid rank %s',
    rank => {
      expect(isLeaderboardEntry(
        createLeaderboardEntry({ rank }),
      )).toBe(false);
    },
  );

  it.each([-1, NaN, Infinity])(
    'rejects invalid score %s',
    totalScore => {
      expect(isLeaderboardEntry(
        createLeaderboardEntry({ totalScore }),
      )).toBe(false);
    },
  );

  it('accepts decimal scores', () => {
    expect(isLeaderboardEntry(
      createLeaderboardEntry({ totalScore: 950.25 }),
    )).toBe(true);
  });

  it('rejects empty public id', () => {
    expect(isLeaderboardEntry(
      createLeaderboardEntry({ publicId: '' }),
    )).toBe(false);
  });

  it.each([-1, 1.5, NaN])(
    'rejects invalid solved count %s',
    solvedCount => {
      expect(isLeaderboardEntry(
        createLeaderboardEntry({ solvedCount }),
      )).toBe(false);
    },
  );

  it.each([
    '2026-02-30',
    '2026-13-01',
    '09-12-2026',
    'invalid',
  ])('rejects invalid date %s', startDate => {
    expect(isLeaderboardPeriodResponse(
      createLeaderboardPeriod({ startDate }),
    )).toBe(false);
  });

  it('accepts null dates for all-time rankings', () => {
    expect(isLeaderboardPeriodResponse(
      createLeaderboardResponse().allTime,
    )).toBe(true);
  });

  it('selects daily rankings', () => {
    const response = createLeaderboardResponse();

    expect(
      selectLeaderboardPeriod(response, 'daily'),
    ).toBe(response.daily);
  });

  it('selects weekly rankings', () => {
    const response = createLeaderboardResponse();

    expect(
      selectLeaderboardPeriod(response, 'weekly'),
    ).toBe(response.weekly);
  });

  it('selects monthly rankings', () => {
    const response = createLeaderboardResponse();

    expect(
      selectLeaderboardPeriod(response, 'monthly'),
    ).toBe(response.monthly);
  });

  it('maps alltime to allTime', () => {
    const response = createLeaderboardResponse();

    expect(
      selectLeaderboardPeriod(response, 'alltime'),
    ).toBe(response.allTime);
  });
});