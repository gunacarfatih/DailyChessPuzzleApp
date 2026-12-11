import { cookieAuthCoordinatorTestProvider } from '../testing/cookie-auth-coordinator-fixture';
import { createAuthResponse } from '../testing/auth-response-fixture';
import { TestBed } from '@angular/core/testing';

import { provideHttpClient } from '@angular/common/http';

import {
  HttpTestingController,
  provideHttpClientTesting,
} from '@angular/common/http/testing';

import { environment } from '../../../environments/environment';

import { ApiEndpoints } from '../constants/api-endpoints';
import { ApiError } from '../models/api-error';
import { AuthSessionStore } from './auth-session-store';
import { SessionLogout } from './session-logout';
import { TokenRefresh } from './token-refresh';

describe('SessionLogout', () => {
  let logout: SessionLogout;
  let store: AuthSessionStore;
  let http: HttpTestingController;

  const logoutUrl =
    environment.apiBaseUrl + ApiEndpoints.auth.logout;

  const refreshUrl =
    environment.apiBaseUrl + ApiEndpoints.auth.refresh;

  const session = createAuthResponse({
    userId: 1,
    accessToken: 'access-1',
  });

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        cookieAuthCoordinatorTestProvider,
        provideHttpClient(),
        provideHttpClientTesting(),
      ],
    });

    logout = TestBed.inject(SessionLogout);
    store = TestBed.inject(AuthSessionStore);
    http = TestBed.inject(HttpTestingController);

    store.startSession(session);
  });

  afterEach(() => {
    try {
      http.verify();
    } finally {
      TestBed.resetTestingModule();
    }
  });

  it('should clear the session after successful logout', () => {
    logout.logout().subscribe();

    expect(store.isAuthenticated()).toBe(true);

    http.expectOne(logoutUrl).flush({});

    expect(store.isAuthenticated()).toBe(false);
    expect(store.accessToken()).toBeNull();
  });

  it('should send credentials without exposing the refresh token', () => {
    logout.logout().subscribe();

    const request = http.expectOne(logoutUrl);

    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual({});
    expect(request.request.withCredentials).toBe(true);

    expect(
      request.request.headers.get('X-Checkrix-CSRF'),
    ).toBe('1');

    request.flush({});
  });

  it('should clear the cookie even without a local session', () => {
    store.clearSession();

    logout.logout().subscribe();

    http.expectOne(logoutUrl).flush({});

    expect(store.isAuthenticated()).toBe(false);
  });

  it('should report server failure without claiming logout succeeded', () => {
    let failure: ApiError | undefined;

    logout.logout().subscribe({
      error: error => failure = error,
    });

    http.expectOne(logoutUrl).flush(null, {
      status: 503,
      statusText: 'Service Unavailable',
    });

    expect(store.isAuthenticated()).toBe(true);
    expect(failure?.status).toBe(503);
  });

  it('should accept an already invalidated session', () => {
    let completed = false;

    logout.logout().subscribe({
      complete: () => completed = true,
    });

    http.expectOne(logoutUrl).flush(null, {
      status: 401,
      statusText: 'Unauthorized',
    });

    expect(completed).toBe(true);
    expect(store.isAuthenticated()).toBe(false);
  });

  it('should not clear a newly logged in account', () => {
    logout.logout().subscribe();

    const request = http.expectOne(logoutUrl);

    store.startSession({
      userId: 2,
      accessToken: 'new-access',
    });

    request.flush({});

    expect(store.userId()).toBe(2);
    expect(store.isAuthenticated()).toBe(true);
  });

  it('should prevent a stale refresh result restoring logout', () => {
    const refresh = TestBed.inject(TokenRefresh);

    let failure: ApiError | undefined;

    refresh.refresh(
      store.generation(),
      'access-1',
    ).subscribe({
      error: error => failure = error,
    });

    const pendingRefresh = http.expectOne(refreshUrl);

    logout.logout().subscribe();

    http.expectOne(logoutUrl).flush({});

    pendingRefresh.flush({
      success: true,
      data: createAuthResponse({
        userId: 1,
        accessToken: 'access-2',
      }),
    });

    expect(store.isAuthenticated()).toBe(false);

    expect(failure?.errorCode).toBe(
      'AUTH_SESSION_CHANGED',
    );
  });
});