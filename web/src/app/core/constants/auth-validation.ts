export const AuthValidation = {
  username: {
    minLength: 3,
    maxLength: 50,
  },

  firstName: {
    minLength: 1,
    maxLength: 50,
  },

  lastName: {
    minLength: 1,
    maxLength: 50,
  },

  email: {
    maxLength: 254,
  },

  password: {
    minLength: 8,
    maxLength: 128,
  },

  countryCode: {
    pattern: /^[A-Za-z]{2}$/,
  },

  verificationTicket: {
    length: 64,
    pattern: /^[A-F0-9]{64}$/,
  },

  verificationCode: {
    length: 6,
    pattern: /^[0-9]{6}$/,
  },
} as const;

export function isVerificationTicket(
  value: unknown,
): value is string {
  return (
    typeof value === 'string' &&
    value.length === AuthValidation.verificationTicket.length &&
    AuthValidation.verificationTicket.pattern.test(value)
  );
}

export function isVerificationCode(
  value: unknown,
): value is string {
  return (
    typeof value === 'string' &&
    value.length === AuthValidation.verificationCode.length &&
    AuthValidation.verificationCode.pattern.test(value)
  );
}
