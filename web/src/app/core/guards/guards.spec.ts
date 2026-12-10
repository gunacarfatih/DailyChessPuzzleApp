import { TestBed } from '@angular/core/testing';

import {
  ActivatedRouteSnapshot,
  RouterStateSnapshot,
  Router,
  UrlTree,
  provideRouter,
} from '@angular/router';

import { AuthSessionStore } from '../services/auth-session-store';
import { authGuard } from './auth-guard';
import { guestGuard } from './guest-guard';

describe('Authentication guards', () => {
  let store: AuthSessionStore;
  let router: Router;

  const route = new ActivatedRouteSnapshot();

  const state = {
    url: '/profile',
  } as RouterStateSnapshot;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        provideRouter([]),
      ],
    });

    store = TestBed.inject(AuthSessionStore);
    router = TestBed.inject(Router);
  });

  function login(): void {
    store.startSession({
      userId: 1,
      accessToken: 'access',
      refreshToken: 'refresh',
    });
  }

  it('should allow authenticated users', () => {
    login();

    const result = TestBed.runInInjectionContext(
      () => authGuard(route, state),
    );

    expect(result).toBe(true);
  });

  it('should redirect guests to login', () => {
    const result = TestBed.runInInjectionContext(
      () => authGuard(route, state),
    );

    expect(result).toBeInstanceOf(UrlTree);

    expect(
      router.serializeUrl(result as UrlTree),
    ).toBe('/login?returnUrl=%2Fprofile');
  });

  it('should allow guests to access login', () => {
    const result = TestBed.runInInjectionContext(
      () => guestGuard(route, state),
    );

    expect(result).toBe(true);
  });

  it('should redirect authenticated users from login', () => {
    login();

    const result = TestBed.runInInjectionContext(
      () => guestGuard(route, state),
    );

    expect(
      router.serializeUrl(result as UrlTree),
    ).toBe('/');
  });
});