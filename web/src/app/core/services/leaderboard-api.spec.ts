import { TestBed } from '@angular/core/testing';

import {
  provideHttpClient,
} from '@angular/common/http';

import {
  HttpTestingController,
  provideHttpClientTesting,
} from '@angular/common/http/testing';

import { firstValueFrom } from 'rxjs';

import { LeaderboardApi } from './leaderboard-api';

import {
  AuthSessionStore,
} from './auth-session-store';

import {
  createLeaderboardResponse,
} from '../testing/leaderboard-fixture';

import {
  environment,
} from '../../../environments/environment';

describe('LeaderboardApi', () => {
  let api: LeaderboardApi;
  let http: HttpTestingController;
  let auth: AuthSessionStore;

  const endpoint =
    environment.apiBaseUrl.replace(/\/+$/, '') +
    '/api/leaderboard';

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(),
        provideHttpClientTesting(),
      ],
    });

    api = TestBed.inject(LeaderboardApi);
    http = TestBed.inject(HttpTestingController);
    auth = TestBed.inject(AuthSessionStore);
  });

  afterEach(() => {
    http.verify();
  });

  it('loads global rankings for guests', async () => {
    const response = createLeaderboardResponse();
    const pending = firstValueFrom(api.getLeaderboard());

    const request = http.expectOne(
      req => req.url === endpoint,
    );

    expect(request.request.method).toBe('GET');
    expect(request.request.params.get('limit')).toBe('10');
    expect(request.request.params.has('country')).toBe(false);

    request.flush({
      success: true,
      status: 200,
      data: response,
    });

    expect(await pending).toEqual(response);
  });

  it('sends a normalized country filter', async () => {
    const pending = firstValueFrom(
      api.getLeaderboard({ country: ' tr ' }),
    );

    const request = http.expectOne(
      req => req.url === endpoint,
    );

    expect(request.request.params.get('country')).toBe('TR');

    request.flush({
      success: true,
      status: 200,
      data: createLeaderboardResponse(),
    });

    await pending;
  });

  it('sends the requested limit', async () => {
    const pending = firstValueFrom(
      api.getLeaderboard({ limit: 50 }),
    );

    const request = http.expectOne(
      req => req.url === endpoint,
    );

    expect(request.request.params.get('limit')).toBe('50');

    request.flush({
      success: true,
      status: 200,
      data: createLeaderboardResponse(),
    });

    await pending;
  });

  it('sends date range parameters', async () => {
    const pending = firstValueFrom(
      api.getLeaderboard({
        startDate: '2026-12-01',
        endDate: '2026-12-09',
      }),
    );

    const request = http.expectOne(
      req => req.url === endpoint,
    );

    expect(request.request.params.get('startDate'))
      .toBe('2026-12-01');

    expect(request.request.params.get('endDate'))
      .toBe('2026-12-09');

    request.flush({
      success: true,
      status: 200,
      data: createLeaderboardResponse(),
    });

    await pending;
  });

  it.each([0, 101, 1.5])(
    'rejects invalid limit %s',
    async limit => {
      await expect(firstValueFrom(
        api.getLeaderboard({ limit }),
      )).rejects.toMatchObject({
        errorCode: 'INVALID_LEADERBOARD_LIMIT',
      });
    },
  );

  it('rejects invalid countries without HTTP', async () => {
    await expect(firstValueFrom(
      api.getLeaderboard({ country: 'ZZ' }),
    )).rejects.toMatchObject({
      errorCode: 'INVALID_COUNTRY_CODE',
    });
  });

  it('rejects invalid dates without HTTP', async () => {
    await expect(firstValueFrom(
      api.getLeaderboard({
        startDate: '2026-02-30',
      }),
    )).rejects.toMatchObject({
      errorCode: 'INVALID_LEADERBOARD_REQUEST',
    });
  });

  it('rejects malformed responses', async () => {
    const pending = firstValueFrom(api.getLeaderboard());

    const assertion = expect(pending).rejects.toMatchObject({
      errorCode: 'INVALID_LEADERBOARD_RESPONSE',
    });

    http.expectOne(req => req.url === endpoint).flush({
      success: true,
      status: 200,
      data: {},
    });

    await assertion;
  });

  it('rejects responses after auth generation changes', async () => {
    const pending = firstValueFrom(api.getLeaderboard());

    const assertion = expect(pending).rejects.toMatchObject({
      errorCode: 'AUTH_SESSION_CHANGED',
    });

    const request = http.expectOne(
      req => req.url === endpoint,
    );

    auth.clearSession();

    request.flush({
      success: true,
      status: 200,
      data: createLeaderboardResponse(),
    });

    await assertion;
  });
});