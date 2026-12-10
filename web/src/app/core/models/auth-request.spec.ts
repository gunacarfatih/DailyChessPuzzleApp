import { isRegistrationPending } from './auth-request';

describe('RegistrationPending validation', () => {
  it('should accept a complete registration response', () => {
    expect(isRegistrationPending({
      email: 'test@example.com',
      emailVerificationRequired: true,
      verificationTicket: 'A'.repeat(64),
    })).toBe(true);
  });

  it('should accept a minimal registration response', () => {
    expect(isRegistrationPending({
      verificationTicket: 'A1'.repeat(32),
    })).toBe(true);
  });

  it.each([
    null,
    undefined,
    {},
    [],
    { verificationTicket: '' },
    { verificationTicket: '   ' },
    { verificationTicket: 123 },
    { verificationTicket: 'A1'.repeat(32), email: 123 },
    {
      verificationTicket: 'A1'.repeat(32),
      emailVerificationRequired: false,
    },
    {
      verificationTicket: 'A1'.repeat(32),
      emailVerificationRequired: 'true',
    },
  ])('should reject invalid registration %j', value => {
    expect(isRegistrationPending(value)).toBe(false);
  });

  it.each([
    'ticket',
    'A'.repeat(63),
    'A'.repeat(65),
    'a'.repeat(64),
    'G'.repeat(64),
    'A'.repeat(64) + '\n',
  ])('should reject malformed ticket %s', ticket => {
    expect(isRegistrationPending({
      verificationTicket: ticket,
      email: 'test@example.com',
      emailVerificationRequired: true,
    })).toBe(false);
  });
});