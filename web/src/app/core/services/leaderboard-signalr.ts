import { normalizeLeaderboardCountry } from '../models/leaderboard-request';

import {
  DestroyRef,
  inject,
  Injectable,
  signal,
} from '@angular/core';

import {
  HubConnection,
  HubConnectionBuilder,
  HubConnectionState,
  LogLevel,
} from '@microsoft/signalr';

import { Subject } from 'rxjs';

import { environment } from '../../../environments/environment';

import {
  LeaderboardPeriod,
  isLeaderboardPeriod,
} from '../models/leaderboard-response';

export type LeaderboardConnectionStatus =
  | 'disconnected'
  | 'connecting'
  | 'connected'
  | 'reconnecting'
  | 'error';

export interface LeaderboardUpdate {
  readonly period: LeaderboardPeriod;
  readonly periodKey: string;
}

@Injectable()
export class LeaderboardSignalr {
  private readonly destroyRef = inject(DestroyRef);

  private readonly connectionStatus =
    signal<LeaderboardConnectionStatus>('disconnected');

  private readonly updateSubject =
    new Subject<LeaderboardUpdate>();

  private readonly reconnectSubject =
    new Subject<void>();

  private connection: HubConnection | null = null;

  private destroyed = false;
  private desiredCountry: string | null = null;
  private subscribedCountry: string | null | undefined = undefined;
  private generation = 0;

  private queue: Promise<void> = Promise.resolve();

  private retryTimer:
    ReturnType<typeof setTimeout> | null = null;

  readonly status = this.connectionStatus.asReadonly();

  readonly updates$ = this.updateSubject.asObservable();

  readonly reconnected$ =
    this.reconnectSubject.asObservable();

