import { TranslocoPipe } from '@jsverse/transloco';
import { GoogleSignIn } from '../google-sign-in/google-sign-in';
import { GoogleAuth } from '../../../core/services/google-auth';

import {
  Component,
  DestroyRef,
  inject,
  signal,
} from '@angular/core';

import {
  NonNullableFormBuilder,
  ReactiveFormsModule,
  Validators,
} from '@angular/forms';

import {
  ActivatedRoute,
  Router,
  RouterLink,
} from '@angular/router';

import {
  takeUntilDestroyed,
} from '@angular/core/rxjs-interop';

import { finalize } from 'rxjs';

import { Auth } from '../../../core/services/auth';
import { safeReturnUrl } from '../../../core/utils/safe-return-url';

import {
  authErrorMessage,
} from '../../../core/models/auth-error-message';

@Component({
  selector: 'app-login',
  imports: [TranslocoPipe, 
    ReactiveFormsModule,
    GoogleSignIn,
    RouterLink,
  ],
  templateUrl: './login.html',
  styleUrl: './login.scss',
})
export class Login {
  private readonly googleAuth = inject(GoogleAuth);
  private readonly auth = inject(Auth);
  private readonly router = inject(Router);
  private readonly route = inject(ActivatedRoute);
  private readonly formBuilder = inject(NonNullableFormBuilder);
  private readonly destroyRef = inject(DestroyRef);

  protected readonly loading = signal(false);
  protected readonly passwordVisible = signal(false);
  protected readonly errorMessage = signal<string | null>(null);

  protected readonly form = this.formBuilder.group({
    email: [
      '',
      [
        Validators.required,
        Validators.email,
        Validators.maxLength(254),
      ],
    ],
    password: [
      '',
      [
        Validators.required,
      ],
    ],
  });

  protected togglePasswordVisibility(): void {
    this.passwordVisible.update(value => !value);
  }

  protected loginWithGoogle(idToken: string): void {
    if (this.loading()) return;

    this.loading.set(true);
    this.errorMessage.set(null);
    this.form.disable();

    this.googleAuth.login(idToken).pipe(
      takeUntilDestroyed(this.destroyRef),

      finalize(() => {
        this.loading.set(false);
        this.form.enable();
      }),
    ).subscribe({
      next: () => {
        this.form.reset();

        const destination = safeReturnUrl(
          this.route.snapshot.queryParamMap.get('returnUrl'),
        );

        void this.router.navigateByUrl(destination);
      },

      error: (error: unknown) => {
        this.errorMessage.set(authErrorMessage(error));
      },
    });
  }

  protected submit(): void {
    if (this.loading()) {
      return;
    }

    this.errorMessage.set(null);

    this.form.controls.email.setValue(
      this.form.controls.email.value.trim(),
    );

    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    const credentials = this.form.getRawValue();

    this.loading.set(true);
    this.form.disable();

    this.auth.login(credentials).pipe(
      takeUntilDestroyed(this.destroyRef),

      finalize(() => {
        this.loading.set(false);
        this.form.enable();
      }),
    ).subscribe({
      next: () => {
        this.form.reset();
        const destination = safeReturnUrl(
          this.route.snapshot.queryParamMap.get('returnUrl'),
        );

        void this.router.navigateByUrl(destination);
      },

      error: (error: unknown) => {
        this.errorMessage.set(
          authErrorMessage(error),
        );
      },
    });
  }
}