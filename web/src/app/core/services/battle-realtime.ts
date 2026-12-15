import {
  DestroyRef,
  effect,
  inject,
  Injectable,
  untracked,
} from '@angular/core';

import type {
  BattleChangedDto,
} from '../models/battle';

import {
  SocialRealtimeEventType,
} from '../models/social-realtime-event';

import { AuthSessionStore } from './auth-session-store';
import { BattleSignalr } from './battle-signalr';
import { BattleStore } from './battle-store';
import { SocialSignalr } from './social-signalr';

@Injectable({ providedIn: 'root' })
export class BattleRealtime {
  private readonly auth = inject(AuthSessionStore);
  private readonly store = inject(BattleStore);
  private readonly battle = inject(BattleSignalr);
  private readonly social = inject(SocialSignalr);
  private readonly destroyRef = inject(DestroyRef);

  private generation = this.auth.generation();
  private activationRevision = 0;

  private destroyed = false;
  private running = false;

  private matchmakingDirty = false;
  private invitationsDirty = false;

  private readonly pendingEvents =
    new Map<string, BattleChangedDto>();

  private readonly eventFailures =
    new Map<string, number>();

  private timer:
    ReturnType<typeof setTimeout> | null = null;

  private retryDelay = 1000;

  constructor() {
    const battleEvents = this.battle.events$.subscribe(
      event => this.enqueueBattleEvent(event),
    );

    const battleRestored = this.battle.restored$.subscribe(
      () => this.invalidateAll(),
    );

    const socialEvents = this.social.events$.subscribe(
      event => {
        if (
          event.type ===
          SocialRealtimeEventType.BattleInvitesChanged
        ) {
          this.synchronizeOwner();

          if (!this.usable()) {
            return;
          }

          this.invitationsDirty = true;
          this.matchmakingDirty = true;

          this.schedule();
        }
      },
    );

    const socialRestored = this.social.restored$.subscribe(
      () => this.invalidateAll(),
    );

    effect(() => {
      this.auth.generation();
      this.auth.isAuthenticated();
      this.battle.enabled();

      untracked(() => {
        this.synchronizeOwner();

        if (!this.usable()) {
          this.clearWork();
        }
      });
    });

    effect(() => {
      const authenticated = this.auth.isAuthenticated();
      const enabled = this.battle.enabled();
      const matchId = this.store.matchId();
      const terminal = this.store.terminal();
      const pending = this.store.pending();

      const desiredMatch = authenticated && enabled
        ? pending?.matchId ?? (
            terminal ? null : matchId
          )
        : null;

      untracked(() => {
        if (this.destroyed || !enabled) {
          return;
        }

        void this.battle.setMatch(desiredMatch);
      });
    });

    effect(() => {
      const busy = this.store.busy();
      const recovering = this.store.recovering();
      const loadingQueue = this.store.loadingQueue();
      const pending = this.store.pending();

      if (
        busy
        || recovering
        || loadingQueue
        || pending
      ) {
        return;
      }

      untracked(() => {
        if (this.hasWork()) {
          this.schedule();
        }
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;

      battleEvents.unsubscribe();
      battleRestored.unsubscribe();
      socialEvents.unsubscribe();
      socialRestored.unsubscribe();

      this.clearWork();
    });
  }

  async start(): Promise<void> {
    if (
      this.destroyed
      || !this.auth.isAuthenticated()
    ) {
      return;
    }

    this.synchronizeOwner();

    await this.battle.start();

    if (!this.usable()) {
      return;
    }

    const pending = this.store.pending();

    const desiredMatch =
      pending?.matchId
      ?? (
        this.store.terminal()
          ? null
          : this.store.matchId()
      );

    await this.battle.setMatch(desiredMatch);

    this.invalidateAll();
  }

  async stop(): Promise<void> {
    this.clearWork();

    await this.battle.stop();
  }

  private synchronizeOwner(): void {
    const generation = this.auth.generation();

    if (generation === this.generation) {
      return;
    }

    this.generation = generation;
    this.clearWork();
  }

  private usable(): boolean {
    return (
      !this.destroyed
      && this.battle.enabled()
      && this.auth.isAuthenticated()
      && this.generation === this.auth.generation()
    );
  }

  private blocked(): boolean {
    return (
      this.store.busy()
      || this.store.recovering()
      || this.store.loadingQueue()
      || this.store.pending() !== null
    );
  }

  private enqueueBattleEvent(
    event: BattleChangedDto,
  ): void {
    this.synchronizeOwner();

    if (!this.usable()) {
      return;
    }

    const session = this.store.session();

    if (
      session?.matchId === event.matchId
      && session.version >= event.version
    ) {
      return;
    }

    const previous =
      this.pendingEvents.get(event.matchId);

    if (!previous || event.version > previous.version) {
      this.pendingEvents.set(event.matchId, event);
      this.eventFailures.delete(event.matchId);
    }

    // Keep the queue bounded if the server emits
    // unrelated or obsolete match notifications.
    if (this.pendingEvents.size > 32) {
      this.pendingEvents.clear();
      this.eventFailures.clear();
      this.matchmakingDirty = true;
    }

    this.schedule();
  }

  private invalidateAll(): void {
    this.synchronizeOwner();

    if (!this.usable()) {
      return;
    }

    this.matchmakingDirty = true;
    this.invitationsDirty = true;

    this.schedule();
  }

  private hasWork(): boolean {
    return (
      this.pendingEvents.size > 0
      || this.matchmakingDirty
      || this.invitationsDirty
    );
  }

  private clearWork(): void {
    this.activationRevision++;

    if (this.timer !== null) {
      clearTimeout(this.timer);
      this.timer = null;
    }

    this.pendingEvents.clear();
    this.eventFailures.clear();

    this.matchmakingDirty = false;
    this.invitationsDirty = false;

    this.retryDelay = 1000;
  }

  private schedule(delay = 250): void {
    if (
      !this.usable()
      || this.timer !== null
      || this.running
      || this.blocked()
      || !this.hasWork()
    ) {
      return;
    }

    this.timer = setTimeout(() => {
      this.timer = null;

      void this.flush();
    }, delay);
  }

  private async flush(): Promise<void> {
    this.synchronizeOwner();

    if (
      !this.usable()
      || this.running
      || !this.hasWork()
    ) {
      return;
    }

    if (this.blocked()) {
      // The store effect schedules another flush
      // when the pending operation is resolved.
      return;
    }

    const generation = this.generation;
    const activationRevision = this.activationRevision;

    const current = () =>
      this.usable()
      && generation === this.generation
      && activationRevision === this.activationRevision;

    this.running = true;

    let failed = false;

    try {
      if (this.invitationsDirty) {
        this.invitationsDirty = false;

        const results = await Promise.all([
          this.store.loadIncomingInvitations(),
          this.store.loadOutgoingInvitations(),
        ]);

        if (!current()) {
          return;
        }

        if (results.some(result => result === null)) {
          this.invitationsDirty = true;
          failed = true;
        }
      }

      if (!current() || this.blocked()) {
        return;
      }

      for (const event of [...this.pendingEvents.values()]) {
        if (!current() || this.blocked()) {
          break;
        }

        const session = this.store.session();

        if (
          session?.matchId === event.matchId
          && session.version >= event.version
        ) {
          this.removeEvent(event);
          continue;
        }

        if (
          session
          && session.matchId !== event.matchId
          && !this.store.terminal()
        ) {
          this.removeEvent(event);
          this.matchmakingDirty = true;
          continue;
        }

        await this.store.onBattleChanged(event);

        if (!current()) {
          return;
        }

        const updated = this.store.session();

        if (
          updated?.matchId === event.matchId
          && updated.version >= event.version
        ) {
          this.removeEvent(event);
        } else {
          const latest =
            this.pendingEvents.get(event.matchId);

          if (latest?.version === event.version) {
            const failures =
              (this.eventFailures.get(event.matchId) ?? 0) + 1;

            if (failures >= 3) {
              // Fall back to authoritative matchmaking
              // instead of retrying an obsolete match forever.
              this.removeEvent(event);
            } else {
              this.eventFailures.set(
                event.matchId,
                failures,
              );
            }
          }

          failed = true;
          this.matchmakingDirty = true;
        }
      }

      if (
        current()
        && !this.blocked()
        && this.matchmakingDirty
      ) {
        this.matchmakingDirty = false;

        await this.store.refreshMatchmaking();

        if (!current()) {
          return;
        }

        if (
          this.store.recoveryError()
          || this.store.queueError()
        ) {
          this.matchmakingDirty = true;
          failed = true;
        }
      }
    } catch {
      if (current()) {
        this.matchmakingDirty = true;
        this.invitationsDirty = true;
        failed = true;
      }
    } finally {
      this.running = false;

      if (current()) {
        this.retryDelay = failed
          ? Math.min(this.retryDelay * 2, 30000)
          : 1000;
      }

      if (this.usable() && this.hasWork()) {
        this.schedule(
          failed ? this.retryDelay : 250,
        );
      }
    }
  }

  private removeEvent(event: BattleChangedDto): void {
    const latest =
      this.pendingEvents.get(event.matchId);

    if (latest && latest.version <= event.version) {
      this.pendingEvents.delete(event.matchId);
      this.eventFailures.delete(event.matchId);
    }
  }
}
