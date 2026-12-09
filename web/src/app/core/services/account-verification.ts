import { inject, Injectable } from '@angular/core';
import { defer, map, Observable } from 'rxjs';

import { Api } from './api';
import { AuthSessionStore } from './auth-session-store';
import { ApiEndpoints } from '../constants/api-endpoints';
import { ApiError } from '../models/api-error';

import {
  isVerificationTicket,
  isVerificationCode,
} from '../constants/auth-validation';

@Injectable({ providedIn: 'root' })
export class AccountVerification {
  private readonly api = inject(Api);
  private readonly session = inject(AuthSessionStore);

  verifyRegistration(
    ticket: string,
    code: string,
  ): Observable<void> {
    return defer(() => {
      this.validateTicket(ticket);
      this.validateCode(code);

      return this.post(
        ApiEndpoints.auth.registrationVerify,
        {
          verificationTicket: ticket,
          code,
        },
      );
    });
  }

  resendRegistration(ticket: string): Observable<void> {
    return defer(() => {
      this.validateTicket(ticket);

      return this.post(
        ApiEndpoints.auth.registrationResend,
        { verificationTicket: ticket },
      );
    });
  }

  requestLegacy(
    email: string,
    password: string,
  ): Observable<void> {
    return this.post(
      ApiEndpoints.auth.legacyVerificationRequest,
      { email: email.trim(), password },
    );
  }

  confirmLegacy(
    email: string,
    password: string,
    code: string,
  ): Observable<void> {
    return defer(() => {
      this.validateCode(code);

      return this.post(
        ApiEndpoints.auth.legacyVerificationConfirm,
        { email: email.trim(), password, code },
      );
    });
  }

  requestPasswordReset(email: string): Observable<void> {
    return this.post(
      ApiEndpoints.auth.passwordResetRequest,
      { email: email.trim() },
    );
  }

  resetPassword(
    email: string,
    code: string,
    newPassword: string,
  ): Observable<void> {
    return defer(() => {
      this.validateCode(code);

      if (newPassword.length < 8 || newPassword.length > 128) {
        throw new ApiError(
          'api', 400, 'INVALID_PASSWORD_LENGTH',
        );
      }

      return this.post(
        ApiEndpoints.auth.passwordReset,
        { email: email.trim(), code, newPassword },
      );
    });
  }

  private post(
    endpoint: string,
    body: object,
  ): Observable<void> {
    return defer(() => {
      const generation = this.session.generation();

      return this.api.post<unknown>(
        endpoint,
        body,
      ).pipe(
        map(() => {
          this.session.ensureCurrentGeneration(generation);
        }),
      );
    });
  }

  private validateTicket(ticket: string): void {
    if (!isVerificationTicket(ticket)) {
      throw new ApiError(
        'api', 400, 'INVALID_VERIFICATION_TICKET',
      );
    }
  }

  private validateCode(code: string): void {
    if (!isVerificationCode(code)) {
      throw new ApiError(
        'api', 400, 'INVALID_VERIFICATION_CODE',
      );
    }
  }
}