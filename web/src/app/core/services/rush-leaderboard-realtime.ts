import {
  DestroyRef,
  effect,
  inject,
  Injectable,
  untracked,
} from '@angular/core';

import type {
  RushDuration,
  RushLeaderboardRequest,
} from '../models/rush';

import {
  isLeaderboardPeriod,
} from '../models/leaderboard-response';

import {
  normalizeLeaderboardCountry,
} from '../models/leaderboard-request';

import {
  AuthSessionStore,
} from './auth-session-store';

import {
  LeaderboardSignalr,
  RushLeaderboardSubscription,
} from './leaderboard-signalr';

import { RushStore } from './rush-store';

@Injectable({ providedIn: 'root' })
export class RushLeaderboardRealtime {
  private readonly auth = inject(AuthSessionStore);
  private readonly store = inject(RushStore);
  private readonly live = inject(LeaderboardSignalr);
  private readonly destroyRef = inject(DestroyRef);

  private request: RushLeaderboardRequest | null = null;

  private group: RushLeaderboardSubscription | null = null;

  private releaseConnection: (() => void) | null = null;

  private revision = 0;
  private running = false;
  private dirty = false;
  private destroyed = false;

  private lastRequestAt = 0;
  private retryNotBefore = 0;

  private timer:
    ReturnType<typeof setTimeout> | null = null;

  constructor() {
    const updates = this.live.rushUpdates$.subscribe(
      event => {
        const group = this.group;

        if (
          group
          && group.durationSeconds === event.durationSeconds
          && group.period === event.period
          && group.countryCode === event.countryCode
        ) {
          this.invalidate();
        }
      },
    );

    const restored = this.live.reconnected$.subscribe(
      () => this.invalidate(),
    );

    effect(() => {
      this.auth.generation();

      untracked(() => {
        if (this.request) {
          this.revision++;
          this.store.leaderboard.reset();
          this.invalidate();
        }
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;

      updates.unsubscribe();
      restored.unsubscribe();

      this.close();
    });
  }

  open(request: RushLeaderboardRequest = {}): void {
    if (this.destroyed) {
      return;
    }

    const durationSeconds: RushDuration =
      request.durationSeconds ?? 180;

    const period = request.period ?? 'alltime';

    const countryCode = normalizeLeaderboardCountry(
      request.country ?? null,
    );

    const limit = request.limit ?? 50;

    if (
      (durationSeconds !== 180 && durationSeconds !== 300)
      || !isLeaderboardPeriod(period)
      || !Number.isSafeInteger(limit)
      || limit < 1
      || limit > 100
    ) {
      throw new Error('INVALID_RUSH_LEADERBOARD_REQUEST');
    }

    const nextGroup: RushLeaderboardSubscription = {
      durationSeconds,
      period,
      countryCode,
    };

    const nextRequest: RushLeaderboardRequest = {
      durationSeconds,
      period,
      country: countryCode ?? undefined,
      limit,
    };

    if (
      this.request
      && JSON.stringify(this.request) ===
        JSON.stringify(nextRequest)
    ) {
      this.invalidate();
      return;
    }

    this.revision++;
    this.cancelTimer();

    this.request = nextRequest;
    this.group = nextGroup;

    this.store.leaderboard.reset();

    if (!this.releaseConnection) {
      this.releaseConnection = this.live.acquireRush();
    }

    void this.live.setRushSubscriptions([nextGroup]);
    void this.live.connect();

    this.invalidate();
  }

  close(): void {
    this.revision++;

    this.request = null;
    this.group = null;
    this.dirty = false;

    this.cancelTimer();

    const release = this.releaseConnection;
    this.releaseConnection = null;

    release?.();

    this.store.leaderboard.reset();
  }

  refresh(): void {
    this.invalidate();
  }

  private invalidate(): void {
    if (this.destroyed || !this.request) {
      return;
    }

    this.dirty = true;
    this.schedule();
  }

  private schedule(): void {
    if (
      this.destroyed
      || !this.request
      || !this.dirty
      || this.running
      || this.timer !== null
    ) {
      return;
    }

    const delay = Math.max(
      300,
      this.lastRequestAt + 2000 - Date.now(),
      this.retryNotBefore - Date.now(),
    );

    this.timer = setTimeout(() => {
      this.timer = null;

      void this.flush();
    }, delay);
  }

  private async flush(): Promise<void> {
    const request = this.request;

    if (
      this.destroyed
      || !request
      || !this.dirty
      || this.running
    ) {
      return;
    }

    if (this.store.leaderboard.loading()) {
      this.timer = setTimeout(() => {
        this.timer = null;
        this.schedule();
      }, 500);

      return;
    }

    const revision = this.revision;
    const generation = this.auth.generation();

    const current = () =>
      !this.destroyed
      && this.request !== null
      && revision === this.revision
      && generation === this.auth.generation();

    this.running = true;
    this.dirty = false;
    this.lastRequestAt = Date.now();

    try {
      const result = await this.store.loadLeaderboard(
        request,
        true,
      );

      if (!current()) {
        return;
      }

      if (result === null) {
        const error = this.store.leaderboard.error();

        if (error?.status === 429) {
          this.retryNotBefore = Date.now() + 15000;
          this.dirty = true;
        } else if (
          error?.kind === 'connection'
          || error?.kind === 'timeout'
          || (error?.status ?? 0) >= 500
        ) {
          this.retryNotBefore = Date.now() + 5000;
          this.dirty = true;
        }
      } else {
        this.retryNotBefore = 0;
      }
    } finally {
      this.running = false;
      this.schedule();
    }
  }

  private cancelTimer(): void {
    if (this.timer !== null) {
      clearTimeout(this.timer);
      this.timer = null;
    }
  }
}
