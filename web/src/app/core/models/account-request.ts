export interface ChangeEmailRequest {
  readonly newEmail: string;
  readonly currentPassword: string;
}

export interface ConfirmEmailChangeRequest
  extends ChangeEmailRequest {
  readonly code: string;
}

export interface SetPasswordRequest {
  readonly newPassword: string;
}

export interface ChangePasswordRequest
  extends SetPasswordRequest {
  readonly currentPassword: string;
}

export interface LinkGoogleAccountRequest {
  readonly idToken: string;
  readonly currentPassword: string;
}

export type DeleteAccountRequest =
  | {
      readonly currentPassword: string;
      readonly verificationCode?: never;
    }
  | {
      readonly verificationCode: string;
      readonly currentPassword?: never;
    };

export function isAccountEmail(value: unknown): value is string {
  return typeof value === 'string' &&
    value.trim().length <= 254 &&
    /^[^\s@]+@[^\s@]+$/.test(value.trim());
}

export function isAccountPassword(value: unknown): value is string {
  return typeof value === 'string' &&
    value.length >= 8 &&
    value.length <= 128 &&
    value.trim().length > 0;
}

export function isCurrentPassword(
  value: unknown,
  maxLength = 128,
): value is string {
  return typeof value === 'string' &&
    value.trim().length > 0 &&
    value.length <= maxLength;
}

export function isAccountCode(value: unknown): value is string {
  return typeof value === 'string' &&
    /^[0-9]{6}$/.test(value);
}

export function isGoogleIdToken(value: unknown): value is string {
  return typeof value === 'string' &&
    value.length > 0 &&
    !/\s/.test(value);
}