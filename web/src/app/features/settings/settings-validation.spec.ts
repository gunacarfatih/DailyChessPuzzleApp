import { describe, expect, it } from 'vitest';

import {
  validateEmailChange,
  validateNewPassword,
  validatePasswordChange,
  validateDeletion,
} from './settings-validation';

describe('Settings validation', () => {
  it('accepts valid email change', () => {
    expect(validateEmailChange(
      'new@example.com',
      'old@example.com',
      'Password123',
    )).toBeNull();
  });

  it('rejects invalid email', () => {
    expect(validateEmailChange(
      'invalid',
      'old@example.com',
      'Password123',
    )).not.toBeNull();
  });

  it('rejects unchanged email', () => {
    expect(validateEmailChange(
      ' OLD@example.com ',
      'old@example.com',
      'Password123',
    )).not.toBeNull();
  });

  it('requires current password for email change', () => {
    expect(validateEmailChange(
      'new@example.com',
      'old@example.com',
      '',
    )).not.toBeNull();
  });

  it('accepts matching passwords', () => {
    expect(validateNewPassword(
      'Password123',
      'Password123',
    )).toBeNull();
  });

  it('rejects short password', () => {
    expect(validateNewPassword('123', '123')).not.toBeNull();
  });

  it('rejects mismatched passwords', () => {
    expect(validateNewPassword(
      'Password123',
      'Password456',
    )).not.toBeNull();
  });

  it('accepts valid password change', () => {
    expect(validatePasswordChange(
      'OldPassword123',
      'NewPassword123',
      'NewPassword123',
    )).toBeNull();
  });

  it('rejects unchanged password', () => {
    expect(validatePasswordChange(
      'Password123',
      'Password123',
      'Password123',
    )).not.toBeNull();
  });

  it('requires current password', () => {
    expect(validatePasswordChange(
      '',
      'Password123',
      'Password123',
    )).not.toBeNull();
  });

  it('requires explicit deletion confirmation', () => {
    expect(validateDeletion(
      true,
      'Password123',
      '',
      false,
    )).not.toBeNull();
  });

  it('accepts confirmed password deletion', () => {
    expect(validateDeletion(
      true,
      'Password123',
      '',
      true,
    )).toBeNull();
  });

  it('rejects missing deletion password', () => {
    expect(validateDeletion(
      true,
      '',
      '',
      true,
    )).not.toBeNull();
  });

  it('accepts confirmed OTP deletion', () => {
    expect(validateDeletion(
      false,
      '',
      '123456',
      true,
    )).toBeNull();
  });

  it('rejects malformed deletion code', () => {
    expect(validateDeletion(
      false,
      '',
      '12345',
      true,
    )).not.toBeNull();
  });

  it('does not accept OTP instead of required password', () => {
    expect(validateDeletion(
      true,
      '',
      '123456',
      true,
    )).not.toBeNull();
  });

  it('does not accept password instead of required OTP', () => {
    expect(validateDeletion(
      false,
      'Password123',
      '',
      true,
    )).not.toBeNull();
  });
});