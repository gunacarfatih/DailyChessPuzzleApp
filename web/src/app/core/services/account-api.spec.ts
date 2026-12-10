import { TestBed } from '@angular/core/testing';
import { beforeEach, afterEach, describe, expect, it, vi } from 'vitest';
import { firstValueFrom, of, Subject, throwError } from 'rxjs';

import { AccountApi } from './account-api';
import { Api } from './api';
import { AuthSessionStore } from './auth-session-store';
import { ApiError } from '../models/api-error';

describe('AccountApi', () => {
  let service: AccountApi;
  let generation: number;
  let authenticated: boolean;

  const post = vi.fn();
  const remove = vi.fn();

  beforeEach(() => {
    generation = 1;
    authenticated = true;

    post.mockReset();
    remove.mockReset();

    TestBed.configureTestingModule({
      providers: [
        AccountApi,
        {
          provide: Api,
          useValue: { post, delete: remove },
        },
        {
          provide: AuthSessionStore,
          useValue: {
            isAuthenticated: () => authenticated,
            generation: () => generation,
            ensureCurrentGeneration: (expected: number) => {
              if (expected !== generation) {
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

    service = TestBed.inject(AccountApi);
  });

  afterEach(() => TestBed.resetTestingModule());

  function response(data: unknown) {
    return of({ success: true, status: 200, data });
  }

  it('requests email change with trimmed email', async () => {
    post.mockReturnValue(response({ accepted: true }));

    await firstValueFrom(service.requestEmailChange({
      newEmail: ' new@example.com ',
      currentPassword: 'Password123',
    }));

    expect(post).toHaveBeenCalledWith(
      '/api/auth/email/change/request',
      {
        newEmail: 'new@example.com',
        currentPassword: 'Password123',
      },
    );
  });

  it('confirms email change', async () => {
    post.mockReturnValue(response({
      emailChanged: true,
      reauthenticationRequired: true,
    }));

    await firstValueFrom(service.confirmEmailChange({
      newEmail: 'new@example.com',
      currentPassword: 'Password123',
      code: '123456',
    }));

    expect(post).toHaveBeenCalledWith(
      '/api/auth/email/change/confirm',
      {
        newEmail: 'new@example.com',
        currentPassword: 'Password123',
        code: '123456',
      },
    );
  });

  it('sets password', async () => {
    post.mockReturnValue(response({ hasPassword: true }));

    await firstValueFrom(service.setPassword({
      newPassword: 'Password123',
    }));

    expect(post).toHaveBeenCalledWith(
      '/api/auth/set-password',
      { newPassword: 'Password123' },
    );
  });

  it('changes password', async () => {
    post.mockReturnValue(response({ hasPassword: true }));

    await firstValueFrom(service.changePassword({
      currentPassword: 'OldPassword123',
      newPassword: 'NewPassword123',
    }));

    expect(post).toHaveBeenCalledWith(
      '/api/auth/change-password',
      {
        currentPassword: 'OldPassword123',
        newPassword: 'NewPassword123',
      },
    );
  });

  it('links Google account', async () => {
    post.mockReturnValue(response({ linked: true }));

    await firstValueFrom(service.linkGoogle({
      idToken: 'header.payload.signature',
      currentPassword: 'Password123',
    }));

    expect(post).toHaveBeenCalledWith(
      '/api/auth/link-google',
      {
        idToken: 'header.payload.signature',
        currentPassword: 'Password123',
      },
    );
  });

  it('requests deletion code', async () => {
    post.mockReturnValue(response({
      accepted: true,
      expiresInSeconds: 300,
      resendAfterSeconds: 60,
    }));

    const result = await firstValueFrom(
      service.requestDeletionCode(),
    );

    expect(result.expiresInSeconds).toBe(300);
    expect(result.resendAfterSeconds).toBe(60);

    expect(post).toHaveBeenCalledWith(
      '/api/auth/account/delete-code',
      null,
    );
  });

  it('deletes account using password', async () => {
    remove.mockReturnValue(response({ deleted: true }));

    await firstValueFrom(service.deleteAccount({
      currentPassword: 'Password123',
    }));

    expect(remove).toHaveBeenCalledWith(
      '/api/auth/account',
      { currentPassword: 'Password123' },
    );
  });

  it('deletes account using OTP', async () => {
    remove.mockReturnValue(response({ deleted: true }));

    await firstValueFrom(service.deleteAccount({
      verificationCode: '000123',
    }));

    expect(remove).toHaveBeenCalledWith(
      '/api/auth/account',
      { verificationCode: '000123' },
    );
  });

  it('rejects invalid email', async () => {
    await expect(firstValueFrom(
      service.requestEmailChange({
        newEmail: 'invalid',
        currentPassword: 'Password123',
      }),
    )).rejects.toMatchObject({
      errorCode: 'INVALID_EMAIL',
    });

    expect(post).not.toHaveBeenCalled();
  });

  it('rejects invalid verification code', async () => {
    await expect(firstValueFrom(
      service.confirmEmailChange({
        newEmail: 'new@example.com',
        currentPassword: 'Password123',
        code: '123',
      }),
    )).rejects.toMatchObject({
      errorCode: 'INVALID_VERIFICATION_CODE',
    });

    expect(post).not.toHaveBeenCalled();
  });

  it('rejects short password', async () => {
    await expect(firstValueFrom(
      service.setPassword({ newPassword: '123' }),
    )).rejects.toMatchObject({
      errorCode: 'INVALID_PASSWORD_LENGTH',
    });

    expect(post).not.toHaveBeenCalled();
  });

  it('rejects malformed deletion OTP', async () => {
    await expect(firstValueFrom(
      service.deleteAccount({ verificationCode: 'abc123' }),
    )).rejects.toMatchObject({
      errorCode: 'INVALID_ACCOUNT_DELETION_REQUEST',
    });

    expect(remove).not.toHaveBeenCalled();
  });

  it('requires authentication', async () => {
    authenticated = false;

    await expect(firstValueFrom(
      service.requestDeletionCode(),
    )).rejects.toMatchObject({
      errorCode: 'AUTHENTICATION_REQUIRED',
    });

    expect(post).not.toHaveBeenCalled();
  });

  it('rejects malformed successful response', async () => {
    post.mockReturnValue(response({ accepted: false }));

    await expect(firstValueFrom(
      service.requestEmailChange({
        newEmail: 'new@example.com',
        currentPassword: 'Password123',
      }),
    )).rejects.toMatchObject({
      kind: 'invalidResponse',
    });
  });

  it('preserves backend errors', async () => {
    post.mockReturnValue(throwError(() =>
      new ApiError('api', 429, 'RATE_LIMIT_EXCEEDED'),
    ));

    await expect(firstValueFrom(
      service.requestDeletionCode(),
    )).rejects.toMatchObject({
      status: 429,
      errorCode: 'RATE_LIMIT_EXCEEDED',
    });
  });

  it('rejects responses from previous sessions', async () => {
    const pending = new Subject<unknown>();

    post.mockReturnValue(pending);

    const result = firstValueFrom(
      service.requestDeletionCode(),
    );

    const assertion = expect(result).rejects.toMatchObject({
      errorCode: 'AUTH_SESSION_CHANGED',
    });

    generation++;

    pending.next({
      success: true,
      data: {
        accepted: true,
        expiresInSeconds: 300,
        resendAfterSeconds: 60,
      },
    });

    await assertion;
  });
});