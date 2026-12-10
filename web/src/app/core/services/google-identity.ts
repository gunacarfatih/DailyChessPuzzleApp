import { DOCUMENT } from '@angular/common';
import { inject, Injectable } from '@angular/core';

import {
  GoogleAuthConfig,
} from '../constants/google-auth';

export interface GoogleCredential {
  credential: string;
}

export interface GoogleIdentityApi {
  initialize(options: {
    client_id: string;
    callback: (response: GoogleCredential) => void;
    auto_select: boolean;
  }): void;

  renderButton(
    element: HTMLElement,
    options: {
      theme: string;
      size: string;
      shape: string;
      text: string;
      width: number;
      locale: string;
    },
  ): void;
}

interface GoogleWindow extends Window {
  google?: {
    accounts?: {
      id?: GoogleIdentityApi;
    };
  };
}

@Injectable({ providedIn: 'root' })
export class GoogleIdentity {
  private readonly document = inject(DOCUMENT);

  private pending?: Promise<GoogleIdentityApi>;

  load(): Promise<GoogleIdentityApi> {
    const existing = this.getApi();

    if (existing) {
      return Promise.resolve(existing);
    }

    if (this.pending) {
      return this.pending;
    }

    this.pending = new Promise<GoogleIdentityApi>(
      (resolve, reject) => {
        const script = this.document.createElement('script');

        script.src = GoogleAuthConfig.scriptUrl;
        script.async = true;
        script.defer = true;

        const timeout = setTimeout(() => {
          cleanup();
          script.remove();
          reject(new Error('GOOGLE_SCRIPT_TIMEOUT'));
        }, 15000);

        const cleanup = () => {
          clearTimeout(timeout);
          script.onload = null;
          script.onerror = null;
        };

        script.onload = () => {
          cleanup();

          const api = this.getApi();

          if (api) {
            resolve(api);
          } else {
            script.remove();
            reject(new Error('GOOGLE_IDENTITY_UNAVAILABLE'));
          }
        };

        script.onerror = () => {
          cleanup();
          script.remove();
          reject(new Error('GOOGLE_SCRIPT_FAILED'));
        };

        this.document.head.appendChild(script);
      },
    ).catch(error => {
      this.pending = undefined;
      throw error;
    });

    return this.pending;
  }

  private getApi(): GoogleIdentityApi | undefined {
    const window = this.document.defaultView as GoogleWindow | null;

    return window?.google?.accounts?.id;
  }
}