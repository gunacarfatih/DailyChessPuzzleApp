import { getTranslocoTestingModule } from './core/i18n/transloco-testing';
import { provideMockChessboardRenderer } from './core/testing/mock-chessboard-renderer';
import { TestBed } from '@angular/core/testing';

import {
  provideRouter,
  Router,
} from '@angular/router';

import {
  RouterTestingHarness,
} from '@angular/router/testing';

import { provideHttpClient } from '@angular/common/http';

import { routes } from './app.routes';

import {
  AuthSessionStore,
} from './core/services/auth-session-store';

describe('Application routing', () => {
  let harness: RouterTestingHarness;
  let router: Router;
  let store: AuthSessionStore;

  beforeEach(async () => {
    TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule()],
      providers: [
        provideRouter(routes),
        provideHttpClient(),
        provideMockChessboardRenderer(),
      ],
    });

    router = TestBed.inject(Router);
    store = TestBed.inject(AuthSessionStore);

    harness = await RouterTestingHarness.create();
  });

  function authenticate(): void {
    store.startSession({
      userId: 1,
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
    });
  }

  it.each([
    '/',
    '/puzzle/daily',
    '/leaderboard',
    '/settings',
    '/login',
    '/register',
  ])('should allow guests to access %s', async path => {
    await harness.navigateByUrl(path);

    expect(router.url).toBe(path);
  });

  it('should redirect guest profile access to login', async () => {
    await harness.navigateByUrl('/profile');

    expect(router.url)
      .toBe('/login?returnUrl=%2Fprofile');
  });

  it('should redirect guest bonus access to login', async () => {
    await harness.navigateByUrl('/puzzle/bonus');

    expect(router.url)
      .toBe('/login?returnUrl=%2Fpuzzle%2Fbonus');
  });

  it('should allow authenticated profile access', async () => {
    authenticate();

    await harness.navigateByUrl('/profile');

    expect(router.url).toBe('/profile');
  });

  it('should allow authenticated bonus access', async () => {
    authenticate();

    await harness.navigateByUrl('/puzzle/bonus');

    expect(router.url).toBe('/puzzle/bonus');
  });

  it('should redirect authenticated users away from login', async () => {
    authenticate();

    await harness.navigateByUrl('/login');

    expect(router.url).toBe('/');
  });

  it('should redirect authenticated users away from register', async () => {
    authenticate();

    await harness.navigateByUrl('/register');

    expect(router.url).toBe('/');
  });

  it('should redirect unknown routes to home', async () => {
    await harness.navigateByUrl('/unknown');

    expect(router.url).toBe('/');
  });

  it('should block protected routes after logout', async () => {
    authenticate();

    await harness.navigateByUrl('/profile');

    store.clearSession();

    await harness.navigateByUrl('/');

    await harness.navigateByUrl('/profile');

    expect(router.url)
      .toBe('/login?returnUrl=%2Fprofile');
  });
});