import { TestBed } from '@angular/core/testing';

import { provideHttpClient } from '@angular/common/http';

import {
  provideHttpClientTesting,
  HttpTestingController,
} from '@angular/common/http/testing';

import { AccountVerification } from './account-verification';
import { AuthSessionStore } from './auth-session-store';
import { ApiEndpoints } from '../constants/api-endpoints';
import { environment } from '../../../environments/environment';

describe('AccountVerification', () => {
  let service: AccountVerification;
  let http: HttpTestingController;

  const ticket = 'A1'.repeat(32);
  const email = 'test@example.com';

  const url = (endpoint: string) =>
    environment.apiBaseUrl.replace(/\/$/, '') + endpoint;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(),
        provideHttpClientTesting(),
      ],
    });

    service = TestBed.inject(AccountVerification);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  function respond(endpoint: string, body: object): void {
    const request = http.expectOne(url(endpoint));

    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual(body);

    request.flush({
      success: true,
      data: {},
    });
  }

  it('should verify registration', () => {
    service.verifyRegistration(ticket, '012345').subscribe();

    respond(ApiEndpoints.auth.registrationVerify, {
      verificationTicket: ticket,
      code: '012345',
    });
  });

  it('should resend registration code', () => {
    service.resendRegistration(ticket).subscribe();

    respond(ApiEndpoints.auth.registrationResend, {
      verificationTicket: ticket,
    });
  });

  it('should request legacy verification', () => {
    service.requestLegacy(email, 'password123').subscribe();

    respond(ApiEndpoints.auth.legacyVerificationRequest, {
      email,
      password: 'password123',
    });
  });

  it('should confirm legacy verification', () => {
    service.confirmLegacy(
      email, 'password123', '123456',
    ).subscribe();

    respond(ApiEndpoints.auth.legacyVerificationConfirm, {
      email,
      password: 'password123',
      code: '123456',
    });
  });

  it('should request password reset', () => {
    service.requestPasswordReset(email).subscribe();

    respond(ApiEndpoints.auth.passwordResetRequest, {
      email,
    });
  });

  it('should reset password', () => {
    service.resetPassword(
      email, '123456', 'newpassword123',
    ).subscribe();

    respond(ApiEndpoints.auth.passwordReset, {
      email,
      code: '123456',
      newPassword: 'newpassword123',
    });
  });

  it('should reject invalid tickets without HTTP', () => {
    let failed = false;

    service.verifyRegistration('invalid', '123456')
      .subscribe({
        error: () => failed = true,
      });

    expect(failed).toBe(true);
    http.expectNone(url(ApiEndpoints.auth.registrationVerify));
  });

  it.each([
    '',
    '12345',
    '1234567',
    'ABCDEF',
  ])('should reject invalid OTP %s', code => {
    let failed = false;

    service.verifyRegistration(ticket, code).subscribe({
      error: () => failed = true,
    });

    expect(failed).toBe(true);
    http.expectNone(url(ApiEndpoints.auth.registrationVerify));
  });

  it('should reject short passwords', () => {
    let failed = false;

    service.resetPassword(email, '123456', 'short')
      .subscribe({
        error: () => failed = true,
      });

    expect(failed).toBe(true);
    http.expectNone(url(ApiEndpoints.auth.passwordReset));
  });

  it('should reject stale responses', () => {
    let failed = false;

    service.requestPasswordReset(email).subscribe({
      error: () => failed = true,
    });

    TestBed.inject(AuthSessionStore).clearSession();

    respond(ApiEndpoints.auth.passwordResetRequest, {
      email,
    });

    expect(failed).toBe(true);
  });
});