import { DestroyRef, inject, Injectable } from '@angular/core';

import { AuthSessionStore } from './auth-session-store';
import { ApiError } from '../models/api-error';

@Injectable({ providedIn: 'root' })
export class AuthSessionChannel {
  private readonly store = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  private readonly storageKey = 'checkrix-auth-revision';
  private readonly channel: BroadcastChannel | null;

  private observedRevision: string | null = null;

  constructor() {
    try {
      this.observedRevision = this.currentRevision();
    } catch {
      // Authentication operations will fail closed.
    }

    try {
      this.channel =
        typeof BroadcastChannel !== 'undefined'
          ? new BroadcastChannel('checkrix-auth-session')
          : null;
    } catch {
      this.channel = null;
    }

    if (this.channel) {
      this.channel.onmessage = event => {
        if (event.data?.type === 'SESSION_INVALIDATED') {
          this.synchronizeSafely();
        }
      };
    }

    window.addEventListener('storage', this.onStorage);
    window.addEventListener('focus', this.onFocus);

    this.destroyRef.onDestroy(() => {
      this.channel?.close();
      window.removeEventListener('storage', this.onStorage);
      window.removeEventListener('focus', this.onFocus);
    });
  }

  private readonly onStorage = (event: StorageEvent): void => {
    if (event.key === this.storageKey || event.key === null) {
      this.synchronizeSafely();
    }
  };

  private readonly onFocus = (): void => {
    this.synchronizeSafely();
  };

  currentRevision(): string {
    try {
      return localStorage.getItem(this.storageKey) ?? '';
    } catch {
      throw this.storageError();
    }
  }

  ensureAvailable(): void {
    try {
      const key = `${this.storageKey}-probe`;
      localStorage.setItem(key, '1');
      localStorage.removeItem(key);
    } catch {
      throw this.storageError();
    }
  }

  synchronize(): void {
    const revision = this.currentRevision();

    if (revision === this.observedRevision) {
      return;
    }

    this.observedRevision = revision;
    this.store.clearSession();
  }

  ensureRevision(expected: string): void {
    this.synchronize();

    if (this.currentRevision() !== expected) {
      throw new ApiError(
        'authentication',
        null,
        'AUTH_SESSION_CHANGED',
      );
    }
  }

  notifySessionInvalidated(): void {
    this.publishRevision();
  }

  notifySessionChanged(): void {
    this.publishRevision();
  }

  private synchronizeSafely(): void {
    try {
      this.synchronize();
    } catch {
      this.store.clearSession();
    }
  }

  private publishRevision(): void {
    try {
      const revision = crypto.randomUUID();

      localStorage.setItem(this.storageKey, revision);
      this.observedRevision = revision;
    } catch {
      this.store.clearSession();
      throw this.storageError();
    }

    try {
      this.channel?.postMessage({
        type: 'SESSION_INVALIDATED',
      });
    } catch {
      // Storage events provide an alternative notification.
    }
  }

  private storageError(): ApiError {
    return new ApiError(
      'authentication',
      null,
      'AUTH_COOKIE_COORDINATION_UNAVAILABLE',
    );
  }
}