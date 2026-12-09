import { TranslocoPipe } from '@jsverse/transloco';
import { Verification } from '../verification/verification';
import {
  Component,
  DestroyRef,
  inject,
  signal,
} from '@angular/core';

import {
  AbstractControl,
  NonNullableFormBuilder,
  ReactiveFormsModule,
  ValidationErrors,
  Validators,
} from '@angular/forms';

import { RouterLink } from '@angular/router';

import {
  takeUntilDestroyed,
} from '@angular/core/rxjs-interop';

import { finalize } from 'rxjs';

import { Auth } from '../../../core/services/auth';

import {
  authErrorMessage,
} from '../../../core/models/auth-error-message';

function passwordsMatch(
  control: AbstractControl,
): ValidationErrors | null {
  const password = control.get('password')?.value;
  const confirmation = control.get('confirmPassword')?.value;

  return password === confirmation
    ? null
    : { passwordMismatch: true };
}

@Component({
  selector: 'app-register',
  imports: [TranslocoPipe, 
    ReactiveFormsModule,
    Verification,
    RouterLink,
  ],
  templateUrl: './register.html',
  styleUrl: './register.scss',
})
export class Register {
  private readonly auth = inject(Auth);
  private readonly formBuilder = inject(NonNullableFormBuilder);
  private readonly destroyRef = inject(DestroyRef);

  protected readonly loading = signal(false);
  protected readonly passwordVisible = signal(false);
  protected readonly errorMessage = signal<string | null>(null);
  protected readonly verificationTicket = signal<string | null>(null);
  protected readonly registeredEmail = signal('');

  protected readonly form = this.formBuilder.group({
    username: ['', [
      Validators.required,
      Validators.minLength(3), Validators.maxLength(50),
    ]],

    firstName: ['', [Validators.required, Validators.maxLength(50)]],

    lastName: ['', [Validators.required, Validators.maxLength(50)]],

    email: ['', [
      Validators.required,
      Validators.email,
      Validators.maxLength(254),
    ]],

    countryCode: ['', [
      Validators.pattern(/^[A-Za-z]{2}$/),
    ]],

    password: ['', [
      Validators.required,
      Validators.minLength(8), Validators.maxLength(128),
    ]],

    confirmPassword: ['', Validators.required],
  }, {
    validators: passwordsMatch,
  });

  protected togglePasswordVisibility(): void {
    this.passwordVisible.update(value => !value);
  }

  protected submit(): void {
    if (this.loading() || this.verificationTicket()) {
      return;
    }

    this.errorMessage.set(null);

    const controls = this.form.controls;

    controls.username.setValue(
      controls.username.value.trim(),
    );

    controls.firstName.setValue(
      controls.firstName.value.trim(),
    );

    controls.lastName.setValue(
      controls.lastName.value.trim(),
    );

    controls.email.setValue(
      controls.email.value.trim(),
    );

    controls.countryCode.setValue(
      controls.countryCode.value.trim().toUpperCase(),
    );

    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    const values = this.form.getRawValue();

    this.loading.set(true);
    this.form.disable();

    this.auth.register({
      username: values.username,
      firstName: values.firstName,
      lastName: values.lastName,
      email: values.email,
      password: values.password,
      countryCode: values.countryCode || null,
    }).pipe(
      takeUntilDestroyed(this.destroyRef),

      finalize(() => {
        this.loading.set(false);
        this.form.enable();
      }),
    ).subscribe({
      next: result => {
        this.registeredEmail.set(values.email);

        this.verificationTicket.set(
          result.verificationTicket,
        );

        this.passwordVisible.set(false);
        this.form.reset();
      },

      error: (error: unknown) => {
        this.errorMessage.set(
          authErrorMessage(error),
        );
      },
    });
  }
}