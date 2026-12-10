import {
  AuthSession,
  isAuthSession,
} from './auth-session';

import {
  isRefreshToken,
} from '../constants/auth-validation';

export interface AuthResponse extends AuthSession {
  readonly username: string;
  readonly firstName: string;
  readonly lastName: string;
  readonly email: string;
  readonly countryCode: string | null;

  readonly emailVerified: boolean;
  readonly hasPassword: boolean;
  readonly hasGoogleAccount: boolean;

  readonly expiresAtUtc: string;
  readonly refreshTokenExpiresAtUtc: string;
}

export function isAuthResponse(
  value: unknown,
): value is AuthResponse {
  if (!isAuthSession(value)) {
    return false;
  }

  return (
    typeof value.username === 'string' &&
    value.username.trim().length > 0 &&

    typeof value.firstName === 'string' &&
    typeof value.lastName === 'string' &&

    typeof value.email === 'string' &&
    value.email.trim().length > 0 &&
    value.email.length <= 254 &&

    value.countryCode !== undefined &&

    typeof value.emailVerified === 'boolean' &&
    typeof value.hasPassword === 'boolean' &&
    typeof value.hasGoogleAccount === 'boolean' &&

    isRefreshToken(value.refreshToken) &&

    typeof value.expiresAtUtc === 'string' &&
    typeof value.refreshTokenExpiresAtUtc === 'string' &&

    Number.isFinite(Date.parse(value.expiresAtUtc)) &&
    Number.isFinite(Date.parse(value.refreshTokenExpiresAtUtc)) &&

    Date.parse(value.refreshTokenExpiresAtUtc) >
      Date.parse(value.expiresAtUtc)
  );
}