import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';

import {
  HttpTestingController,
  provideHttpClientTesting,
} from '@angular/common/http/testing';

import { firstValueFrom } from 'rxjs';

import { ProfileApi } from './profile-api';
import { AuthSessionStore } from './auth-session-store';

import {
  createProfileSummary,
  createProfileHistory,
  createProfileWatch,
} from '../testing/profile-fixture';

describe('ProfileApi', () => {
  let api: ProfileApi;
  let http: HttpTestingController;

  let authenticated: boolean;
  let generation: number;

  beforeEach(() => {
    authenticated = true;
    generation = 1;

    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(),
        provideHttpClientTesting(),
        {
          provide: AuthSessionStore,
          useValue: {
            isAuthenticated: () => authenticated,
            generation: () => generation,
            ensureCurrentGeneration: (expected: number) => {
              if (expected !== generation) {
                throw new Error('AUTH_SESSION_CHANGED');
              }
            },
          },
        },
      ],
    });

    api = TestBed.inject(ProfileApi);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  it('retrieves the profile summary', async () => {
    const result = firstValueFrom(api.getProfile());

    const request = http.expectOne(req =>
      req.url.endsWith('/api/profile'),
    );

    expect(request.request.method).toBe('GET');

    const summary = createProfileSummary();

    request.flush({ success: true, data: summary });

    expect(await result).toEqual(summary);
  });

  it('retrieves history with default pagination', async () => {
    const result = firstValueFrom(api.getHistory());

    const request = http.expectOne(req =>
      req.url.endsWith('/api/profile/history'),
    );

    expect(request.request.params.get('page')).toBe('1');
    expect(request.request.params.get('pageSize')).toBe('20');

    const history = createProfileHistory();

    request.flush({ success: true, data: history });

    expect(await result).toEqual(history);
  });

  it('retrieves an explicit history page', async () => {
    const result = firstValueFrom(api.getHistory({
      page: 2,
      pageSize: 10,
    }));

    const request = http.expectOne(req =>
      req.url.endsWith('/api/profile/history'),
    );

    expect(request.request.params.get('page')).toBe('2');
    expect(request.request.params.get('pageSize')).toBe('10');

    const history = createProfileHistory({
      page: 2,
      pageSize: 10,
    });

    request.flush({ success: true, data: history });

    expect(await result).toEqual(history);
  });

  it('retrieves a watch solution', async () => {
    const result = firstValueFrom(api.getWatchData(1));

    const request = http.expectOne(req =>
      req.url.endsWith('/api/profile/history/1/watch'),
    );

    const watch = createProfileWatch();

    request.flush({ success: true, data: watch });

    expect(await result).toEqual(watch);
  });

  it('rejects guest profile requests', async () => {
    authenticated = false;

    await expect(
      firstValueFrom(api.getProfile()),
    ).rejects.toMatchObject({
      errorCode: 'AUTHENTICATION_REQUIRED',
    });

    http.expectNone(() => true);
  });

  it('rejects invalid history page', async () => {
    await expect(
      firstValueFrom(api.getHistory({ page: 0 })),
    ).rejects.toMatchObject({
      errorCode: 'INVALID_PROFILE_HISTORY_REQUEST',
    });

    http.expectNone(() => true);
  });

  it('rejects invalid attempt ID', async () => {
    await expect(
      firstValueFrom(api.getWatchData(0)),
    ).rejects.toMatchObject({
      errorCode: 'INVALID_PROFILE_ATTEMPT_ID',
    });

    http.expectNone(() => true);
  });

  it('rejects malformed profile responses', async () => {
    const result = firstValueFrom(api.getProfile());

    const assertion = expect(result).rejects.toMatchObject({
      errorCode: 'INVALID_PROFILE_RESPONSE',
    });

    http.expectOne(req =>
      req.url.endsWith('/api/profile'),
    ).flush({ success: true, data: {} });

    await assertion;
  });

  it('rejects mismatched history page', async () => {
    const result = firstValueFrom(api.getHistory());

    const assertion = expect(result).rejects.toMatchObject({
      errorCode: 'INVALID_PROFILE_HISTORY_RESPONSE',
    });

    http.expectOne(req =>
      req.url.endsWith('/api/profile/history'),
    ).flush({
      success: true,
      data: createProfileHistory({ page: 2 }),
    });

    await assertion;
  });

  it('rejects mismatched watch ID', async () => {
    const result = firstValueFrom(api.getWatchData(1));

    const assertion = expect(result).rejects.toMatchObject({
      errorCode: 'INVALID_PROFILE_WATCH_RESPONSE',
    });

    http.expectOne(req =>
      req.url.endsWith('/api/profile/history/1/watch'),
    ).flush({
      success: true,
      data: createProfileWatch({ id: 2 }),
    });

    await assertion;
  });

  it('rejects responses from an older session', async () => {
    const result = firstValueFrom(api.getProfile());

    const assertion = expect(result).rejects.toThrow();

    generation++;

    http.expectOne(req =>
      req.url.endsWith('/api/profile'),
    ).flush({
      success: true,
      data: createProfileSummary(),
    });

    await assertion;
  });
});