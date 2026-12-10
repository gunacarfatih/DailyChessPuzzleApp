import { TranslocoPipe } from '@jsverse/transloco';
import {
  Component,
  DestroyRef,
  inject,
  input,
  signal,
} from '@angular/core';

import {
  NonNullableFormBuilder,
  ReactiveFormsModule,
  Validators,
} from '@angular/forms';

import { RouterLink } from '@angular/router';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { finalize, Observable } from 'rxjs';

import {
  AccountVerification,
} from '../../../core/services/account-verification';

import {
  authErrorMessage,
} from '../../../core/models/auth-error-message';

type VerificationMode = 'registration' | 'legacy' | 'password';

@Component({
  selector: 'app-verification',
  imports: [TranslocoPipe, ReactiveFormsModule, RouterLink],
  templateUrl: './verification.html',
  styleUrl: './verification.scss',
})
export class Verification {
  readonly mode = input<VerificationMode>('registration');
  readonly ticket = input('');
  readonly registeredEmail = input('');

  private readonly service = inject(AccountVerification);
  private readonly destroyRef = inject(DestroyRef);
  private readonly builder = inject(NonNullableFormBuilder);

  protected readonly loading = signal(false);
  protected readonly codeRequested = signal(false);
  protected readonly completed = signal(false);
  protected readonly error = signal<string | null>(null);
  protected readonly notice = signal<string | null>(null);

  protected readonly credentials = this.builder.group({
    email: ['', [
      Validators.required,
      Validators.email,
      Validators.maxLength(254),
    ]],
    password: ['', Validators.maxLength(128)],
  });

  protected readonly confirmation = this.builder.group({
    code: ['', [
      Validators.required,
      Validators.pattern(/^[0-9]{6}$/),
    ]],
    newPassword: [''],
    confirmPassword: [''],
  });

  protected requestCode(): void {
    if (this.loading() || this.completed()) return;

    const mode = this.mode();

    if (mode === 'registration') {
      this.execute(
        this.service.resendRegistration(this.ticket()),
        () => this.notice.set('Yeni kod gönderildi.'),
      );
      return;
    }

    const { email, password } = this.credentials.getRawValue();

    if (
      this.credentials.invalid ||
      (mode === 'legacy' && !password.trim())
    ) {
      this.credentials.markAllAsTouched();
      this.error.set('Giriş bilgilerinizi kontrol edin.');
      return;
    }

    const request = mode === 'legacy'
      ? this.service.requestLegacy(email, password)
      : this.service.requestPasswordReset(email);

    this.execute(request, () => {
      this.codeRequested.set(true);
      this.credentials.disable();

      this.notice.set(
        mode === 'password'
          ? 'Hesap mevcutsa doğrulama kodu gönderildi.'
          : 'Doğrulama kodu gönderildi.',
      );
    });
  }

  protected confirm(): void {
    if (this.loading() || this.completed()) return;

    const mode = this.mode();

    if (mode !== 'registration' && !this.codeRequested()) return;

    const {
      code,
      newPassword,
      confirmPassword,
    } = this.confirmation.getRawValue();

    if (this.confirmation.invalid) {
      this.confirmation.markAllAsTouched();
      this.error.set('Altı haneli doğrulama kodunu girin.');
      return;
    }

    const { email, password } = this.credentials.getRawValue();

    let request: Observable<void>;

    switch (mode) {
      case 'registration':
        request = this.service.verifyRegistration(
          this.ticket(), code,
        );
        break;

      case 'legacy':
        request = this.service.confirmLegacy(
          email, password, code,
        );
        break;

      case 'password':
        if (
          newPassword.length < 8 ||
          newPassword.length > 128 ||
          newPassword !== confirmPassword
        ) {
          this.error.set(
            'Şifreler eşleşmeli ve 8-128 karakter olmalıdır.',
          );
          return;
        }

        request = this.service.resetPassword(
          email, code, newPassword,
        );
        break;
    }

    this.execute(request, () => {
      this.credentials.reset();
      this.confirmation.reset();
      this.completed.set(true);
    });
  }

  private execute(
    request: Observable<void>,
    success: () => void,
  ): void {
    this.loading.set(true);
    this.error.set(null);
    this.notice.set(null);

    this.confirmation.disable();

    request.pipe(
      takeUntilDestroyed(this.destroyRef),
      finalize(() => {
        this.loading.set(false);
        this.confirmation.enable();
      }),
    ).subscribe({
      next: success,
      error: (error: unknown) => {
        this.error.set(authErrorMessage(error));
      },
    });
  }
}