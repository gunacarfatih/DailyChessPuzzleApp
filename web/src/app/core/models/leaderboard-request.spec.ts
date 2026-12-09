import {
  DEFAULT_LEADERBOARD_LIMIT,
  isLeaderboardDate,
  isLeaderboardLimit,
  isValidLeaderboardRequest,
  normalizeLeaderboardCountry,
} from './leaderboard-request';

describe('Leaderboard request', () => {
  it('uses a default limit of ten', () => {
    expect(DEFAULT_LEADERBOARD_LIMIT).toBe(10);
  });

  it('accepts an empty request', () => {
    expect(isValidLeaderboardRequest({})).toBe(true);
  });

  it.each([1, 10, 50, 100])(
    'accepts limit %s',
    limit => {
      expect(isLeaderboardLimit(limit)).toBe(true);
    },
  );

  it.each([0, -1, 101, 1.5, NaN, Infinity])(
    'rejects limit %s',
    limit => {
      expect(isLeaderboardLimit(limit)).toBe(false);
    },
  );

  it('normalizes country codes', () => {
    expect(normalizeLeaderboardCountry(' tr ')).toBe('TR');
  });

  it('rejects unknown countries', () => {
    expect(isValidLeaderboardRequest({
      country: 'ZZ',
    })).toBe(false);
  });

  it('accepts global rankings', () => {
    expect(isValidLeaderboardRequest({
      country: null,
    })).toBe(true);
  });

  it('accepts a leap-year date', () => {
    expect(isLeaderboardDate('2028-02-29')).toBe(true);
  });

  it.each([
    '2026-02-29',
    '2026-04-31',
    '2026-00-01',
    '2026-12-32',
    '2026-1-1',
    '',
  ])('rejects invalid date %s', value => {
    expect(isLeaderboardDate(value)).toBe(false);
  });

  it('accepts a valid date range', () => {
    expect(isValidLeaderboardRequest({
      startDate: '2026-12-01',
      endDate: '2026-12-09',
    })).toBe(true);
  });

  it('accepts a single-day range', () => {
    expect(isValidLeaderboardRequest({
      startDate: '2026-12-09',
      endDate: '2026-12-09',
    })).toBe(true);
  });

  it('rejects reversed date ranges', () => {
    expect(isValidLeaderboardRequest({
      startDate: '2026-12-09',
      endDate: '2026-12-01',
    })).toBe(false);
  });

  it('rejects an invalid start date', () => {
    expect(isValidLeaderboardRequest({
      startDate: 'invalid',
    })).toBe(false);
  });

  it('rejects an invalid end date', () => {
    expect(isValidLeaderboardRequest({
      endDate: 'invalid',
    })).toBe(false);
  });
});