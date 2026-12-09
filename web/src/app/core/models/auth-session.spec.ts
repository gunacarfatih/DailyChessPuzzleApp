import { isAuthSession } from './auth-session';

describe('AuthSession validation', () => {
  const validSession = {
    userId: 1,
    username: 'checkrix',
    firstName: 'Test',
    lastName: 'User',
    email: 'test@example.com',
    countryCode: 'TR',
    emailVerified: true,
    hasPassword: true,
    hasGoogleAccount: false,
    accessToken: 'access-token',
    refreshToken: 'refresh-token',
    expiresAtUtc: '2026-12-09T12:00:00Z',
    refreshTokenExpiresAtUtc: '2027-01-09T12:00:00Z',
  };

  it('should accept a complete session', () => {
    expect(isAuthSession(validSession)).toBe(true);
  });

  it('should accept a minimal session', () => {
    expect(isAuthSession({
      userId: 1,
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
    })).toBe(true);
  });

  it.each([
    null,
    undefined,
    [],
    {},
    'invalid',
  ])('should reject invalid session %s', value => {
    expect(isAuthSession(value)).toBe(false);
  });

  it.each([
    { userId: 0 },
    { userId: -1 },
    { userId: 1.5 },
    { userId: '1' },
    { accessToken: '' },
    { accessToken: '   ' },
    { refreshToken: '' },
    { username: 123 },
    { firstName: false },
    { lastName: [] },
    { email: 123 },
    { countryCode: 'TUR' },
    { countryCode: '12' },
    { emailVerified: 'true' },
    { hasPassword: 1 },
    { hasGoogleAccount: 'false' },
    { expiresAtUtc: 'invalid-date' },
    { refreshTokenExpiresAtUtc: 123 },
  ])('should reject invalid field %j', override => {
    expect(isAuthSession({
      ...validSession,
      ...override,
    })).toBe(false);
  });

  it('should accept null country code', () => {
    expect(isAuthSession({
      ...validSession,
      countryCode: null,
    })).toBe(true);
  });

  it.each([
    { accessToken: ' access-token' },
    { accessToken: 'access token' },
    { accessToken: 'access-token\n' },
    { refreshToken: 'refresh-token ' },
    { refreshToken: 'refresh token' },
    { refreshToken: 'refresh-token\n' },
    { countryCode: 'TR\n' },
  ])('should reject malformed session field %j', override => {
    expect(isAuthSession({
      ...validSession,
      ...override,
    })).toBe(false);
  });
});