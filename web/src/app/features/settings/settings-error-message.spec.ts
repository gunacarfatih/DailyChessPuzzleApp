import { describe, expect, it } from 'vitest';

import { ApiError } from '../../core/models/api-error';

import {
  settingsErrorMessage,
  settingsSuccessMessage,
} from './settings-error-message';

describe('Settings messages', () => {
  it('returns no message without error', () => {
    expect(settingsErrorMessage(null)).toBeNull();
  });

  it('localizes invalid current password', () => {
    expect(settingsErrorMessage(
      new ApiError('api', 403, 'INVALID_CURRENT_PASSWORD'),
    )).toBe('Mevcut şifreniz yanlış.');
  });

  it('localizes rate limiting', () => {
    expect(settingsErrorMessage(
      new ApiError('api', 429),
    )).toContain('bekleyin');
  });

  it('localizes connection errors', () => {
    expect(settingsErrorMessage(
      new ApiError('connection'),
    )).toContain('bağlanılamadı');
  });

  it('localizes timeout errors', () => {
    expect(settingsErrorMessage(
      new ApiError('timeout'),
    )).toContain('zaman aşımına');
  });

  it('handles invalid response', () => {
    expect(settingsErrorMessage(
      new ApiError('invalidResponse'),
    )).toContain('beklenmeyen');
  });

  it('does not expose unknown backend message', () => {
    expect(settingsErrorMessage(
      new ApiError(
        'api',
        500,
        'UNKNOWN',
        null,
        'Internal sensitive detail',
      ),
    )).not.toContain('Internal sensitive detail');
  });

  it('handles inherited property names safely', () => {
    expect(typeof settingsErrorMessage(
      new ApiError('api', 400, 'toString'),
    )).toBe('string');
  });

  it('returns no success message without outcome', () => {
    expect(settingsSuccessMessage(null)).toBeNull();
  });

  it.each([
    'emailCodeSent',
    'emailChanged',
    'passwordSet',
    'passwordChanged',
    'googleLinked',
    'deletionCodeSent',
    'accountDeleted',
  ] as const)('localizes outcome %s', outcome => {
    expect(settingsSuccessMessage(outcome)).toBeTruthy();
  });
});