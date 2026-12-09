import { inject, Injectable } from '@angular/core';
import { defer, map, Observable } from 'rxjs';

import { Api } from './api';
import { AuthSessionStore } from './auth-session-store';
import { ApiEndpoints } from '../constants/api-endpoints';
import { ApiError } from '../models/api-error';

import {
  ChangeEmailRequest,
  ConfirmEmailChangeRequest,
  SetPasswordRequest,
  ChangePasswordRequest,
  LinkGoogleAccountRequest,
  DeleteAccountRequest,
  isAccountEmail,
  isAccountPassword,
  isCurrentPassword,
  isAccountCode,
  isGoogleIdToken,
} from '../models/account-request';

import {
  AccountAcceptedResponse,
  EmailChangedResponse,
  PasswordChangedResponse,
  GoogleLinkedResponse,
  AccountDeletedResponse,
  AccountDeletionCodeResponse,
  isAccountAcceptedResponse,
  isEmailChangedResponse,
  isPasswordChangedResponse,
  isGoogleLinkedResponse,
  isAccountDeletedResponse,
  isAccountDeletionCodeResponse,
} from '../models/account-response';

@Injectable({ providedIn: 'root' })
export class AccountApi {
  private readonly api = inject(Api);
  private readonly auth = inject(AuthSessionStore);

  requestEmailChange(
    request: ChangeEmailRequest,
  ): Observable<AccountAcceptedResponse> {
    return defer(() => {
      this.validateEmailChange(request);

      return this.execute(
        'POST',
        ApiEndpoints.auth.emailChangeRequest,
        {
          newEmail: request.newEmail.trim(),
          currentPassword: request.currentPassword,
        },
        isAccountAcceptedResponse,
      );
    });
  }

  confirmEmailChange(
    request: ConfirmEmailChangeRequest,
  ): Observable<EmailChangedResponse> {
    return defer(() => {
      this.validateEmailChange(request);

      this.require(
        isAccountCode(request.code),
        'INVALID_VERIFICATION_CODE',
      );

      return this.execute(
        'POST',
        ApiEndpoints.auth.emailChangeConfirm,
        {
          newEmail: request.newEmail.trim(),
          currentPassword: request.currentPassword,
          code: request.code,
        },
        isEmailChangedResponse,
      );
    });
  }

  setPassword(
    request: SetPasswordRequest,
  ): Observable<PasswordChangedResponse> {
    return defer(() => {
      this.require(
        isAccountPassword(request.newPassword),
        'INVALID_PASSWORD_LENGTH',
      );

      return this.execute(
        'POST',
        ApiEndpoints.auth.setPassword,
        { newPassword: request.newPassword },
        isPasswordChangedResponse,
      );
    });
  }

  changePassword(
    request: ChangePasswordRequest,
  ): Observable<PasswordChangedResponse> {
    return defer(() => {
      this.require(
        isAccountPassword(request.currentPassword),
        'INVALID_CURRENT_PASSWORD',
      );

      this.require(
        isAccountPassword(request.newPassword),
        'INVALID_PASSWORD_LENGTH',
      );

      return this.execute(
        'POST',
        ApiEndpoints.auth.changePassword,
        {
          currentPassword: request.currentPassword,
          newPassword: request.newPassword,
        },
        isPasswordChangedResponse,
      );
    });
  }

  linkGoogle(
    request: LinkGoogleAccountRequest,
  ): Observable<GoogleLinkedResponse> {
    return defer(() => {
      this.require(
        isGoogleIdToken(request.idToken),
        'INVALID_GOOGLE_TOKEN',
      );

      this.require(
        isCurrentPassword(request.currentPassword),
        'CURRENT_PASSWORD_REQUIRED',
      );

      return this.execute(
        'POST',
        ApiEndpoints.auth.linkGoogle,
        {
          idToken: request.idToken,
          currentPassword: request.currentPassword,
        },
        isGoogleLinkedResponse,
      );
    });
  }

  requestDeletionCode(): Observable<AccountDeletionCodeResponse> {
    return this.execute(
      'POST',
      ApiEndpoints.auth.accountDeleteCode,
      null,
      isAccountDeletionCodeResponse,
    );
  }

  deleteAccount(
    request: DeleteAccountRequest,
  ): Observable<AccountDeletedResponse> {
    return defer(() => {
      const password = request.currentPassword;
      const code = request.verificationCode;

      this.require(
        (
          isCurrentPassword(password, 1024) &&
          code === undefined
        ) ||
        (
          password === undefined &&
          isAccountCode(code)
        ),
        'INVALID_ACCOUNT_DELETION_REQUEST',
      );

      const body = password !== undefined
        ? { currentPassword: password }
        : { verificationCode: code };

      return this.execute(
        'DELETE',
        ApiEndpoints.auth.accountDelete,
        body,
        isAccountDeletedResponse,
      );
    });
  }

  private validateEmailChange(
    request: ChangeEmailRequest,
  ): void {
    this.require(
      isAccountEmail(request.newEmail),
      'INVALID_EMAIL',
    );

    this.require(
      isCurrentPassword(request.currentPassword),
      'CURRENT_PASSWORD_REQUIRED',
    );
  }

  private require(
    condition: boolean,
    errorCode: string,
  ): void {
    if (!condition) {
      throw new ApiError('api', 400, errorCode);
    }
  }

  private execute<T>(
    method: 'POST' | 'DELETE',
    endpoint: string,
    body: unknown,
    validate: (value: unknown) => value is T,
  ): Observable<T> {
    return defer(() => {
      if (!this.auth.isAuthenticated()) {
        throw new ApiError(
          'authentication',
          401,
          'AUTHENTICATION_REQUIRED',
        );
      }

      const generation = this.auth.generation();

      const request = method === 'DELETE'
        ? this.api.delete<unknown>(endpoint, body)
        : this.api.post<unknown>(endpoint, body);

      return request.pipe(
        map(response => {
          this.auth.ensureCurrentGeneration(generation);

          if (!response.success || !validate(response.data)) {
            throw new ApiError(
              'invalidResponse',
              response.status ?? null,
              'INVALID_ACCOUNT_RESPONSE',
            );
          }

          return response.data;
        }),
      );
    });
  }
}