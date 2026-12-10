export interface AuthSession {
  readonly userId: number;
  readonly username?: string;
  readonly firstName?: string;
  readonly lastName?: string;
  readonly email?: string;
  readonly countryCode?: string | null;

  readonly emailVerified?: boolean;
  readonly hasPassword?: boolean;
  readonly hasGoogleAccount?: boolean;

  readonly accessToken: string;
  readonly refreshToken: string;

  readonly expiresAtUtc?: string;
  readonly refreshTokenExpiresAtUtc?: string;
}

function isOptionalString(value: unknown): boolean {
  return value === undefined || typeof value === 'string';
}

function isOptionalBoolean(value: unknown): boolean {
  return value === undefined || typeof value === 'boolean';
}

function isOptionalDate(value: unknown): boolean {
  return value === undefined || (
    typeof value === 'string' &&
    Number.isFinite(Date.parse(value))
  );
}

export function isAuthSession(
  value: unknown,
): value is AuthSession {
  if (
    typeof value !== 'object' ||
    value === null ||
    Array.isArray(value)
  ) {
    return false;
  }

  const session = value as Record<string, unknown>;

  return (
    typeof session['userId'] === 'number' &&
    Number.isSafeInteger(session['userId']) &&
    session['userId'] > 0 &&

    typeof session['accessToken'] === 'string' &&
    session['accessToken'].trim().length > 0 &&
    !/\s/.test(session['accessToken']) &&

    typeof session['refreshToken'] === 'string' &&
    session['refreshToken'].trim().length > 0 &&
    !/\s/.test(session['refreshToken']) &&

    isOptionalString(session['username']) &&
    isOptionalString(session['firstName']) &&
    isOptionalString(session['lastName']) &&
    isOptionalString(session['email']) &&

    (
      session['countryCode'] === undefined ||
      session['countryCode'] === null ||
      (
        typeof session['countryCode'] === 'string' &&
        session['countryCode'].length === 2 &&
        /^[A-Za-z]{2}$/.test(session['countryCode'])
      )
    ) &&

    isOptionalBoolean(session['emailVerified']) &&
    isOptionalBoolean(session['hasPassword']) &&
    isOptionalBoolean(session['hasGoogleAccount']) &&

    isOptionalDate(session['expiresAtUtc']) &&
    isOptionalDate(session['refreshTokenExpiresAtUtc'])
  );
}