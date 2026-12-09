import { TestBed } from '@angular/core/testing';

import {
  HttpClient,
  provideHttpClient,
  withInterceptors,
} from '@angular/common/http';

import {
  HttpTestingController,
  provideHttpClientTesting,
} from '@angular/common/http/testing';

import {
  afterEach,
  beforeEach,
  describe,
  expect,
  it,
  vi,
} from 'vitest';

import { of } from 'rxjs';

import { authInterceptor } from './auth-interceptor';
import { AuthSessionStore } from '../services/auth-session-store';
import { TokenRefresh } from '../services/token-refresh';
import { environment } from '../../../environments/environment';

describe('Account mutation authentication security', () => {
  let http: HttpClient;
  let controller: HttpTestingController;

  const refresh = vi.fn();

  beforeEach(() => {
    refresh.mockReset();
    refresh.mockReturnValue(of('new-token'));

    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(
          withInterceptors([authInterceptor]),
        ),
        provideHttpClientTesting(),
        {
          provide: AuthSessionStore,
          useValue: {
            generation: () => 1,
            accessToken: () => 'access-token',
            isAuthenticated: () => true,
            isCurrentGeneration: (value: number) => value === 1,
            ensureCurrentGeneration: vi.fn(),
          },
        },
        {
          provide: TokenRefresh,
          useValue: { refresh },
        },
      ],
    });

    http = TestBed.inject(HttpClient);
    controller = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    controller.verify();
    TestBed.resetTestingModule();
  });

  it.each([
    '/api/auth/email/change/request',
    '/api/auth/email/change/confirm',
    '/api/auth/set-password',
    '/api/auth/change-password',
    '/api/auth/link-google',
    '/api/auth/account/delete-code',
    '/api/auth/account',
  ])('does not replay sensitive endpoint %s', endpoint => {
    const url = environment.apiBaseUrl + endpoint;
    const onError = vi.fn();

    const request = endpoint === '/api/auth/account'
      ? http.delete(url, {
          body: { currentPassword: 'Password123' },
        })
      : http.post(url, {});

    request.subscribe({ error: onError });

    const pending = controller.expectOne(url);

    expect(
      pending.request.headers.get('Authorization'),
    ).toBe('Bearer access-token');

    pending.flush(
      { success: false },
      {
        status: 401,
        statusText: 'Unauthorized',
      },
    );

    expect(onError).toHaveBeenCalledTimes(1);
    expect(refresh).not.toHaveBeenCalled();

    controller.expectNone(url);
  });
});