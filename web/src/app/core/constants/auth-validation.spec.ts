import {
  isVerificationTicket,
  isVerificationCode,
  isRefreshToken,
} from './auth-validation';

describe('Auth validation', () => {
  describe('Verification ticket', () => {
    it('should accept a valid ticket', () => {
      expect(
        isVerificationTicket('A1'.repeat(32)),
      ).toBe(true);
    });

    it.each([
      '',
      null,
      undefined,
      'A'.repeat(63),
      'A'.repeat(65),
      'a'.repeat(64),
      'G'.repeat(64),
      ' '.repeat(64),
    ])('should reject invalid ticket %s', value => {
      expect(isVerificationTicket(value)).toBe(false);
    });
  });

  describe('Verification code', () => {
    it.each([
      '123456',
      '000000',
      '012345',
    ])('should accept code %s', value => {
      expect(isVerificationCode(value)).toBe(true);
    });

    it.each([
      '',
      null,
      undefined,
      '12345',
      '1234567',
      'ABCDEF',
      '12345A',
      123456,
      ' 123456',
    ])('should reject invalid code %s', value => {
      expect(isVerificationCode(value)).toBe(false);
    });
  });

  describe('Refresh token', () => {
    it.each([
      'A'.repeat(32),
      'A'.repeat(64),
      'A'.repeat(128),
    ])('should accept valid token length', value => {
      expect(isRefreshToken(value)).toBe(true);
    });

    it.each([
      '',
      null,
      undefined,
      'A'.repeat(31),
      'A'.repeat(129),
      ' '.repeat(64),
      ' ' + 'A'.repeat(64),
    ])('should reject invalid token %s', value => {
      expect(isRefreshToken(value)).toBe(false);
    });
  });

  it('should reject trailing newline in verification ticket', () => {
    expect(
      isVerificationTicket('A'.repeat(64) + '\n'),
    ).toBe(false);
  });

  it('should reject trailing newline in verification code', () => {
    expect(
      isVerificationCode('123456\n'),
    ).toBe(false);
  });
});