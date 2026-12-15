import {
  DestroyRef,
  effect,
  inject,
  Injectable,
  signal,
  untracked,
} from '@angular/core';

import {
  SocialRealtimeEventType,
} from '../models/social-realtime-event';

import { AuthSessionStore } from './auth-session-store';
import { FriendshipStore } from './friendship-store';
import { SocialSignalr } from './social-signalr';

interface RefreshWork {
  friends: boolean;
  incoming: boolean;
  outgoing: boolean;
  blocked: boolean;
  privacy: boolean;
  relationship: boolean;
  presence: boolean;
  leaderboard: boolean;
  search: boolean;
}

function emptyWork(): RefreshWork {
  return {
    friends: false,
    incoming: false,
    outgoing: false,
    blocked: false,
    privacy: false,
    relationship: false,
    presence: false,
    leaderboard: false,
    search: false,
  };
}

type RefreshKey = keyof RefreshWork;

@Injectable({ providedIn: 'root' })
export class FriendshipRealtime {
  private readonly auth = inject(AuthSessionStore);
  private readonly store = inject(FriendshipStore);
  private readonly social = inject(SocialSignalr);
  private readonly destroyRef = inject(DestroyRef);

  private work = emptyWork();

  private readonly detailRevisionState = signal(0);
  private readonly searchRevisionState = signal(0);
  private readonly leaderboardRevisionState = signal(0);

  readonly detailRevision =
    this.detailRevisionState.asReadonly();

  readonly searchRevision =
    this.searchRevisionState.asReadonly();

  readonly leaderboardRevision =
    this.leaderboardRevisionState.asReadonly();

  private generation = this.auth.generation();

  private timer:
    ReturnType<typeof setTimeout> | null = null;

  private running = false;
  private destroyed = false;

  private retryDelay = 1000;
  private retryNotBefore = 0;
  private lastRefreshAt = 0;

