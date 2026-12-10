import { getTranslocoTestingModule } from '../../../core/i18n/transloco-testing';
import {
  ComponentFixture,
  TestBed,
} from '@angular/core/testing';

import {
  provideRouter,
  Router,
} from '@angular/router';

import {
  of,
  Subject,
  throwError,
} from 'rxjs';

import { vi } from 'vitest';

import { Sidebar } from './sidebar';

import {
  AuthSessionStore,
} from '../../../core/services/auth-session-store';

import {
  SessionLogout,
} from '../../../core/services/session-logout';

describe('Sidebar', () => {
  let fixture: ComponentFixture<Sidebar>;
  let element: HTMLElement;
  let store: AuthSessionStore;
  let logoutMock: ReturnType<typeof vi.fn>;

  beforeEach(async () => {
    logoutMock = vi.fn();

    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Sidebar],
      providers: [
        provideRouter([]),
        {
          provide: SessionLogout,
          useValue: {
            logout: logoutMock,
          },
        },
      ],
    }).compileComponents();

    store = TestBed.inject(AuthSessionStore);

    logoutMock.mockImplementation(() => {
      store.clearSession();
      return of(undefined);
    });

    vi.spyOn(
      TestBed.inject(Router),
      'navigateByUrl',
    ).mockResolvedValue(true);

    fixture = TestBed.createComponent(Sidebar);
    element = fixture.nativeElement as HTMLElement;

    fixture.detectChanges();
  });

  function authenticate(): void {
    store.startSession({
      userId: 1,
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
    });

    fixture.detectChanges();
  }

  function clickLogout(): void {
    const button = element.querySelector(
      '.logout-button',
    ) as HTMLButtonElement;

    button.click();
    fixture.detectChanges();
  }

  it('should create the sidebar', () => {
    expect(fixture.componentInstance).toBeTruthy();
  });

  it('should render six navigation links', () => {
    expect(
      element.querySelectorAll('nav a').length,
    ).toBe(6);
  });

  it('should render the brand', () => {
    expect(
      element.querySelector('.brand')?.textContent,
    ).toContain('Checkrix');
  });

  it('should display login for guests', () => {
    expect(
      element.querySelector('.account a[href="/login"]'),
    ).toBeTruthy();
  });

  it('should display registration for guests', () => {
    expect(
      element.querySelector('.account a[href="/register"]'),
    ).toBeTruthy();
  });

  it('should hide logout for guests', () => {
    expect(
      element.querySelector('.logout-button'),
    ).toBeNull();
  });

  it('should display account link after login', () => {
    authenticate();

    expect(
      element.querySelector('.profile-button'),
    ).toBeTruthy();
  });

  it('should display logout after login', () => {
    authenticate();

    expect(
      element.querySelector('.logout-button'),
    ).toBeTruthy();
  });

  it('should hide login and registration after login', () => {
    authenticate();

    expect(
      element.querySelector('.account a[href="/login"]'),
    ).toBeNull();

    expect(
      element.querySelector('.account a[href="/register"]'),
    ).toBeNull();
  });

  it('should invoke the logout service', () => {
    authenticate();
    clickLogout();

    expect(logoutMock).toHaveBeenCalledTimes(1);
  });

  it('should restore guest controls after logout', () => {
    authenticate();
    clickLogout();

    expect(store.isAuthenticated()).toBe(false);

    expect(
      element.querySelector('.account a[href="/login"]'),
    ).toBeTruthy();
  });

  it('should navigate home after logout', () => {
    authenticate();
    clickLogout();

    expect(
      TestBed.inject(Router).navigateByUrl,
    ).toHaveBeenCalledWith('/');
  });

  it('should disable logout while the request is pending', () => {
    const pending = new Subject<void>();

    logoutMock.mockImplementation(() => {
      store.clearSession();
      return pending;
    });

    authenticate();
    clickLogout();

    const button = element.querySelector(
      '.logout-button',
    ) as HTMLButtonElement;

    expect(button.disabled).toBe(true);

    button.click();

    expect(logoutMock).toHaveBeenCalledTimes(1);

    pending.next(undefined);
    pending.complete();

    fixture.detectChanges();
  });

  it('should display a warning when server logout fails', () => {
    logoutMock.mockImplementation(() => {
      store.clearSession();

      return throwError(() =>
        new Error('Server unavailable'),
      );
    });

    authenticate();
    clickLogout();

    expect(store.isAuthenticated()).toBe(false);

    expect(
      element.querySelector('[role="alert"]')?.textContent,
    ).toContain('Yerel oturum kapatıldı');
  });

  it('should not redirect a newly authenticated session', () => {
    const pending = new Subject<void>();

    logoutMock.mockImplementation(() => {
      store.clearSession();
      return pending;
    });

    authenticate();
    clickLogout();

    store.startSession({
      userId: 2,
      accessToken: 'new-access-token',
      refreshToken: 'new-refresh-token',
    });

    pending.next(undefined);
    pending.complete();

    fixture.detectChanges();

    expect(store.userId()).toBe(2);

    expect(
      TestBed.inject(Router).navigateByUrl,
    ).not.toHaveBeenCalled();
  });
});