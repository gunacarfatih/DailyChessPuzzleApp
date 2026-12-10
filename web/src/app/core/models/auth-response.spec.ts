import { isAuthResponse } from './auth-response';

import {
  createAuthResponse,
} from '../testing/auth-response-fixture';

describe('AuthResponse validation', () => {
  it('should accept a complete response', () => {
    expect(
      isAuthResponse(createAuthResponse()),
    ).toBe(true);
  });

  it('should accept a null country code', () => {
    expect(
      isAuthResponse(createAuthResponse({
        countryCode: null,
      })),
    ).toBe(true);
  });

  it('should accept a Google-only account', () => {
    expect(
      isAuthResponse(createAuthResponse({
        hasPassword: false,
        hasGoogleAccount: true,
      })),
    ).toBe(true);
  });

  it('should reject a minimal session', () => {
    expect(isAuthResponse({
      userId: 1,
      accessToken: 'access-token',
      refreshToken: 'A'.repeat(64),
    })).toBe(false);
  });

  it.each([
    'username',
    'firstName',
    'lastName',
    'email',
    'countryCode',
    'emailVerified',
    'hasPassword',
    'hasGoogleAccount',
    'expiresAtUtc',
    'refreshTokenExpiresAtUtc',
  ])('should reject missing field %s', field => {
    expect(isAuthResponse({
      ...createAuthResponse(),
      [field]: undefined,
    })).toBe(false);
  });

  it.each([
    { username: '' },
    { username: '   ' },
    { email: '' },
    { email: '   ' },
    { email: 'a'.repeat(255) },
    { refreshToken: 'A'.repeat(31) },
    { refreshToken: 'A'.repeat(129) },
    { expiresAtUtc: 'invalid-date' },
    { refreshTokenExpiresAtUtc: 'invalid-date' },
    { refreshTokenExpiresAtUtc: '2029-01-01T12:00:00Z' },
    { refreshTokenExpiresAtUtc: '2030-01-01T12:00:00Z' },
  ])('should reject invalid field %j', override => {
    expect(isAuthResponse({
      ...createAuthResponse(),
      ...override,
    })).toBe(false);
  });
});