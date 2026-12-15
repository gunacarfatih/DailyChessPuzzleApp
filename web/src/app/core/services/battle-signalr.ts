import {
  computed,
  DestroyRef,
  effect,
  inject,
  Injectable,
  signal,
  untracked,
} from '@angular/core';

import { Subject } from 'rxjs';

import {
  BattleChangedDto,
} from '../models/battle';

import {
  isBattleRealtimeEvent,
} from '../models/battle-realtime-event';

import {
  isGuid,
} from '../models/feature-validation';

import { AuthSessionStore } from './auth-session-store';
import {
  SignalRConnectionFactory,
} from './signalr-connection-factory';

@Injectable({ providedIn: 'root' })
export class BattleSignalr {
  private readonly auth = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  private readonly connection =
    inject(SignalRConnectionFactory).get('battle');

  private readonly eventSubject =
    new Subject<BattleChangedDto>();

  private readonly restoredSubject =
    new Subject<void>();

  private readonly joinedMatchState =
    signal<string | null>(null);

  private readonly desiredMatchState =
    signal<string | null>(null);

  private readonly enabledState = signal(false);

  readonly enabled = this.enabledState.asReadonly();
  private destroyed = false;

  private revision = 0;
  private ownerGeneration = -1;

  private heartbeatTimer:
    ReturnType<typeof setInterval> | null = null;

  private operation: Promise<void> | null = null;

  readonly state = this.connection.state;
  readonly connected = this.connection.connected;

  readonly events$ = this.eventSubject.asObservable();

  readonly restored$ =
    this.restoredSubject.asObservable();

  readonly matchId =
    this.desiredMatchState.asReadonly();

  readonly joined = computed(() =>
    this.enabled()
    && this.auth.isAuthenticated()
    && this.ownerGeneration === this.auth.generation()
    && this.connected()
    && this.matchId() !== null
    && this.joinedMatchState() === this.matchId(),
  );

  constructor() {
    const unsubscribe = this.connection.on(
      'BattleChanged',
      (payload: unknown) => {
        if (!this.isCurrent()) {
          return;
        }

        if (isBattleRealtimeEvent(payload)) {
          this.eventSubject.next(payload);
        } else {
          this.restoredSubject.next();
        }
      },
    );

    const restored = this.connection.restored$.subscribe(
      () => {
        if (!this.isCurrent()) {
          return;
        }

        this.revision++;
        this.joinedMatchState.set(null);
        this.restoredSubject.next();

        void this.tick();
      },
    );

    effect(() => {
      const generation = this.auth.generation();
      const authenticated = this.auth.isAuthenticated();

      untracked(() => {
        if (generation !== this.ownerGeneration) {
          this.revision++;
          this.ownerGeneration = generation;

          this.desiredMatchState.set(null);
          this.joinedMatchState.set(null);
        }

        if (!authenticated || !this.enabled()) {
          this.stopTimer();
          void this.connection.disconnect();
          return;
        }

        this.startTimer();
        void this.tick();
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;

      unsubscribe();
      restored.unsubscribe();

      void this.stop();

      this.eventSubject.complete();
      this.restoredSubject.complete();
    });
  }

  async start(): Promise<void> {
    if (this.destroyed) {
      return;
    }

    this.enabledState.set(true);

    const generation = this.auth.generation();

    if (this.ownerGeneration !== generation) {
      this.revision++;
      this.ownerGeneration = generation;
      this.desiredMatchState.set(null);
      this.joinedMatchState.set(null);
    }

    if (!this.auth.isAuthenticated()) {
      return;
    }

    this.startTimer();

    await this.tick();
  }

  async setMatch(matchId: string | null): Promise<void> {
    if (matchId !== null && !isGuid(matchId)) {
      throw new Error('INVALID_BATTLE_MATCH_ID');
    }

    if (!this.isCurrent()) {
      return;
    }

    if (this.desiredMatchState() === matchId) {
      return;
    }

    const previousMatch = this.desiredMatchState();

    this.revision++;

    const revision = this.revision;

    this.desiredMatchState.set(matchId);
    this.joinedMatchState.set(null);

    // The server has no LeaveMatch method.
    // A previous JoinMatch may still be in flight.
    if (previousMatch !== null && matchId === null) {
      await this.connection.disconnect();
    }

    if (
      !this.isCurrent()
      || revision !== this.revision
    ) {
      return;
    }

    await this.tick();
  }

  async stop(): Promise<void> {
    this.enabledState.set(false);
    this.revision++;

    this.stopTimer();

    this.desiredMatchState.set(null);
    this.joinedMatchState.set(null);

    await this.connection.disconnect();
  }

  private isCurrent(): boolean {
    return (
      !this.destroyed
      && this.enabled()
      && this.auth.isAuthenticated()
      && this.ownerGeneration === this.auth.generation()
    );
  }

  private startTimer(): void {
    if (this.heartbeatTimer !== null) {
      return;
    }

    this.heartbeatTimer = setInterval(() => {
      void this.tick();
    }, 5000);
  }

  private stopTimer(): void {
    if (this.heartbeatTimer === null) {
      return;
    }

    clearInterval(this.heartbeatTimer);
    this.heartbeatTimer = null;
  }

  private tick(): Promise<void> {
    if (!this.isCurrent()) {
      return Promise.resolve();
    }

    if (this.operation !== null) {
      return this.operation;
    }

    const revision = this.revision;
    const generation = this.ownerGeneration;

    const current = () =>
      this.isCurrent()
      && revision === this.revision
      && generation === this.ownerGeneration;

    const operation = this.synchronize(current)
      .catch(() => {
        if (current()) {
          this.joinedMatchState.set(null);
        }
      })
      .finally(() => {
        if (this.operation === operation) {
          this.operation = null;
        }

        if (this.isCurrent() && !current()) {
          queueMicrotask(() => {
            void this.tick();
          });
        }
      });

    this.operation = operation;

    return operation;
  }

  private async synchronize(
    current: () => boolean,
  ): Promise<void> {
    if (!this.connected()) {
      this.joinedMatchState.set(null);

      await this.connection.connect();
    }

    if (!current() || !this.connected()) {
      return;
    }

    const matchId = this.desiredMatchState();

    if (matchId === null) {
      return;
    }

    if (this.joinedMatchState() !== matchId) {
      const response = await this.connection.invoke<unknown>(
        'JoinMatch',
        matchId,
      );

      if (!current()) {
        return;
      }

      if (
        typeof response !== 'object'
        || response === null
        || !('matchId' in response)
        || response.matchId !== matchId
      ) {
        throw new Error('BATTLE_HUB_MATCH_MISMATCH');
      }

      this.joinedMatchState.set(matchId);

      // REST remains authoritative for game state.
      this.restoredSubject.next();

      return;
    }

    await this.connection.invoke<unknown>('Heartbeat');
  }
}
