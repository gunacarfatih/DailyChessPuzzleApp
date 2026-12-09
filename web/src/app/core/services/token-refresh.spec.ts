import { createAuthResponse } from '../testing/auth-response-fixture';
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
import { TokenRefresh } from './token-refresh';

describe('TokenRefresh', () => {
  let service: TokenRefresh;
  let store: AuthSessionStore;
  let http: HttpTestingController;

  const endpoint =
    environment.apiBaseUrl + ApiEndpoints.auth.refresh;

  const session = createAuthResponse({
    userId: 1,
    accessToken: 'access-1',
    refreshToken: 'refresh-1'.padEnd(64, 'A'),
  });

  const refreshed = createAuthResponse({
    userId: 1,
    accessToken: 'access-2',
    refreshToken: 'refresh-2'.padEnd(64, 'A'),
  });

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(),
        provideHttpClientTesting(),
      ],
    });

    service = TestBed.inject(TokenRefresh);
    store = TestBed.inject(AuthSessionStore);
    http = TestBed.inject(HttpTestingController);

    store.startSession(session);
  });

  afterEach(() => {
    http.verify();
  });

  it('should refresh access and refresh tokens', () => {
    let token: string | undefined;

    service.refresh(
      store.generation(),
      'access-1',
    ).subscribe(value => token = value);

    const request = http.expectOne(endpoint);

    expect(request.request.method).toBe('POST');

    expect(request.request.body).toEqual({
      refreshToken: 'refresh-1'.padEnd(64, 'A'),
    });

    request.flush({
      success: true,
      data: refreshed,
    });

    expect(token).toBe('access-2');
    expect(store.refreshToken()).toBe('refresh-2'.padEnd(64, 'A'));
  });

  it('should share concurrent refresh operations', () => {
    const results: string[] = [];
    const generation = store.generation();

    for (let index = 0; index < 10; index++) {
      service.refresh(
        generation,
        'access-1',
      ).subscribe(value => results.push(value));
    }

    http.expectOne(endpoint).flush({
      success: true,
      data: refreshed,
    });

    expect(results.length).toBe(10);

    expect(results.every(
      value => value === 'access-2',
    )).toBe(true);
  });

  it('should reuse an already refreshed token', () => {
    store.updateSession(refreshed, store.generation());

    let token: string | undefined;

    service.refresh(
      store.generation(),
      'access-1',
    ).subscribe(value => token = value);

    http.expectNone(endpoint);

    expect(token).toBe('access-2');
  });

  it('should expire the session on refresh 401', () => {
    let failure: ApiError | undefined;

    service.refresh(
      store.generation(),
      'access-1',
    ).subscribe({
      error: error => failure = error,
    });

    http.expectOne(endpoint).flush(null, {
      status: 401,
      statusText: 'Unauthorized',
    });

    expect(store.isAuthenticated()).toBe(false);
    expect(failure?.errorCode).toBe('AUTH_SESSION_EXPIRED');
  });

  for (const status of [429, 500, 503]) {
    it(`should preserve the session on HTTP ${status}`, () => {
      let failure: ApiError | undefined;

      service.refresh(
        store.generation(),
        'access-1',
      ).subscribe({
        error: error => failure = error,
      });

      http.expectOne(endpoint).flush(null, {
        status,
        statusText: 'Temporary failure',
      });

      expect(store.isAuthenticated()).toBe(true);
      expect(store.accessToken()).toBe('access-1');

      expect(failure?.errorCode).toBe(
        'AUTH_REFRESH_TEMPORARILY_UNAVAILABLE',
      );
    });
  }

  it('should reject refresh results after logout', () => {
    let failure: ApiError | undefined;

    service.refresh(
      store.generation(),
      'access-1',
    ).subscribe({
      error: error => failure = error,
    });

    store.clearSession();

    http.expectOne(endpoint).flush({
      success: true,
      data: refreshed,
    });

    expect(store.isAuthenticated()).toBe(false);
    expect(failure?.errorCode).toBe('AUTH_SESSION_CHANGED');
  });

  it('should not overwrite a newly logged in account', () => {
    service.refresh(
      store.generation(),
      'access-1',
    ).subscribe({
      error: () => {},
    });

    store.startSession({
      userId: 2,
      accessToken: 'new-account-access',
      refreshToken: 'new-account-refresh',
    });

    http.expectOne(endpoint).flush({
      success: true,
      data: refreshed,
    });

    expect(store.userId()).toBe(2);
    expect(store.accessToken()).toBe('new-account-access');
  });

  it('should reject invalid refresh responses', () => {
    let failure: ApiError | undefined;

    service.refresh(
      store.generation(),
      'access-1',
    ).subscribe({
      error: error => failure = error,
    });

    http.expectOne(endpoint).flush({
      success: true,
      data: {},
    });

    expect(store.isAuthenticated()).toBe(true);

    expect(failure?.errorCode).toBe(
      'AUTH_REFRESH_TEMPORARILY_UNAVAILABLE',
    );
  });

  it('should clear session when server returns expired error code', () => {
    let failure: ApiError | undefined;

    service.refresh(
      store.generation(),
      'access-1',
    ).subscribe({
      error: error => failure = error,
    });

    http.expectOne(endpoint).flush({
      success: false,
      status: 401,
      errorCode: 'AUTH_SESSION_EXPIRED',
    }, {
      status: 401,
      statusText: 'Unauthorized',
    });

    expect(store.isAuthenticated()).toBe(false);
    expect(store.accessToken()).toBeNull();
    expect(store.refreshToken()).toBeNull();

    expect(failure?.errorCode)
      .toBe('AUTH_SESSION_EXPIRED');
  });
});