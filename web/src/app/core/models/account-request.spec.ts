import { describe, expect, it } from 'vitest';

import {
  isAccountEmail,
  isAccountPassword,
  isCurrentPassword,
  isAccountCode,
  isGoogleIdToken,
} from './account-request';

describe('Account request validation', () => {
  it.each([
    'user@example.com',
    ' user@example.com ',
    'user+test@example.com',
  ])('accepts email %s', value => {
    expect(isAccountEmail(value)).toBe(true);
  });

  it.each([
    '',
    'invalid',
    '@example.com',
    'user@',
    'user@@example.com',
    'user name@example.com',
    'a'.repeat(255) + '@example.com',
    null,
    undefined,
    123,
  ])('rejects email %s', value => {
    expect(isAccountEmail(value)).toBe(false);
  });

  it.each([
    '12345678',
    'a'.repeat(128),
    'ValidPassword123',
  ])('accepts valid password', value => {
    expect(isAccountPassword(value)).toBe(true);
  });

  it.each([
    '',
    '1234567',
    'a'.repeat(129),
    '        ',
    null,
    undefined,
    12345678,
  ])('rejects invalid password', value => {
    expect(isAccountPassword(value)).toBe(false);
  });

  it('accepts existing password without changing it', () => {
    expect(isCurrentPassword(' password ')).toBe(true);
  });

  it('supports deletion password length limit', () => {
    expect(isCurrentPassword('a'.repeat(1024), 1024)).toBe(true);
    expect(isCurrentPassword('a'.repeat(1025), 1024)).toBe(false);
  });

  it.each(['123456', '000001', '000000', '999999'])(
    'accepts six digit code %s',
    value => {
      expect(isAccountCode(value)).toBe(true);
    },
  );

  it.each([
    '',
    '12345',
    '1234567',
    '12345a',
    '123 456',
    ' 123456',
    123456,
    null,
    undefined,
  ])('rejects invalid code %s', value => {
    expect(isAccountCode(value)).toBe(false);
  });

  it('accepts nonempty Google credential', () => {
    expect(isGoogleIdToken('header.payload.signature')).toBe(true);
  });

  it.each(['', ' ', 'invalid token', null, undefined, 123])(
    'rejects invalid Google credential',
    value => {
      expect(isGoogleIdToken(value)).toBe(false);
    },
  );
});