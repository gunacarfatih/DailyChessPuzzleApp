import { CookieAuthTransport } from '../../core/services/cookie-auth-transport';

import { cookieAuthCoordinatorTestProvider } from '../../core/testing/cookie-auth-coordinator-fixture';
import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import {
  afterEach,
  beforeEach,
  describe,
  expect,
  it,
  vi,
} from 'vitest';

import { of, Subject, throwError } from 'rxjs';

import { SettingsStore } from './settings-store';
import { AccountApi } from '../../core/services/account-api';
import { AuthSessionStore } from '../../core/services/auth-session-store';
import { ApiError } from '../../core/models/api-error';

describe('SettingsStore', () => {
  let store: SettingsStore;

  const generation = signal(1);
  const authenticated = signal(true);
  const hasPassword = signal(true);
  const hasGoogleAccount = signal(false);
  const emailVerified = signal(true);

  const api = {
    requestEmailChange: vi.fn(),
    confirmEmailChange: vi.fn(),
    setPassword: vi.fn(),
    changePassword: vi.fn(),
    linkGoogle: vi.fn(),
    requestDeletionCode: vi.fn(),
    deleteAccount: vi.fn(),
  };

  const cookiePost = vi.fn();
  const clearSession = vi.fn();
  const updateAccountFlags = vi.fn();

  const emailRequest = {
    newEmail: 'new@example.com',
    currentPassword: 'Password123',
  };

  const codeResponse = {
    accepted: true,
    expiresInSeconds: 300,
    resendAfterSeconds: 60,
  };

  beforeEach(() => {
    cookiePost.mockReset();
    cookiePost.mockReturnValue(of(null));
    generation.set(1);
    authenticated.set(true);
    hasPassword.set(true);
    hasGoogleAccount.set(false);
    emailVerified.set(true);

    Object.values(api).forEach(mock => mock.mockReset());

    api.requestEmailChange.mockReturnValue(of({
      accepted: true,
    }));

    api.confirmEmailChange.mockReturnValue(of({
      emailChanged: true,
      reauthenticationRequired: true,
    }));

    api.setPassword.mockReturnValue(of({
      hasPassword: true,
    }));

    api.changePassword.mockReturnValue(of({
      hasPassword: true,
    }));

    api.linkGoogle.mockReturnValue(of({
      linked: true,
    }));

    api.requestDeletionCode.mockReturnValue(of(codeResponse));

    api.deleteAccount.mockReturnValue(of({
      deleted: true,
    }));

    clearSession.mockReset();

    clearSession.mockImplementation((expected: number) => {
      if (expected !== generation()) {
        return false;
      }

      generation.update(value => value + 1);
      authenticated.set(false);

      return true;
    });

    updateAccountFlags.mockReset();

    updateAccountFlags.mockImplementation((
      flags: {
        hasPassword?: boolean;
        hasGoogleAccount?: boolean;
      },
    ) => {
      if (flags.hasPassword !== undefined) {
        hasPassword.set(flags.hasPassword);
      }

      if (flags.hasGoogleAccount !== undefined) {
        hasGoogleAccount.set(flags.hasGoogleAccount);
      }
    });

    TestBed.configureTestingModule({
      providers: [ cookieAuthCoordinatorTestProvider,
        SettingsStore,
        {
          provide: CookieAuthTransport,
          useValue: { post: cookiePost },
        },
        {
          provide: AccountApi,
          useValue: api,
        },
        {
          provide: AuthSessionStore,
          useValue: {
            generation,
            isAuthenticated: authenticated,
            hasPassword,
            hasGoogleAccount,
            emailVerified,
            clearSession,
            updateAccountFlags,
            ensureCurrentGeneration: (expected: number) => {
              if (expected !== generation()) {
                throw new ApiError(
                  'authentication',
                  null,
                  'AUTH_SESSION_CHANGED',
                );
              }
            },
          },
        },
      ],
    });

    store = TestBed.inject(SettingsStore);
  });

  afterEach(() => {
    TestBed.resetTestingModule();
    vi.useRealTimers();
  });

  it('starts with empty operation state', () => {
    expect(store.busy()).toBe(false);
    expect(store.error()).toBeNull();
    expect(store.outcome()).toBeNull();
    expect(store.pendingEmail()).toBeNull();
  });

  it('stores pending email after code request', async () => {
    expect(await store.requestEmailChange(emailRequest)).toBe(true);

    expect(store.pendingEmail()).toBe('new@example.com');
    expect(store.outcome()).toBe('emailCodeSent');
    expect(store.busy()).toBe(false);
  });

  it('cancels pending email change', async () => {
    await store.requestEmailChange(emailRequest);

    store.cancelEmailChange();

    expect(store.pendingEmail()).toBeNull();
    expect(store.outcome()).toBeNull();
  });

  it('requires pending email request before confirmation', async () => {
    expect(await store.confirmEmailChange({
      ...emailRequest,
      code: '123456',
    })).toBe(false);

    expect(api.confirmEmailChange).not.toHaveBeenCalled();
  });

  it('rejects confirmation for a different email', async () => {
    await store.requestEmailChange(emailRequest);

    expect(await store.confirmEmailChange({
      ...emailRequest,
      newEmail: 'other@example.com',
      code: '123456',
    })).toBe(false);

    expect(api.confirmEmailChange).not.toHaveBeenCalled();
  });

  it('clears session after email change', async () => {
    await store.requestEmailChange(emailRequest);

    expect(await store.confirmEmailChange({
      ...emailRequest,
      code: '123456',
    })).toBe(true);

    expect(clearSession).toHaveBeenCalledWith(1);
    expect(authenticated()).toBe(false);
    expect(store.outcome()).toBe('emailChanged');
    expect(store.pendingEmail()).toBeNull();
  });

  it('keeps session after setting password', async () => {
    hasPassword.set(false);

    expect(await store.setPassword({
      newPassword: 'Password123',
    })).toBe(true);

    expect(hasPassword()).toBe(true);
    expect(authenticated()).toBe(true);
    expect(clearSession).not.toHaveBeenCalled();
    expect(store.outcome()).toBe('passwordSet');
  });

  it('clears session after password change', async () => {
    expect(await store.changePassword({
      currentPassword: 'OldPassword123',
      newPassword: 'NewPassword123',
    })).toBe(true);

    expect(clearSession).toHaveBeenCalledWith(1);
    expect(store.outcome()).toBe('passwordChanged');
  });

  it('updates Google account flag after linking', async () => {
    expect(await store.linkGoogle({
      idToken: 'header.payload.signature',
      currentPassword: 'Password123',
    })).toBe(true);

    expect(hasGoogleAccount()).toBe(true);
    expect(store.outcome()).toBe('googleLinked');
  });

  it('does not request deletion OTP for password users', async () => {
    expect(await store.requestDeletionCode()).toBe(false);
    expect(api.requestDeletionCode).not.toHaveBeenCalled();
  });

  it('requires verified email for deletion OTP', async () => {
    hasPassword.set(false);
    emailVerified.set(false);

    expect(await store.requestDeletionCode()).toBe(false);
    expect(api.requestDeletionCode).not.toHaveBeenCalled();
  });

  it('stores OTP expiry and resend deadlines', async () => {
    hasPassword.set(false);

    expect(await store.requestDeletionCode()).toBe(true);

    expect(store.deletionCodeRemainingSeconds()).toBe(300);
    expect(store.deletionCodeResendSeconds()).toBe(60);
    expect(store.canRequestDeletionCode()).toBe(false);
  });

  it('blocks duplicate deletion code requests', async () => {
    hasPassword.set(false);

    await store.requestDeletionCode();

    expect(await store.requestDeletionCode()).toBe(false);
    expect(api.requestDeletionCode).toHaveBeenCalledTimes(1);
  });

  it('rejects OTP deletion without requested code', async () => {
    hasPassword.set(false);

    expect(await store.deleteAccount({
      verificationCode: '123456',
    })).toBe(false);

    expect(api.deleteAccount).not.toHaveBeenCalled();
  });

  it('rejects OTP for password protected account', async () => {
    expect(await store.deleteAccount({
      verificationCode: '123456',
    })).toBe(false);

    expect(api.deleteAccount).not.toHaveBeenCalled();
  });

  it('clears session after password deletion', async () => {
    expect(await store.deleteAccount({
      currentPassword: 'Password123',
    })).toBe(true);

    expect(clearSession).toHaveBeenCalledWith(1);
    expect(store.outcome()).toBe('accountDeleted');
    expect(authenticated()).toBe(false);
  });

  it('clears session after OTP deletion', async () => {
    hasPassword.set(false);

    await store.requestDeletionCode();

    expect(await store.deleteAccount({
      verificationCode: '123456',
    })).toBe(true);

    expect(clearSession).toHaveBeenCalledWith(1);
    expect(store.outcome()).toBe('accountDeleted');
  });

  it('preserves session when deletion fails', async () => {
    api.deleteAccount.mockReturnValue(throwError(() =>
      new ApiError('api', 403, 'INVALID_CURRENT_PASSWORD'),
    ));

    expect(await store.deleteAccount({
      currentPassword: 'WrongPassword',
    })).toBe(false);

    expect(clearSession).not.toHaveBeenCalled();
    expect(authenticated()).toBe(true);
    expect(store.error()?.status).toBe(403);
    expect(store.busy()).toBe(false);
  });

  it('blocks concurrent operations', async () => {
    const pending = new Subject<unknown>();

    api.requestEmailChange.mockReturnValue(pending);

    const first = store.requestEmailChange(emailRequest);

    expect(store.busy()).toBe(true);

    expect(await store.setPassword({
      newPassword: 'Password123',
    })).toBe(false);

    expect(api.setPassword).not.toHaveBeenCalled();

    pending.next({ accepted: true });

    expect(await first).toBe(true);
  });

  it('ignores deletion response after session change', async () => {
    const pending = new Subject<unknown>();

    api.deleteAccount.mockReturnValue(pending);

    const result = store.deleteAccount({
      currentPassword: 'Password123',
    });

    generation.set(2);

    pending.next({ deleted: true });

    expect(await result).toBe(false);
    expect(clearSession).not.toHaveBeenCalled();
    expect(authenticated()).toBe(true);
    expect(store.outcome()).toBeNull();
  });

  it('ignores old account flags after session change', async () => {
    const pending = new Subject<unknown>();

    api.setPassword.mockReturnValue(pending);

    const result = store.setPassword({
      newPassword: 'Password123',
    });

    generation.set(2);

    pending.next({ hasPassword: true });

    expect(await result).toBe(false);
    expect(updateAccountFlags).not.toHaveBeenCalled();
  });

  it('cancels pending operation when cleared', async () => {
    const pending = new Subject<unknown>();

    api.requestEmailChange.mockReturnValue(pending);

    const result = store.requestEmailChange(emailRequest);

    store.clear();

    expect(await result).toBe(false);
    expect(store.busy()).toBe(false);
    expect(store.pendingEmail()).toBeNull();
  });

  it('rejects operations without authentication', async () => {
    authenticated.set(false);

    expect(await store.requestEmailChange(emailRequest)).toBe(false);
    expect(api.requestEmailChange).not.toHaveBeenCalled();
  });

  it('dismisses error and success messages', async () => {
    await store.requestEmailChange(emailRequest);

    store.dismissMessage();

    expect(store.error()).toBeNull();
    expect(store.outcome()).toBeNull();
    expect(store.pendingEmail()).toBe('new@example.com');
  });

  it('rejects expired deletion code', async () => {
    vi.useFakeTimers();

    try {
      hasPassword.set(false);

      await store.requestDeletionCode();

      vi.setSystemTime(Date.now() + 301_000);

      expect(await store.deleteAccount({
        verificationCode: '123456',
      })).toBe(false);

      expect(api.deleteAccount).not.toHaveBeenCalled();
      expect(store.error()?.errorCode)
        .toBe('ACCOUNT_DELETION_CODE_EXPIRED');
    } finally {
      vi.useRealTimers();
    }
  });
});