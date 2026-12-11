import { AccountSessionInvalidation } from '../../core/services/account-session-invalidation';
import { AuthSessionContext } from '../../core/services/auth-session-context';
import {
  computed,
  DestroyRef,
  effect,
  inject,
  Injectable,
  signal,
  untracked,
} from '@angular/core';

import {
  firstValueFrom,
  Observable,
  Subject,
  takeUntil,
} from 'rxjs';

import { AccountApi } from '../../core/services/account-api';
import { AuthSessionStore } from '../../core/services/auth-session-store';
import { ApiError } from '../../core/models/api-error';

import {
  ChangeEmailRequest,
  ConfirmEmailChangeRequest,
  SetPasswordRequest,
  ChangePasswordRequest,
  LinkGoogleAccountRequest,
  DeleteAccountRequest,
} from '../../core/models/account-request';

export type SettingsOperation =
  | 'requestEmailChange'
  | 'confirmEmailChange'
  | 'setPassword'
  | 'changePassword'
  | 'linkGoogle'
  | 'requestDeletionCode'
  | 'deleteAccount';

export type SettingsOutcome =
  | 'emailCodeSent'
  | 'emailChanged'
  | 'passwordSet'
  | 'passwordChanged'
  | 'googleLinked'
  | 'deletionCodeSent'
  | 'accountDeleted';

interface SettingsState {
  readonly operation: SettingsOperation | null;
  readonly error: ApiError | null;
  readonly outcome: SettingsOutcome | null;
  readonly pendingEmail: string | null;
  readonly deletionCodeExpiresAt: number | null;
  readonly deletionCodeResendAt: number | null;
}

function initialState(): SettingsState {
  return {
    operation: null,
    error: null,
    outcome: null,
    pendingEmail: null,
    deletionCodeExpiresAt: null,
    deletionCodeResendAt: null,
  };
}

@Injectable()
export class SettingsStore {
  private readonly api = inject(AccountApi);
  private readonly invalidation = inject(AccountSessionInvalidation);
  private readonly sessionContext = inject(AuthSessionContext);
  private readonly auth = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  private readonly internalState = signal(initialState());
  private readonly ownerGeneration = signal(this.auth.generation());
  private readonly cancel$ = new Subject<void>();

  private requestId = 0;
  private destroyed = false;

  private readonly clock = signal(Date.now());

  readonly state = computed(() =>
    this.ownerGeneration() === this.auth.generation()
      ? this.internalState()
      : initialState(),
  );

  readonly operation = computed(() => this.state().operation);
  readonly busy = computed(() => this.operation() !== null);
  readonly error = computed(() => this.state().error);
  readonly outcome = computed(() => this.state().outcome);
  readonly pendingEmail = computed(() => this.state().pendingEmail);

  readonly deletionCodeRemainingSeconds = computed(() =>
    this.remainingSeconds(this.state().deletionCodeExpiresAt),
  );

  readonly deletionCodeResendSeconds = computed(() =>
    this.remainingSeconds(this.state().deletionCodeResendAt),
  );

  readonly canRequestDeletionCode = computed(() =>
    this.auth.isAuthenticated() &&
    !this.auth.hasPassword() &&
    this.auth.emailVerified() &&
    !this.busy() &&
    this.deletionCodeResendSeconds() === 0,
  );

