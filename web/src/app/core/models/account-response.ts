export interface AccountAcceptedResponse {
  readonly accepted: true;
}

export interface EmailChangedResponse {
  readonly emailChanged: true;
  readonly reauthenticationRequired: true;
}

export interface PasswordChangedResponse {
  readonly hasPassword: true;
}

export interface GoogleLinkedResponse {
  readonly linked: true;
}

export interface AccountDeletedResponse {
  readonly deleted: true;
}

export interface AccountDeletionCodeResponse
  extends AccountAcceptedResponse {
  readonly expiresInSeconds: number;
  readonly resendAfterSeconds: number;
}

function isRecord(
  value: unknown,
): value is Record<string, unknown> {
  return typeof value === 'object' &&
    value !== null &&
    !Array.isArray(value);
}

export function isAccountAcceptedResponse(
  value: unknown,
): value is AccountAcceptedResponse {
  return isRecord(value) &&
    value['accepted'] === true;
}

export function isEmailChangedResponse(
  value: unknown,
): value is EmailChangedResponse {
  return isRecord(value) &&
    value['emailChanged'] === true &&
    value['reauthenticationRequired'] === true;
}

export function isPasswordChangedResponse(
  value: unknown,
): value is PasswordChangedResponse {
  return isRecord(value) &&
    value['hasPassword'] === true;
}

export function isGoogleLinkedResponse(
  value: unknown,
): value is GoogleLinkedResponse {
  return isRecord(value) &&
    value['linked'] === true;
}

export function isAccountDeletedResponse(
  value: unknown,
): value is AccountDeletedResponse {
  return isRecord(value) &&
    value['deleted'] === true;
}

export function isAccountDeletionCodeResponse(
  value: unknown,
): value is AccountDeletionCodeResponse {
  if (!isRecord(value) || value['accepted'] !== true) {
    return false;
  }

  const expires = value['expiresInSeconds'];
  const resend = value['resendAfterSeconds'];

  return typeof expires === 'number' &&
    Number.isSafeInteger(expires) &&
    expires > 0 &&
    typeof resend === 'number' &&
    Number.isSafeInteger(resend) &&
    resend >= 0 &&
    resend <= expires;
}