import { getTranslocoTestingModule } from '../../../core/i18n/transloco-testing';
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';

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

import { Auth } from '../../../core/services/auth';
import { ApiError } from '../../../core/models/api-error';
import { AuthSession } from '../../../core/models/auth-session';

import { Login } from './login';

describe('Login', () => {
  let fixture: ComponentFixture<Login>;
  let element: HTMLElement;
  let loginMock: ReturnType<typeof vi.fn>;

  const session: AuthSession = {
    userId: 1,
    accessToken: 'access-token',
    refreshToken: 'refresh-token',
  };

  beforeEach(async () => {
    loginMock = vi.fn().mockReturnValue(of(session));

    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Login],
      providers: [provideHttpClient(), provideHttpClientTesting(), 
        provideRouter([]),
        {
          provide: Auth,
          useValue: {
            login: loginMock,
          },
        },
      ],
    }).compileComponents();

    fixture = TestBed.createComponent(Login);
    element = fixture.nativeElement as HTMLElement;

    vi.spyOn(
      TestBed.inject(Router),
      'navigateByUrl',
    ).mockResolvedValue(true);

    fixture.detectChanges();
  });

  function fill(
    selector: string,
    value: string,
  ): void {
    const input = element.querySelector(
      selector,
    ) as HTMLInputElement;

    input.value = value;
    input.dispatchEvent(new Event('input'));

    fixture.detectChanges();
  }

  function submit(): void {
    const form = element.querySelector(
      'form',
    ) as HTMLFormElement;

    form.dispatchEvent(
      new Event('submit', {
        bubbles: true,
        cancelable: true,
      }),
    );

    fixture.detectChanges();
  }

  function fillValidCredentials(): void {
    fill('#login-email', 'test@example.com');
    fill('#login-password', 'TestPassword123!');
  }

  it('should create the login component', () => {
    expect(fixture.componentInstance).toBeTruthy();
  });

  it('should display the login heading', () => {
    expect(element.querySelector('h1')?.textContent)
      .toContain('Tekrar hoş geldin');
  });

  it('should display email and password fields', () => {
    expect(
      element.querySelector('#login-email'),
    ).toBeTruthy();

    expect(
      element.querySelector('#login-password'),
    ).toBeTruthy();
  });

  it('should hide the password by default', () => {
    const input = element.querySelector(
      '#login-password',
    ) as HTMLInputElement;

    expect(input.type).toBe('password');
  });

  it('should toggle password visibility', () => {
    const button = element.querySelector(
      '.password-toggle',
    ) as HTMLButtonElement;

    const input = element.querySelector(
      '#login-password',
    ) as HTMLInputElement;

    button.click();
    fixture.detectChanges();

    expect(input.type).toBe('text');

    button.click();
    fixture.detectChanges();

    expect(input.type).toBe('password');
  });

  it('should reject an empty form', () => {
    submit();

    expect(loginMock).not.toHaveBeenCalled();

    expect(element.textContent)
      .toContain('E-posta adresinizi girin.');

    expect(element.textContent)
      .toContain('Şifrenizi girin.');
  });

  it('should reject an invalid email', () => {
    fill('#login-email', 'invalid-email');
    fill('#login-password', 'password');

    submit();

    expect(loginMock).not.toHaveBeenCalled();

    expect(element.textContent)
      .toContain('Geçerli bir e-posta adresi');
  });

  it('should submit valid credentials', () => {
    fillValidCredentials();
    submit();

    expect(loginMock).toHaveBeenCalledWith({
      email: 'test@example.com',
      password: 'TestPassword123!',
    });
  });

  it('should navigate home after successful login', () => {
    fillValidCredentials();
    submit();

    expect(
      TestBed.inject(Router).navigateByUrl,
    ).toHaveBeenCalledWith('/');
  });

  it('should display authentication errors', () => {
    loginMock.mockReturnValue(
      throwError(() =>
        new ApiError('authentication', 401),
      ),
    );

    fillValidCredentials();
    submit();

    expect(
      element.querySelector('[role="alert"]')?.textContent,
    ).toContain('Giriş bilgilerinizi kontrol edin.');
  });

  it('should display a loading state', () => {
    const pending = new Subject<AuthSession>();

    loginMock.mockReturnValue(pending);

    fillValidCredentials();
    submit();

    const button = element.querySelector(
      'button[type="submit"]',
    ) as HTMLButtonElement;

    expect(button.disabled).toBe(true);

    expect(button.textContent)
      .toContain('Giriş yapılıyor');

    pending.next(session);
    pending.complete();

    fixture.detectChanges();

    expect(button.disabled).toBe(false);
  });

  it('should prevent duplicate login requests', () => {
    const pending = new Subject<AuthSession>();

    loginMock.mockReturnValue(pending);

    fillValidCredentials();

    submit();
    submit();

    expect(loginMock).toHaveBeenCalledTimes(1);

    pending.next(session);
    pending.complete();
  });

  it('should re-enable the form after an error', () => {
    loginMock.mockReturnValue(
      throwError(() =>
        new ApiError('api', 503),
      ),
    );

    fillValidCredentials();
    submit();

    const input = element.querySelector(
      '#login-email',
    ) as HTMLInputElement;

    expect(input.disabled).toBe(false);
  });

  it('should link to the registration page', () => {
    expect(
      element.querySelector('a[href="/register"]'),
    ).toBeTruthy();
  });

  it('should allow guest navigation', () => {
    expect(
      element.querySelector('a.guest-link')
        ?.getAttribute('href'),
    ).toBe('/');
  });
});