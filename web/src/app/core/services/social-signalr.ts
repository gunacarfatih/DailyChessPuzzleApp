import {
  DestroyRef,
  effect,
  inject,
  Injectable,
  untracked,
} from '@angular/core';

import { Subject } from 'rxjs';

import {
  SocialRealtimeEvent,
  isSocialRealtimeEvent,
} from '../models/social-realtime-event';

import { MessagingEvent } from '../models/messaging';
import {
  isMessagingRealtimeEvent,
} from '../models/messaging-realtime-event';

import { AuthSessionStore } from './auth-session-store';
import {
  SignalRConnectionFactory,
} from './signalr-connection-factory';

@Injectable({ providedIn: 'root' })
export class SocialSignalr {
  private readonly auth = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  private readonly connection =
    inject(SignalRConnectionFactory).get('social');

  private readonly eventSubject =
    new Subject<SocialRealtimeEvent>();

  private readonly messagingSubject =
    new Subject<MessagingEvent>();

  private readonly restoredSubject =
    new Subject<void>();

  private enabled = false;
  private destroyed = false;

  private heartbeatTimer:
    ReturnType<typeof setInterval> | null = null;

  private heartbeatOperation: Promise<void> | null = null;

  private heartbeatGeneration = -1;

  readonly state = this.connection.state;
  readonly connected = this.connection.connected;

  readonly events$ = this.eventSubject.asObservable();

  readonly messagingEvents$ =
    this.messagingSubject.asObservable();

  readonly restored$ =
    this.restoredSubject.asObservable();

  constructor() {
    const unsubscribe = this.connection.on(
      'SocialChanged',
      payload => {
        if (
          this.enabled &&
          !this.destroyed &&
          this.auth.isAuthenticated() &&
          isSocialRealtimeEvent(payload)
        ) {
          this.eventSubject.next(payload);
        }
      },
    );

    const unsubscribeMessaging = this.connection.on(
      'MessagingChanged',
      payload => {
        if (
          this.enabled &&
          !this.destroyed &&
          this.auth.isAuthenticated() &&
          isMessagingRealtimeEvent(payload)
        ) {
          this.messagingSubject.next(payload);
        }
      },
    );

    const restored = this.connection.restored$.subscribe(
      () => {
        if (
          this.enabled &&
          !this.destroyed &&
          this.auth.isAuthenticated()
        ) {
          this.restoredSubject.next();
          void this.heartbeat();
        }
      },
    );

    effect(() => {
      const authenticated = this.auth.isAuthenticated();
      const generation = this.auth.generation();

      untracked(() => {
        if (generation !== this.heartbeatGeneration) {
          this.heartbeatGeneration = generation;
          this.heartbeatOperation = null;
        }

        if (this.destroyed) {
          return;
        }

        if (!authenticated || !this.enabled) {
          this.stopHeartbeat();
          void this.connection.disconnect();
          return;
        }

        this.startHeartbeat();
        void this.connection.connect();
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.enabled = false;

      unsubscribe();
      unsubscribeMessaging();
      restored.unsubscribe();

      this.stopHeartbeat();

      this.eventSubject.complete();
      this.messagingSubject.complete();
      this.restoredSubject.complete();

      void this.connection.disconnect();
    });
  }

  async start(): Promise<boolean> {
    if (this.destroyed) {
      return false;
    }

    this.enabled = true;

    if (!this.auth.isAuthenticated()) {
      return false;
    }

    this.startHeartbeat();

    return this.connection.connect();
  }

  async stop(): Promise<void> {
    this.enabled = false;
    this.heartbeatOperation = null;

    this.stopHeartbeat();

    await this.connection.disconnect();
  }

  private startHeartbeat(): void {
    if (this.heartbeatTimer !== null) {
      return;
    }

    this.heartbeatTimer = setInterval(
      () => void this.heartbeat(),
      30000,
    );
  }

  private stopHeartbeat(): void {
    if (this.heartbeatTimer !== null) {
      clearInterval(this.heartbeatTimer);
      this.heartbeatTimer = null;
    }
  }

  private heartbeat(): Promise<void> {
    if (
      !this.enabled ||
      this.destroyed ||
      !this.auth.isAuthenticated() ||
      !this.connection.connected()
    ) {
      return Promise.resolve();
    }

    const generation = this.auth.generation();

    if (this.heartbeatGeneration !== generation) {
      this.heartbeatGeneration = generation;
      this.heartbeatOperation = null;
    }

    if (this.heartbeatOperation) {
      return this.heartbeatOperation;
    }

    const operation = this.connection
      .invoke<void>('Heartbeat')
      .catch(() => undefined)
      .finally(() => {
        if (
          this.heartbeatGeneration === generation &&
          this.heartbeatOperation === operation
        ) {
          this.heartbeatOperation = null;
        }
      });

    this.heartbeatOperation = operation;

    return operation;
  }
}
