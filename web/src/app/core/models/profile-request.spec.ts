import {
  PROFILE_DEFAULT_PAGE_SIZE,
  isProfilePage,
  isProfilePageSize,
  isProfileAttemptId,
  isProfileHistoryRequest,
} from './profile-request';

describe('Profile request validation', () => {
  it('defaults to 20 records per page', () => {
    expect(PROFILE_DEFAULT_PAGE_SIZE).toBe(20);
  });

  it.each([1, 2, 10000])('accepts page %s', value => {
    expect(isProfilePage(value)).toBe(true);
  });

  it.each([0, -1, 10001, 1.5, NaN, Infinity, '1'])(
    'rejects page %s',
    value => {
      expect(isProfilePage(value)).toBe(false);
    },
  );

  it.each([1, 20, 50])('accepts page size %s', value => {
    expect(isProfilePageSize(value)).toBe(true);
  });

  it.each([0, -1, 51, 1.5, NaN, Infinity, '20'])(
    'rejects page size %s',
    value => {
      expect(isProfilePageSize(value)).toBe(false);
    },
  );

  it.each([1, 100, 2147483647])(
    'accepts attempt ID %s',
    value => {
      expect(isProfileAttemptId(value)).toBe(true);
    },
  );

  it.each([0, -1, 2147483648, 1.5, NaN, '1'])(
    'rejects attempt ID %s',
    value => {
      expect(isProfileAttemptId(value)).toBe(false);
    },
  );

  it('accepts default history request', () => {
    expect(isProfileHistoryRequest({})).toBe(true);
  });

  it('accepts explicit history request', () => {
    expect(isProfileHistoryRequest({
      page: 2,
      pageSize: 50,
    })).toBe(true);
  });

  it('rejects invalid page', () => {
    expect(isProfileHistoryRequest({
      page: 0,
    })).toBe(false);
  });

  it('rejects invalid page size', () => {
    expect(isProfileHistoryRequest({
      pageSize: 100,
    })).toBe(false);
  });
});