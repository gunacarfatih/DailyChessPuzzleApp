import { Language } from '../../../core/i18n/language';
import { TranslocoPipe } from '@jsverse/transloco';
import {
  Component,
  DestroyRef,
  ElementRef,
  NgZone,
  inject,
  input,
  output,
  signal,
  viewChild,
} from '@angular/core';

import {
  GoogleIdentity,
} from '../../../core/services/google-identity';

import {
  GoogleAuthConfig,
} from '../../../core/constants/google-auth';

@Component({
  imports: [TranslocoPipe],
  selector: 'app-google-sign-in',
  templateUrl: './google-sign-in.html',
  styleUrl: './google-sign-in.scss',
})
export class GoogleSignIn {
  private readonly language = inject(Language);
  readonly disabled = input(false);
  readonly credential = output<string>();

  private readonly identity = inject(GoogleIdentity);
  private readonly destroyRef = inject(DestroyRef);
  private readonly zone = inject(NgZone);

  private readonly container =
    viewChild.required<ElementRef<HTMLElement>>('googleButton');

  protected readonly loading = signal(false);
  protected readonly ready = signal(false);
  protected readonly error = signal(false);

  private destroyed = false;

  constructor() {
    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
    });
  }

  protected async initialize(): Promise<void> {
    if (this.loading() || this.ready() || this.disabled()) {
      return;
    }

    this.loading.set(true);
    this.error.set(false);

    try {
      const google = await this.identity.load();

      if (this.destroyed) return;

      google.initialize({
        client_id: GoogleAuthConfig.clientId,
        auto_select: false,

        callback: response => {
          if (
            this.destroyed ||
            this.disabled() ||
            !response.credential
          ) {
            return;
          }

          this.zone.run(() => {
            this.credential.emit(response.credential);
          });
        },
      });

      const element = this.container().nativeElement;

      google.renderButton(element, {
        theme: 'outline',
        size: 'large',
        shape: 'rectangular',
        text: 'continue_with',
        width: Math.min(
          360,
          Math.max(200, element.clientWidth || 300),
        ),
        locale: this.language.active(),
      });

      this.ready.set(true);
    } catch {
      if (!this.destroyed) {
        this.error.set(true);
      }
    } finally {
      if (!this.destroyed) {
        this.loading.set(false);
      }
    }
  }
}