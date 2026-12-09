import { TestBed } from '@angular/core/testing';

import {
  provideHttpClient,
  withInterceptors,
} from '@angular/common/http';

import {
  HttpTestingController,
  provideHttpClientTesting,
} from '@angular/common/http/testing';

import { Api } from './api';
import { ApiError } from '../models/api-error';
import { ApiEndpoints } from '../constants/api-endpoints';

import {
  errorInterceptor,
} from '../interceptors/error-interceptor';

import { environment } from '../../../environments/environment';

describe('Api', () => {
  let api: Api;
  let http: HttpTestingController;

  const url = (endpoint: string): string =>
    environment.apiBaseUrl.replace(/\/+$/, '') + endpoint;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(
          withInterceptors([errorInterceptor]),
        ),
        provideHttpClientTesting(),
      ],
    });

    api = TestBed.inject(Api);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    http.verify();
  });

  it('should create the service', () => {
    expect(api).toBeTruthy();
  });

  it('should send GET requests', () => {
    let result: unknown;

    api.get(ApiEndpoints.puzzle.today).subscribe(
      response => result = response.data,
    );

    const request = http.expectOne(
      url(ApiEndpoints.puzzle.today),
    );

    expect(request.request.method).toBe('GET');

    request.flush({
      success: true,
      status: 200,
      data: { id: 1 },
    });

    expect(result).toEqual({ id: 1 });
  });

  it('should send POST requests with body', () => {
    const body = { example: true };

    api.post(ApiEndpoints.auth.login, body).subscribe();

    const request = http.expectOne(
      url(ApiEndpoints.auth.login),
    );

    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual(body);

    request.flush({
      success: true,
      status: 200,
      data: null,
    });
  });

  it('should handle 204 No Content', () => {
    let result: unknown;

    const endpoint = ApiEndpoints.puzzle.reset(1);

    api.post(endpoint).subscribe(
      response => result = response,
    );

    http.expectOne(url(endpoint)).flush(null, {
      status: 204,
      statusText: 'No Content',
    });

    expect(result).toEqual({
      success: true,
      status: 204,
      data: null,
    });
  });

  it('should handle HTTP 429', () => {
    let failure: ApiError | undefined;

    api.get(ApiEndpoints.puzzle.today).subscribe({
      error: (error: ApiError) => failure = error,
    });

    http.expectOne(
      url(ApiEndpoints.puzzle.today),
    ).flush(
      {
        success: false,
        status: 429,
        errorCode: 'RATE_LIMIT_EXCEEDED',
        traceId: 'test-trace',
      },
      {
        status: 429,
        statusText: 'Too Many Requests',
      },
    );

    expect(failure).toBeInstanceOf(ApiError);
    expect(failure?.status).toBe(429);
    expect(failure?.errorCode).toBe('RATE_LIMIT_EXCEEDED');
    expect(failure?.traceId).toBe('test-trace');
  });

  it('should handle HTTP 401', () => {
    let failure: ApiError | undefined;

    api.get(ApiEndpoints.profile.details).subscribe({
      error: (error: ApiError) => failure = error,
    });

    http.expectOne(
      url(ApiEndpoints.profile.details),
    ).flush(
      {
        success: false,
        status: 401,
      },
      {
        status: 401,
        statusText: 'Unauthorized',
      },
    );

    expect(failure?.kind).toBe('authentication');
    expect(failure?.status).toBe(401);
  });

  it('should handle connection failures', () => {
    let failure: ApiError | undefined;

    api.get(ApiEndpoints.puzzle.today).subscribe({
      error: (error: ApiError) => failure = error,
    });

    http.expectOne(
      url(ApiEndpoints.puzzle.today),
    ).error(new ProgressEvent('error'));

    expect(failure?.kind).toBe('connection');
  });

  it('should reject invalid response envelopes', () => {
    let failure: ApiError | undefined;

    api.get(ApiEndpoints.puzzle.today).subscribe({
      error: (error: ApiError) => failure = error,
    });

    http.expectOne(
      url(ApiEndpoints.puzzle.today),
    ).flush({ unexpected: true });

    expect(failure?.kind).toBe('invalidResponse');
  });

  it('should reject unsuccessful response envelopes', () => {
    let failure: ApiError | undefined;

    api.get(ApiEndpoints.puzzle.today).subscribe({
      error: (error: ApiError) => failure = error,
    });

    http.expectOne(
      url(ApiEndpoints.puzzle.today),
    ).flush({
      success: false,
      errorCode: 'TEST_ERROR',
    });

    expect(failure?.errorCode).toBe('TEST_ERROR');
  });

  it('should support raw health responses', () => {
    let result: unknown;

    api.getRaw(ApiEndpoints.health.ready).subscribe(
      response => result = response,
    );

    http.expectOne(
      url(ApiEndpoints.health.ready),
    ).flush({
      status: 'Healthy',
    });

    expect(result).toEqual({
      status: 'Healthy',
    });
  });

  it('should reject external URLs', () => {
    expect(() =>
      api.get('https://example.com'),
    ).toThrow();

    expect(() =>
      api.get('//example.com'),
    ).toThrow();
  });
});