  constructor() {
    const events = this.social.events$.subscribe(
      event => this.onEvent(event.type),
    );

    const restored = this.social.restored$.subscribe(
      () => this.invalidateAll(),
    );

    effect(() => {
      const generation = this.auth.generation();
      const authenticated = this.auth.isAuthenticated();

      untracked(() => {
        this.synchronizeOwner(generation);

        if (!authenticated) {
          this.clearWork();
        }
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;

      events.unsubscribe();
      restored.unsubscribe();

      this.clearWork();
    });
  }

  refresh(): void {
    this.invalidateAll();
  }

  private synchronizeOwner(
    generation = this.auth.generation(),
  ): void {
    if (generation === this.generation) {
      return;
    }

    this.generation = generation;
    this.clearWork();
  }

  private usable(): boolean {
    return (
      !this.destroyed &&
      this.auth.isAuthenticated() &&
      this.generation === this.auth.generation()
    );
  }

  private onEvent(
    type: SocialRealtimeEventType,
  ): void {
    this.synchronizeOwner();

    if (!this.usable()) {
      return;
    }

    switch (type) {
      case SocialRealtimeEventType.FriendRequestsChanged:
        this.mark(
          'incoming',
          'outgoing',
          'relationship',
          'search',
        );
        break;

      case SocialRealtimeEventType.FriendsChanged:
        this.mark(
          'friends',
          'incoming',
          'outgoing',
          'relationship',
          'leaderboard',
          'search',
        );
        break;

      case SocialRealtimeEventType.PrivacyChanged:
        this.mark(
          'privacy',
          'relationship',
          'presence',
        );
        break;

      case SocialRealtimeEventType.PresenceChanged:
        this.mark(
          'friends',
          'presence',
        );
        break;

      case SocialRealtimeEventType.BlockListChanged:
        this.mark(
          'friends',
          'incoming',
          'outgoing',
          'blocked',
          'relationship',
          'presence',
          'leaderboard',
          'search',
        );
        break;

      default:
        return;
    }

    this.schedule();
  }

  private invalidateAll(): void {
    this.synchronizeOwner();

    if (!this.usable()) {
      return;
    }

    this.mark(
      'friends',
      'incoming',
      'outgoing',
      'blocked',
      'privacy',
      'relationship',
      'presence',
      'leaderboard',
      'search',
    );

    this.schedule();
  }

  private mark(...keys: RefreshKey[]): void {
    for (const key of keys) {
      this.work[key] = true;
    }
  }

  private hasWork(): boolean {
    return Object.values(this.work).some(Boolean);
  }

  private schedule(delay = 300): void {
    if (
      !this.usable() ||
      this.running ||
      this.timer !== null ||
      !this.hasWork()
    ) {
      return;
    }

    const generation = this.generation;

    const wait = Math.max(
      delay,
      this.lastRefreshAt + 1500 - Date.now(),
      this.retryNotBefore - Date.now(),
    );

    this.timer = setTimeout(() => {
      this.timer = null;

      if (
        !this.usable() ||
        generation !== this.generation
      ) {
        return;
      }

      void this.flush(generation);
    }, wait);
  }

  private async flush(
    generation: number,
  ): Promise<void> {
    if (
      !this.usable() ||
      this.running ||
      generation !== this.generation ||
      !this.hasWork()
    ) {
      return;
    }

    if (this.store.busy()) {
      this.schedule(500);
      return;
    }

    const work = this.work;
    const retry = emptyWork();

    this.work = emptyWork();
    this.running = true;
    this.lastRefreshAt = Date.now();

    const current = () =>
      this.usable() &&
      generation === this.generation;

    let rateLimited = false;

    const tasks: Promise<void>[] = [];

    const enqueue = (
      key: RefreshKey,
      load: () => Promise<unknown>,
      loading: () => boolean,
      status: () => number | null | undefined,
      kind: () => string | null | undefined,
    ): void => {
      if (!work[key]) {
        return;
      }

      if (loading()) {
        retry[key] = true;
        return;
      }

      const task = async () => {
        if (!current()) {
          return;
        }

        try {
          const result = await load();

          if (!current() || result !== null) {
            return;
          }

          const errorStatus = status();
          const errorKind = kind();

          if (errorStatus === 429) {
            rateLimited = true;
            retry[key] = true;
            return;
          }

          if (
            errorKind === 'connection' ||
            errorKind === 'timeout' ||
            (errorStatus ?? 0) >= 500
          ) {
            retry[key] = true;
          }
        } catch {
          if (current()) {
            retry[key] = true;
          }
        }
      };

      tasks.push(task());
    };

    try {
      if (work.relationship || work.presence) {
        this.detailRevisionState.update(value => value + 1);
      }

      if (work.leaderboard) {
        this.leaderboardRevisionState.update(value => value + 1);
      }

      if (work.search) {
        this.searchRevisionState.update(value => value + 1);
      }

      // Refresh only resources already requested
      // by the application. Initial loads remain
      // the responsibility of their feature screens.

      if (
        this.store.friends.data() !== null ||
        this.store.friends.loading() ||
        this.store.friends.error() !== null
      ) {
        enqueue(
          'friends',
          () => this.store.loadFriends(
            1,
            this.store.friends.data()?.pageSize ?? 20,
          ),
          () => this.store.friends.loading(),
          () => this.store.friends.error()?.status,
          () => this.store.friends.error()?.kind,
        );
      }

      if (
        this.store.incomingRequests.data() !== null ||
        this.store.incomingRequests.loading() ||
        this.store.incomingRequests.error() !== null
      ) {
        enqueue(
          'incoming',
          () => this.store.loadIncomingRequests(
            1,
            this.store.incomingRequests.data()?.pageSize ?? 20,
          ),
          () => this.store.incomingRequests.loading(),
          () => this.store.incomingRequests.error()?.status,
          () => this.store.incomingRequests.error()?.kind,
        );
      }

      if (
        this.store.outgoingRequests.data() !== null ||
        this.store.outgoingRequests.loading() ||
        this.store.outgoingRequests.error() !== null
      ) {
        enqueue(
          'outgoing',
          () => this.store.loadOutgoingRequests(
            1,
            this.store.outgoingRequests.data()?.pageSize ?? 20,
          ),
          () => this.store.outgoingRequests.loading(),
          () => this.store.outgoingRequests.error()?.status,
          () => this.store.outgoingRequests.error()?.kind,
        );
      }

      if (
        this.store.blockedUsers.data() !== null ||
        this.store.blockedUsers.loading() ||
        this.store.blockedUsers.error() !== null
      ) {
        enqueue(
          'blocked',
          () => this.store.loadBlockedUsers(
            1,
            this.store.blockedUsers.data()?.pageSize ?? 20,
          ),
          () => this.store.blockedUsers.loading(),
          () => this.store.blockedUsers.error()?.status,
          () => this.store.blockedUsers.error()?.kind,
        );
      }

      if (
        this.store.privacy.data() !== null ||
        this.store.privacy.loading() ||
        this.store.privacy.error() !== null
      ) {
        enqueue(
          'privacy',
          () => this.store.loadPrivacy(),
          () => this.store.privacy.loading(),
          () => this.store.privacy.error()?.status,
          () => this.store.privacy.error()?.kind,
        );
      }

      await Promise.all(tasks);
    } finally {
      if (current()) {
        const keys = Object.keys(retry) as RefreshKey[];

        for (const key of keys) {
          if (retry[key]) {
            this.work[key] = true;
          }
        }

        const failed = Object.values(retry).some(Boolean);

        if (failed) {
          const delay = rateLimited
            ? Math.max(15000, this.retryDelay)
            : this.retryDelay;

          this.retryNotBefore = Date.now() + delay;

          this.retryDelay = Math.min(
            delay * 2,
            30000,
          );
        } else {
          this.retryDelay = 1000;
          this.retryNotBefore = 0;
        }
      }

      this.running = false;
      this.schedule();
    }
  }

  private clearWork(): void {
    this.work = emptyWork();
    this.retryDelay = 1000;
    this.retryNotBefore = 0;
    this.lastRefreshAt = 0;

    if (this.timer !== null) {
      clearTimeout(this.timer);
      this.timer = null;
    }
  }
}
