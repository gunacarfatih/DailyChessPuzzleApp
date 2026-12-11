import { cookieAuthCoordinatorTestProvider } from '../testing/cookie-auth-coordinator-fixture';
import { createAuthResponse } from '../testing/auth-response-fixture';
import { TestBed } from '@angular/core/testing';

import {
  provideHttpClient,
} from '@angular/common/http';

import {
  provideHttpClientTesting,
  HttpTestingController,
} from '@angular/common/http/testing';

import { GoogleAuth } from './google-auth';
import { AuthSessionStore } from './auth-session-store';
import { ApiError } from '../models/api-error';
import { GoogleAuthConfig } from '../constants/google-auth';
import { environment } from '../../../environments/environment';

describe('GoogleAuth', () => {
  let service: GoogleAuth;
  let store: AuthSessionStore;
  let http: HttpTestingController;

  const url =
    environment.apiBaseUrl.replace(/\/$/, '') +
    GoogleAuthConfig.endpoint;

  const session = createAuthResponse({
    userId: 10,
    username: 'google-user',
    email: 'google@example.com',
    emailVerified: true,
    hasGoogleAccount: true,
    hasPassword: false,
    accessToken: 'access-token',
  });

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        cookieAuthCoordinatorTestProvider,
        provideHttpClient(),
        provideHttpClientTesting(),
      ],
    });

    service = TestBed.inject(GoogleAuth);
    store = TestBed.inject(AuthSessionStore);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  it('should start a Google session', () => {
    service.login('google-id-token').subscribe();

    const request = http.expectOne(url);

    expect(request.request.method).toBe('POST');

    expect(request.request.body).toEqual({
      idToken: 'google-id-token',
    });

    request.flush({
      success: true,
      data: session,
    });

    expect(store.isAuthenticated()).toBe(true);
    expect(store.userId()).toBe(10);
    expect(store.hasGoogleAccount()).toBe(true);
  });

  it.each(['', '   '])(
    'should reject empty token %s',
    token => {
      let failure: ApiError | undefined;

      service.login(token).subscribe({
        error: error => failure = error,
      });

      expect(failure?.errorCode)
        .toBe('INVALID_GOOGLE_TOKEN');

      http.expectNone(url);
    },
  );

  it('should reject invalid responses', () => {
    let failure: ApiError | undefined;

    service.login('google-token').subscribe({
      error: error => failure = error,
    });

    http.expectOne(url).flush({
      success: true,
      data: {},
    });

    expect(failure?.errorCode)
      .toBe('INVALID_AUTH_RESPONSE');

    expect(store.isAuthenticated()).toBe(false);
  });

  it('should reject stale login responses', () => {
    let failure: ApiError | undefined;

    service.login('google-token').subscribe({
      error: error => failure = error,
    });

    store.clearSession();

    http.expectOne(url).flush({
      success: true,
      data: session,
    });

    expect(failure?.errorCode)
      .toBe('AUTH_SESSION_CHANGED');

    expect(store.isAuthenticated()).toBe(false);
  });

  it('should preserve unauthenticated state on failure', () => {
    let failure: unknown;

    service.login('google-token').subscribe({
      error: error => failure = error,
    });

    http.expectOne(url).flush(
      {
        success: false,
        errorCode: 'INVALID_GOOGLE_TOKEN',
      },
      {
        status: 401,
        statusText: 'Unauthorized',
      },
    );

    expect(failure).toBeTruthy();
    expect(store.isAuthenticated()).toBe(false);
  });

  it('should not overwrite a newer session', () => {
    service.login('google-token').subscribe({
      error: () => undefined,
    });

    store.startSession({
      ...session,
      userId: 99,
    });

    http.expectOne(url).flush({
      success: true,
      data: session,
    });

    expect(store.userId()).toBe(99);
  });
});