  constructor() {
    const timer = setInterval(() => {
      this.clock.set(Date.now());
    }, 1000);

    effect(() => {
      const generation = this.auth.generation();

      untracked(() => {
        if (this.ownerGeneration() !== generation) {
          this.clear();
        }
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      clearInterval(timer);
      this.clear();
      this.cancel$.complete();
    });
  }

  requestEmailChange(
    request: ChangeEmailRequest,
  ): Promise<boolean> {
    return this.run(
      'requestEmailChange',
      () => this.api.requestEmailChange(request),
      () => {
        this.patch({
          pendingEmail: request.newEmail.trim(),
          outcome: 'emailCodeSent',
        });
      },
    );
  }

  confirmEmailChange(
    request: ConfirmEmailChangeRequest,
  ): Promise<boolean> {
    return this.run(
      'confirmEmailChange',
      () => {
        if (this.pendingEmail() !== request.newEmail.trim()) {
          throw new ApiError(
            'api',
            400,
            'EMAIL_CHANGE_REQUEST_REQUIRED',
          );
        }

        return this.api.confirmEmailChange(request);
      },
      (_, generation) => {
        this.endSession('emailChanged', generation);
      },
    );
  }

  setPassword(
    request: SetPasswordRequest,
  ): Promise<boolean> {
    return this.run(
      'setPassword',
      () => this.api.setPassword(request),
      (_, generation) => {
        this.auth.updateAccountFlags(
          { hasPassword: true },
          generation,
        );

        this.patch({
          deletionCodeExpiresAt: null,
          deletionCodeResendAt: null,
          outcome: 'passwordSet',
        });
      },
    );
  }

  changePassword(
    request: ChangePasswordRequest,
  ): Promise<boolean> {
    return this.run(
      'changePassword',
      () => this.api.changePassword(request),
      (_, generation) => {
        this.endSession('passwordChanged', generation);
      },
    );
  }

  linkGoogle(
    request: LinkGoogleAccountRequest,
  ): Promise<boolean> {
    return this.run(
      'linkGoogle',
      () => this.api.linkGoogle(request),
      (_, generation) => {
        this.auth.updateAccountFlags(
          { hasGoogleAccount: true },
          generation,
        );

        this.patch({ outcome: 'googleLinked' });
      },
    );
  }

  requestDeletionCode(): Promise<boolean> {
    if (!this.canRequestDeletionCode()) {
      return Promise.resolve(false);
    }

    return this.run(
      'requestDeletionCode',
      () => this.api.requestDeletionCode(),
      response => {
        const now = Date.now();

        this.clock.set(now);

        this.patch({
          deletionCodeExpiresAt:
            now + response.expiresInSeconds * 1000,
          deletionCodeResendAt:
            now + response.resendAfterSeconds * 1000,
          outcome: 'deletionCodeSent',
        });
      },
    );
  }

  deleteAccount(
    request: DeleteAccountRequest,
  ): Promise<boolean> {
    return this.run(
      'deleteAccount',
      () => {
        if (
          this.auth.hasPassword() &&
          request.currentPassword === undefined
        ) {
          throw new ApiError(
            'api',
            400,
            'CURRENT_PASSWORD_REQUIRED',
          );
        }

        if (!this.auth.hasPassword()) {
          if (request.verificationCode === undefined) {
            throw new ApiError(
              'api',
              400,
              'ACCOUNT_DELETION_CODE_REQUIRED',
            );
          }

          const expiresAt = this.state().deletionCodeExpiresAt;

          if (expiresAt === null || expiresAt <= Date.now()) {
            throw new ApiError(
              'api',
              400,
              'ACCOUNT_DELETION_CODE_EXPIRED',
            );
          }
        }

        return this.api.deleteAccount(request);
      },
      (_, generation) => {
        this.endSession('accountDeleted', generation);
      },
    );
  }

  cancelEmailChange(): void {
    if (this.busy()) {
      return;
    }

    this.patch({
      pendingEmail: null,
      error: null,
      outcome: null,
    });
  }

  dismissMessage(): void {
    this.patch({
      error: null,
      outcome: null,
    });
  }

  clear(): void {
    this.requestId++;
    this.cancel$.next();
    this.internalState.set(initialState());
    this.ownerGeneration.set(this.auth.generation());
  }

  private async run<T>(
    operation: SettingsOperation,
    request: () => Observable<T>,
    onSuccess: (response: T, generation: number) => void,
  ): Promise<boolean> {
    if (this.destroyed) {
      return false;
    }

    if (this.ownerGeneration() !== this.auth.generation()) {
      this.clear();
    }

    if (!this.auth.isAuthenticated() || this.busy()) {
      return false;
    }

    const generation = this.auth.generation();
    const id = ++this.requestId;

    this.patch({
      operation,
      error: null,
      outcome: null,
    });

    try {
      const context = this.sessionContext.capture();

      this.sessionContext.ensureCurrent(context);

      const response = await firstValueFrom(
        request().pipe(takeUntil(this.cancel$)),
      );

      this.sessionContext.ensureCurrent(context);

      if (!this.isCurrent(id, generation)) {
        return false;
      }

      const invalidatesSession =
        operation === 'confirmEmailChange' ||
        operation === 'changePassword' ||
        operation === 'deleteAccount';

      if (invalidatesSession) {
        await this.invalidation.invalidate(
          context,
          () => {
            if (!this.isCurrent(id, generation)) {
              return;
            }

            onSuccess(response, generation);
          },
        );
      } else {
        onSuccess(response, generation);
      }

      return true;
    } catch (error: unknown) {
      if (this.isCurrent(id, generation)) {
        this.patch({
          error: ApiError.fromUnknown(error),
        });
      }

      return false;
    } finally {
      if (this.isCurrent(id, generation)) {
        this.patch({ operation: null });
      }
    }
  }

  private endSession(
    outcome: SettingsOutcome,
    generation: number,
  ): void {
    this.auth.ensureCurrentGeneration(generation);
    this.auth.clearSession(generation);

    this.ownerGeneration.set(this.auth.generation());

    this.internalState.set({
      ...initialState(),
      outcome,
    });
  }

  private isCurrent(
    id: number,
    generation: number,
  ): boolean {
    return !this.destroyed &&
      id === this.requestId &&
      this.auth.isAuthenticated() &&
      generation === this.auth.generation() &&
      generation === this.ownerGeneration();
  }

  private remainingSeconds(deadline: number | null): number {
    const now = this.clock();

    return deadline === null
      ? 0
      : Math.max(0, Math.ceil((deadline - now) / 1000));
  }

  private patch(patch: Partial<SettingsState>): void {
    this.internalState.update(state => ({
      ...state,
      ...patch,
    }));
  }
}