import {
  DestroyRef,
  effect,
  inject,
  untracked,
} from '@angular/core';

import { AuthSessionStore } from './auth-session-store';
import { SocialPresenceCache } from './social-presence-cache';

import type {
  SocialTargetRequest,
} from '../models/friendship';

export function injectPresenceViewRefresh(
  targets: () => readonly SocialTargetRequest[],
  enabled: () => boolean,
): SocialPresenceCache {
  const cache = inject(SocialPresenceCache);
  const auth = inject(AuthSessionStore);
  const destroyRef = inject(DestroyRef);

  let destroyed = false;
  let running = false;
  let pending = false;

  const refresh = async (): Promise<void> => {
    if (
      destroyed ||
      !auth.isAuthenticated() ||
      !enabled() ||
      document.visibilityState !== 'visible'
    ) {
      return;
    }

    if (running) {
      pending = true;
      return;
    }

    running = true;

    try {
      const users = targets();

      if (users.length > 0) {
        await cache.refresh(users);
      }
    } catch {
      // Presence failure must not interrupt the screen.
    } finally {
      running = false;

      if (pending && !destroyed) {
        pending = false;
        void refresh();
      }
    }
  };

  effect(() => {
    auth.generation();
    auth.isAuthenticated();
    enabled();
    targets();

    untracked(() => {
      void refresh();
    });
  });

  const timer = window.setInterval(() => {
    void refresh();
  }, 30_000);

  const onVisibility = (): void => {
    if (document.visibilityState === 'visible') {
      void refresh();
    }
  };

  document.addEventListener(
    'visibilitychange',
    onVisibility,
  );

  destroyRef.onDestroy(() => {
    destroyed = true;
    pending = false;

    window.clearInterval(timer);

    document.removeEventListener(
      'visibilitychange',
      onVisibility,
    );
  });

  return cache;
}