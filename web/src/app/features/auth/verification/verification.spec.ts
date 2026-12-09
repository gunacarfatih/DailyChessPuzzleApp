import { getTranslocoTestingModule } from '../../../core/i18n/transloco-testing';
import {
  ComponentFixture,
  TestBed,
} from '@angular/core/testing';

import { provideRouter } from '@angular/router';
import { of, Subject, throwError } from 'rxjs';
import { vi } from 'vitest';

import { Verification } from './verification';

import {
  AccountVerification,
} from '../../../core/services/account-verification';

describe('Verification component', () => {
  let fixture: ComponentFixture<Verification>;

  const ticket = 'A1'.repeat(32);

  const service = {
    verifyRegistration: vi.fn(),
    resendRegistration: vi.fn(),
    requestLegacy: vi.fn(),
    confirmLegacy: vi.fn(),
    requestPasswordReset: vi.fn(),
    resetPassword: vi.fn(),
  };

  beforeEach(async () => {
    vi.resetAllMocks();

    for (const method of Object.values(service)) {
      method.mockReturnValue(of(undefined));
    }

    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Verification],
      providers: [
        provideRouter([]),
        {
          provide: AccountVerification,
          useValue: service,
        },
      ],
    }).compileComponents();

    fixture = TestBed.createComponent(Verification);

    fixture.componentRef.setInput('mode', 'registration');
    fixture.componentRef.setInput('ticket', ticket);
    fixture.componentRef.setInput(
      'registeredEmail',
      'test@example.com',
    );

    fixture.detectChanges();
  });

  function fill(selector: string, value: string): void {
    const input: HTMLInputElement =
      fixture.nativeElement.querySelector(selector);

    input.value = value;
    input.dispatchEvent(new Event('input'));

    fixture.detectChanges();
  }

  function submit(selector: string): void {
    const input: HTMLInputElement =
      fixture.nativeElement.querySelector(selector);

    const form = input.closest('form')!;

    form.dispatchEvent(
      new Event('submit', {
        bubbles: true,
        cancelable: true,
      }),
    );

    fixture.detectChanges();
  }

  function clickText(text: string): void {
    const buttons = Array.from(
      fixture.nativeElement.querySelectorAll('button'),
    ) as HTMLButtonElement[];

    const button = buttons.find(
      item => item.textContent?.trim() === text,
    );

    expect(button).toBeDefined();

    button!.click();
    fixture.detectChanges();
  }

  it('should display the registration OTP field', () => {
    expect(
      fixture.nativeElement.querySelector('#verification-code'),
    ).not.toBeNull();
  });

  it('should reject an empty verification code', () => {
    submit('#verification-code');

    expect(service.verifyRegistration).not.toHaveBeenCalled();
  });

  it('should reject an incomplete verification code', () => {
    fill('#verification-code', '12345');
    submit('#verification-code');

    expect(service.verifyRegistration).not.toHaveBeenCalled();
  });

  it('should reject nonnumeric verification codes', () => {
    fill('#verification-code', 'ABCDEF');
    submit('#verification-code');

    expect(service.verifyRegistration).not.toHaveBeenCalled();
  });

  it('should preserve leading zeros in OTP codes', () => {
    fill('#verification-code', '012345');
    submit('#verification-code');

    expect(service.verifyRegistration)
      .toHaveBeenCalledWith(ticket, '012345');
  });

  it('should show success after verification', () => {
    fill('#verification-code', '123456');
    submit('#verification-code');

    expect(fixture.nativeElement.textContent)
      .toContain('İşlem başarılı');

    expect(
      fixture.nativeElement.querySelector('#verification-code'),
    ).toBeNull();
  });

  it('should resend registration verification', () => {
    clickText('Yeniden Kod Gönder');

    expect(service.resendRegistration)
      .toHaveBeenCalledWith(ticket);
  });

  it('should display verification errors', () => {
    service.verifyRegistration.mockReturnValue(
      throwError(() => new Error('Verification failed')),
    );

    fill('#verification-code', '123456');
    submit('#verification-code');

    expect(
      fixture.nativeElement.querySelector('[role="alert"]'),
    ).not.toBeNull();
  });

  it('should prevent duplicate verification requests', () => {
    const pending = new Subject<void>();

    service.verifyRegistration.mockReturnValue(pending);

    fill('#verification-code', '123456');

    submit('#verification-code');
    submit('#verification-code');

    expect(service.verifyRegistration)
      .toHaveBeenCalledTimes(1);

    pending.next(undefined);
    pending.complete();
  });

  it('should request a password reset code', () => {
    fixture.componentRef.setInput('mode', 'password');
    fixture.detectChanges();

    fill('#verification-email', 'test@example.com');
    submit('#verification-email');

    expect(service.requestPasswordReset)
      .toHaveBeenCalledWith('test@example.com');
  });

  it('should reject mismatched reset passwords', () => {
    fixture.componentRef.setInput('mode', 'password');
    fixture.detectChanges();

    fill('#verification-email', 'test@example.com');
    submit('#verification-email');

    fill('#verification-code', '123456');
    fill('#new-password', 'Password123!');
    fill('#confirm-password', 'Different123!');

    submit('#verification-code');

    expect(service.resetPassword).not.toHaveBeenCalled();
  });

  it('should reset password with matching credentials', () => {
    fixture.componentRef.setInput('mode', 'password');
    fixture.detectChanges();

    fill('#verification-email', 'test@example.com');
    submit('#verification-email');

    fill('#verification-code', '123456');
    fill('#new-password', 'Password123!');
    fill('#confirm-password', 'Password123!');

    submit('#verification-code');

    expect(service.resetPassword).toHaveBeenCalledWith(
      'test@example.com',
      '123456',
      'Password123!',
    );
  });

  it('should request legacy email verification', () => {
    fixture.componentRef.setInput('mode', 'legacy');
    fixture.detectChanges();

    fill('#verification-email', 'test@example.com');
    fill('#verification-password', 'Password123!');

    submit('#verification-email');

    expect(service.requestLegacy).toHaveBeenCalledWith(
      'test@example.com',
      'Password123!',
    );
  });

  it('should confirm legacy email verification', () => {
    fixture.componentRef.setInput('mode', 'legacy');
    fixture.detectChanges();

    fill('#verification-email', 'test@example.com');
    fill('#verification-password', 'Password123!');

    submit('#verification-email');

    fill('#verification-code', '123456');
    submit('#verification-code');

    expect(service.confirmLegacy).toHaveBeenCalledWith(
      'test@example.com',
      'Password123!',
      '123456',
    );
  });
});