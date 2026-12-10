import { Language } from '../../core/i18n/language';
import { LocalizedText } from '../../core/i18n/localized-text';
import { TranslocoPipe } from '@jsverse/transloco';
import {
  Component,
  computed,
  DestroyRef,
  effect,
  ElementRef,
  inject,
  signal,
  untracked,
  viewChild,
} from '@angular/core';

import { FormsModule } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { firstValueFrom } from 'rxjs';

import { AuthSessionStore } from '../../core/services/auth-session-store';
import { Auth } from '../../core/services/auth';
import { Theme } from '../../core/services/theme';
import { GoogleIdentity } from '../../core/services/google-identity';
import { GoogleAuthConfig } from '../../core/constants/google-auth';
import { SettingsStore } from './settings-store';

import {
  validateEmailChange,
  validateNewPassword,
  validatePasswordChange,
  validateDeletion,
} from './settings-validation';

import {
  settingsErrorMessage,
  settingsSuccessMessage,
} from './settings-error-message';

type SettingsSection =
  | 'account'
  | 'appearance'
  | 'security';

type AccountForm =
  | 'email'
  | 'password'
  | 'google'
  | 'delete'
  | null;

@Component({
  selector: 'app-settings',
  imports: [LocalizedText, TranslocoPipe, FormsModule, RouterLink],
  providers: [SettingsStore],
  templateUrl: './settings.html',
  styleUrl: './settings.scss',
})
export class Settings {
  private readonly language = inject(Language);
  readonly auth = inject(AuthSessionStore);
  readonly store = inject(SettingsStore);
  readonly theme = inject(Theme);

  private readonly authService = inject(Auth);
  private readonly router = inject(Router);
  private readonly googleIdentity = inject(GoogleIdentity);
  private readonly destroyRef = inject(DestroyRef);

  private readonly googleButton =
    viewChild<ElementRef<HTMLElement>>('googleButton');

  private googleGeneration = 0;
  private destroyed = false;

  readonly sections = signal<Record<SettingsSection, boolean>>({
    account: true,
    appearance: false,
    security: false,
  });

  readonly activeForm = signal<AccountForm>(null);
  readonly validationError = signal<string | null>(null);
  readonly googleLoading = signal(false);
  readonly googleReady = signal(false);

  readonly newEmail = signal('');
  readonly emailPassword = signal('');
  readonly emailCode = signal('');

  readonly currentPassword = signal('');
  readonly newPassword = signal('');
  readonly confirmPassword = signal('');

  readonly googlePassword = signal('');

  readonly deletionPassword = signal('');
  readonly deletionCode = signal('');
  readonly deletionConfirmed = signal(false);

  readonly errorMessage = computed(() =>
    this.validationError() ??
    settingsErrorMessage(this.store.error()),
  );

  readonly successMessage = computed(() =>
    settingsSuccessMessage(this.store.outcome()),
  );

  readonly busy = computed(() =>
    this.store.busy() || this.googleLoading(),
  );

  readonly displayName = computed(() =>
    this.auth.username() ||
    [this.auth.firstName(), this.auth.lastName()]
      .filter(Boolean)
      .join(' ') ||
    'Oyuncu',
  );

  constructor() {
    effect(() => {
      this.auth.generation();

      untracked(() => {
        this.activeForm.set(null);
        this.clearSensitiveFields();
      });
    });

    effect(() => {
      const host = this.googleButton();

      if (
        host &&
        this.activeForm() === 'google' &&
        this.auth.isAuthenticated()
      ) {
        untracked(() => {
          void this.prepareGoogleButton(host.nativeElement);
        });
      }
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.googleGeneration++;
      this.clearSensitiveFields();
    });
  }

  toggleSection(section: SettingsSection): void {
    if (this.busy()) {
      return;
    }

    this.sections.update(value => ({
      ...value,
      [section]: !value[section],
    }));

    this.closeForm();
  }

  openForm(form: Exclude<AccountForm, null>): void {
    if (!this.auth.isAuthenticated() || this.busy()) {
      return;
    }

    if (this.activeForm() === form) {
      this.closeForm();
      return;
    }

    this.closeForm();
    this.activeForm.set(form);
  }

  closeForm(): void {
    if (this.busy()) {
      return;
    }

    this.googleGeneration++;
    this.activeForm.set(null);
    this.store.cancelEmailChange();
    this.store.dismissMessage();
    this.clearSensitiveFields();
  }

  async requestEmailCode(): Promise<void> {
    this.validationError.set(null);

    const error = validateEmailChange(
      this.newEmail(),
      this.auth.email(),
      this.emailPassword(),
    );

    if (error) {
      this.validationError.set(error);
      return;
    }

    const success = await this.store.requestEmailChange({
      newEmail: this.newEmail(),
      currentPassword: this.emailPassword(),
    });

    if (success && !this.destroyed) {
      this.emailCode.set('');
    }
  }

  async confirmEmail(): Promise<void> {
    this.validationError.set(null);

    const email = this.store.pendingEmail();

    if (!email || !/^[0-9]{6}$/.test(this.emailCode())) {
      this.validationError.set('6 haneli doğrulama kodunu girin.');
      return;
    }

    const success = await this.store.confirmEmailChange({
      newEmail: email,
      currentPassword: this.emailPassword(),
      code: this.emailCode(),
    });

    if (success) {
      this.clearSensitiveFields();
    }
  }

