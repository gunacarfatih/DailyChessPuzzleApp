import { describe, expect, it } from 'vitest';

import {
  isAccountAcceptedResponse,
  isEmailChangedResponse,
  isPasswordChangedResponse,
  isGoogleLinkedResponse,
  isAccountDeletedResponse,
  isAccountDeletionCodeResponse,
} from './account-response';

describe('Account response validation', () => {
  it('accepts accepted response', () => {
    expect(isAccountAcceptedResponse({
      accepted: true,
    })).toBe(true);
  });

  it('accepts email change response', () => {
    expect(isEmailChangedResponse({
      emailChanged: true,
      reauthenticationRequired: true,
    })).toBe(true);
  });

  it('requires email change reauthentication', () => {
    expect(isEmailChangedResponse({
      emailChanged: true,
      reauthenticationRequired: false,
    })).toBe(false);
  });

  it('rejects incomplete email change response', () => {
    expect(isEmailChangedResponse({
      emailChanged: true,
    })).toBe(false);
  });

  it('accepts password response', () => {
    expect(isPasswordChangedResponse({
      hasPassword: true,
    })).toBe(true);
  });

  it('accepts Google link response', () => {
    expect(isGoogleLinkedResponse({
      linked: true,
    })).toBe(true);
  });

  it('accepts account deletion response', () => {
    expect(isAccountDeletedResponse({
      deleted: true,
    })).toBe(true);
  });

  it.each([null, undefined, [], {}, true, 'true', 1])(
    'rejects malformed responses',
    value => {
      expect(isAccountAcceptedResponse(value)).toBe(false);
      expect(isEmailChangedResponse(value)).toBe(false);
      expect(isPasswordChangedResponse(value)).toBe(false);
      expect(isGoogleLinkedResponse(value)).toBe(false);
      expect(isAccountDeletedResponse(value)).toBe(false);
      expect(isAccountDeletionCodeResponse(value)).toBe(false);
    },
  );

  it('rejects false success flags', () => {
    expect(isAccountAcceptedResponse({ accepted: false })).toBe(false);
    expect(isPasswordChangedResponse({ hasPassword: false })).toBe(false);
    expect(isGoogleLinkedResponse({ linked: false })).toBe(false);
    expect(isAccountDeletedResponse({ deleted: false })).toBe(false);
  });

  const validCodeResponse = {
    accepted: true,
    expiresInSeconds: 300,
    resendAfterSeconds: 60,
  };

  it('accepts valid deletion code response', () => {
    expect(isAccountDeletionCodeResponse(validCodeResponse)).toBe(true);
  });

  it.each([0, -1, 1.5, NaN, Infinity, '300', null])(
    'rejects invalid expiry %s',
    value => {
      expect(isAccountDeletionCodeResponse({
        ...validCodeResponse,
        expiresInSeconds: value,
      })).toBe(false);
    },
  );

  it.each([-1, 1.5, 301, NaN, Infinity, '60', null])(
    'rejects invalid resend delay %s',
    value => {
      expect(isAccountDeletionCodeResponse({
        ...validCodeResponse,
        resendAfterSeconds: value,
      })).toBe(false);
    },
  );

  it('requires accepted flag', () => {
    expect(isAccountDeletionCodeResponse({
      ...validCodeResponse,
      accepted: false,
    })).toBe(false);
  });
});