import { cookieAuthCoordinatorTestProvider } from '../testing/cookie-auth-coordinator-fixture';
import { createAuthResponse } from '../testing/auth-response-fixture';
import { TestBed } from '@angular/core/testing';

import {
  HttpClient,
  HttpContext,
  provideHttpClient,
  withInterceptors,
} from '@angular/common/http';

import {
  HttpTestingController,
  provideHttpClientTesting,
} from '@angular/common/http/testing';

import { environment } from '../../../environments/environment';

import { AuthSessionStore } from '../services/auth-session-store';
import { ApiEndpoints } from '../constants/api-endpoints';
import { SKIP_AUTH } from '../constants/auth-context';
import { ApiError } from '../models/api-error';

import { authInterceptor } from './auth-interceptor';
import { errorInterceptor } from './error-interceptor';

describe('Authentication interceptor integration', () => {
  let client: HttpClient;
  let http: HttpTestingController;
  let store: AuthSessionStore;

  const url = (endpoint: string) =>
    environment.apiBaseUrl + endpoint;

  const profileUrl = url(ApiEndpoints.profile.details);
  const refreshUrl = url(ApiEndpoints.auth.refresh);
  const loginUrl = url(ApiEndpoints.auth.login);

  const session = createAuthResponse({
    userId: 1,
    accessToken: 'access-1',
  });

  const refreshed = createAuthResponse({
    userId: 1,
    accessToken: 'access-2',
  });

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        cookieAuthCoordinatorTestProvider,
        provideHttpClient(
          withInterceptors([
            errorInterceptor,
            authInterceptor,
          ]),
        ),
        provideHttpClientTesting(),
      ],
    });

    client = TestBed.inject(HttpClient);
    http = TestBed.inject(HttpTestingController);
    store = TestBed.inject(AuthSessionStore);

    store.startSession(session);
  });

  afterEach(() => {
    http.verify();
  });

  it('should attach the access token', () => {
    client.get(profileUrl).subscribe();

    const request = http.expectOne(profileUrl);

    expect(
      request.request.headers.get('Authorization'),
    ).toBe('Bearer access-1');

    request.flush({});
  });

  it('should not attach tokens for guests', () => {
    store.clearSession();

    client.get(profileUrl).subscribe();

    const request = http.expectOne(profileUrl);

    expect(
      request.request.headers.has('Authorization'),
    ).toBe(false);

    request.flush({});
  });

  it('should not attach tokens to login requests', () => {
    client.post(loginUrl, {}).subscribe();

    const request = http.expectOne(loginUrl);

    expect(
      request.request.headers.has('Authorization'),
    ).toBe(false);

    request.flush({});
  });

  it('should not attach tokens to external URLs', () => {
    const external = 'https://example.com/api/profile';

    client.get(external).subscribe();

    const request = http.expectOne(external);

    expect(
      request.request.headers.has('Authorization'),
    ).toBe(false);

    request.flush({});
  });

  it('should reject lookalike API domains', () => {
    const external =
      'https://dailychesspuzzle.duckdns.org.example.com/api/profile';

    client.get(external).subscribe();

    const request = http.expectOne(external);

    expect(
      request.request.headers.has('Authorization'),
    ).toBe(false);

    request.flush({});
  });

  it('should respect SKIP_AUTH', () => {
    client.get(profileUrl, {
      context: new HttpContext().set(SKIP_AUTH, true),
    }).subscribe();

    const request = http.expectOne(profileUrl);

    expect(
      request.request.headers.has('Authorization'),
    ).toBe(false);

    request.flush({});
  });

  it('should refresh and retry after HTTP 401', () => {
    let result: unknown;

    client.get(profileUrl).subscribe(
      value => result = value,
    );

    http.expectOne(profileUrl).flush(null, {
      status: 401,
      statusText: 'Unauthorized',
    });

    http.expectOne(refreshUrl).flush({
      success: true,
      data: refreshed,
    });

    const retry = http.expectOne(profileUrl);

    expect(
      retry.request.headers.get('Authorization'),
    ).toBe('Bearer access-2');

    retry.flush({ id: 1 });

    expect(result).toEqual({ id: 1 });
  });

  it('should share refresh across concurrent HTTP requests', () => {
    const results: unknown[] = [];

    for (let i = 0; i < 10; i++) {
      client.get(profileUrl).subscribe(
        value => results.push(value),
      );
    }

    const initialRequests = http.match(profileUrl);

    expect(initialRequests.length).toBe(10);

    for (const request of initialRequests) {
      request.flush(null, {
        status: 401,
        statusText: 'Unauthorized',
      });
    }

    http.expectOne(refreshUrl).flush({
      success: true,
      data: refreshed,
    });

    const retries = http.match(profileUrl);

    expect(retries.length).toBe(10);

    for (const request of retries) {
      expect(
        request.request.headers.get('Authorization'),
      ).toBe('Bearer access-2');

      request.flush({ id: 1 });
    }

    expect(results.length).toBe(10);
  });

  it('should retry only once', () => {
    let failure: ApiError | undefined;

    client.get(profileUrl).subscribe({
      error: error => failure = error,
    });

    http.expectOne(profileUrl).flush(null, {
      status: 401,
      statusText: 'Unauthorized',
    });

    http.expectOne(refreshUrl).flush({
      success: true,
      data: refreshed,
    });

    http.expectOne(profileUrl).flush(null, {
      status: 401,
      statusText: 'Unauthorized',
    });

    http.expectNone(refreshUrl);

    expect(failure?.status).toBe(401);
  });

  it('should reject stale successful responses', () => {
    let failure: ApiError | undefined;

    client.get(profileUrl).subscribe({
      error: error => failure = error,
    });

    const request = http.expectOne(profileUrl);

    store.startSession({
      userId: 2,
      accessToken: 'new-access',
    });

    request.flush({ userId: 1 });

    expect(failure?.errorCode).toBe('AUTH_SESSION_CHANGED');
    expect(store.userId()).toBe(2);
  });

  it('should reject stale error responses', () => {
    let failure: ApiError | undefined;

    client.get(profileUrl).subscribe({
      error: error => failure = error,
    });

    const request = http.expectOne(profileUrl);

    store.clearSession();

    request.flush(null, {
      status: 500,
      statusText: 'Server Error',
    });

    expect(failure?.errorCode).toBe('AUTH_SESSION_CHANGED');
  });

  it('should not refresh after HTTP 403', () => {
    let failure: ApiError | undefined;

    client.get(profileUrl).subscribe({
      error: error => failure = error,
    });

    http.expectOne(profileUrl).flush(null, {
      status: 403,
      statusText: 'Forbidden',
    });

    http.expectNone(refreshUrl);

    expect(failure?.status).toBe(403);
  });

  it('should not refresh after HTTP 429', () => {
    let failure: ApiError | undefined;

    client.get(profileUrl).subscribe({
      error: error => failure = error,
    });

    http.expectOne(profileUrl).flush(null, {
      status: 429,
      statusText: 'Too Many Requests',
    });

    http.expectNone(refreshUrl);

    expect(failure?.status).toBe(429);
  });

  it('should preserve the expired session error', () => {
    let failure: ApiError | undefined;

    client.get(profileUrl).subscribe({
      error: error => failure = error,
    });

    http.expectOne(profileUrl).flush(null, {
      status: 401,
      statusText: 'Unauthorized',
    });

    http.expectOne(refreshUrl).flush(null, {
      status: 401,
      statusText: 'Unauthorized',
    });

    expect(store.isAuthenticated()).toBe(false);

    expect(failure?.errorCode).toBe(
      'AUTH_SESSION_EXPIRED',
    );
  });
});
