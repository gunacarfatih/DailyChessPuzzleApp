import { AuthResponse } from '../models/auth-response';

export function createAuthResponse(
  overrides: Partial<AuthResponse> = {},
): AuthResponse {
  return {
    userId: 1,
    username: 'checkrix-test',
    firstName: 'Test',
    lastName: 'User',
    email: 'test@example.com',
    countryCode: 'TR',
    emailVerified: true,
    hasPassword: true,
    hasGoogleAccount: false,
    accessToken: 'test-access-token',
    refreshToken: 'A1'.repeat(32),
    expiresAtUtc: '2030-01-01T12:00:00Z',
    refreshTokenExpiresAtUtc: '2030-02-01T12:00:00Z',
    ...overrides,
  };
}