  constructor() {
    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.generation++;

      this.cancelRetry();

      this.updateSubject.complete();
      this.reconnectSubject.complete();

      void this.disconnect();
    });
  }

  setCountry(country: string | null): Promise<void> {
    const normalized = normalizeLeaderboardCountry(country);

    if (normalized === this.desiredCountry) {
      return Promise.resolve();
    }

    this.desiredCountry = normalized;

    return this.enqueue(async () => {
      const connection = this.connection;
      const generation = this.generation;

      if (
        !connection ||
        !this.isCurrent(connection, generation) ||
        connection.state !== HubConnectionState.Connected
      ) {
        return;
      }

      try {
        await this.subscribe(connection);

        if (this.isCurrent(connection, generation)) {
          this.reconnectSubject.next();
        }
      } catch {
        if (this.isCurrent(connection, generation)) {
          this.connectionStatus.set('error');
          void this.recover(connection, generation);
        }
      }
    });
  }

  connect(): Promise<void> {
    return this.enqueue(async () => {
      if (this.destroyed) {
        return;
      }

      this.cancelRetry();

      if (
        this.connection?.state ===
          HubConnectionState.Connected ||
        this.connection?.state ===
          HubConnectionState.Reconnecting
      ) {
        return;
      }

      await this.connectInternal();
    });
  }

  disconnect(): Promise<void> {
    this.generation++;
    this.cancelRetry();

    return this.enqueue(async () => {
      const connection = this.connection;

      this.connection = null;

      if (connection) {
        try {
          await connection.stop();
        } catch {
          // Connection cleanup must not block navigation.
        }
      }

      this.connectionStatus.set('disconnected');
    });
  }

  private async connectInternal(): Promise<void> {
    const generation = ++this.generation;

    const baseUrl = environment.apiBaseUrl ||
      location.origin;

    const hubUrl = new URL(
      '/hubs/leaderboard',
      baseUrl,
    ).toString();

    const connection = new HubConnectionBuilder()
      .withUrl(hubUrl, {
        withCredentials: false,
      })
      .withAutomaticReconnect([
        0,
        2000,
        5000,
        10000,
        30000,
      ])
      .configureLogging(LogLevel.None)
      .build();

    this.connection = connection;
    this.subscribedCountry = undefined;

    connection.on(
      'LeaderboardUpdated',
      (payload: unknown) => {
        if (!this.isCurrent(connection, generation)) {
          return;
        }

        const update = this.parseUpdate(payload);

        if (update) {
          this.updateSubject.next(update);
        }
      },
    );

    connection.onreconnecting(() => {
      if (this.isCurrent(connection, generation)) {
        this.subscribedCountry = undefined;
        this.connectionStatus.set('reconnecting');
      }
    });

    connection.onreconnected(() => this.enqueue(async () => {
      if (!this.isCurrent(connection, generation)) {
        return;
      }

      try {
        await this.subscribe(connection);

        if (!this.isCurrent(connection, generation)) {
          return;
        }

        this.connectionStatus.set('connected');
        this.reconnectSubject.next();
      } catch {
        if (this.isCurrent(connection, generation)) {
          this.connectionStatus.set('error');

          void this.recover(connection, generation);
        }
      }
    }));

    connection.onclose(() => {
      if (!this.isCurrent(connection, generation)) {
        return;
      }

      this.connection = null;
      this.connectionStatus.set('disconnected');

      this.scheduleRetry();
    });

    this.connectionStatus.set('connecting');

    try {
      await connection.start();

      if (!this.isCurrent(connection, generation)) {
        await connection.stop();
        return;
      }

      await this.subscribe(connection);

      if (!this.isCurrent(connection, generation)) {
        await connection.stop();
        return;
      }

      this.connectionStatus.set('connected');

      this.reconnectSubject.next();
    } catch {
      if (this.isCurrent(connection, generation)) {
        this.connection = null;

        this.connectionStatus.set('error');

        this.scheduleRetry();
      }

      try {
        await connection.stop();
      } catch {
        // Ignore cleanup errors.
      }
    }
  }

  private async subscribe(
    connection: HubConnection,
  ): Promise<void> {
    const generation = this.generation;

    while (
      this.isCurrent(connection, generation) &&
      connection.state === HubConnectionState.Connected &&
      this.subscribedCountry !== this.desiredCountry
    ) {
      const target = this.desiredCountry;
      const previous = this.subscribedCountry;

      if (previous !== undefined) {
        await connection.invoke<void>(
          'LeaveAllLeaderboards',
          previous,
        );

        this.subscribedCountry = undefined;
      }

      if (
        !this.isCurrent(connection, generation) ||
        connection.state !== HubConnectionState.Connected
      ) {
        return;
      }

      await connection.invoke<void>(
        'JoinAllLeaderboards',
        target,
      );

      if (
        !this.isCurrent(connection, generation) ||
        connection.state !== HubConnectionState.Connected
      ) {
        return;
      }

      this.subscribedCountry = target;
    }
  }

  private recover(
    connection: HubConnection,
    generation: number,
  ): Promise<void> {
    return this.enqueue(async () => {
      if (!this.isCurrent(connection, generation)) {
        return;
      }

      this.connection = null;
      this.generation++;

      try {
        await connection.stop();
      } catch {
        // Ignore cleanup errors.
      }

      this.scheduleRetry();
    });
  }

  private scheduleRetry(): void {
    if (
      this.destroyed ||
      this.retryTimer !== null
    ) {
      return;
    }

    this.retryTimer = setTimeout(() => {
      this.retryTimer = null;

      void this.connect();
    }, 15000);
  }

  private cancelRetry(): void {
    if (this.retryTimer !== null) {
      clearTimeout(this.retryTimer);
      this.retryTimer = null;
    }
  }

  private isCurrent(
    connection: HubConnection,
    generation: number,
  ): boolean {
    return !this.destroyed &&
      this.connection === connection &&
      this.generation === generation;
  }

  private enqueue(
    operation: () => Promise<void>,
  ): Promise<void> {
    const next = this.queue.then(
      operation,
      operation,
    );

    this.queue = next.catch(() => undefined);

    return next;
  }

  private parseUpdate(
    payload: unknown,
  ): LeaderboardUpdate | null {
    if (
      typeof payload !== 'object' ||
      payload === null
    ) {
      return null;
    }

    const data = payload as Record<string, unknown>;

    const period = data['period'];
    const periodKey = data['periodKey'];

    if (
      !isLeaderboardPeriod(period) ||
      typeof periodKey !== 'string' ||
      periodKey.length === 0
    ) {
      return null;
    }

    return { period, periodKey };
  }
}