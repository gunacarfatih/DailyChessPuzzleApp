import { getTranslocoTestingModule } from '../../../core/i18n/transloco-testing';
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';
import {
  ComponentFixture,
  TestBed,
} from '@angular/core/testing';

import { provideRouter } from '@angular/router';

import {
  of,
  Subject,
  throwError,
} from 'rxjs';

import { vi } from 'vitest';

import { Auth } from '../../../core/services/auth';
import { ApiError } from '../../../core/models/api-error';

import {
  RegistrationPending,
} from '../../../core/models/auth-request';

import { Register } from './register';

describe('Register', () => {
  let fixture: ComponentFixture<Register>;
  let element: HTMLElement;
  let registerMock: ReturnType<typeof vi.fn>;

  const pendingRegistration: RegistrationPending = {
    verificationTicket: 'verification-ticket',
  };

  beforeEach(async () => {
    registerMock = vi.fn().mockReturnValue(
      of(pendingRegistration),
    );

    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Register],
      providers: [provideHttpClient(), provideHttpClientTesting(), 
        provideRouter([]),
        {
          provide: Auth,
          useValue: {
            register: registerMock,
          },
        },
      ],
    }).compileComponents();

    fixture = TestBed.createComponent(Register);
    element = fixture.nativeElement as HTMLElement;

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

  function fillValidForm(): void {
    fill('#register-username', 'testuser');
    fill('#register-first-name', 'Test');
    fill('#register-last-name', 'User');
    fill('#register-email', 'test@example.com');
    fill('#register-country', 'TR');
    fill('#register-password', 'TestPassword123!');
    fill('#register-confirm-password', 'TestPassword123!');
  }

  it('should create the register component', () => {
    expect(fixture.componentInstance).toBeTruthy();
  });

  it('should display the registration heading', () => {
    expect(element.querySelector('h1')?.textContent)
      .toContain('Hesap Oluştur');
  });

  it('should display all seven form fields', () => {
    expect(
      element.querySelectorAll('form input').length,
    ).toBe(7);
  });

  it('should reject an empty form', () => {
    submit();

    expect(registerMock).not.toHaveBeenCalled();
    expect(element.textContent).toContain('Adınızı girin.');
  });

  it('should reject a short username', () => {
    fillValidForm();
    fill('#register-username', 'ab');

    submit();

    expect(registerMock).not.toHaveBeenCalled();
  });

  it('should reject whitespace-only names', () => {
    fillValidForm();
    fill('#register-first-name', '   ');

    submit();

    expect(registerMock).not.toHaveBeenCalled();
  });

  it('should reject invalid emails', () => {
    fillValidForm();
    fill('#register-email', 'invalid-email');

    submit();

    expect(registerMock).not.toHaveBeenCalled();
  });

  it('should reject short passwords', () => {
    fillValidForm();

    fill('#register-password', '123');
    fill('#register-confirm-password', '123');

    submit();

    expect(registerMock).not.toHaveBeenCalled();
  });

  it('should reject mismatched passwords', () => {
    fillValidForm();

    fill('#register-confirm-password', 'Different123!');

    submit();

    expect(registerMock).not.toHaveBeenCalled();

    expect(element.textContent)
      .toContain('Şifreler eşleşmiyor.');
  });

  it('should reject invalid country codes', () => {
    fillValidForm();
    fill('#register-country', '12');

    submit();

    expect(registerMock).not.toHaveBeenCalled();
  });

  it('should submit valid registration data', () => {
    fillValidForm();

    submit();

    expect(registerMock).toHaveBeenCalledWith({
      username: 'testuser',
      firstName: 'Test',
      lastName: 'User',
      email: 'test@example.com',
      password: 'TestPassword123!',
      countryCode: 'TR',
    });
  });

  it('should allow an empty country code', () => {
    fillValidForm();
    fill('#register-country', '');

    submit();

    expect(registerMock).toHaveBeenCalledWith(
      expect.objectContaining({
        countryCode: null,
      }),
    );
  });

  it('should normalize country codes', () => {
    fillValidForm();
    fill('#register-country', 'tr');

    submit();

    expect(registerMock).toHaveBeenCalledWith(
      expect.objectContaining({
        countryCode: 'TR',
      }),
    );
  });

  it('should display the verification pending state', () => {
    fillValidForm();

    submit();

    expect(element.textContent)
      .toContain('E-posta doğrulaması gerekli');

    expect(element.textContent)
      .toContain('test@example.com');

    expect(element.querySelector('#register-username')).toBeNull();
    expect(element.querySelector('#register-password')).toBeNull();
    expect(element.querySelector('#verification-code')).not.toBeNull();
  });

  it('should not expose the verification ticket in the DOM', () => {
    fillValidForm();

    submit();

    expect(element.innerHTML)
      .not.toContain('verification-ticket');
  });

  it('should display registration errors', () => {
    registerMock.mockReturnValue(
      throwError(() => new ApiError('api', 409)),
    );

    fillValidForm();
    submit();

    expect(
      element.querySelector('[role="alert"]')?.textContent,
    ).toContain('çakışıyor');
  });

  it('should disable submission while loading', () => {
    const pending = new Subject<RegistrationPending>();

    registerMock.mockReturnValue(pending);

    fillValidForm();
    submit();

    const button = element.querySelector(
      'button[type="submit"]',
    ) as HTMLButtonElement;

    expect(button.disabled).toBe(true);

    expect(button.textContent)
      .toContain('Hesap oluşturuluyor');

    pending.next(pendingRegistration);
    pending.complete();
  });

  it('should prevent duplicate registration requests', () => {
    const pending = new Subject<RegistrationPending>();

    registerMock.mockReturnValue(pending);

    fillValidForm();

    submit();
    submit();

    expect(registerMock).toHaveBeenCalledTimes(1);

    pending.next(pendingRegistration);
    pending.complete();
  });

  it('should re-enable the form after an error', () => {
    registerMock.mockReturnValue(
      throwError(() => new ApiError('api', 503)),
    );

    fillValidForm();
    submit();

    const input = element.querySelector(
      '#register-email',
    ) as HTMLInputElement;

    expect(input.disabled).toBe(false);
  });

  it('should toggle both password fields', () => {
    const password = element.querySelector(
      '#register-password',
    ) as HTMLInputElement;

    const confirmation = element.querySelector(
      '#register-confirm-password',
    ) as HTMLInputElement;

    const toggle = element.querySelector(
      '.password-toggle',
    ) as HTMLButtonElement;

    expect(password.type).toBe('password');
    expect(confirmation.type).toBe('password');

    toggle.click();
    fixture.detectChanges();

    expect(password.type).toBe('text');
    expect(confirmation.type).toBe('text');

    toggle.click();
    fixture.detectChanges();

    expect(password.type).toBe('password');
    expect(confirmation.type).toBe('password');
  });

  it('should link to the login page', () => {
    expect(
      element.querySelector('a[href="/login"]'),
    ).toBeTruthy();
  });

  it('should allow guest navigation', () => {
    expect(
      element.querySelector('a.guest-link')
        ?.getAttribute('href'),
    ).toBe('/');
  });
});