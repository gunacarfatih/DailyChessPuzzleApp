import { TestBed } from '@angular/core/testing';
import { HttpParams } from '@angular/common/http';
import { firstValueFrom, of, Subject, throwError } from 'rxjs';
import { vi } from 'vitest';

import { Api } from './api';
import { FeatureApi } from './feature-api';
import { AuthSessionStore } from './auth-session-store';
import { ApiError } from '../models/api-error';

describe('FeatureApi security and request contracts', () => {
  const endpoint = '/api/test';
  const body = { value: 'test' };

  const validate = (value: unknown): value is string =>
    typeof value === 'string';

  const response = {
    success: true,
    status: 200,
    data: 'accepted',
  };

  let authenticated: boolean;
  let generation: number;
  let service: FeatureApi;

  const transport = {
    get: vi.fn(),
    post: vi.fn(),
    put: vi.fn(),
    patch: vi.fn(),
    delete: vi.fn(),
  };

  const ensureCurrentGeneration = vi.fn(
    (expected: number) => {
      if (expected !== generation) {
        throw new ApiError(
          'authentication',
          401,
          'AUTH_SESSION_CHANGED',
        );
      }
    },
  );

  beforeEach(() => {
    authenticated = true;
    generation = 1;

    vi.clearAllMocks();

    for (const method of Object.values(transport)) {
      method.mockReset();
      method.mockReturnValue(of(response));
    }

    TestBed.configureTestingModule({
      providers: [
        FeatureApi,
        { provide: Api, useValue: transport },
        {
          provide: AuthSessionStore,
          useValue: {
            isAuthenticated: () => authenticated,
            generation: () => generation,
            ensureCurrentGeneration,
          },
        },
      ],
    });

    service = TestBed.inject(FeatureApi);
  });

  afterEach(() => {
    TestBed.resetTestingModule();
  });

  it('returns validated GET response data', async () => {
    expect(await firstValueFrom(
      service.get(endpoint, validate),
    )).toBe('accepted');
  });

  for (const method of [
    'post', 'put', 'patch', 'delete',
  ] as const) {
    it(`forwards ${method.toUpperCase()} request body`, async () => {
      expect(await firstValueFrom(
        service[method](endpoint, body, validate),
      )).toBe('accepted');

      expect(transport[method]).toHaveBeenCalledWith(
        endpoint,
        body,
        expect.objectContaining({
          params: expect.any(HttpParams),
        }),
      );
    });
  }

  it('blocks unauthenticated GET requests', async () => {
    authenticated = false;

    await expect(firstValueFrom(
      service.get(endpoint, validate),
    )).rejects.toMatchObject({
      errorCode: 'AUTHENTICATION_REQUIRED',
    });

    expect(transport.get).not.toHaveBeenCalled();
  });

  for (const method of [
    'post', 'put', 'patch', 'delete',
  ] as const) {
    it(`blocks unauthenticated ${method} requests`, async () => {
      authenticated = false;

      await expect(firstValueFrom(
        service[method](endpoint, body, validate),
      )).rejects.toMatchObject({
        errorCode: 'AUTHENTICATION_REQUIRED',
      });

      expect(transport[method]).not.toHaveBeenCalled();
    });
  }

  it('allows explicitly anonymous GET requests', async () => {
    authenticated = false;

    expect(await firstValueFrom(
      service.get(endpoint, validate, {}, {
        allowAnonymous: true,
      }),
    )).toBe('accepted');
  });

  it('allows explicitly anonymous POST requests', async () => {
    authenticated = false;

    expect(await firstValueFrom(
      service.post(endpoint, body, validate, {}, {
        allowAnonymous: true,
      }),
    )).toBe('accepted');
  });

  it('rejects unsuccessful response envelopes', async () => {
    transport.get.mockReturnValue(of({
      success: false,
      status: 400,
      data: 'accepted',
    }));

    await expect(firstValueFrom(
      service.get(endpoint, validate),
    )).rejects.toMatchObject({
      errorCode: 'INVALID_RESPONSE',
    });
  });

  it('rejects invalid response data', async () => {
    transport.get.mockReturnValue(of({
      ...response,
      data: 123,
    }));

    await expect(firstValueFrom(
      service.get(endpoint, validate),
    )).rejects.toMatchObject({
      errorCode: 'INVALID_RESPONSE',
    });
  });

  it('rejects null data when validator disallows it', async () => {
    transport.get.mockReturnValue(of({
      ...response,
      data: null,
    }));

    await expect(firstValueFrom(
      service.get(endpoint, validate),
    )).rejects.toMatchObject({
      errorCode: 'INVALID_RESPONSE',
    });
  });

  it('accepts null data when explicitly permitted', async () => {
    transport.get.mockReturnValue(of({
      success: true,
      status: 204,
      data: null,
    }));

    expect(await firstValueFrom(
      service.get(
        endpoint,
        (value: unknown): value is null => value === null,
      ),
    )).toBeNull();
  });

  it('discards a response from an older auth generation', async () => {
    const pending = new Subject<typeof response>();
    transport.get.mockReturnValue(pending);

    const result = firstValueFrom(
      service.get(endpoint, validate),
    );

    const assertion = expect(result).rejects.toMatchObject({
      errorCode: 'AUTH_SESSION_CHANGED',
    });

    generation = 2;
    pending.next(response);
    pending.complete();

    await assertion;
  });

  it('validates the generation captured at subscription', async () => {
    const request = service.get(endpoint, validate);

    generation = 5;

    await firstValueFrom(request);

    expect(ensureCurrentGeneration)
      .toHaveBeenCalledWith(5);
  });

  it('does not dispatch a request before subscription', () => {
    service.get(endpoint, validate);

    expect(transport.get).not.toHaveBeenCalled();
  });

  it('preserves transport errors', async () => {
    const error = new Error('network unavailable');

    transport.get.mockReturnValue(
      throwError(() => error),
    );

    await expect(firstValueFrom(
      service.get(endpoint, validate),
    )).rejects.toBe(error);
  });

  it('serializes query values and omits nullish parameters', async () => {
    await firstValueFrom(
      service.get(endpoint, validate, {
        page: 2,
        enabled: false,
        zero: 0,
        empty: '',
        query: 'satranç',
        omitted: undefined,
        nullable: null,
      }),
    );

    const options = transport.get.mock.calls[0][1];
    const params: HttpParams = options.params;

    expect(params.get('page')).toBe('2');
    expect(params.get('enabled')).toBe('false');
    expect(params.get('zero')).toBe('0');
    expect(params.get('empty')).toBe('');
    expect(params.get('query')).toBe('satranç');
    expect(params.has('omitted')).toBe(false);
    expect(params.has('nullable')).toBe(false);
  });

  for (const value of [NaN, Infinity, -Infinity]) {
    it(`rejects non-finite query value ${value}`, async () => {
      await expect(firstValueFrom(
        service.get(endpoint, validate, { value }),
      )).rejects.toMatchObject({
        errorCode: 'INVALID_QUERY_PARAMETER',
      });

      expect(transport.get).not.toHaveBeenCalled();
    });
  }
});
