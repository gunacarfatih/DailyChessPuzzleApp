import { TestBed } from '@angular/core/testing';

import {
  provideHttpClient,
} from '@angular/common/http';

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

  const session = {
    userId: 1,
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
  };

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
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
    http.verify();
  });

  it('should clear the local session immediately', () => {
    logout.logout().subscribe();

    expect(store.isAuthenticated()).toBe(false);

    http.expectOne(logoutUrl).flush({});
  });

  it('should send the old refresh token', () => {
    logout.logout().subscribe();

    const request = http.expectOne(logoutUrl);

    expect(request.request.method).toBe('POST');

    expect(request.request.body).toEqual({
      refreshToken: 'refresh-1',
    });

    request.flush({});
  });

  it('should not send a request without a session', () => {
    store.clearSession();

    logout.logout().subscribe();

    http.expectNone(logoutUrl);
  });

  it('should preserve local logout on server failure', () => {
    let failure: ApiError | undefined;

    logout.logout().subscribe({
      error: error => failure = error,
    });

    http.expectOne(logoutUrl).flush(null, {
      status: 503,
      statusText: 'Service Unavailable',
    });

    expect(store.isAuthenticated()).toBe(false);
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
      refreshToken: 'new-refresh',
    });

    request.flush({});

    expect(store.userId()).toBe(2);
    expect(store.isAuthenticated()).toBe(true);
  });

  it('should prevent an in-flight refresh restoring logout', () => {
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
      data: {
        userId: 1,
        accessToken: 'access-2',
        refreshToken: 'refresh-2',
      },
    });

    expect(store.isAuthenticated()).toBe(false);

    expect(failure?.errorCode).toBe(
      'AUTH_SESSION_CHANGED',
    );
  });
});