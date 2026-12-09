import { getTranslocoTestingModule } from '../../../core/i18n/transloco-testing';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { Header } from './header';
import { Theme } from '../../../core/services/theme';

import {
  AuthSessionStore,
} from '../../../core/services/auth-session-store';

describe('Header', () => {
  beforeEach(async () => {
    localStorage.removeItem('checkrix-theme');

    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Header],
      providers: [provideRouter([])],
    }).compileComponents();
  });

  afterEach(() => {
    localStorage.removeItem('checkrix-theme');
    document.documentElement.removeAttribute('data-theme');
  });

  it('should create the header', () => {
    const fixture = TestBed.createComponent(Header);
    expect(fixture.componentInstance).toBeTruthy();
  });

  it('should toggle the application theme', () => {
    const fixture = TestBed.createComponent(Header);
    const theme = TestBed.inject(Theme);

    fixture.detectChanges();

    const button: HTMLButtonElement =
      fixture.nativeElement.querySelector('.theme-button');

    button.click();

    expect(theme.mode()).toBe('light');
  });

  it('should display guest status by default', () => {
    const fixture = TestBed.createComponent(Header);

    fixture.detectChanges();

    expect(
      fixture.nativeElement.querySelector('.account-status.guest')
        ?.textContent,
    ).toContain('Misafir');
  });

  it('should display account status after login', () => {
    const fixture = TestBed.createComponent(Header);
    const store = TestBed.inject(AuthSessionStore);

    fixture.detectChanges();

    store.startSession({
      userId: 1,
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
    });

    fixture.detectChanges();

    expect(
      fixture.nativeElement.querySelector('.account-status.member')
        ?.textContent,
    ).toContain('Hesabım');

    expect(
      fixture.nativeElement.querySelector('.account-status.guest'),
    ).toBeNull();
  });

  it('should link authenticated users to profile', () => {
    const store = TestBed.inject(AuthSessionStore);

    store.startSession({
      userId: 1,
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
    });

    const fixture = TestBed.createComponent(Header);

    fixture.detectChanges();

    expect(
      fixture.nativeElement.querySelector('.account-status.member')
        ?.getAttribute('href'),
    ).toBe('/profile');
  });

  it('should restore guest status after logout', () => {
    const store = TestBed.inject(AuthSessionStore);

    store.startSession({
      userId: 1,
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
    });

    const fixture = TestBed.createComponent(Header);

    fixture.detectChanges();

    store.clearSession();

    fixture.detectChanges();

    expect(
      fixture.nativeElement.querySelector('.account-status.guest'),
    ).toBeTruthy();
  });
});