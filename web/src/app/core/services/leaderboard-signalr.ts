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

export interface RushLeaderboardSubscription {
  readonly durationSeconds: number;
  readonly period: LeaderboardPeriod;
  readonly countryCode: string | null;
}

export type RushLeaderboardUpdate =
  RushLeaderboardSubscription;

@Injectable({ providedIn: 'root' })
export class LeaderboardSignalr {
  private readonly destroyRef = inject(DestroyRef);

  private readonly connectionStatus =
    signal<LeaderboardConnectionStatus>('disconnected');

  private readonly updateSubject =
    new Subject<LeaderboardUpdate>();

  private readonly reconnectSubject =
    new Subject<void>();

  private readonly rushUpdateSubject =
    new Subject<RushLeaderboardUpdate>();

  private readonly desiredRushGroups =
    new Map<string, RushLeaderboardSubscription>();

  private readonly subscribedRushGroups =
    new Map<string, RushLeaderboardSubscription>();

  readonly rushUpdates$ =
    this.rushUpdateSubject.asObservable();

  private connection: HubConnection | null = null;

  private destroyed = false;
  private dailyConsumers = 0;
  private rushConsumers = 0;

  private idleTimer:
    ReturnType<typeof setTimeout> | null = null;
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
      this.cancelIdleDisconnect();

      this.updateSubject.complete();
      this.reconnectSubject.complete();
      this.rushUpdateSubject.complete();

      this.desiredRushGroups.clear();
      this.subscribedRushGroups.clear();

      void this.disconnect();
    });
  }

  acquireDaily(): () => void {
    this.dailyConsumers++;
    this.cancelIdleDisconnect();

    let released = false;

    return () => {
      if (released) {
        return;
      }

      released = true;
      this.dailyConsumers = Math.max(
        0,
        this.dailyConsumers - 1,
      );

      this.scheduleIdleDisconnect();
    };
  }

  acquireRush(): () => void {
    this.rushConsumers++;
    this.cancelIdleDisconnect();

    let released = false;

    return () => {
      if (released) {
        return;
      }

      released = true;
      this.rushConsumers = Math.max(
        0,
        this.rushConsumers - 1,
      );

      if (this.rushConsumers === 0) {
        void this.clearRushSubscriptions();
      }

      this.scheduleIdleDisconnect();
    };
  }

  private scheduleIdleDisconnect(): void {
    if (
      this.destroyed
      || this.dailyConsumers > 0
      || this.rushConsumers > 0
      || this.idleTimer !== null
    ) {
      return;
    }

    this.idleTimer = setTimeout(() => {
      this.idleTimer = null;

      if (
        this.dailyConsumers === 0
        && this.rushConsumers === 0
      ) {
        void this.disconnect();
      }
    }, 1000);
  }

  private cancelIdleDisconnect(): void {
    if (this.idleTimer !== null) {
      clearTimeout(this.idleTimer);
      this.idleTimer = null;
    }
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
        await this.subscribeRush(connection);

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

  setRushSubscriptions(
    subscriptions: readonly RushLeaderboardSubscription[],
  ): Promise<void> {
    if (this.destroyed) {
      return Promise.resolve();
    }

    const normalized =
      new Map<string, RushLeaderboardSubscription>();

    for (const subscription of subscriptions) {
      const group = this.normalizeRushGroup(subscription);

      normalized.set(this.rushGroupKey(group), group);
    }

    if (
      normalized.size === this.desiredRushGroups.size
      && [...normalized.keys()].every(
        key => this.desiredRushGroups.has(key),
      )
    ) {
      return Promise.resolve();
    }

    this.desiredRushGroups.clear();

    for (const [key, group] of normalized) {
      this.desiredRushGroups.set(key, group);
    }

    return this.enqueue(async () => {
      const connection = this.connection;
      const generation = this.generation;

      if (
        !connection
        || !this.isCurrent(connection, generation)
        || connection.state !== HubConnectionState.Connected
      ) {
        return;
      }

      try {
        await this.subscribeRush(connection);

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

  clearRushSubscriptions(): Promise<void> {
    return this.setRushSubscriptions([]);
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
      this.subscribedRushGroups.clear();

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
    this.subscribedRushGroups.clear();

    connection.on(
      'RushLeaderboardUpdated',
      (payload: unknown) => {
        if (!this.isCurrent(connection, generation)) {
          return;
        }

        const update = this.parseRushUpdate(payload);

        if (
          update
          && this.desiredRushGroups.has(
            this.rushGroupKey(update),
          )
        ) {
          this.rushUpdateSubject.next(update);
        }
      },
    );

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
        this.subscribedRushGroups.clear();
        this.connectionStatus.set('reconnecting');
      }
    });

    connection.onreconnected(() => this.enqueue(async () => {
      if (!this.isCurrent(connection, generation)) {
        return;
      }

      try {
        await this.subscribe(connection);
        await this.subscribeRush(connection);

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
      this.subscribedRushGroups.clear();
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
      await this.subscribeRush(connection);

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

  private async subscribeRush(
    connection: HubConnection,
  ): Promise<void> {
    const generation = this.generation;

    const current = () =>
      this.isCurrent(connection, generation)
      && connection.state === HubConnectionState.Connected;

    while (current()) {
      const obsolete = [...this.subscribedRushGroups]
        .find(([key]) => !this.desiredRushGroups.has(key));

      if (obsolete) {
        const [key, group] = obsolete;

        await connection.invoke<void>(
          'LeaveRushLeaderboard',
          group.durationSeconds,
          group.period,
          group.countryCode,
        );

        if (!current()) {
          return;
        }

        this.subscribedRushGroups.delete(key);
        continue;
      }

      const missing = [...this.desiredRushGroups]
        .find(([key]) => !this.subscribedRushGroups.has(key));

      if (!missing) {
        return;
      }

      const [key, group] = missing;

      await connection.invoke<void>(
        'JoinRushLeaderboard',
        group.durationSeconds,
        group.period,
        group.countryCode,
      );

      if (!current()) {
        return;
      }

      this.subscribedRushGroups.set(key, group);
    }
  }

  private normalizeRushGroup(
    group: RushLeaderboardSubscription,
  ): RushLeaderboardSubscription {
    if (
      (
        group.durationSeconds !== 180
        && group.durationSeconds !== 300
      )
      || !isLeaderboardPeriod(group.period)
    ) {
      throw new Error('INVALID_RUSH_LEADERBOARD_GROUP');
    }

    return {
      durationSeconds: group.durationSeconds,
      period: group.period,
      countryCode: normalizeLeaderboardCountry(
        group.countryCode,
      ),
    };
  }

  private rushGroupKey(
    group: RushLeaderboardSubscription,
  ): string {
    return JSON.stringify([
      group.durationSeconds,
      group.period,
      group.countryCode,
    ]);
  }

  private parseRushUpdate(
    payload: unknown,
  ): RushLeaderboardUpdate | null {
    if (
      typeof payload !== 'object'
      || payload === null
    ) {
      return null;
    }

    const data = payload as Record<string, unknown>;

    const durationSeconds = data['durationSeconds'];
    const period = data['period'];
    const countryCode = data['countryCode'];

    if (
      typeof durationSeconds !== 'number'
      || (
        durationSeconds !== 180
        && durationSeconds !== 300
      )
      || !isLeaderboardPeriod(period)
      || (
        countryCode !== null
        && (
          typeof countryCode !== 'string'
          || !/^[A-Za-z]{2}$/.test(countryCode)
        )
      )
    ) {
      return null;
    }

    return {
      durationSeconds,
      period,
      countryCode: normalizeLeaderboardCountry(countryCode),
    };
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