  async savePassword(): Promise<void> {
    this.validationError.set(null);

    const hasPassword = this.auth.hasPassword();

    const error = hasPassword
      ? validatePasswordChange(
          this.currentPassword(),
          this.newPassword(),
          this.confirmPassword(),
        )
      : validateNewPassword(
          this.newPassword(),
          this.confirmPassword(),
        );

    if (error) {
      this.validationError.set(error);
      return;
    }

    const success = hasPassword
      ? await this.store.changePassword({
          currentPassword: this.currentPassword(),
          newPassword: this.newPassword(),
        })
      : await this.store.setPassword({
          newPassword: this.newPassword(),
        });

    if (success && !this.destroyed) {
      this.clearSensitiveFields();
      this.activeForm.set(null);
    }
  }

  private async prepareGoogleButton(
    host: HTMLElement,
  ): Promise<void> {
    const generation = this.auth.generation();
    const requestId = ++this.googleGeneration;

    this.googleLoading.set(true);
    this.googleReady.set(false);

    try {
      const google = await this.googleIdentity.load();

      if (!this.isGoogleCurrent(requestId, generation)) {
        return;
      }

      google.initialize({
        client_id: GoogleAuthConfig.clientId,
        auto_select: false,
        callback: response => {
          if (!this.isGoogleCurrent(requestId, generation)) {
            return;
          }

          void this.linkGoogle(response.credential);
        },
      });

      host.replaceChildren();

      google.renderButton(host, {
        theme: 'outline',
        size: 'large',
        shape: 'rectangular',
        text: 'continue_with',
        width: 240,
        locale: this.language.active(),
      });

      this.googleReady.set(true);
    } catch {
      if (this.isGoogleCurrent(requestId, generation)) {
        this.validationError.set(
          'Google bağlantısı yüklenemedi. Tekrar deneyin.',
        );
      }
    } finally {
      if (this.isGoogleCurrent(requestId, generation)) {
        this.googleLoading.set(false);
      }
    }
  }

  retryGoogle(): void {
    const host = this.googleButton();

    if (host && !this.busy()) {
      this.validationError.set(null);
      void this.prepareGoogleButton(host.nativeElement);
    }
  }

  private async linkGoogle(idToken: string): Promise<void> {
    this.validationError.set(null);

    if (
      this.store.busy() ||
      this.auth.hasGoogleAccount()
    ) {
      return;
    }

    if (!this.googlePassword().trim()) {
      this.validationError.set('Önce mevcut şifrenizi girin.');
      return;
    }

    const success = await this.store.linkGoogle({
      idToken,
      currentPassword: this.googlePassword(),
    });

    this.googlePassword.set('');

    if (success && !this.destroyed) {
      this.googleGeneration++;
      this.activeForm.set(null);
    }
  }

  private isGoogleCurrent(
    requestId: number,
    generation: number,
  ): boolean {
    return !this.destroyed &&
      this.activeForm() === 'google' &&
      this.googleGeneration === requestId &&
      this.auth.generation() === generation &&
      this.auth.isAuthenticated();
  }

  async requestDeletionCode(): Promise<void> {
    this.validationError.set(null);

    if (await this.store.requestDeletionCode()) {
      this.deletionCode.set('');
    }
  }

  async deleteAccount(): Promise<void> {
    this.validationError.set(null);

    const hasPassword = this.auth.hasPassword();

    const error = validateDeletion(
      hasPassword,
      this.deletionPassword(),
      this.deletionCode(),
      this.deletionConfirmed(),
    );

    if (error) {
      this.validationError.set(error);
      return;
    }

    const success = await this.store.deleteAccount(
      hasPassword
        ? { currentPassword: this.deletionPassword() }
        : { verificationCode: this.deletionCode() },
    );

    this.deletionPassword.set('');
    this.deletionCode.set('');
    this.deletionConfirmed.set(false);

    if (success && !this.destroyed) {
      this.activeForm.set(null);
      await this.router.navigateByUrl('/');
    }
  }

  async logout(): Promise<void> {
    if (this.busy()) {
      return;
    }

    this.clearSensitiveFields();

    const generation = this.auth.generation();

    try {
      await firstValueFrom(this.authService.logout());
    } catch {
      // SessionLogout clears the local session before network I/O.
    }

    if (
      !this.auth.isAuthenticated() &&
      this.auth.generation() === generation + 1
    ) {
      await this.router.navigateByUrl('/');
    }
  }

  private clearSensitiveFields(): void {
    this.newEmail.set('');
    this.emailPassword.set('');
    this.emailCode.set('');

    this.currentPassword.set('');
    this.newPassword.set('');
    this.confirmPassword.set('');

    this.googlePassword.set('');
    this.googleLoading.set(false);
    this.googleReady.set(false);

    this.deletionPassword.set('');
    this.deletionCode.set('');
    this.deletionConfirmed.set(false);

    this.validationError.set(null);
  }
}