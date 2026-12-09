import { isVerificationTicket } from '../constants/auth-validation';

export interface LoginRequest {
  readonly email: string;
  readonly password: string;
}

export interface RegisterRequest {
  readonly username: string;
  readonly firstName: string;
  readonly lastName: string;
  readonly email: string;
  readonly password: string;
  readonly countryCode: string | null;
}

export interface RegistrationVerificationRequest {
  readonly verificationTicket: string;
  readonly code: string;
}

export interface RegistrationResendRequest {
  readonly verificationTicket: string;
}

export interface RegistrationPending {
  readonly email?: string;
  readonly emailVerificationRequired?: boolean;
  readonly verificationTicket: string;
}

export function isRegistrationPending(
  value: unknown,
): value is RegistrationPending {
  if (
    typeof value !== 'object' ||
    value === null ||
    Array.isArray(value)
  ) {
    return false;
  }

  const registration = value as Record<string, unknown>;

  return (
    isVerificationTicket(registration['verificationTicket']) &&

    (
      registration['email'] === undefined ||
      typeof registration['email'] === 'string'
    ) &&

    (
      registration['emailVerificationRequired'] === undefined ||
      registration['emailVerificationRequired'] === true
    )
  );
}